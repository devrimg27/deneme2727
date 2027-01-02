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

## Android'in kendi kapanma kaydı: oyun öndeyken en son neden kendiliğinden kapandı? Güncelleme ve elle kapatma atlanır.
## Android 11'den eskisinde ve başka cihazda boş döner.
const ENDS := {1: "oyun kendi kapandı", 2: "sistem durdurdu", 3: "hafıza yetmedi", 4: "oyun hatası", 5: "motor hatası", 6: "dondu", 9: "çok kaynak harcadı", 10: "kullanıcı kapattı", 11: "kullanıcı kapattı"}

static func last_end() -> String:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return ""
	var ctx = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	var sdk = JavaClassWrapper.wrap("android.os.Build$VERSION")
	if ctx == null or sdk == null or int(sdk.SDK_INT) < 30:
		return ""
	var man = ctx.getSystemService("activity")
	var l = man.getHistoricalProcessExitReasons(ctx.getPackageName(), 0, 10) if man else null
	if l == null or int(l.size()) == 0:
		return "kayıt yok"
	# Listenin get()'i Godot'nun kendi get()'iyle karışır, kayıt boş gelir: bütün liste yazı olarak okunur.
	var raw := []
	for t in str(l.toString()).split("ApplicationExitInfo(").slice(1):
		var q := read_end(t)
		if q.why < 0:
			return "okunamadı: " + q.text.left(160)
		raw.append("%d/%d/%d" % [q.why, q.status, q.rank])
		if bad_end(q.why, q.rank):
			return "%s, %s" % [end_text(q.why, q.status, q.rank, q.rss, q.more), q.at]
	if raw.is_empty():
		return "okunamadı: " + str(l.toString()).left(160)
	return "kötü kayıt yok: " + " ".join(raw.slice(0, 4))

## "ApplicationExitInfo(timestamp=2027-01-01 20:11:12.345 pid=.. reason=5 (APP CRASH(NATIVE)) status=11 importance=100 pss=.. rss=1.2GB description=.. state=..)"
static func read_end(t: String) -> Dictionary:
	var of := func(key: String) -> String:
		var at := t.find(key + "=")
		return t.substr(at + key.length() + 1) if at >= 0 else ""
	var why: String = of.call("reason")
	var more: String = of.call("description")
	return {"text": t, "why": why.get_slice(" ", 0).to_int() if why != "" and why[0].is_valid_int() else -1, "status": of.call("status").get_slice(" ", 0).to_int(), "rank": of.call("importance").get_slice(" ", 0).to_int(),
		"rss": of.call("rss").get_slice(" ", 0), "at": of.call("timestamp").left(16).strip_edges(), "more": more.get_slice(" state=", 0).trim_suffix(")")}

static func bad_end(why: int, rank: int) -> bool:
	return why in [4, 5, 6] or (why in [0, 2, 3, 9, 13] and rank <= 125)

static func end_text(why: int, status: int, rank: int, rss: String, more: String) -> String:
	return "%s (%d/%d), %s%s%s" % [ENDS.get(why, "başka sebep"), why, status, "öndeyken" if rank <= 125 else "arkadayken", "" if rss.lstrip("0.,") == "" else ", oyun " + rss, "" if more in ["", "<null>", "null"] else ", " + more.left(90)]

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
