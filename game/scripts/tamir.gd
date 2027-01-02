class_name Tamir
## Necati Usta'nın atölyesi: bırakılan araba işine göre saatlerce ya da günlerce orada kalır, usta bitince arar.
## Arabanın kaydı c.tamir: {jobs, cheap, t0, ready, done, bay, call, extra, asked, list}

const SHOP := {"lv": 0}
## Uzun işler: [kaç gün sonra, saat]. Ötekiler çalışma saatiyle dakika (MINS).
const DAYS := {"dent": [1, 480], "rust": [1, 480], "renk": [1, 480], "gearbox": [1, 840], "gasket": [1, 840], "oil": [2, 480], "olu": [2, 480], "takas": [2, 480]}
const MINS := {"lamp": 60, "fog": 45, "rims": 60, "brakes": 90, "tires": 60, "electric": 90, "bumper": 60, "bumper_off": 90, "cam": 90, "radiator": 150}
## Ekspreste normal fiyatın kaç katı: bütün ekip öteki işleri bırakır.
const EXPRESS := [1.8, 2.3, 3.0]
const CHEAP := 0.7
const CHEAP_RISK := 0.28
const UP := [{"name": "Üçüncü usta", "about": "Aynı anda üç araba tamir olur.", "price": 60000, "level": 6}, {"name": "Hızlı ekip ve ikinci lift", "about": "Uzun işler bir gün erken, kısa işler üçte bir daha çabuk biter.", "price": 150000, "level": 12}]
## Atölyenin içindeki yerler (dükkânın ortasına göre) ve bitince arabanın çekildiği yer (kapıya göre).
const BAYS := [Vector3(3.3, 0.0, -0.35), Vector3(-3.3, 0.0, -0.45), Vector3(-7.6, 0.0, 6.5)]
const FRONT := [3.3, -3.3, 0.0]
const LIFT := 1.62

static func lv() -> int:
	return int(Game.s.shop.lv)

static func slots() -> int:
	return 2 + mini(lv(), 1)

static func busy() -> Array:
	return Game.s.garage.filter(func(c): return c.has("tamir") and not c.tamir.done)

static func full() -> bool:
	return busy().size() >= slots()

static func working(c: Dictionary) -> bool:
	return c.has("tamir") and not c.tamir.done

static func ready(c: Dictionary) -> bool:
	return c.has("tamir") and c.tamir.done

## İşin ağırlığı: 0 aynı gün, 1 bir gün, 2 motor inen iş.
static func weight(ds: Array) -> int:
	return ds.reduce(func(a, d): return maxi(a, DAYS[d][0] if DAYS.has(d) else 0), 0)

## Çalışma saatleri içinde ilerler; akşam kalan iş ertesi sabah sürer.
static func after(t: float, mins: float) -> float:
	var h: Array = Data.HOURS.mechanic
	while true:
		var d := floorf(t / 1440.0) * 1440.0
		if t - d < h[0]:
			t = d + h[0]
		elif t - d >= h[1]:
			t = d + 1440.0 + h[0]
			continue
		if mins <= d + h[1] - t:
			return t + mins
		mins -= d + h[1] - t
		t = d + 1440.0 + h[0]
	return t

static func finish_at(ds: Array, from: float) -> float:
	var fast := lv() >= 2
	var mins := 0.0
	var best := 0.0
	for d in ds:
		if DAYS.has(d):
			var n: int = DAYS[d][0]
			var hour: int = DAYS[d][1]
			if fast:
				if n > 1:
					n -= 1
				else:
					hour = 480
			best = maxf(best, (floorf(from / 1440.0) + n) * 1440.0 + hour)
		else:
			mins += MINS.get(d, 60) * (0.67 if fast else 1.0)
	return maxf(best, after(from, mins))

## "bugün 14:30", "yarın 08:00", "Cuma 08:00"
static func when(t: float) -> String:
	var d := int(t / 1440.0) - int(Game.s.day)
	return "%s %s" % ["bugün" if d <= 0 else ("yarın" if d == 1 else Data.DAYS[posmod(int(t / 1440.0) - 1, 7)]), Game.clock(t)]

static func long(ds: Array) -> String:
	match weight(ds):
		2:
			return "motor inecek, 2 gün" if lv() < 2 else "motor inecek, 1 gün"
		1:
			return "1 gün" if ds.any(func(d): return d in ["gearbox", "gasket"]) and lv() < 2 else "ertesi sabah"
	var n := 0
	for d in ds:
		n += MINS.get(d, 60)
	n = int(n * (0.67 if lv() >= 2 else 1.0))
	return "%d dakika" % n if n < 60 else ("%d saat" % (n / 60) if n % 60 < 15 else "%d buçuk saat" % (n / 60) if n % 60 < 46 else "%d saat" % (n / 60 + 1))

