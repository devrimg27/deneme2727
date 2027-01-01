class_name Zirve
## Doruk dağının uzun hikâyesi: arama kurtarma ekibinin çığdan kalan arabası adım adım ayağa kalkar. Satılmaz, kazanılır.

const OPEN := 34
const WATCH := 10 # kar nöbetinde kurtarılacak kişi
const LIMIT := 270.0 # son tırmanışın süresi, saniye
const CHIEF := "Kâzım Ağabey"

## at: nerede, who/look/voice: kim, text: söylediği, go: düğme, cost: para, days: sonrasında kaç gün beklenir,
## para: başka iş beklerken de yapılabilir, hint: telefondaki tarif.
const STEPS := [
	{"title": "Karakoldan haber", "at": "kap", "who": CHIEF, "look": "y7", "voice": "haydar", "go": "Ben varım",
		"text": "Hoş geldin usta. On iki yıl önce bir çığ gecesi, Zirve'yi yukarıdaki dağ evinde bırakıp yedi kişiyi yürüyerek indirdik. Araba hâlâ orada. Onu ayağa kaldıracak bir usta arıyorum. Ama önce bu dağı tanıman lazım.",
		"hint": "Doruk yolundaki arama kurtarma karakoluna git, Kâzım Ağabey seni bekliyor."},
	{"title": "Kar nöbeti", "at": "kap", "who": CHIEF, "look": "y7", "voice": "haydar", "go": "Nöbeti teslim et",
		"text": "On kişiyi bu yoldan sağ salim indirdin. Artık ekiptensin. Şimdi yukarı çık da Zirve'yi gör.",
		"hint": "Kar tuttuğunda Doruk yolunda kalanları çek. 4x4 ya da zincirli araban yanında olsun."},
	{"title": "Tepedeki araba", "at": "top", "who": "Zirve", "look": "", "voice": "", "go": "Karını temizle, motoruna bak",
		"text": "Karın altından geniş bir kaput çıktı. Kapıda solmuş bir yazı: Arama Kurtarma. Motor donup çatlamış, şanzıman dağılmış. Ama şasi sapasağlam.\n\nBunu indirecek vincin yukarı çıkması için buzların çözülmesi lazım.",
		"hint": "4x4 ya da zincirli bir arabayla Doruk'un tepesindeki dağ evine çık."},
	{"title": "Kapanan yol", "at": "tas", "who": "Düşen kayalar", "look": "", "voice": "", "go": "Kayaları yoldan çek",
		"text": "Buzlar çözülünce yamaçtan kayalar düşmüş. Vincin geçmesi için yol açılmalı.",
		"hint": "İlkbaharda ya da yazın Doruk yoluna düşen üç kaya yığınını kaldır."},
	{"title": "Vinç", "at": "liman", "who": "Kaptan Cem", "look": "y8", "voice": "y8", "go": "Vinci gönder", "cost": 450000, "days": 3,
		"text": "Dağın başından araba mı indireceğiz? Olur usta. Limanın büyük vincini gönderirim, üç güne karakolun önünde olur.",
		"hint": "Limandaki Kaptan Cem'in büyük vinci var."},
	{"title": "Gemiyle gelen motor", "at": "liman", "who": "Kaptan Cem", "look": "y8", "voice": "y8", "go": "Motoru ısmarla", "cost": 900000, "days": 21,
		"text": "Bunun motoru burada bulunmaz. Gemiyle getirtirim ama yolu uzun, üç hafta sürer. Gelince haber ederim.",
		"hint": "Araba indi. Yeni motoru Kaptan Cem gemiyle getirtebilir."},
	{"title": "Dede'nin sandığı", "at": "dede", "who": "Hasan Dede", "look": "y6", "voice": "y6", "go": "Hakkını helal et dede", "para": true,
		"text": "Zirve'nin şanzımanı mı? Ben o arabanın ilk ustasıydım evlat. Yedeği ahırda, kırk yıllık sandıkta durur. Karda kalana el uzattın, al götür, para istemem.",
		"hint": "Şanzımanın eşi Yayla'daki Hasan Dede'de. Onun yolunda da %d kişiye yardım etmiş olman lazım." % Yayla.TRUST},
	{"title": "Motor takılıyor", "at": "mechanic", "who": "Necati Usta", "look": "bekir", "voice": "necati", "go": "Başla usta", "cost": 650000, "days": 10,
		"text": "Motor geldi, şanzıman burada. Ben böyle motoru ömrümde iki kere topladım evlat. On gün ver, saat gibi çalıştırayım.",
		"hint": "Motor gelince Necati Usta'ya git, motorla şanzımanı o takar."},
	{"title": "Lastikler ve döşeme", "at": "parts", "who": "Bekir", "look": "y5", "voice": "bekir", "go": "Hepsini ısmarla", "cost": 380000, "days": 5, "para": true,
		"text": "Kar lastiği, çelik jant, yeni koltuk, tepe lambası. Hepsini Necati Usta'ya yollarım, beş güne tamam.",
		"hint": "Oto Yedek Parça'daki Bekir'den lastikleri ve döşemeyi al."},
	{"title": "Boya", "at": "mechanic", "who": "Necati Usta", "look": "bekir", "voice": "necati", "go": "", "cost": 250000, "days": 6,
		"text": "Dinle şu sesi! Saat gibi. Geriye boyası kaldı. Hangi renk olsun, sen söyle.",
		"paint": ["Turuncu", "Yarış kırmızısı", "Beyaz"],
		"hint": "Motor ve lastikler bitince Necati Usta'ya git, rengini seç."},
	{"title": "Son tırmanış", "at": "kap", "who": CHIEF, "look": "y7", "voice": "haydar", "go": "Anahtarı ver, çıkıyorum",
		"text": "Dağ evinde bir dağcı kaldı, ayağı kırık. Kar bastırıyor. Zirve on iki yıl sonra ilk göreve seninle çıkacak. Acele et ama yoldan çıkma.",
		"hint": "Doruk yoluna kar tuttuğu gün karakola git. Zirve'yle %s içinde tepeye varman lazım." % "dört buçuk dakika"},
	{"title": "Anahtarlar", "at": "kap", "who": CHIEF, "look": "y7", "voice": "haydar", "go": "Ona gözüm gibi bakarım",
		"text": "Dağcı iyi, hastaneye götürdüler. Bu arabayı on iki yıl bekledim. Artık senin. Satma, sakla; kar yağınca da bizi unutma.",
		"hint": "Karakola dön, Kâzım Ağabey seni bekliyor."}]
