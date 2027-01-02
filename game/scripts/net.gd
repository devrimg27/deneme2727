class_name Net
extends RefCounted
## Çok oyunculunun temeli: oyuncu kimliği, mesaj zarfı ve gönderme yolu. Bugün yol panodur
## (kod WhatsApp'tan gider); sunucu gelince yalnız Link'in yeni bir türü yazılır. Plan: COKOYUNCULU.md

const V := 1 # zarf sürümü: biçim değişirse artar, eski kodlar yine okunur
static var FILE := Kilit.at("kimlik.json")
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

static func clean_name(n, most := 16) -> String:
	var out := ""
	for ch in str(n).strip_edges().left(most):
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
		DisplayServer.clipboard_set((Dil.c(text) + "\n\n" if text != "" else "") + Net.pack(msg))
		return true
	func fetch(kind: String) -> Dictionary:
		return Net.unpack(DisplayServer.clipboard_get(), kind)

static var link: Link = Clipboard.new()

# --- Arkadaş yarışı ---
const LOOK := ["model", "color", "skin", "skin1", "skin2", "finish", "num", "rim", "exhaust", "plate_style", "engine", "ride", "tread", "air", "neon", "neon_mode", "far", "cam", "yazi", "yazi_renk", "yazi_yer", "iki", "iki_renk", "dov", "dov_yer", "dov_boy", "dov_renk"]
const STEP := 0.2

## Yarışın kaydı: araba, süre ve her 0,2 saniyede kaç santim gittiği.
static func challenge(c: Dictionary, time: float, trace: Array) -> Dictionary:
	var q := car_data(c)
	q.merge({"t": snappedf(time, 0.001), "p": trace.map(func(x): return roundi(x * 100))})
	return letter("yaris", q)

## Arabanın görünen hâli; para, kusur ve geçmişi gitmez.
static func car_data(c: Dictionary) -> Dictionary:
	var q := {"hp": roundi(Game.power(c)), "plate": c.get("plate", "")}
	for k in LOOK:
		if c.has(k):
			q[k] = c[k]
	q.merge({"rim": Game.rim(c), "exhaust": Game.exhaust(c), "engine": Game.engine(c)}, true)
	q["kit"] = c.get("kit", [])
	return q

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
	var car := safe_car(d)
	return {"who": {"name": msg.name, "line": "402 metreyi %s saniyede geçtim. Sıra sende!" % ("%.2f" % t).replace(".", ",")}, "car": car, "time": t, "hp": car.hp, "react": 0.0, "trace": p}

## Dışarıdan gelen arabayı bilinen parçalardan yeniden kurar. d.model önceden denetlenmiş olmalı.
static func safe_car(d: Dictionary) -> Dictionary:
	var car := Game.make_car()
	car.merge({"model": d.model, "defects": [], "known": [], "told": [], "mods": {}, "dents": [], "hp": clampi(int(d.get("hp", 100)), 20, 3000), "num": clampi(int(d.get("num", 0)), 0, 99), "plate": clean_name(d.get("plate", ""))}, true)
	var ok := {"color": Data.COLORS.keys() + Data.PAINTS.keys(), "skin": Data.SKINS.keys(), "skin1": Data.COLORS.keys() + Data.PAINTS.keys(), "skin2": Data.COLORS.keys() + Data.PAINTS.keys(),
		"finish": Data.FINISHES.keys(), "rim": Data.RIMS.keys(), "exhaust": Data.EXHAUSTS.keys(), "plate_style": Data.PLATES.keys(), "ride": Data.RIDES.keys(), "tread": Data.TREADS.keys(),
		"neon": Data.NEONS.keys(), "neon_mode": Data.NEON_MODES.keys(), "far": Data.BEAMS.keys(), "cam": Data.TINTS.keys(), "yazi_renk": Data.SIGN_INKS.keys(), "yazi_yer": ["on", "arka", "iki"]}
	for k in ok:
		if d.get(k) in ok[k]:
			car[k] = d[k]
	car.merge(Boya.safe(d), true)
	car["air"] = clampi(int(d.get("air", 1)), 0, 2) if d.get("air", 1) is float or d.get("air", 1) is int else 1
	car["kit"] = Game.kits_for(d.model).filter(func(k): return k in d.get("kit", [])) if d.get("kit", []) is Array else []
	car["yazi"] = clean_name(d.get("yazi", ""), Data.BANNER_MAX)
	return car

# --- Usta kartı ---
static func card() -> Dictionary:
	var c := Game.card_car()
	var q := {"place": Game.place_name(), "theme": Game.s.card.theme, "level": Game.level(), "sold": Game.s.sold, "wins": Game.s.wins, "rating": snappedf(Game.rating(), 0.1), "votes": Game.s.votes, "day": Game.s.day, "me": Dress.now().merged({"kim": Game.s.me.get("kim", "")})}
	if not c.is_empty():
		q["car"] = car_data(c)
	return letter("kart", q)

## Gelen kart: yalnız bilinen alanlar, makul sayılar. Tanınmıyorsa boş.
static func safe_card(msg: Dictionary) -> Dictionary:
	if not msg.get("data") is Dictionary:
		return {}
	var d: Dictionary = msg.data
	var n := func(k: String, most: int) -> int:
		var v = d.get(k, 0)
		return int(clampf(float(v), 0.0, most)) if v is float or v is int else 0
	var r = d.get("rating", 0)
	var place := clean_name(d.get("place", ""), Game.NAME_MAX)
	var q := {"name": clean_name(msg.get("name", "Bir usta")), "place": place if place != "" else "Usta Garaj", "theme": d.get("theme") if d.get("theme") in Data.CARDS.keys() else "petrol", "level": maxi(1, n.call("level", 35)), "sold": n.call("sold", 999999),
		"wins": n.call("wins", 99999), "votes": n.call("votes", 999999), "day": maxi(1, n.call("day", 99999)), "rating": clampf(float(r), 0, 5) if r is float or r is int else 0.0, "car": {}, "me": Dress.PLAIN.duplicate()}
	if d.get("me") is Dictionary:
		var ok := {"ust": Data.CLOTH.keys(), "ust2": Data.CLOTH.keys(), "alt": Data.CLOTH.keys(), "ayak": Data.CLOTH.keys(), "bas_renk": Data.CLOTH.keys(), "desen": Data.PATTERNS.keys(), "bas": Data.HATS.keys(), "goz": Data.GLASSES.keys(), "esarp": Data.CLOTH.keys(), "alt2": Data.CLOTH.keys(),
			"alt_desen": Data.PATTERNS.keys(), "esarp_desen": Data.PATTERNS.keys(), "esarp_tip": Data.SCARVES.keys(), "pelerin": Data.CAPES.keys(), "kalip": Data.OUTFITS.kadin.ust.keys(), "kalip_alt": Data.OUTFITS.kadin.alt.keys() + Data.OUTFITS.ortulu.alt.keys()}
		for k in ok:
			if d.me.get(k) in ok[k]:
				q.me[k] = d.me[k]
		q.me["kim"] = d.me.get("kim") if d.me.get("kim") in Dress.WHO.keys() else ""
		q.me.sirt = d.me.get("sirt") is bool and d.me.sirt
	q.me["yazi"] = q.place
	if d.get("car") is Dictionary and Data.MODELS.has(d.car.get("model")):
		q.car = safe_car(d.car)
	return q
