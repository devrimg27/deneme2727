class_name Kit
## Model deposu: bir kez açılan sahne bellekte kalır, tekrar tekrar diskten okunmaz (takılma yapmaz).

static var keep := {}

## Kenar yumuşatma. Telefonda her zaman kapalı: Mali çipli telefonlarda motor, küçültülmüş ya da renk ayarlı görüntüyü
## yumuşatırken her karede hafıza kaçırır (godotengine/godot #124258, #126228); 5-6 dakikada telefon kilitlenir.
## iPhone'da Mali çip yoktur, orada açıktır.
static func aa(want: Viewport.MSAA, phone := OS.has_feature("mobile") and OS.get_name() != "iOS" or OS.get_environment("TELEFON") != "") -> Viewport.MSAA:
	return Viewport.MSAA_DISABLED if phone else want

## Hafıza, GB: [telefonun tamamı, boşta kalan, oyunun yediği]. Okunamayan 0 kalır.
## Android'de OS.get_memory_info() boş döner, bu yüzden sistemin kendi dosyaları okunur.
static func memory() -> Array:
	if OS.get_name() not in ["Android", "Linux"]:
		var i := OS.get_memory_info()
		return [maxf(0, i.physical / 1e9), maxf(0, i.available / 1e9), 0.0]
	var out := []
	OS.execute("cat", ["/proc/meminfo", "/proc/%d/status" % OS.get_process_id()], out)
	return parse_memory("".join(out))

static func parse_memory(text: String) -> Array:
	var r := [0.0, 0.0, 0.0]
	for l in text.split("\n"):
		var at := ["MemTotal", "MemAvailable", "VmRSS"].find(l.get_slice(":", 0))
		if at >= 0:
			r[at] = l.get_slice(":", 1).to_int() * 1024 / 1e9
	return r

static func scene(path: String) -> PackedScene:
	if not keep.has(path):
		keep[path] = load(path)
	return keep[path]

## Oyun başlarken açılacak her şey.
static func list() -> Array:
	var out := []
	for k in CarMeta.M:
		out.append("res://models/%s.glb" % k)
		out.append("res://models/%s_s.glb" % k)
		var j := "res://models/jant_%s.glb" % CarMeta.M[k].rim
		if not j in out:
			out.append(j)
			out.append(j.replace(".glb", "_s.glb"))
	for k in [Dress.WHO[Game.s.me.get("kim", "")].model, "yikamaci", "hareket_erkek", "hareket_kadin"] + City.LOOKS + Data.BUYERS.map(func(b): return b.look):
		if not "res://models/insan/%s.glb" % k in out:
			out.append("res://models/insan/%s.glb" % k)
	for i in 10:
		out.append("res://models/insan/y%d.glb" % (i + 1))
	for k in ["kuafor_koltuk", "kahve_arabasi", "cay_takimi", "pasta_havuc", "pasta_cilek", "kruvasan", "saksi_buyuk", "sarkit", "kanepe", "yuvarlak_masa", "sandalye", "vazo", "antoryum", "raf_ahsap", "saksi_uzun"]:
		out.append("res://models/mekan/%s.glb" % k)
	for k in ["lastik", "koli", "kova", "pasli_raf", "yagdanlik", "varil", "bidon", "merdiven", "el_arabasi", "alet_canta", "yangin_tupu", "alet_arabasi", "saat", "celik_raf", "kompresor", "kaynak", "boru_anahtar", "anahtar", "sprey"]:
		out.append("res://models/garaj/%s.glb" % k)
	return out.filter(func(k): return ResourceLoader.exists(k))
