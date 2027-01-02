class_name Gunluk
## Her sabah gelen küçük iş: ana görevlerin arası boş kalmasın. Beş iş bitince büyük ikramiye.

const START := {"day": 0, "kind": "", "n": 0, "need": 1, "done": false, "until": 0, "model": "", "who": "", "i": 0, "spot": -1, "last": "", "count": 0, "lvl": 1, "selam": 0, "foto": 0}
const BONUS := 5 # kaç işte bir ikramiye
## Ödülün katı: uzun iş çok verir.
const RATE := {"sat": 1.0, "tamir": 0.7, "incele": 0.6, "kurye": 1.0, "yardim": 1.0, "bul": 0.5, "yaris": 0.8}
const ICON := {"sat": "satis", "tamir": "mechanic", "incele": "expert", "kurye": "depot", "yardim": "karakol", "bul": "araba", "yaris": "bayrak"}
## Kurye: [nereden, veren, görünüşü, ne, nereye, alan, görünüşü, en az seviye]
const ERRANDS := [
	["parts", "Bekir", "y5", "fren balatası kutusu", "mechanic", "Tamirci çırağı", "y7", 1],
	["kafe", "Garson Derya", "y2", "doğum günü pastası", "halisaha", "Mert", "mert", 1],
	["sahil", "Çaycı İdris", "riza", "çay paketi", "plaza", "Ece Hanım", "ece", 1],
	["parts", "Bekir", "y5", "servis minibüsünün kayışı", "okul", "Okul görevlisi", "y3", 4],
	["kafe", "Garson Derya", "y2", "sıcak çorba", "hastane", "Nurten Teyze", "nurten", 4],
	["liman", "Kaptan Cem", "y8", "gemiden çıkan parça kolisi", "parts", "Bekir", "y5", 4],
	["stadyum", "Kulüp görevlisi", "y7", "maç formaları", "halisaha", "Mert", "mert", 4],
	["kule", "Saatçi Vehbi", "haydar", "tamir ettiği duvar saati", "tepe", "Sultan Hanım", "sultan", 4]]
## Yolda kalan: [kim, görünüşü, arabası, derdi, sen ne yapıyorsun]
const STUCK := [
	["Nurten Teyze", "nurten", "fistik", "Evladım, arabam çalışmıyor. Aküsü bitmiş galiba. Kablonu bağlayıp bir çalıştırır mısın?", "Kablonu bağla, çalıştır"],
	["Mert", "mert", "poyraz", "Abi lastiğim patladı, bijonu sökemedim. Bir el atar mısın?", "Lastiği değiştir"],
	["Ece Hanım", "ece", "ruzgar", "Motor birden sustu, telefonum da bitti. Bir bakabilir misiniz?", "Kaputu aç, kabloyu tak"],
	["Rıza Amca", "riza", "sahin", "Su kaynattı evlat. Bagajında su varsa radyatöre koyalım, yaşlı adamı yolda bırakma.", "Radyatöre su koy"],
	["Sultan Hanım", "sultan", "poyraz", "Kontağı çeviriyorum tık diyor, başka ses yok. Anlarsan sen anlarsın usta.", "Aküyü takviye et"]]
const ASKERS := ["Hasan Bey", "Meryem Hanım", "Serkan", "Filiz Hanım", "Kemal Amca", "Burak"]

## Biten işin haberi; ana ekran söyler.
static var news := []

static func data() -> Dictionary:
	return Game.s["is"]

static func live() -> bool:
	return data().kind != "" and not data().done

## Sabah: eski iş bitti ya da süresi doldu, yenisi gelir.
static func morning(list: Array) -> void:
	var q := data()
	if Game.s.sold < 1:
		return
	if live() and q.kind == "bul" and int(q.until) >= Game.s.day:
		return
	if live() and q.kind == "bul":
		list.append("%s beklemekten vazgeçti, arabasını başkasından aldı." % q.who)
	make()
	list.append("Bugünün işi: %s" % title())