## Parçası bagajda olan iş yalnız işçiliktir.
static func cost(c: Dictionary, d: String) -> int:
	if d == "takas":
		return Hurda.labour(c)
	return Game.fit_cost(c, d) if c.get("parts", {}).has(d) else Game.fix_cost(c, d)

static func price(c: Dictionary, ds: Array, how := "normal") -> int:
	var n := 0.0
	for d in ds:
		n += cost(c, d) * (EXPRESS[weight([d])] if how == "ekspres" else 1.0)
	return Game._round(n * (CHEAP if how == "kalfa" else 1.0), 100)

## Ustanın yapabileceği, bilinen işler.
static func jobs(c: Dictionary) -> Array:
	return c.defects.filter(func(d): return d in c.known and Data.DEFECTS[d].fix > 0 and d != "lien")

## Sonuç: "" bıraktı, "para", "dolu".
static func drop(c: Dictionary, ds: Array, cheap := false) -> String:
	if full():
		return "dolu"
	if not _take(c, price(c, ds, "kalfa" if cheap else "normal")):
		return "para"
	if "takas" in ds:
		Game.s.raf.erase(c.takas)
	var used: Array = Game.s.garage.filter(func(x): return x.has("tamir")).map(func(x): return int(x.tamir.bay))
	var b := 0
	while b < 2 and b in used:
		b += 1
	c["tamir"] = {"jobs": ds.duplicate(), "cheap": cheap, "t0": Game.now(), "ready": finish_at(ds, Game.now()), "done": false, "bay": b, "call": "", "extra": "", "asked": false, "list": 0}
	if c.listed > 0:
		c.tamir.list = c.listed
		Game.unlist(c)
	c.erase("gal")
	c.erase("bay")
	_park(c)
	Game.commit()
	return ""

static func _take(c: Dictionary, n: int) -> bool:
	if Game.s.cash < n:
		return false
	Game.s.cash -= n
	Game._log("tamir")
	c.spent += n
	return true

## Hemen biter. Bozuk çıkan çıkma parçaları döndürür; para yetmezse ["para"].
static func express(c: Dictionary, ds: Array) -> Array:
	if not _take(c, price(c, ds, "ekspres")):
		return ["para"]
	if "takas" in ds:
		Game.s.raf.erase(c.takas)
	var bad := _mend(c, ds, false)
	Game.commit()
	return bad

static func _mend(c: Dictionary, ds: Array, cheap: bool) -> Array:
	var bad := []
	for d in ds:
		if d == "takas":
			Hurda.swap(c)
			continue
		if not d in c.defects:
			continue
		if c.get("parts", {}).has(d):
			if not Game._put(c, d):
				bad.append(d)
				continue
		else:
			Game.mend(c, d)
		# Kalfanın eli her zaman tutmaz: kötü iş birkaç gün sonra geri teper.
		if cheap and not Data.DEFECTS[d].has("yard") and Game.rng.randf() < CHEAP_RISK:
			c.get_or_add("kotu", []).append([d, int(Game.s.day) + Game.rng.randi_range(1, 4)])
	return bad

## Arabanın sokaktaki yeri: işteyken atölyenin içi, bitince kapının önü.
static func _park(c: Dictionary) -> void:
	var at := World.new_pos(World.MECHANIC.x, World.MECHANIC.y)
	var b: int = c.tamir.bay
	var p: Vector3 = at + Vector3(FRONT[b], 0, 7.6) if c.tamir.done else (inside() + BAYS[b] if b < 2 else at + BAYS[2])
	c["out"] = [p.x, p.z, -PI / 2]

static func inside() -> Vector3:
	for q in Ic.STREET:
		if q[0] == "tamir":
			return q[1]
	return Vector3.ZERO

## Saat ilerledikçe çağrılır.
static func step() -> void:
	for c in Game.s.garage:
		for q in c.get("kotu", []).duplicate():
			if int(q[1]) <= int(Game.s.day) and not c.has("tamir"):
				c.kotu.erase(q)
				if not q[0] in c.defects:
					c.defects.append(q[0])
					c.known.append(q[0])
					c["geri"] = q[0]
		if not working(c):
			continue
		var t: Dictionary = c.tamir
		if not t.asked and Game.now() > lerpf(t.t0, t.ready, 0.45):
			t.asked = true
			var more: Array = c.defects.filter(func(d): return not d in c.known and not d in t.jobs and Data.DEFECTS[d].fix > 0 and Data.DEFECTS[d].spot in Game.MECHANIC_FINDS)
			if not more.is_empty() and Game.open("mechanic") and Game.rng.randf() < 0.7:
				t.extra = more[0]
				t.call = "soru"
				c.known.append(more[0])
		if Game.now() >= t.ready:
			t["bad"] = _mend(c, t.jobs, t.cheap)
			t.done = true
			t.call = "hazir"
			t.extra = ""
			_park(c)
			Game.commit()