const SAY := ["Zirve'nin anahtarı herkese verilmez usta. Ustalığını büyüt, otuz dördüncü seviyede gel, konuşalım.", "Olmadı ama canın sağ olsun. Zirve'yi aşağı indirdik, hazır olunca yeniden dene.", "Hoş geldin usta. Kar yağınca yolda kalan eksik olmaz, gözün yolda olsun."]
const THANKS := "Sağ ol usta! Karakola haber veriyorum, seni yazsınlar."

static var run := {} # son tırmanış: {t, say}; kayda girmez, yarıda kalırsa yeniden denenir

static func data() -> Dictionary:
	return Game.s.get_or_add("zirve", {"step": 0, "n": 0, "ready": 0, "tas": [], "told": -1, "day": 0, "done": [], "color": "Turuncu"})

static func step() -> int:
	return int(data().step)

static func done() -> bool:
	return step() >= STEPS.size()

## Hikâye başladı ve bitmedi mi?
static func live() -> bool:
	return Game.level() >= OPEN and not done()

static func car() -> Dictionary:
	for c in Game.s.garage:
		if c.has("kazanc"):
			return c
	return {}

static func ground(p: Vector3) -> Vector3:
	return Vector3(p.x, Dag.height(p), p.z)

static func station() -> Vector3:
	return ground(Vector3(DorukData.SHOP.x, 0, DorukData.SHOP.y) + Vector3(0, 0, 4.9).rotated(Vector3.UP, DorukData.SHOP.z))

