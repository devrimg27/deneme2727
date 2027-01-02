class_name Bakim
## Bakım ve evrak: yağ, lastik, balata kullandıkça biter; muayene ve sigortanın günü vardır.
## c.bakim: {yag, teker, fren: kalan yüzde, had: {…}}   c.muayene, c.sigorta: geçerli olduğu son gün.

## Bir takım kaç metre gider (oyundaki gerçek metre), bitince çıkan kusur.
const PARTS := {
	"yag": {"name": "Motor yağı", "life": 32000.0, "ends": "oil", "gone": ["oil"]},
	"teker": {"name": "Lastikler", "life": 52000.0, "ends": "tires", "gone": ["tires"]},
	"fren": {"name": "Fren balatası", "life": 60000.0, "ends": "brakes", "gone": ["brakes"]}}
const LOW := 20.0
const LEVEL := 5 # evrak cezası ve muayenenin değere etkisi bu seviyede başlar
const INSPECT := 2400
const INSPECT_DAYS := 60
const INSURE_DAYS := 30
const FINE := {"muayene": 2000, "sigorta": 2000}
const WORTH := 0.95 # muayenesiz araba bu kadarına gider
const COVER := 0.8 # sigorta tazminatın bu kadarını öder
const FAILS := ["brakes", "tires", "lamp", "bumper_off", "cam", "olu", "gasket"]

static func on() -> bool:
	return Game.level() >= LEVEL