static func make(want := "") -> void:
	var q := data()
	var g := RandomNumberGenerator.new()
	g.seed = hash([int(Game.s.day), int(Game.s.get("hava", {}).get("tohum", 0)), "is"])
	var l: Array = RATE.keys().filter(func(k): return k != q.kind and _fits(k))
	var k: String = want if want != "" else l[g.randi() % l.size()]
	q.merge({"day": Game.s.day, "kind": k, "n": 0, "need": 1, "done": false, "until": Game.s.day, "lvl": Game.level(), "model": "", "who": "", "spot": -1, "last": q.kind}, true)
	if want == "" and "yaris" in l and g.randf() < 0.4: # yarış haftada üç akşam: denk gelince kaçmasın
		k = "yaris"
		q.kind = k
	match k:
		"tamir":
			q.need = 2
		"incele":
			q.need = 6
		"kurye":
			var some := range(ERRANDS.size()).filter(func(i): return Game.level() >= ERRANDS[i][7])
			q.i = some[g.randi() % some.size()]
			q.need = 2
		"yardim":
			q.i = g.randi() % STUCK.size()
			var free: Array = range(World.PARK.size() if Game.level() >= 4 else World.OLD_SPOTS).filter(func(i): return not Game.s.market.any(func(c): return int(c.spot) == i) and not _mine_near(i))
			q.spot = free[g.randi() % free.size()] if not free.is_empty() else 0
		"bul":
			var rich: float = Game.s.cash + Game.s.garage.reduce(func(x, c): return x + c.paid, 0)
			var some: Array = Data.MODELS.keys().filter(func(m): return Data.common(m) and Data.MODELS[m].level <= Game.level() and Data.MODELS[m].base < rich * 1.1)
			some = some.slice(-5) if not some.is_empty() else ["cekirge"]
			q.model = some[g.randi() % some.size()]
			q.who = ASKERS[g.randi() % ASKERS.size()]
			q.until = Game.s.day + 3

static func _fits(k: String) -> bool:
	match k:
		"yaris":
			return Game.unlocked("race") and Game.weekday() in Data.RACE_DAYS
		"bul":
			return Game.s.sold >= 2
		"tamir":
			return Game.s.sold >= 1
	return true

static func _mine_near(i: int) -> bool:
	var p: Vector3 = City.spot(i).pos
	return Game.s.garage.any(func(c): return c.has("out") and Vector2(c.out[0] - p.x, c.out[1] - p.z).length() < 9.0)

## İlan dolarken: aranan araba o gün ilanlarda mutlaka bulunur.
static func advert() -> void:
	var q := data()
	if not live() or q.kind != "bul" or Game.s.garage.any(func(c): return c.model == q.model and not Game.gifted(c)) or Game.s.market.any(func(c): return c.model == q.model and c.get("huy", "") != "kapora"):
		return
	for i in range(Game.s.market.size() - 1, -1, -1):
		var old: Dictionary = Game.s.market[i]
		if int(old.get("held", 0)) < Game.s.day and not old.has("nadir") and not old.has("who") and not Data.MODELS[old.model].has("pack"):
			var c := Game.make_car(q.model)
			c.spot = old.spot
			Game.s.market[i] = c
			return
	Game._pack_ad(q.model)

## Oyunda bir şey oldu: bugünün işiyse sayılır.
static func mark(k: String) -> void:
	var q := data()
	if not live() or q.kind != k or int(q.until) < Game.s.day:
		return
	q.n = mini(int(q.n) + 1, int(q.need))
	if int(q.n) < int(q.need):
		return
	q.done = true
	q.count = int(q.count) + 1
	var won := prize()
	Game.s.cash += won
	Game.s.xp += XP
	Game.s.rep = mini(100, Game.s.rep + 1)
	var t := "Bugünün işi bitti! %s ve %d tecrübe kazandın." % [Data.money(won), XP]
	if int(q.count) % BONUS == 0:
		Game.s.cash += bonus()
		Game.s.xp += XP * 2
		t += "\n\nBeş iş tamam! İkramiyen: %s ve %d tecrübe." % [Data.money(bonus()), XP * 2]
	Game._log("diger")
	news.append(t)

const XP := 20

static func _round(n: float) -> int:
	return int(round(n / 500.0)) * 500