static func shelter() -> Vector3:
	return ground(Vector3(DorukData.DEDE.x, 0, DorukData.DEDE.y))

## Karakolun önünde arabanın durduğu yer: [nokta, açı]
static func bay() -> Array:
	var p := ground(Vector3(DorukData.SHOP.x, 0, DorukData.SHOP.y) + Vector3(7.5, 0, 6.5).rotated(Vector3.UP, DorukData.SHOP.z))
	var i := Dag.at(p)
	var r := Dag.alan(p).road
	var f := r[i + 1] - r[i]
	return [p, atan2(-f.z, f.x)]

## Yola düşen kayalar: [nokta, açı]
static func rocks() -> Array:
	return DorukData.TAS.map(func(q): return [ground(Vector3(q[0], 0, q[1])), q[2]])

static func rocky() -> bool:
	return live() and step() == 3 and Hava.season() in [2, 3]

static func where(i: int) -> Vector3:
	match STEPS[i].at:
		"kap":
			return station()
		"top":
			return shelter()
		"dede":
			return Yayla.spot().pos
		"tas":
			var l := rocks()
			for k in l.size():
				if not k in _ints(data().tas):
					return l[k][0]
			return l[0][0]
		"liman":
			return Story.place("liman")
		"parts":
			return World.new_pos(World.PARTS.x, World.PARTS.y) + Vector3(-7.0, 0, 7.5)
	return Story.place("mechanic")

static func _ints(l: Array) -> Array:
	return l.map(func(x): return int(x))

## Haritada bekleyen durak; beklenen bir iş varsa boş.
static func stop() -> Dictionary:
	if not live() or waiting() > 0 or step() == 3 and not rocky():
		return {}
	var q: Dictionary = STEPS[step()]
	return {"name": q.title, "pos": where(step()), "about": "Zirve: " + q.hint}

## Kaç gün daha beklenecek?
static func waiting() -> int:
	if STEPS[step()].get("para", false):
		return 0
	return maxi(0, int(data().ready) - int(Game.s.day))

## Bu adımı şimdi tutan şey; boşsa yapılabilir.
static func block() -> String:
	var d := data()
	var q: Dictionary = STEPS[step()]
	if waiting() > 0:
		return ["", "", "", "", "", "Vinç arabayı indiriyor. %d gün sonra karakolun önünde.", "", "Motor gemide. Limana %d gün sonra varır.", "", "Necati Usta çalışıyor. %d gün sonra hazır.", "Boyası kuruyor. %d gün sonra hazır.", ""][step()] % waiting()
	match step():
		1:
			if int(d.n) < WATCH:
				return "Kar tuttuğunda yolda kalanları çek: %d / %d" % [d.n, WATCH]
		2:
			return Yayla.tow_block(shelter())
		3:
			if not rocky():
				return "Buzların çözülmesini bekle. İlkbahar gelince yola düşen kayalar temizlenecek."
		6:
			if int(Yayla.data().helped) < Yayla.TRUST:
				return "Hasan Dede: “Karda kalana el uzatanı görürsem, o zaman konuşuruz.” Yayla yolunda yardım ettiğin: %d / %d" % [Yayla.data().helped, Yayla.TRUST]
		10:
			if not snowy():
				return "Doruk yolunda kar yok. Kar tuttuğu gün gel, görev o gün."
	if Game.s.cash < q.get("cost", 0):
		return "Bunun için %s lazım." % Data.money(q.cost)
	return ""

static func snowy() -> bool:
	return Hava.snow_at(Dag._alan[1].road[120] if not Dag._alan.is_empty() else shelter()) > Yayla.SNOWY

