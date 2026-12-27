class_name Net
extends RefCounted
## Çok oyunculunun temeli: oyuncu kimliği, mesaj zarfı ve gönderme yolu. Bugün yol panodur
## (kod WhatsApp'tan gider); sunucu gelince yalnız Link'in yeni bir türü yazılır. Plan: COKOYUNCULU.md

const V := 1 # zarf sürümü: biçim değişirse artar, eski kodlar yine okunur
const FILE := "user://kimlik.json"
const MAX_BYTES := 3000000

# --- Kimlik ---
static var _me := {}

## {"id": rastgele, "name": oyuncunun yazdığı ad}. Oyun kaydından ayrıdır, telefona ait bilgi içermez.
static func me() -> Dictionary:
	if _me.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
		_me = d if d is Dictionary and d.has("id") and d.has("name") else {"id": Crypto.new().generate_random_bytes(12).hex_encode(), "name": ""}
	return _me

static func set_name(n: String) -> void:
	me()["name"] = clean_name(n)
	if not Game.autosave:
		return
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_me))

static func clean_name(n) -> String:
	var out := ""
	for ch in str(n).strip_edges().left(16):
		if ch.unicode_at(0) >= 32 and not ch in "[]<>{}":
			out += ch
	return out

# --- Zarf ---
## Her mesaj aynı biçimdedir; sunucu da bunu alıp verecek.
static func letter(kind: String, data: Dictionary) -> Dictionary:
	return {"v": V, "kind": kind, "id": me().id, "name": me().name if me().name != "" else "Bir usta", "data": data}

## Metne çevirir: sıkıştırılmış ve sonunda yarım kopyalamayı yakalayan kontrol harfleri var.
static func pack(msg: Dictionary) -> String:
	var b := Marshalls.raw_to_base64(JSON.stringify(msg).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE)).replace("+", "-").replace("/", "_").replace("=", "")
	return "ASU:%s.%s:" % [b, b.md5_text().left(6)]

## İçinde kod geçen bir mesajdan zarfı çıkarır. Bozuksa ya da başka türse boş döner.
static func unpack(text: String, kind: String) -> Dictionary:
	var re := RegEx.create_from_string("ASU:([A-Za-z0-9_\\-\\s]+)\\.([0-9a-f]{6}):")
	var m := re.search(text)
	if m == null:
		return {}
	var b := RegEx.create_from_string("\\s").sub(m.get_string(1), "", true)
	if b.md5_text().left(6) != m.get_string(2):
		return {}
	while b.length() % 4:
		b += "="
	var raw := Marshalls.base64_to_raw(b.replace("-", "+").replace("_", "/")).decompress_dynamic(MAX_BYTES, FileAccess.COMPRESSION_DEFLATE)
	var d = JSON.parse_string(raw.get_string_from_utf8()) if not raw.is_empty() else null
	if not d is Dictionary or d.get("kind") != kind or int(d.get("v", 0)) > V or not d.get("data") is Dictionary:
		return {}
	d["name"] = clean_name(d.get("name", "Bir usta"))
	return d

# --- Yol ---
## Mesajın nereden gidip geldiği. Sunucu sürümü aynı iki işi ağdan yapar.
class Link:
	func send(_msg: Dictionary, _text := "") -> bool:
		return false
	func fetch(_kind: String) -> Dictionary:
		return {}

class Clipboard extends Link:
	func send(msg: Dictionary, text := "") -> bool:
		DisplayServer.clipboard_set((text + "\n\n" if text != "" else "") + Net.pack(msg))
		return true
	func fetch(kind: String) -> Dictionary:
		return Net.unpack(DisplayServer.clipboard_get(), kind)

static var link: Link = Clipboard.new()

# --- Arkadaş yarışı ---
const LOOK := ["model", "color", "skin", "skin1", "skin2", "finish", "num", "rim", "exhaust", "plate_style", "engine", "ride", "tread", "air"]
const STEP := 0.2

## Yarışın kaydı: araba, süre ve her 0,2 saniyede kaç santim gittiği.
static func challenge(c: Dictionary, time: float, trace: Array) -> Dictionary:
	var q := {"t": snappedf(time, 0.001), "hp": roundi(Game.power(c)), "p": trace.map(func(x): return roundi(x * 100)), "plate": c.get("plate", "")}
	for k in LOOK:
		if c.has(k):
			q[k] = c[k]
	q.merge({"rim": Game.rim(c), "exhaust": Game.exhaust(c), "engine": Game.engine(c)}, true)
	q["kit"] = c.get("kit", [])
	return letter("yaris", q)

## Arkadaştan gelen kayda güvenilmez: yalnız bilinen parçalar ve makul sayılar alınır.
static func rival(msg: Dictionary) -> Dictionary:
	var d: Dictionary = msg.data
	if not Data.MODELS.has(d.get("model")) or not d.get("p") is Array:
		return {}
	var t := clampf(float(d.get("t", 0)), 5.0, 60.0)
	var p := [0.0]
	for x in d.p.slice(0, 400):
		if not (x is float or x is int):
			return {}
		p.append(clampf(float(x) / 100.0, p[-1], p[-1] + 30.0))
	if p[-1] < Game.RACE_M * 0.9:
		return {}
	var car := Game.make_car()
	car.merge({"model": d.model, "defects": [], "known": [], "told": [], "mods": {}, "dents": [], "hp": clampi(int(d.get("hp", 100)), 20, 3000), "num": clampi(int(d.get("num", 0)), 0, 99), "plate": clean_name(d.get("plate", ""))}, true)
	var ok := {"color": Data.COLORS.keys() + Data.PAINTS.keys(), "skin": Data.SKINS.keys(), "skin1": Data.COLORS.keys() + Data.PAINTS.keys(), "skin2": Data.COLORS.keys() + Data.PAINTS.keys(),
		"finish": Data.FINISHES.keys(), "rim": Data.RIMS.keys(), "exhaust": Data.EXHAUSTS.keys(), "plate_style": Data.PLATES.keys(), "ride": Data.RIDES.keys(), "tread": Data.TREADS.keys()}
	for k in ok:
		if d.get(k) in ok[k]:
			car[k] = d[k]
	car["air"] = clampi(int(d.get("air", 1)), 0, 2) if d.get("air", 1) is float or d.get("air", 1) is int else 1
	car["kit"] = Game.kits_for(d.model).filter(func(k): return k in d.get("kit", [])) if d.get("kit", []) is Array else []
	return {"who": {"name": msg.name, "line": "402 metreyi %s saniyede geçtim. Sıra sende!" % ("%.2f" % t).replace(".", ",")}, "car": car, "time": t, "hp": car.hp, "react": 0.0, "trace": p}