## İş verildiği sabahki seviye: gün içinde seviye atlansa da yazan ödül değişmez.
static func _lvl() -> int:
	return maxi(1, int(data().lvl))

static func prize() -> int:
	return _round((1800 + 260 * pow(_lvl(), 1.25)) * RATE.get(data().kind, 1.0))

static func bonus() -> int:
	return _round((1800 + 260 * pow(_lvl(), 1.25)) * 3)

static func steps_left() -> int:
	return BONUS - int(data().count) % BONUS

# --- Yazılar ---
static func title() -> String:
	var q := data()
	match q.kind:
		"sat":
			return "Bir arabayı dürüstçe sat"
		"tamir":
			return "İki kusur gider"
		"incele":
			return "Arabalarda altı yere bak"
		"kurye":
			return "%s, teslimat seni bekliyor" % ERRANDS[q.i][1] if int(q.n) == 0 else "Teslim et: %s" % ERRANDS[q.i][3]
		"yardim":
			return "%s yolda kaldı" % STUCK[q.i][0]
		"bul":
			return "%s %s arıyor" % [q.who, Data.MODELS[q.model].name]
		"yaris":
			return "Bu akşam bir yarış kazan"
	return ""

static func text() -> String:
	var q := data()
	match q.kind:
		"sat":
			return "Bugün bir araba sat. Bildiğin kusuru alıcıya söyle, saklarsan sayılmaz."
		"tamir":
			return "Arabalarından iki kusur gider: yıka, kendin onar ya da ustaya yaptır."
		"incele":
			return "Satıcıların arabalarına git, sarı etiketlere dokunup incele."
		"kurye":
			var e: Array = ERRANDS[q.i]
			return "Önce %s bul, emaneti al: %s. Sonra %s götür." % [_acc(e[1]), e[3], _dat(e[5])] if int(q.n) == 0 else "%s seni bekliyor. Haritadaki yere götür." % e[5]
		"yardim":
			return "%s, %s. Kendi arabanla git, yardım et." % [World.PARK[q.spot][4], "kaldırım kenarında bekliyor"]
		"bul":
			var left := int(q.until) - int(Game.s.day)
			return "Bir %s bul, garajına getir, buradan teslim et. Bildiğin değerinin %%5 fazlasını veriyor. %s" % [Data.MODELS[q.model].name, "Bugün son gün!" if left <= 0 else "%d gün bekler." % left]
		"yaris":
			return "Saat 20:00'den sonra sahil yolunda yarış var. Birini kazan."
	return ""

## "Bekir'i", "Ece Hanım'ı": ada gelen ek.
static func _acc(n: String) -> String:
	return n + "'" + _tail(n, false)

static func _dat(n: String) -> String:
	return n + "'" + _tail(n, true)

static func _tail(n: String, to: bool) -> String:
	var v := "a"
	for ch in n.to_lower():
		if ch in "aıoueiöü":
			v = ch
	var soft := "y" if n.right(1).to_lower() in "aıoueiöü" else ""
	if to:
		return soft + ("a" if v in "aıou" else "e")
	return soft + {"a": "ı", "ı": "ı", "o": "u", "u": "u", "e": "i", "i": "i", "ö": "ü", "ü": "ü"}[v]

# --- Gidilecek yer ---
static func point(id: String) -> Vector3:
	match id:
		"kafe":
			return Venue.door("kafe")
		"parts":
			return World.new_pos(World.PARTS.x, World.PARTS.y) + Vector3(-7.0, 0, 7.5)
	return Story.place(id)

static func stop() -> Dictionary:
	var q := data()
	if not live():
		return {}
	match q.kind:
		"kurye":
			var e: Array = ERRANDS[q.i]
			var k := 0 if int(q.n) == 0 else 4
			return {"name": e[k + 1], "pos": point(e[k]), "about": "Günlük iş: " + title()}
		"yardim":
			return {"name": STUCK[q.i][0], "pos": City.spot(q.spot).pos, "about": "Günlük iş: arabası çalışmıyor"}
	return {}