## Adımı yapar. Boş dizgi: olmadı.
static func act(paint := "") -> bool:
	if not live() or block() != "":
		return false
	var d := data()
	var q: Dictionary = STEPS[step()]
	if step() == 10:
		_lend()
		return true
	if step() == 3:
		var w := where(3)
		var l := rocks()
		for k in l.size():
			if l[k][0] == w:
				d.tas.append(k)
		Game.tick(60)
		if d.tas.size() < l.size():
			Game.commit()
			return true
	if q.has("cost") and not Game.pay(q.cost, "parca"):
		return false
	if q.has("days"):
		d.ready = maxi(int(d.ready), int(Game.s.day) + int(q.days))
	if paint != "":
		d.color = paint
	Game.s.xp += 60
	if step() == 11:
		_give()
	d.step = step() + 1
	Game.commit()
	return true

## Son tırmanış için Zirve karakolun önüne, bakımlı konur.
static func _lend() -> void:
	var c := car()
	if c.is_empty():
		c = Game.make_car("zirve")
		for k in ["skin", "skin1", "skin2"]:
			c.erase(k)
		c.merge({"year": 2022, "km": 12400, "color": data().color, "plate": "34 ZRV 12", "gift": true, "kazanc": true, "mods": {}, "ask": 0, "floor": 0, "mastered": true, "vin_known": true, "paid": 0, "spent": 0, "listed": 0, "buyers": []}, true)
		Game.s.garage.append(c)
	for k in ["tamir", "gal", "bay", "show", "dert", "zincir", "gergi"]:
		c.erase(k)
	c.merge({"defects": [], "known": [], "told": [], "dents": [], "fuel": 100, "air": 1, "emanetci": true}, true)
	var at := bay()
	c["out"] = [at[0].x, at[0].z, at[1]]
	run = {"t": 0.0}
	Game.commit()

static func _give() -> void:
	var c := car()
	c.erase("emanetci")
	Game.s.rep = mini(100, int(Game.s.rep) + 20)
	Game.s.xp += 500

## Sürerken her karede: süre işler. "" | "vardi" | "gec"
static func drive(c: Dictionary, p: Vector3, dt: float) -> String:
	if run.is_empty() or not c.has("kazanc") or step() != 10:
		return ""
	run.t += dt
	if Dag.doruk(p) and Dag.at(p) >= Dag.alan(p).road.size() - 6:
		run = {}
		data().step = 11
		Game.s.xp += 200
		Game.commit()
		return "vardi"
	if run.t > LIMIT:
		data()["kaldi"] = int(data().get("kaldi", 0)) + 1
		run = {}
		return "gec"
	return ""

static func left() -> float:
	return -1.0 if run.is_empty() else LIMIT - float(run.t)

## Sabah haberi: biten bekleyişler ve ilk davet.
static func morning(news: Array) -> void:
	if not live():
		return
	var d := data()
	var i := step()
	if i == 0 and int(d.told) < 0:
		d.told = 0
		news.append("Doruk'taki arama kurtarma karakolundan mektup geldi: “Usta, dağın tepesinde bir arabamız kaldı. Gel konuşalım. Kâzım”")
	elif int(d.ready) > 0 and int(d.ready) == int(Game.s.day) and not STEPS[i].get("para", false):
		news.append({5: "Vinç Zirve'yi indirdi, araba karakolun önünde.", 7: "Zirve'nin motoru limana geldi, Necati Usta'nın dükkânına taşındı.", 9: "Zirve'nin motoru takıldı, Necati Usta rengini soruyor.", 10: "Zirve hazır! Kâzım Ağabey seni karlı bir günde karakola bekliyor."}.get(i, "Zirve'nin işi bitti."))
	elif i == 3 and Hava.season() == 2 and int(d.told) < 3:
		d.told = 3
		news.append("Doruk'ta buzlar çözüldü, yola kayalar düştü. Vinç geçmeden temizlenmeli.")

# --- Doruk yolunda kalanlar ---
static func stuck() -> Array:
	if Game.level() < Yayla.OPEN:
		return []
	Dag._load()
	var q := data()
	if int(q.day) != int(Game.s.day):
		q.day = Game.s.day
		q.done = []
	var out := []
	var g := RandomNumberGenerator.new()
	g.seed = int(Game.s.day) * 1231 + 9
	for i in 2:
		var s := Yayla.place_stuck(Dag._alan[1].road, 84 + g.randi_range(0, 30) + i * 44, g)
		if i in _ints(q.done) or Hava.snow_at(s.pos) < Yayla.SNOWY:
			continue
		s.merge({"i": i, "look": ["nurten", "mert"][i], "doruk": true})
		out.append(s)
	return out