## Telefonda "bir arıza daha var" denince.
static func answer(c: Dictionary, yes: bool) -> bool:
	var t: Dictionary = c.tamir
	var d: String = t.extra
	t.extra = ""
	t.call = ""
	if not yes or d == "" or t.done:
		return false
	if not _take(c, price(c, [d], "kalfa" if t.cheap else "normal")):
		return false
	t.jobs.append(d)
	t.ready = maxf(t.ready, finish_at([d], Game.now()))
	Game.commit()
	return true

## Bekleyen telefon: [araba, "soru" ya da "hazir" ya da "geri"].
static func call_due() -> Array:
	for c in Game.s.garage:
		if c.has("geri"):
			return [c, "geri"]
		if c.has("tamir") and c.tamir.call != "":
			return [c, c.tamir.call]
	return []

## İşteki arabayı beklemeden bitirtmek: aradaki fark ödenir.
static func rush_cost(c: Dictionary) -> int:
	var n := 0.0
	for d in c.tamir.jobs:
		n += Game.fix_cost(c, d) * (EXPRESS[weight([d])] - 1.0)
	return Game._round(n * clampf((c.tamir.ready - Game.now()) / maxf(1.0, c.tamir.ready - c.tamir.t0), 0.3, 1.0), 100)

## Düğmede yazan para alınır: okurken geçen dakikalar fiyatı değiştirmez.
static func rush(c: Dictionary, price := -1) -> bool:
	if not working(c) or not _take(c, price if price >= 0 else rush_cost(c)):
		return false
	c.tamir.ready = Game.now()
	c.tamir.asked = true
	step()
	c.tamir.call = ""
	return true

## Araba dükkândan alındı. İlandaysa ilanı geri açılır, emanet ustaya döner. Emanetteki hasarın parasını döndürür.
static func collect(c: Dictionary) -> int:
	if not ready(c):
		return 0
	var l: int = c.tamir.list
	c.erase("tamir")
	if l > 0:
		Game.list_car(c, l, c.get("disclosed", true))
	return give_back()

static func grow_block() -> String:
	if lv() >= UP.size():
		return "son"
	if Game.level() < UP[lv()].level:
		return "seviye"
	return "para" if Game.s.cash < UP[lv()].price else ""

static func grow() -> bool:
	if grow_block() != "":
		return false
	Game.s.cash -= UP[lv()].price
	Game._log("yatirim")
	Game.s.shop.lv += 1
	Game.s.xp += 30
	Game.commit()
	return true

# --- Emanet araba ---
static func loaner() -> Dictionary:
	for c in Game.s.garage:
		if c.get("emanet", false):
			return c
	return {}

static func lend() -> Dictionary:
	if not loaner().is_empty():
		return loaner()
	var c := Game.make_car("yoruk")
	for k in ["skin", "skin1", "skin2"]:
		c.erase(k)
	c.merge({"gift": true, "emanet": true, "color": "Beyaz", "defects": [], "known": [], "told": [], "dents": [], "mods": {}, "fuel": 35, "ask": 0, "floor": 0, "mastered": true, "vin_known": true, "air": 1, "paid": 0, "spent": 0, "listed": 0, "buyers": []}, true)
	var at := World.new_pos(World.MECHANIC.x, World.MECHANIC.y)
	c["out"] = [at.x + 6.6, at.z + 7.6, -PI / 2]
	Game.s.garage.append(c)
	Game.commit()
	return c

## Emanet arabadaki çiziklerin parası.
static func owed() -> int:
	var c := loaner()
	var n := 0
	for d in c.get("defects", []):
		if d != "dirt" and Data.DEFECTS[d].fix > 0:
			n += Game.fix_cost(c, d)
	return n

static func give_back() -> int:
	var c := loaner()
	if c.is_empty():
		return 0
	var n := owed()
	Game.s.cash -= n
	if n > 0:
		Game._log("tamir")
	Game.s.garage.erase(c)
	Game.commit()
	return n

## Sabah haberleri; araba iki gündür hazır bekliyorsa usta emaneti geri ister.
static func morning(news: Array) -> void:
	step()
	for c in Game.s.garage:
		if c.has("tamir"):
			news.append("%s Necati Usta'da: %s" % [Data.MODELS[c.model].name, "hazır, kapının önünde seni bekliyor." if c.tamir.done else when(c.tamir.ready) + " hazır olacak."])
	if not loaner().is_empty() and not Game.s.garage.any(func(c): return c.has("tamir") and (not c.tamir.done or Game.now() - c.tamir.ready < 2880)):
		var n := give_back()
		news.append("Necati Usta emanet arabayı geri aldı." + (" Çizikleri için %s kesti." % Data.money(n) if n > 0 else ""))