## Arabanın evrakı ve bakımı şasi numarasından doğar: hep aynı araba hep aynı durumda.
static func born(c: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(str(c.get("vin", c.id)) + "bakim")
	var mine: bool = c in Game.s.garage
	if not c.has("bakim"):
		var b := {"had": {}}
		for k in PARTS:
			b[k] = 85.0 if mine else r.randf_range(30, 95)
		c["bakim"] = b
	if not c.has("muayene"):
		c["muayene"] = int(Game.s.day) + (45 if mine else (-r.randi_range(1, 30) if r.randf() < 0.3 else r.randi_range(4, INSPECT_DAYS)))
	if not c.has("sigorta"):
		c["sigorta"] = int(Game.s.day) + (INSURE_DAYS if mine else r.randi_range(3, INSURE_DAYS))

## Güncel bakım durumu: kusur çıkmışsa o takım bitiktir, kusur giderildiyse takım yenidir.
static func of(c: Dictionary) -> Dictionary:
	if not c.has("bakim") or not c.has("sigorta"):
		born(c)
	var b: Dictionary = c.bakim
	for k in PARTS:
		var bad := false
		for d in PARTS[k].gone:
			bad = bad or d in c.defects
		if bad:
			b[k] = 0.0
			b.had[k] = true
		elif b.had.get(k, false):
			b[k] = 100.0
			b.had.erase(k)
	return b

## Sürüşte aşınma. Eşik geçilince "yag_az", "yag_bitti" gibi bir haber döner, yoksa "".
static func wear(c: Dictionary, metres: float, brake: float, slide: float) -> String:
	var b := of(c)
	var say := ""
	for k in PARTS:
		if b.had.get(k, false) or b[k] <= 0.0:
			continue
		var x := metres
		if k == "teker":
			x *= 1.0 + 12.0 * clampf(slide, 0, 1)
		elif k == "fren":
			x *= 0.3 + 7.0 * brake
		var was: float = b[k]
		b[k] = maxf(0.0, was - x / PARTS[k].life * 100.0)
		if b[k] <= 0.0:
			say = k + "_bitti"
			if k != "yag": # yağ bitince motor durur; yanıp yanmaması oyuncunun kararına kalır
				break_it(c, k)
		elif was > LOW and b[k] <= LOW or was > 8.0 and b[k] <= 8.0:
			say = k + "_az"
	return say

## Kasise ya da çukura hızlı girmek. Bir dingil vurunca çağrılır; luck 0-1 arası zar.
## 45'in altı zararsız; 70'e kadar lastik biraz aşınır; üstünde çok aşınır, ön tampon sökülebilir; 90'ın üstünde lastik patlar ya da karter delinir.
const BUMP := 45.0
static func bump(c: Dictionary, v: float, front: bool, luck: float) -> String:
	if v <= BUMP:
		return ""
	var b := of(c)
	# Arazi arabası ve yükseltilmiş araba dayanır, basık araba yere vurur.
	var soft := 0.35 if Data.MODELS[c.model].get("four", false) else 1.0
	soft *= {"yer": 1.8, "basik": 1.4, "yuksek": 0.7, "arazi": 0.5}.get(c.get("ride", "stok"), 1.0)
	if not b.had.get("teker", false) and b.teker > 0.0:
		var was: float = b.teker
		b.teker = maxf(0.5, was - (0.4 if v <= 70 else 1.5) * soft)
		if v > 90 and luck < 0.025 * soft:
			b.teker = 0.0
			break_it(c, "teker")
			return "teker_bitti"
		if was > LOW and b.teker <= LOW:
			return "teker_az"
	# Yeni başlayana ağır arıza çıkmaz.
	if Game.level() < 3 or not front:
		return ""
	if v > 90 and luck > 1.0 - 0.02 * soft and b.yag > 6.0:
		b.yag = 6.0
		return "karter"
	if v > 70 and luck > 0.5 and luck < 0.5 + 0.04 * soft and not "bumper" in c.defects and not "bumper_off" in c.defects:
		c.defects.append("bumper")
		if not "bumper" in c.known:
			c.known.append("bumper")
		return "tampon"
	return ""

static func break_it(c: Dictionary, k: String) -> void:
	var d: String = PARTS[k].ends
	if not d in c.defects:
		c.defects.append(d)
		if not d in c.known:
			c.known.append(d)
	of(c)

static func low(c: Dictionary, k: String) -> bool:
	return of(c)[k] <= LOW

static func word(v: float) -> String:
	return "Bitik" if v <= 0 else ("Azaldı" if v <= LOW else ("Orta" if v <= 55 else "İyi"))

## Ustanın arabayı bekleterek yaptığı bakım. Kusura dönmüş takım tamir listesindedir, burada değil.
static func cost(c: Dictionary, k: String, self_ := false) -> int:
	var n: float = 900 + Game.clean_value(c) * 0.003 if k == "yag" else float(Game.fix_cost(c, PARTS[k].ends)) * 0.9
	return Game._round(n * (0.6 if self_ else 1.0), 50)

static func can(c: Dictionary, k: String) -> bool:
	var b := of(c)
	return not b.had.get(k, false) and b[k] < 90.0

static func renew(c: Dictionary, k: String, self_ := false) -> bool:
	if not can(c, k) or not Game.pay(cost(c, k, self_), "tamir"):
		return false
	c.spent += cost(c, k, self_)
	c.bakim[k] = 100.0
	Game.s.xp += 2
	Game.commit()
	return true

## Yolda kalınca getirtilen yağ: biraz pahalı, motoru kurtarır.
static func rescue_cost(c: Dictionary) -> int:
	return Game._round(cost(c, "yag") * 1.8, 50)

static func rescue(c: Dictionary) -> bool:
	if not Game.pay(rescue_cost(c), "tamir"):
		return false
	c.spent += rescue_cost(c)
	c.bakim.yag = 60.0
	Game.commit()
	return true

# --- Muayene ve sigorta ---
static func left(c: Dictionary, k: String) -> int:
	if not c.has(k):
		born(c)
	return int(c[k]) - int(Game.s.day)

static func valid(c: Dictionary, k: String) -> bool:
	return left(c, k) >= 0

static func text(c: Dictionary, k: String) -> String:
	var n := left(c, k)
	return "%d gün var" % n if n > 0 else ("bugün son gün" if n == 0 else "%d gün önce bitmiş" % -n)

static func missing(c: Dictionary) -> Array:
	return ["muayene", "sigorta"].filter(func(k): return not valid(c, k))

static func rate(c: Dictionary) -> float:
	return WORTH if on() and not valid(c, "muayene") else 1.0

## Satıcı ilanda muayeneyi yazar mı? Biteni saklayan satıcı "belirtilmemiş" der.
static func ad_text(c: Dictionary) -> String:
	return "Belirtilmemiş" if not valid(c, "muayene") and Satici.mood(c) in ["kazikci", "yarim", "kapora"] else Game.caps(text(c, "muayene").left(1)) + text(c, "muayene").substr(1)

static func faults(c: Dictionary) -> Array:
	return FAILS.filter(func(d): return d in c.defects)

## Muayene: [] geçti, ["para"] para yok, yoksa kalma sebepleri. Kalan araba üç gün içinde bedava tekrar girer.
static func inspect(c: Dictionary) -> Array:
	if int(c.get("tekrar", 0)) < int(Game.s.day) and not Game.pay(INSPECT, "tamir"):
		return ["para"]
	if int(c.get("tekrar", 0)) < int(Game.s.day):
		c.spent += INSPECT
	var bad := faults(c)
	for d in bad:
		if not d in c.known:
			c.known.append(d)
	if bad.is_empty():
		c["muayene"] = int(Game.s.day) + INSPECT_DAYS
		c.erase("tekrar")
	else:
		c["tekrar"] = int(Game.s.day) + 3
	Game.commit()
	return bad

static func premium(c: Dictionary) -> int:
	return Game._round(1000 + Game.clean_value(c) * 0.004, 100)

static func insure(c: Dictionary) -> bool:
	if not Game.pay(premium(c), "tamir"):
		return false
	c.spent += premium(c)
	c["sigorta"] = maxi(int(c.get("sigorta", 0)), int(Game.s.day)) + INSURE_DAYS
	Game.commit()
	return true

## Satın alınan arabanın eski sigortası devirden sonra beş gün daha geçer.
static func handed(c: Dictionary) -> void:
	born(c)
	c["sigorta"] = int(Game.s.day) + 5

## Polis kontrolü: {} sorun yok; yoksa {cost, text, warn}. Arabaya günde bir kere bakılır, ilk yakalanış uyarıdır.
static func check(c: Dictionary) -> Dictionary:
	if not on() or c.get("emanet", false) or not c in Game.s.garage or int(c.get("cevrildi", 0)) >= int(Game.s.day):
		return {}
	var no := missing(c)
	if no.is_empty():
		return {}
	c["cevrildi"] = int(Game.s.day)
	var say := "Aracın %s yok." % " ve ".join(no.map(func(k): return {"muayene": "muayenesi", "sigorta": "sigortası"}[k]))
	if not Game.s.get("evrak", false):
		Game.s["evrak"] = true
		return {"cost": 0, "text": say, "warn": true}
	return {"cost": no.reduce(func(a, k): return a + FINE[k], 0), "text": say, "warn": false}

static func morning(news: Array) -> void:
	if not on():
		return
	for c in Game.s.garage:
		if c.get("emanet", false):
			continue
		for k in ["muayene", "sigorta"]:
			if left(c, k) in [2, -1]:
				news.append("%s arabasının %s %s. %s" % [Data.MODELS[c.model].name, {"muayene": "muayenesi", "sigorta": "sigortası"}[k], "iki gün sonra bitiyor" if left(c, k) == 2 else "bitti", "Ekspertize sür, orada muayene de var." if k == "muayene" else "Telefondaki Evrak sayfasından yenilersin."])