static func rescue(i: int) -> void:
	var d := data()
	d.done.append(i)
	if live() and step() == 1:
		d.n = mini(WATCH, int(d.n) + 1)
	Game.s.cash += Yayla.pay()
	Game.s.xp += 15
	Game._log("diger")
	Game.tick(20)
	Game.commit()

# --- Sahne ---
static func key() -> String:
	return "%d %d %s %s %s" % [step(), int(Game.level() >= OPEN), str(waiting() > 0) if live() else "", str(rocky()) + str(data().tas), str(stuck().map(func(q): return q.i))]

## Eski araba şimdi nerede duruyor? [nokta, açı] ya da boş.
static func wreck() -> Array:
	if step() <= 4 or step() == 5 and waiting() > 0:
		return [shelter(), DorukData.ARAC]
	return bay() if step() <= 7 else []

static func scene(city: City) -> void:
	var k := key()
	if city.summit == k:
		return
	city.summit = k
	for list in [city.parked, city.folk]:
		for q in list.filter(func(x): return x.has("zirve")):
			city._drop(q)
			list.erase(q)
	var man := func(p: Vector3, turn: float, look: String, pose := "bekle") -> void:
		if Dag.near(p):
			p.y = Dag.height(p)
		city.folk.append({"pos": p, "turn": turn, "look": look, "pose": pose, "chat": -1, "car": null, "man": null, "zirve": true})
	man.call(station() + Vector3(1.6, 0, -0.6).rotated(Vector3.UP, DorukData.SHOP.z), DorukData.SHOP.z, "y7")
	var w := wreck()
	if not w.is_empty():
		var n := city._car(-790, "zirve", 1)
		n.merge({"color": "Gümüş", "defects": ["dirt"], "plate": "34 ZRV 12"}, true)
		city.parked.append({"c": n, "pos": w[0], "angle": w[1], "car": null, "man": null, "zirve": true})
	for q in stuck():
		var n := city._car(-780 - q.i, q.model, 5 + q.i * 4)
		city.parked.append({"c": n, "pos": q.pos, "angle": q.angle, "car": null, "man": null, "zirve": true})
		man.call(q.pos + q.side * -2.3, atan2(q.side.x, q.side.z), q.look, "ara")
	if live() and waiting() == 0 and STEPS[step()].at in ["liman", "mechanic", "parts"]:
		var at := where(step())
		var free := [Vector3(0, 0, -1.6), Vector3(1.6, 0, -1.2), Vector3(-1.6, 0, -1.2), Vector3(0, 0, 1.6), Vector3(2.8, 0, 0), Vector3(-2.8, 0, 0)].filter(func(d): return not city.world.blocked(at + d, 0.5) and city.thing_at(at + d, 0.4, false).is_empty())
		var up := free.filter(func(d): return city.world.ground(at + d) > 0.1) # kaldırım varsa orada durur
		var o: Vector3 = (up + free + [Vector3.ZERO])[0]
		man.call(at + o, atan2(-o.x, -o.z), STEPS[step()].look)
	if city.world.doruk:
		city.world.doruk.rocks()

## Yanında durduğun: [tür, veri] ya da boş.
static func near(p: Vector3) -> Array:
	if Dag.doruk(p):
		for q in stuck():
			if p.distance_to(q.pos) < 4.2:
				return ["kalan", q]
		if p.distance_to(station()) < 4.2:
			return ["kap", {}]
		if p.distance_to(shelter()) < 5.0 and wreck().size() > 0 and wreck()[0] == shelter():
			return ["top", {}]
		if rocky() and p.distance_to(where(3)) < 6.0:
			return ["tas", {}]
		return []
	if live() and waiting() == 0 and not STEPS[step()].at in ["kap", "top", "tas"] and p.distance_to(where(step())) < 3.6:
		return [STEPS[step()].at, {}]
	return []