## Teslim edilecek araba: garajda duran, aranan model.
static func ready() -> Dictionary:
	var q := data()
	if live() and q.kind == "bul":
		for c in Game.s.garage:
			if c.model == q.model and not Game.gifted(c) and not c.has("out") and not c.has("tamir") and not c.has("gal"):
				return c
	return {}

static func offer(c: Dictionary) -> int:
	return int(round(Game.known_value(c) * 1.05 / 1000.0)) * 1000

## Arabayı müşteriye verir; kazanılan kârı döner. Bildiğin kusurlar fiyatta düşülmüştür.
static func deliver(c: Dictionary) -> int:
	var q := data()
	if ready().is_empty() or not is_same(c, ready()):
		return 0
	var p := Game.sell(c, {"name": q.who, "offer": offer(c), "seen": c.known.duplicate(), "told": true})
	mark("bul")
	Game.commit()
	return p

# --- Sokak ---
## Kuryenin iki ucundaki insanlar, yolda kalanın kendisi ve kaputu açık arabası.
static func scene(city: City) -> void:
	var q := data()
	var key := "%d %s %d" % [int(q.day), q.kind, int(q.i)]
	if city.daily == key:
		return
	city.daily = key
	for list in [city.parked, city.folk]:
		for x in list.filter(func(x): return x.has("gun")):
			city._drop(x)
			list.erase(x)
	var add := func(p: Vector3, turn: float, look: String, pose: String) -> void:
		city.folk.append({"pos": p, "turn": turn, "look": look, "pose": pose, "chat": -1, "car": null, "man": null, "gun": true})
	if q.kind == "kurye":
		for k in [0, 4]:
			var e: Array = ERRANDS[q.i]
			var at := point(e[k])
			for d in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, -1.6), Vector3(1.6, 0, -1.2), Vector3(-1.6, 0, -1.2), Vector3(0, 0, 1.6), Vector3(2.8, 0, 0), Vector3(-2.8, 0, 0)]:
				if not city.world.blocked(at + d, 0.5) and city.world.ground(at + d) > 0.1 and city.thing_at(at + d, 0.4, false).is_empty():
					at += d
					break
			add.call(at, atan2(point(e[k]).x - at.x, point(e[k]).z - at.z), e[k + 2], "bekle")
	elif q.kind == "yardim" and int(q.spot) >= 0:
		var s := City.spot(q.spot)
		var c := city._car(-640, STUCK[q.i][2], 3 + int(q.i) * 2)
		var w := {"c": c, "pos": s.pos, "angle": s.angle, "car": null, "man": null, "gun": true, "kaput": not q.done}
		city.parked.append(w)
		add.call(city.man_spot(w), s.angle, STUCK[q.i][1], "" if q.done else "ara")

## Yardım bitti: kaput kapanır.
static func fixed(city: City) -> void:
	for x in city.parked + city.folk:
		if x.has("gun"):
			x["kaput"] = false
			x["pose"] = ""
			if x.car:
				x.car.open_hood(false)
			if x.man:
				x.man.pose = ""
				x.man.gesture("evet")

# --- Yadigâr'ın itibarı ---
const CHARM := 1.03
## Dedenin arabası dükkânda, ayakta ve temizse alıcı onu görür, sana güvenir.
static func charm() -> bool:
	return Game.s.garage.any(func(c): return c.get("yadigar", false) and not c.has("tamir") and c.defects.is_empty() and (not c.has("out") or Vector2(c.out[0] - Harita.home_pos().x, c.out[1] - Harita.home_pos().z).length() < 40.0))

## Günde bir kere: mahalle arabayı tanır.
static func cheer() -> bool:
	if int(data().selam) == Game.s.day:
		return false
	data().selam = Game.s.day
	Game.s.rep = mini(100, Game.s.rep + 1)
	Game.commit()
	return true

static func may_pose() -> bool:
	return int(data().foto) != Game.s.day

static func posed(yes: bool) -> void:
	data().foto = Game.s.day
	if yes:
		Game.s.rep = mini(100, Game.s.rep + 2)
		Game.s.xp += 10
		Game.tick(5)
	Game.commit()
