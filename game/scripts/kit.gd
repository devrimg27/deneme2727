class_name Kit
## Model deposu: bir kez açılan sahne bellekte kalır, tekrar tekrar diskten okunmaz (takılma yapmaz).

static var keep := {}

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
	for k in ["oyuncu", "yikamaci", "hareket_erkek", "hareket_kadin"] + City.LOOKS + Data.BUYERS.map(func(b): return b.look):
		if not "res://models/insan/%s.glb" % k in out:
			out.append("res://models/insan/%s.glb" % k)
	for i in 10:
		out.append("res://models/insan/y%d.glb" % (i + 1))
	for k in ["kuafor_koltuk", "kahve_arabasi", "cay_takimi", "pasta_havuc", "pasta_cilek", "kruvasan", "saksi_buyuk", "sarkit", "kanepe", "yuvarlak_masa", "sandalye", "vazo", "antoryum", "raf_ahsap", "saksi_uzun"]:
		out.append("res://models/mekan/%s.glb" % k)
	for k in ["lastik", "koli", "kova", "pasli_raf", "yagdanlik", "varil", "bidon", "merdiven", "el_arabasi", "alet_canta", "yangin_tupu", "alet_arabasi", "saat", "celik_raf", "kompresor", "kaynak", "boru_anahtar", "anahtar", "sprey"]:
		out.append("res://models/garaj/%s.glb" % k)
	return out.filter(func(k): return ResourceLoader.exists(k))
