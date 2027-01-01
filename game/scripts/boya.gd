class_name Boya
## İki renkli boya ve araç dövmesi. Ölçüler tools/boya_olcu.gd ile modelden alınır, çizim paint.gdshaderinc içinde.

## Her model: [bel çizgisi y, ön cam dibi x, arka cam dibi x, tavan başı x, tavan sonu x, kaput y]
const OLCU := {
	"cekirge": [0.85, 0.80, -0.98, 0.53, -0.78, 0.83], "fistik": [0.86, 1.54, -1.49, 0.30, -1.29, 0.00], "poyraz": [0.92, 0.89, -1.76, 0.23, -1.45, 0.91],
	"yoruk": [0.90, 0.85, -1.46, 0.38, -1.10, 0.92], "ruzgar": [0.93, 1.04, -1.82, 0.27, -1.63, 0.86], "yayla": [0.90, 1.01, -2.12, 0.13, -1.32, 0.89],
	"karayel": [0.90, 1.01, -1.43, 0.20, -1.09, 0.88], "keci": [1.12, 0.49, -1.61, 0.25, -1.47, 1.09], "bozkir": [1.15, 1.36, -0.65, 0.74, -0.62, 1.13],
	"firtina": [0.89, 0.60, -1.73, 0.06, -1.05, 0.85], "atmaca": [0.84, 0.75, -1.67, 0.19, -0.97, 0.87], "lodos": [0.97, 1.16, -2.05, 0.39, -0.87, 0.97],
	"kafile": [1.12, 1.53, -2.17, 0.75, -2.04, 1.07], "minibus": [1.15, 2.01, -2.65, 1.15, -2.49, 1.09], "doruk": [1.16, 1.08, -2.24, 0.43, -1.94, 1.13],
	"kervan": [1.45, 2.78, -2.81, 0.74, -2.87, 0.00], "akbaba": [0.81, 0.75, -1.67, 0.19, -0.97, 0.79], "makam": [0.90, 1.32, -1.74, 0.42, -1.40, 0.88],
	"kasirga": [0.68, 1.73, -0.48, 0.44, -0.95, 0.00], "serce": [0.95, 0.75, -1.30, 0.33, -1.02, 0.92], "toros": [0.90, 0.84, -1.54, 0.35, -1.09, 0.94],
	"sahin": [0.97, 0.86, -1.38, 0.28, -0.93, 0.92], "yirtici": [1.23, 1.01, -0.96, 0.29, -0.83, 1.23], "simsek": [0.91, 1.68, -1.63, 0.00, -1.19, 0.76],
	"yaban": [1.21, 0.99, -1.95, 0.00, -1.00, 1.16], "kartalkaya": [1.25, 1.03, -2.10, 0.00, -1.00, 1.22], "zirve": [1.41, 1.04, -2.10, 0.00, -1.00, 1.36],
}

## İkinci rengin arabada kapladığı yer. kind: gölgelendiricideki sıra.
const IKILI := {
	"yok": {"name": "Tek renk", "cost": 0.0, "level": 1, "kind": 0},
	"tavan": {"name": "Tavan", "cost": 0.008, "level": 6, "kind": 1},
	"kaput": {"name": "Kaput", "cost": 0.007, "level": 6, "kind": 2},
	"tavankaput": {"name": "Tavan ve kaput", "cost": 0.013, "level": 8, "kind": 3},
	"alt": {"name": "Alt yarı", "cost": 0.012, "level": 8, "kind": 4},
	"ust": {"name": "Üst yarı", "cost": 0.015, "level": 8, "kind": 5},
	"yan": {"name": "Yan kuşak", "cost": 0.01, "level": 10, "kind": 6},
}
## Yan yana yakışan renkler: [ad, gövde, ikinci renk, yeri]
const UYUM := [
	["Beyaz, siyah tavan", "Sedef beyaz", "Siyah", "tavan"], ["Kırmızı, beyaz tavan", "Yarış kırmızısı", "Sedef beyaz", "tavan"], ["Krem ve kahve", "Krem", "Kahve", "alt"], ["Lacivert ve gümüş", "Lacivert", "Gümüş", "alt"],
	["Bordo ve krem", "Vişne", "Krem", "ust"], ["Yeşil ve krem", "İngiliz yeşili", "Krem", "tavan"], ["Gri ve siyah", "Beton gri", "Siyah", "tavankaput"], ["Gök mavisi, beyaz", "Gök mavisi", "Sedef beyaz", "ust"],
]

## Dövmeler: models/sticker/dovmeler.png, 6 sütun 4 satır, sırası tools/make_dovme.js ile aynı.
const DOVME := ["kartal", "ayakurt", "kurt", "aslan", "kaplan", "ciftejder", "ejder", "denizejderi", "yilan", "akrep", "gul", "hancergul", "tacli", "kurukafa", "capa", "kanatliat", "at", "boga", "geyik", "kanat", "kiliclar", "ag", "nilufer", "ahtapot"]
const DOVME_AD := ["Kartal", "Aya uluyan kurt", "Kurt", "Aslan", "Kaplan", "Çift ejder", "Ejder", "Deniz ejderi", "Yılan", "Akrep", "Gül", "Hançer ve gül", "Taçlı kurukafa", "Kurukafa", "Çapa", "Kanatlı at", "At", "Boğa", "Geyik", "Kanat", "Çapraz kılıç", "Örümcek ağı", "Nilüfer", "Ahtapot"]
const DOVME_LEVEL := 7
const YER := {"kapi": "Kapılar", "arka": "Arka çamurluk", "kaput": "Kaput", "tavan": "Tavan", "yankaput": "Yanlar ve kaput"}
const BOY := {"kucuk": ["Küçük", 0.55, 0.005], "orta": ["Orta", 0.8, 0.009], "buyuk": ["Büyük", 1.1, 0.014]}