static func label(h: Array) -> String:
	match h[0]:
		"kalan":
			return "Yardım et"
		"top":
			return "Karın altındaki arabaya bak"
		"tas":
			return "Kayaları kaldır"
		"kap":
			return "%s'le konuş" % CHIEF
	return "%s: Zirve için konuş" % STEPS[step()].who

## Oyundaki konuşma (Outside çağırır).
static func talk(m, h: Array) -> void:
	if h[0] == "kalan":
		var q: Dictionary = h[1]
		var no := Yayla.tow_block(q.pos)
		var t: String = Yayla.STUCK[int(q.i) % 2]
		Konus.say(t, q.look, m.screen)
		m.ask("Yolda kalmış", t + ("\n\n" + no if no != "" else ""), ([["Halatı bağla, çek", func():
			rescue(q.i)
			m.play("cash")
			Konus.say(THANKS, q.look, m.screen)
			m.toast("“%s” Sana %s verdi." % [THANKS, Data.money(Yayla.pay())] + ("\nKar nöbeti: %d / %d" % [data().n, WATCH] if live() and step() == 1 else ""), 5)
			m.outside.city().sync()]] if no == "" else []) + [["Şimdi olmaz" if no == "" else "Tamam", Callable()]])
		return
	if not live() or STEPS[step()].at != h[0]:
		if h[0] == "top":
			m.ask("Karın altındaki araba", "Kapısında solmuş bir yazı: Arama Kurtarma. Sahibini karakol bilir.", [["Tamam", Callable()]])
			return
		var s: String = SAY[0] if Game.level() < OPEN else SAY[2]
		Konus.say(s, "haydar", m.screen)
		m.ask(CHIEF, s + ("\n\nSırada: " + STEPS[step()].hint if live() else ""), [["Kolay gelsin", Callable()]])
		return
	var i := step()
	var q: Dictionary = STEPS[i]
	var no := block()
	var again: bool = i == 10 and int(data().get("kaldi", 0)) > 0
	var t: String = SAY[1] if again else q.text
	if i == 1 and no != "":
		t = SAY[2]
	elif no != "" and Game.s.cash >= q.get("cost", 0):
		t = no
		no = ""
		m.ask(q.title, t, [["Tamam", Callable()]])
		return
	if q.voice != "":
		Konus.say(t, q.voice, m.screen)
	var say: String = t + ("\n\nTutarı: " + Data.money(q.cost) if q.has("cost") else "") + ("\n\n" + no if no != "" else "")
	var bs := []
	if no == "":
		for c in q.get("paint", []):
			bs.append([c, _do.bind(m, i, c)])
		if bs.is_empty():
			bs.append([q.go, _do.bind(m, i, "")])
	m.ask(q.title, say, bs + [["Sonra" if no == "" else "Tamam", Callable()]])

static func _do(m, i: int, paint: String) -> void:
	if i == 3:
		m.curtain("Kayaları halatla çekiyorsun...", func(): _done(m, i, paint))
	else:
		_done(m, i, paint)

static func _done(m, i: int, paint: String) -> void:
	if not act(paint):
		m.play("bad")
		m.toast("Şimdi olmadı.")
		return
	m.play("good")
	m.outside.city().sync()
	if i == 10:
		m.toast("Zirve karakolun önünde. Binip kalkınca süre başlar: %s." % Dogu.clock(LIMIT), 6)
	elif i == 11:
		m.ask("Zirve senin!", "Bu araba satılmıyor, parayla alınmıyor. Onu karda yolda bırakmadığın insanlar sana kazandırdı.\n\nZirve artık garajında.", [["Hayırlı olsun!", Callable()]])
	elif i == 3 and step() == 3:
		m.toast("Bir yığın kalktı. Kalan: %d" % (rocks().size() - data().tas.size()), 4)
	else:
		m.toast("Zirve: %d. adım bitti. Sırada: %s" % [i + 1, STEPS[step()].hint], 6)