## Dolapta duran eski görünüşler yeni seçimde çıkmaz; üstünde taşıyan araba onunla gezmeye devam eder.
static func shown(table: Dictionary, now: String) -> Dictionary:
	var q := {}
	for k in table:
		if not table[k].get("eski", false) or k == now:
			q[k] = table[k]
	return q

static func cost(look: Dictionary) -> float:
	return IKILI[look.get("iki", "yok")].cost + tattoo_cost(look)

static func tattoo_cost(look: Dictionary) -> float:
	if look.get("dov", "yok") == "yok":
		return 0.0
	return BOY[look.get("dov_boy", "orta")][2] * (1.6 if look.get("dov_yer", "kapi") == "yankaput" else 1.0)

static func safe(d: Dictionary) -> Dictionary:
	var q := {}
	var colors := Data.COLORS.keys() + Data.PAINTS.keys()
	var ok := {"iki": IKILI.keys(), "iki_renk": colors, "dov": ["yok"] + DOVME, "dov_yer": YER.keys(), "dov_boy": BOY.keys(), "dov_renk": colors}
	for k in ok:
		if d.get(k) in ok[k]:
			q[k] = d[k]
	return q

## Arabanın boya malzemelerine işler.
static func apply(paints: Dictionary, model: String, q: Dictionary) -> void:
	var o: Array = OLCU.get(model, OLCU.poyraz)
	var d: Dictionary = CarMeta.M[model]
	var at := DOVME.find(q.dov)
	var size: float = BOY[q.dov_boy][1]
	var belt: float = o[0]
	# Yan dövme: dingil deliklerinin arasına, bel çizgisinin altına sığar.
	var side := Vector4(0, 0, 0, 0)
	if q.dov_yer in ["kapi", "yankaput", "arka"]:
		var r := (belt - 0.34) * 0.5 * size
		side = Vector4((d.axle_f + d.axle_r) / 2 + 0.05 if q.dov_yer != "arka" else d.axle_r + 0.05, belt - 0.07 - r if q.dov_yer != "arka" else belt - 0.02 - r * 0.62, r if q.dov_yer != "arka" else r * 0.62, 1)
	var flat := Vector4(0, 0, 0, 0)
	if q.dov_yer in ["kaput", "yankaput"]:
		var long: float = d.front - 0.25 - o[1]
		if long > 0.45:
			flat = Vector4(o[1] + 0.12 + long / 2, minf(long / 2, d.side * 0.62) * minf(size, 1.0), belt - 0.5, 1)
		else:
			flat = Vector4((o[3] + o[4]) / 2, minf((o[3] - o[4]) / 2, d.side * 0.6) * minf(size, 1.0), belt + 0.1, 1) # kaputu olmayan araba: tavanına
	elif q.dov_yer == "tavan":
		flat = Vector4((o[3] + o[4]) / 2, minf((o[3] - o[4]) / 2, d.side * 0.62) * minf(size, 1.0), belt + 0.1, 1)
	for id in paints:
		var p: ShaderMaterial = paints[id]
		p.set_shader_parameter("iki", IKILI[q.iki].kind)
		if q.iki != "yok":
			p.set_shader_parameter("iki_renk", Data.rgb(q.iki_renk))
			p.set_shader_parameter("iki_yer", Vector4(belt, o[1], o[2], d.front))
			# Kaputu ayrı parça olan arabada renk tam kaputun kenarında biter.
			p.set_shader_parameter("iki_kaput", 1 if id == "hood" else (0 if paints.has("hood") else 2))
		p.set_shader_parameter("dov", at)
		if at >= 0:
			p.set_shader_parameter("dov_tex", load("res://models/sticker/dovmeler.png"))
			p.set_shader_parameter("dov_renk", Data.rgb(q.dov_renk))
			p.set_shader_parameter("dov_yan", side)
			p.set_shader_parameter("dov_ust", flat)

## Gece yarışçısının arabası: gerçekte görülen cinsten.
static func racer(rng: RandomNumberGenerator) -> Dictionary:
	var u: Array = UYUM[rng.randi() % UYUM.size()]
	var q := {"color": u[1], "iki": u[3], "iki_renk": u[2], "skin": "yok", "finish": ["parlak", "metalik", "mat", "saten"][rng.randi() % 4]}
	match rng.randi() % 3:
		0: q.merge({"dov": DOVME[rng.randi() % DOVME.size()], "dov_yer": ["kapi", "kaput", "arka"][rng.randi() % 3], "dov_renk": u[2], "dov_boy": "buyuk"})
		1: q.merge({"skin": ["serit", "yaris"][rng.randi() % 2], "skin1": u[2], "skin2": "Siyah", "iki": "yok"}, true)
	return q
