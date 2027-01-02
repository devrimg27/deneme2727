extends Node
## Çalıştır: godot --headless --path game res://tests/tests.tscn

var bad := 0

func check(ok: bool, what: String) -> void:
	print(("  tamam  " if ok else "  HATA   ") + what)
	bad += int(not ok)

func _ready() -> void:
	Game.autosave = false
	# PART: kurallar, mezat, dikkatli, dikkatsiz. Bağımsızdır, aynı anda çalıştırılabilir. Boşsa hepsi.
	var part := OS.get_environment("PART")
	if part in ["", "mezat"]:
		_auctions()
	if part in ["", "dikkatli"]:
		_simulate("dikkatli", true)
	if part in ["", "dikkatsiz"]:
		_simulate("dikkatsiz", false)
	if part in ["", "orta"]:
		_simulate("orta", true, true)
	if part in ["", "mezat"]:
		_court()
		_yadigar()
		_missions()
		_daily()
	_echoes()
	if part in ["", "para"]:
		_old_saves()
		_voices()
		_style()
		_smooth()
		_locks()
		_guards()
		_money()
		_codes()
		_packs()
		_kits()
		_crashes()
	if not part in ["", "kurallar"]:
		_end()
		return
	Game.rng.seed = 7
	Game.new_game()
	check(Data.money(1234567) == "1.234.567 TL" and Data.money(-500) == "-500 TL", "para biçimi")
	check(Game.s.market.size() == Game.listings(), "ilk seviyede az ilan")
	var where := {}
	for x in Game.s.market:
		where[x.spot] = true
	check(where.size() == Game.listings(), "her satıcı ayrı yerde")
	var c: Dictionary = Game.s.market[0]
	c.defects = ["gasket", "dirt"]; c.known = ["dirt"]; c.patience = 1
	var fl: float = c.floor
	c.told = ["dirt"]
	var ask0: int = c.ask
	check(Game.inspect(c, "engine").found == ["gasket"] and c.floor == fl and c.ask == ask0, "kusur bulgulara girer")
	var big: int = Game.argue(c, "gasket").cut
	check(big > 0 and c.floor < fl and c.ask == ask0 - big, "bulguyu söyleyince fiyat iner")
	check(Game.argue(c, "gasket").is_empty() and Game.argue(c, "oil").is_empty(), "aynı bulgu iki kere, bulunmayan hiç söylenmez")
	var small: int = Game.argue(c, "dirt").cut
	check(small < big / 2, "ilanda yazan kusur az indirir")
	check(not Game.inspect(c, "vin").is_empty() and c.vin_known and c.vin.length() == 17, "şasi numarası sabır yemeden okunur")
	check(Game.inspect(c, "seat").is_empty(), "sabır bitince kontrol yok")
	check(Game.inspect(c, "obd").get("need") == "obd" and Game.inspect(c, "hood").get("need") == "boyaolcer", "cihazsız boya ve beyin ölçülmez")
	Game.s.cash = 5000000
	check(Game.offer(c, 1000) == "counter" and c.counter <= c.ask, "düşük teklife karşı teklif")
	check(Game.offer(c, 1000) == "left" and Game.offer(c, 9999999) == "gone", "satıcı küsüp gider")
	# Şasi sorgu ve mesaj
	c = Game.s.market[2]
	c.defects = ["taxi", "lien", "km", "oil"]; c.known = []; c.told = []; c.q = {}
	var cash0: int = Game.s.cash
	check(Game.query(c, "km") and c.known == ["km"] and Game.s.cash == cash0 - Data.QUERIES.km.cost and not Game.query(c, "km"), "kilometre sorgusu parayla, bir kere")
	check(Game.query(c, "hepsi") and "taxi" in c.known and "lien" in c.known and not "oil" in c.known and c.q.size() == Data.QUERIES.size(), "bütün kayıtlar açılır, motor arızası kayıtta yazmaz")
	for id in Data.ASKS:
		check(Game.message(c, id).length() > 5, "satıcı cevap verir: " + id)
	check(c.loc and c.chat.size() == Data.ASKS.size(), "konum gelir, yazışma saklanır")
	Game.add_dent(c, Vector3(2, 0.5, 0), 0.1)
	Game.add_dent(c, Vector3(2, 0.5, 0.1), 0.2)
	check(c.dents.size() == 1 and c.dents[0][3] > 0.2, "aynı yere vurunca ezik derinleşir")
	c = Game.s.market[1]
	var cash: int = Game.s.cash
	var ask: int = c.ask
	check(Game.offer(c, ask) == "ok" and Game.s.cash == cash - ask and c in Game.s.garage, "satın alma")
	c.defects = ["brakes", "door"]; c.known = []
	check(not Game.repair(c, "brakes"), "bulunmayan kusur tamir edilmez")
	check(Game.checkup(c) == ["brakes"], "tamirci boyayı değil mekaniği bulur")
	check(Game.own_expert(c) and "door" in c.known, "ekspertiz her şeyi bulur")
	check(Game.repair(c, "brakes") and not Game.repair(c, "door"), "tamir edilebilen ve edilemeyen")
	Game.list_car(c, 50000, true)
	Game.tick(1500)
	Game.next_day()
	Game.tick(59)
	check(Game.unread() == 0 or Game.s.chats.all(func(q): return q.car == -1 or q.t < Game.now() - 59), "sabah dokuzdan önce mesaj gelmez")
	Game.tick(120)
	check(Game.s.chats.any(func(q): return q.wait), "gündüz alıcı mesaj atar")
	var b := _talk(c)
	check(not b.is_empty() and b.here, "yazışınca alıcı kapıya gelir")
	cash = Game.s.cash
	var o: int = b.offer
	Game.sell(c, b)
	check(Game.s.cash == cash + o + b.get("tip", 0) and Game.s.garage.is_empty() and Game.s.complaints.is_empty(), "dürüst satış")
	# Dürüst satana dava açılmaz: ilandan sonra çıkan kusur da, ustanın sonradan bulduğu da söylenmiş sayılır.
	for told in [true, false]:
		var h := Game.make_car()
		h.defects = ["brakes", "oil"]; h.known = ["brakes"]
		Game.s.garage.append(h)
		Game.list_car(h, 50000, told)
		h.known.append("oil")
		Game.sell(h, {"name": "Alıcı", "offer": 40000, "seen": [], "max": 45000})
		check(Game.s.complaints.is_empty() if told else Game.s.complaints[0].lied, "dürüst ilana dava yok" if told else "saklayana dava var")
	Game.s.complaints = []
	var u := Game.make_car()
	u.defects = ["oil"]; u.known = []
	Game.s.garage.append(u)
	Game.list_car(u, 50000, true)
	Game.sell(u, {"name": "Alıcı", "offer": 40000, "seen": [], "max": 45000})
	Game.s.complaints[0].day = 0
	var fee: int = Game.rent()
	for i in 30:
		if not Game.s.complaints.is_empty():
			var purse: int = Game.s.cash
			Game.s.complaints[0]["day"] = 0
			Game.next_day()
			check(Game.s.cases.is_empty() and Game.s.cash >= purse - fee * 2 - 1, "bilmediği kusur için dürüst satıcı para ödemez")
	Game.s.day = 1
	# Yeni parça eskisinin derdini bitirir.
	Game.s.cash = 9000000
	var xp0: int = Game.s.xp
	Game.s.xp = Game.xp_for(35)
	var n := Game.make_car("sahin")
	n.defects = ["oil", "gasket", "olu", "radiator", "bumper", "tires", "brakes", "dent", "gearbox"]
	n.known = n.defects.duplicate()
	n["dents"] = [[1.9, 0.5, 0.2, 0.15], [1.9, 0.6, 0.0, 0.4]]
	check(Game.set_engine(n, Game.engines_for(n)[0]) == "ok" and Game.cured.size() == 4 and not "olu" in n.defects, "yeni motor motorun bütün derdini bitirir")
	Store.owned = ["govde", "motor"]
	check(Game.set_kit(n, "on", true) and not "bumper" in n.defects and "dent" in n.defects and n.dents.size() == 1, "yeni tampon tamponu düzeltir, kaputtaki derin göçük kalır")
	n.dents = [[1.9, 0.5, 0.2, 0.15]]
	Game.set_kit(n, "on", false)
	check("bumper" in n.defects, "eski tampon geri takılırsa derdi de gelir")
	check(Game.set_kit(n, "on", true) and not "dent" in n.defects, "yalnız tampon ezikse kaporta da düzelir")
	n.defects.append("oil"); n.known.append("oil")
	check(Game.set_special(n, "engine", "anka") and not "oil" in n.defects, "paketten motor da arızayı bitirir")
	check(Game.tune(n, "tires") == "ok" and Game.tune(n, "brakes") == "ok" and n.defects == ["gearbox"], "yeni lastik ve fren de; şanzıman kalır")
	Game.set_special(n, "engine", "")
	check("oil" in n.defects, "paket motoru sökülünce eski motor derdiyle döner")
	Store.owned = []
	Game.s.garage = []
	Game.s.xp = xp0
	# Elle yapılan işler
	c = Game.make_car()
	c.defects = ["brakes", "lamp", "oil"]; c.known = ["brakes"]; c.patience = 3
	Game.s.cash = 5000000
	check(Game.part_cost(c, "brakes", true) < Game.part_cost(c, "brakes", false) and Game.part_cost(c, "brakes", false) < Game.fix_cost(c, "brakes"), "çıkma < sıfır < usta")
	check(Game.hand_fix(c, "brakes") == "part" and Game.buy_part(c, "brakes", false) and Game.hand_fix(c, "brakes") == "tool", "tamir için parça ve alet lazım")
	check(Game.buy_item("anahtar") == "level", "alet seviye ister")
	Game.s.tools = {"anahtar": 1, "kriko": 1}
	check(Game.hand_fix(c, "brakes") == "ok" and not "brakes" in c.defects, "sıfır parça hep sağlam")
	var tries := 0
	while "lamp" in c.defects and tries < 40:
		Game.buy_part(c, "lamp", true)
		Game.hand_fix(c, "lamp")
		tries += 1
	check(not "lamp" in c.defects and not Game.buy_part(c, "lamp", true), "çıkma parça sonunda tutar")
	Game.s.cash = 0
	check(not Game.buy_part(c, "oil", false) and not Game.set_rim(c, "pist"), "parasız parça yok")
	Game.s.cash = 5000000
	check(Game.set_rim(c, "turbin") and Game.mods_cost(c) >= Game.rim_cost(c, "turbin"), "jant takılır")
	check(Game.start_test(c) and c.patience == 1 and not Game.start_test(c), "test sürüşü bir kere, iki hak")
	check(Game.feel(c) == "oil" and Game.feel(c) == "", "sürüş yağ yakmayı ele verir")
	Game.trunk_find(c)
	check(Game.trunk_find(c) == -2, "bagaja bir kere bakılır")
	Game.s.cash = cash + o
	# Kayıt gidiş dönüş
	var snap := JSON.stringify(Game._ints(Game.s.duplicate(true)))
	check(JSON.stringify(Game._ints(JSON.parse_string(snap))) == snap, "kayıt bozulmadan geri gelir")
	Game.save_game()
	Game.s = {}
	check(Game.load_game() and JSON.stringify(Game.s) == snap, "kayıt dosyadan geri yüklenir")
	# Eski sürümün kaydı: yeni alanlar kendiliğinden eklenmeli.
	for x in Game.s.market:
		for k in ["argued", "chat", "loc", "vin", "vin_known", "q", "dents", "told", "spot"]:
			x.erase(k)
	Game.save_game()
	check(Game.load_game() and Game.s.market.all(func(x): return x.vin.length() == 17) and Game.s.market[1].spot != Game.s.market[2].spot, "eski kayıt yeni sürümde açılır")
	_rules()
	_physics()
	_rare4()
	_sounds()
	_town()
	_end()

## Güncelleme sözü: eski sürümlerin gerçek kaydı açılır, para, gün ve arabalar aynen durur.
## Gizlenen kusur: alıcı ekspertize sokar, dava açar.
func _court() -> void:
	Game.new_game()
	Game.s.cash = 500000
	var most := 0.0
	for i in 200:
		var q := Game.sue({"id": -5, "who": "x", "car": "y", "price": 300000, "cost": i * 4000, "found": ["gasket"]})
		most = maxf(most, float(q.claim) / 300000)
		if q.claim < 300000 * 0.07:
			most = 9
	check(most <= 0.46, "istenen tazminat arabanın fiyatını bulmaz")
	check(Game.s.cases.size() <= 12, "eski dosyalar silinir")
	Game.s.cases = []
	Game.s.rep = 60
	var c := Game.make_car()
	c.paid = 100000
	Game.s.garage = [c]
	Game.sell(c, {"name": "Alıcı", "offer": 200000, "seen": []})
	var q := Game.sue({"id": int(c.id), "who": "Alıcı", "car": "y", "price": 200000, "cost": 40000, "found": []})
	check(Game.s.rep < 60 and Game.open_cases().size() == 1, "dava açılınca itibar düşer")
	var cash: int = Game.s.cash
	var won: int = Game.s.deals[0].profit
	check(Game.make_peace(q) and Game.s.cash == cash - Game.settle_fee(q) and Game.s.deals[0].profit == won - q.paid and q.paid < q.claim, "anlaşınca daha az ödenir, deftere işler")
	check(not Game.make_peace(q) and not Game.hire_lawyer(q), "kapanan dosya yeniden açılmaz")
	var stars := {}
	var pay := {}
	for side in ["kendin", "avukat"]:
		pay[side] = 0
		for i in 300:
			Game.s.cases = []
			Game.s.cash = 900000
			q = Game.sue({"id": -5, "who": "x", "car": "y", "price": 200000, "cost": 40000, "found": []})
			if side == "avukat" and not Game.hire_lawyer(q):
				pay[side] = 1e9
			Game._judge(q, [])
			pay[side] += q.paid
			stars[Game.s.reviews[0].stars] = true
			if q.paid > 200000 * 0.6:
				check(false, "ceza fiyatın altında kalır")
	check(pay.avukat < pay.kendin, "avukat ortalamada kazandırır: %d < %d" % [pay.avukat / 300, pay.kendin / 300])
	check(stars.keys().max() <= 2, "davalık alıcı en çok iki yıldız verir")
	Game.s.cases = []
	var t0 := Game.trust()
	Game.s.cases = [{"stage": "kayip", "day": Game.s.day}]
	check(Game.trust() < t0, "kaybedilen dava güveni düşürür")
	Game.s.complaints = []
	Game.s.cases = []
	for i in 40:
		Game.s.complaints.append({"id": -9, "day": 0, "who": "x", "car": "y", "cost": 5000, "price": 100000, "lied": false})
	Game.next_day()
	check(Game.s.cases.is_empty(), "bilmeden satana dava açılmaz")
	cash = Game.s.cash
	Game.ticket("kirmizi", 5000, "x")
	check(Game.s.cash == cash - 5000 and Game.s.book[0].size() > 0 if Game.s.has("book") and Game.s.book is Array and not Game.s.book.is_empty() else Game.s.cash == cash - 5000, "trafik cezası kesilir")

## Büyük hikâye: haber, durak, cevap, parça, son araba.
## Atölye: süre, yer, telefon, kalfa, ekspres, emanet.
func _tamir() -> void:
	var was: Dictionary = Game.s.duplicate(true)
	Game.s.cash = 5000000
	Game.s.day = 40
	Game.s.time = 600.0
	Game.s.garage = []
	Game.s.shop = {"lv": 0}
	var cars := []
	for d in [["lamp"], ["oil", "brakes"], ["dent"]]:
		var c := Game.make_car("ruzgar")
		c.defects = d.duplicate()
		c.known = d.duplicate()
		c["paid"] = 100000
		Game.s.garage.append(c)
		cars.append(c)
	var n0 := Tamir.price(cars[1], ["oil", "brakes"])
	check(Tamir.price(cars[1], ["oil", "brakes"], "ekspres") > n0 * 2.5 and Tamir.price(cars[1], ["oil", "brakes"], "kalfa") < n0 * 0.75, "ekspres çok pahalı, kalfa ucuz: %d, %d" % [n0, Tamir.price(cars[1], ["oil", "brakes"], "ekspres")])
	check(Tamir.drop(cars[0], ["lamp"]) == "" and Tamir.when(cars[0].tamir.ready) == "bugün 11:00", "far bir saatte biter: " + Tamir.when(cars[0].tamir.ready))
	check(Tamir.drop(cars[1], ["oil", "brakes"]) == "" and cars[1].tamir.ready == 42 * 1440.0 + 480, "motor iki gün sonra sabah sekizde")
	check(Tamir.drop(cars[2], ["dent"]) == "dolu" and not cars[2].has("tamir"), "iki usta varken üçüncü araba bekler")
	Game.list_car(cars[2], 200000, true)
	check(Tamir.after(40 * 1440.0 + 1050, 60) == 41 * 1440.0 + 510, "akşam kalan iş sabah sürer")
	Game.tick(70)
	check(Tamir.ready(cars[0]) and not "lamp" in cars[0].defects and Tamir.call_due() == [cars[0], "hazir"] and Tamir.working(cars[1]), "biten iş için usta arar")
	check(Tamir.drop(cars[2], ["dent"]) == "" and cars[2].listed == 0, "tamirdeki arabanın ilanı durur")
	Game.next_day()
	check(Tamir.ready(cars[2]) and Tamir.working(cars[1]), "kaporta ertesi sabah hazır")
	Tamir.collect(cars[2])
	check(cars[2].listed == 200000 and not cars[2].has("tamir"), "alınca ilan geri açılır")
	check(Game.import_save(JSON.parse_string(JSON.stringify(Game.s))) and Tamir.working(Game.find(cars[1].id, "garage")), "tamirdeki araba kayıttan sonra da tamirde")
	var c := Game.find(cars[1].id, "garage")
	Tamir.lend()
	var cash: int = Game.s.cash
	Tamir.loaner().defects.append("lamp")
	check(Game.housed().size() == 3 and Tamir.rush(c) and "oil" not in c.defects and Tamir.collect(c) > 0 and Tamir.loaner().is_empty() and Game.s.cash < cash, "emanet geri verilir, çiziği ödenir")
	# Usta açınca gizli arıza bulabilir; onay verilirse iş uzar.
	var asked := 0
	for i in 20:
		c.defects = ["brakes", "gearbox"]
		c.known = ["brakes"]
		Game.s.time = 600.0
		Tamir.drop(c, ["brakes"])
		Game.tick(60)
		if c.tamir.call == "soru":
			asked += 1
			check(Tamir.answer(c, true) and "gearbox" in c.tamir.jobs and c.tamir.ready > Game.now() + 600, "onay verilen arıza da yapılır") if asked == 1 else null
		Tamir.rush(c)
		Tamir.collect(c)
	check(asked > 5 and asked < 20, "usta gizli arızayı çoğu zaman sorar: %d/20" % asked)
	var back := 0
	for i in 60:
		c.defects = ["brakes"]
		c.known = ["brakes"]
		Tamir._mend(c, ["brakes"], true)
		back += c.get("kotu", []).size()
		c.erase("kotu")
	check(back > 5 and back < 32, "kalfanın işi bazen tutmaz: %d/60" % back)
	c["kotu"] = [["brakes", int(Game.s.day)]]
	Tamir.step()
	check("brakes" in c.defects and c.get("geri") == "brakes", "kötü iş geri teper")
	c.erase("geri")
	check(Tamir.grow() and Tamir.slots() == 3 and Tamir.grow() and Tamir.finish_at(["oil"], 40 * 1440.0 + 600) == 41 * 1440.0 + 480, "büyüyen atölye daha çok ve daha hızlı iş alır")
	Game.s.tools["vinc"] = 1
	cash = Game.s.cash
	Game.import_save(JSON.parse_string(JSON.stringify(Game.s)))
	check(Game.s.cash == cash + 85000 and not Game.s.tools.has("vinc"), "eski motor vincinin parası geri verilir")
	Game.s = was

func _yadigar() -> void:
	for pick in 2:
		Game.new_game()
		check(Story.call_due() == -1, "ilk satıştan önce haber gelmez")
		Game.s.sold = 1
		Game.s.cash = 5000000
		var plan := World.new()
		for i in Story.SAGA.size():
			Game.s.xp = Game.xp_for(Story.SAGA[i].level)
			Game.s.day += 1
			if Story.call_due() != i or not Story.stop().is_empty():
				check(false, "%d. bölümün sırası gelir" % i)
			Story.saga().call = true
			var at: Dictionary = Story.stop()
			if plan.route(Harita.home_pos(), at.pos).size() < 2 and at.pos.distance_to(Harita.home_pos()) > 5:
				check(false, "%d. bölümün yeri yolda" % i)
			if Story.live(i, pick) == "" or Story.live(i, pick) != "":
				check(false, "%d. bölüm bir kez yaşanır" % i)
			if i < Story.SAGA.size() - 1:
				check(Story.call_due() == -1, "aynı gün ikinci bölüm gelmez") if i == 0 else null
		check(Story.call_due() == -1 and Story.stop().is_empty() and Story.parts().size() == 8, "hikâye biter, sekiz parça toplanır: %d" % Story.parts().size())
		var y: Array = Game.s.garage.filter(func(c): return c.get("yadigar", false))
		check(y.size() == 1 and y[0].plate == "34 YDG 74", "Yadigâr garaja gelir")
		Game.heirloom()
		check(Game.s.garage.filter(func(c): return c.get("yadigar", false)).size() == 1, "ikincisi verilmez")
		Game.scrap(y[0])
		check(y[0] in Game.s.garage, "Yadigâr hurdaya verilmez")
		if pick == 1:
			for id in World.SIGHTS:
				if plan.route(Harita.home_pos(), World.new_pos(World.SIGHTS[id][1], World.SIGHTS[id][2])).size() < 2:
					check(false, "yol bulunur: " + id)
			for k in World.PARK.size():
				if plan.route(Harita.home_pos(), City.spot(k).pos).size() < 2:
					check(false, "satıcıya yol bulunur: %d" % k)
			check(plan.limit(World.GARAGE) in [30, 50] and World.OLD_SPOTS < World.PARK.size(), "yeni satıcı yerleri ve hız sınırı")
		plan.free()

func _at(c: float, r: float) -> Vector3:
	return World.new_pos(c, r)

## Ekrandaki ana görev her durumda ne yapılacağını, ödülü ve süreyi söyler; yazan para ödenen paradır.
func _missions() -> void:
	Game.new_game()
	check(Gorev.now().id == "sat", "görev: önce ilk araba satılır")
	Game.s.sold = 1
	Game.s.day = 2
	check(Gorev.now().id == "bekle", "görev: haber yolda")
	for i in Story.SAGA.size():
		Game.s.xp = Game.xp_for(Story.SAGA[i].level)
		Story.saga().call = true
		var q := Gorev.now()
		if q.id != "hikaye" or not q.has("pos") or q.time == "" or Story.GIFT[i] > 0 and not q.gift.contains(Data.money(Story.GIFT[i])):
			check(false, "görev %d eksik yazıyor" % i)
		Game.s.cash = 1000000
		var was: int = Game.s.cash + Story.cash(i, 1)
		Story.live(i, 1)
		if Game.s.cash != was + Story.GIFT[i]:
			check(false, "görev %d yazdığı ödülü vermiyor" % i)
	Game.new_game()
	Game.s.sold = 4
	Game.s.xp = Game.xp_for(4) + 5
	Story.saga().at = 3
	var q := Gorev.now()
	check(q.id == "seviye" and q.title == "Seviye 6 ol" and q.bar > 0.0 and q.bar < 1.0, "görev: seviye hedefi ilerler")
	var a := Game.taxi_cost(100.0)
	check(a == Game.TAXI[2] and Game.taxi_cost(900.0) > Game.taxi_cost(500.0) and Game.ride_min(900.0) > Game.ride_min(200.0), "taksi ücreti ve süresi yola göre")
	var c := Game.make_car("poyraz")
	var near := Game.tow_cost(c)
	var h := Harita.home_pos()
	c["out"] = [h.x + 700.0, h.z, 0.0]
	check(Game.tow_cost(c) > near, "çekici uzaktan daha pahalı")
	Game.new_game()

## Günlük işler: her türü biter, ödülü bir kere verir, kayıttan döner; Yadigâr alıcıya güven verir.
func _daily() -> void:
	Game.new_game()
	Game.next_day()
	check(Gunluk.data().kind == "" and Gorev.daily().is_empty(), "ilk satıştan önce günlük iş yok")
	Game.s.sold = 3
	Game.s.cash = 900000
	Game.s.xp = Game.xp_for(8) + 1
	var seen := {}
	var same := 0
	for i in 60:
		var old: String = Gunluk.data().kind
		if old != "bul":
			Gunluk.data().done = true
		Game.next_day()
		Game.s.cash = 900000
		var q := Gorev.daily()
		seen[Gunluk.data().kind] = true
		same += int(old != "bul" and Gunluk.data().kind == old)
		if q.title == "" or q.text.contains("%") and Gunluk.data().kind != "bul" or q.time == "" or not q.gift.contains("TL"):
			check(false, "günlük iş eksik yazıyor: %s" % str(q))
		if Gunluk.data().kind == "yardim" and Game.s.market.any(func(c): return c.get("huy", "") != "kapora" and int(c.spot) == int(Gunluk.data().spot)):
			check(false, "yolda kalanın yerinde satıcı var")
		if Gunluk.data().kind == "bul" and int(Gunluk.data().day) == Game.s.day and not Game.s.market.any(func(c): return c.model == Gunluk.data().model) and not Game.s.garage.any(func(c): return c.model == Gunluk.data().model):
			check(false, "aranan araba ilanlarda yok: " + Gunluk.data().model)
	check(seen.size() == Gunluk.RATE.size() and same == 0, "altmış günde yedi iş de gelir, iki gün üst üste aynısı gelmez: %s" % str(seen.keys()))
	Gunluk.data().count = 0
	for k in Gunluk.RATE:
		Gunluk.make(k)
		var won := Gunluk.prize() + (Gunluk.bonus() if Gunluk.steps_left() == 1 else 0)
		var c := Game.make_car(Gunluk.data().model if k == "bul" else "cekirge")
		c.defects = ["dirt", "renk"] if k == "tamir" else []
		c.known = c.defects.duplicate()
		c.erase("out")
		Game.s.garage = [c]
		var was: int = Game.s.cash
		match k:
			"sat":
				was += 100000
				Game.sell(c, {"name": "Deneme", "offer": 100000, "seen": []})
			"tamir":
				Game.clean(c, "dirt")
				check(not Gunluk.data().done, "tek kusur yetmez")
				Game.mend(c, "renk")
			"incele":
				c.patience = 20
				for sp in ["engine", "exhaust", "seat", "under", "wheels"]:
					Game.inspect(c, sp)
				Game.inspect(Game.s.market[0], "engine")
			"kurye":
				check(Gunluk.stop().has("pos"), "kuryenin yeri var")
				var from: Vector3 = Gunluk.stop().pos
				Gunluk.mark("kurye")
				check(Gunluk.stop().pos.distance_to(from) > 30, "emanet başka yere gider")
				Gunluk.mark("kurye")
			"yardim":
				check(Gunluk.stop().has("pos"), "yolda kalanın yeri var")
				Gunluk.mark("yardim")
			"bul":
				check(is_same(Gunluk.ready(), c), "aranan araba garajda")
				was += Gunluk.offer(c)
				Gunluk.deliver(c)
			"yaris":
				was += 400 * Game.level()
				Game.finish_race(c, {"c": c}, "fun", 0, true)
		check(Gunluk.data().done and Game.s.cash == was + won, "%s biter, yazan para gelir: %d, %d" % [k, Game.s.cash - was, won])
		Gunluk.mark(k)
		if k != "incele" and Game.s.cash != was + won:
			check(false, k + " iki kere ödüyor")
	check(Gunluk.news.size() == Gunluk.RATE.size() and Gunluk.news.any(func(t): return t.contains("İkramiyen")), "beşinci işte ikramiye")
	Gunluk.news.clear()
	# Saklayan satıcı dürüst sayılmaz
	Gunluk.make("sat")
	var d := Game.make_car("cekirge")
	d.defects = ["gearbox"]
	d.known = ["gearbox"]
	Game.s.garage = [d]
	Game.sell(d, {"name": "Deneme", "offer": 90000, "seen": []})
	check(not Gunluk.data().done, "kusuru saklayan satış sayılmaz")
	# Yadigâr
	check(not Gunluk.charm(), "Yadigâr yokken etkisi yok")
	Game.heirloom()
	var y: Dictionary = Game.s.garage[-1]
	check(Gunluk.charm() and Game.power(y) > 72 and Game.power(Game.make_car("cekirge")) < 60, "Yadigâr alıcıya güven verir, motoru daha güçlü: %d beygir" % Game.power(y))
	y.defects = ["dirt"]
	check(not Gunluk.charm(), "kirli Yadigâr göz doldurmaz")
	y.defects = []
	y["out"] = [900.0, 0.0, 0.0]
	check(not Gunluk.charm(), "uzaktaki Yadigâr'ı alıcı görmez")
	check(Gunluk.cheer() and not Gunluk.cheer(), "mahalle günde bir kere selamlar")
	# Eski kayıt
	var old: Dictionary = JSON.parse_string(JSON.stringify(Game.s))
	old.erase("is")
	Game._open(old)
	check(Gunluk.data().kind == "" and Gorev.daily().is_empty(), "eski kayıtta günlük iş sabah başlar")
	Game.next_day()
	check(Gunluk.data().kind != "", "ertesi sabah iş gelir")
	Game.new_game()

## Hikâyede verilen cevaplar sonradan karşına çıkar: metin, para ve kalıcı fark.
func _echoes() -> void:
	var play := func(picks: Array) -> void:
		Game.new_game()
		Game.s.sold = 1
		Game.s.cash = 1000000
		for i in picks.size():
			Story.live(i, picks[i])
	var tells := {}
	for q in [Story.ECHO, Story.RECALL]:
		for i in q:
			for e in q[i]:
				if e[0] >= i or e[1].size() != 2 or e[1][0] == e[1][1] or tells.has(e[1][0]):
					check(false, "iz yanlış: %d" % i)
				tells[e[1][0]] = true
	play.call([0, 0, 0, 0, 0, 0])
	var easy := Story.cash(6, 0)
	var said := Story.text(6)
	play.call([0, 0, 0, 1, 0, 0])
	check(easy == -60000 and Story.cash(6, 0) == -80000 and Story.text(6) != said and Story.text(6).contains("80.000"), "Tayfun'a karşı duran limanda fazla öder")
	Game.s.cash = 70000
	check(not Story.can(6, 0) and Story.can(6, 1), "parası yetmeyen öteki cevabı verebilir")
	Game.s.cash = 80000
	check(Story.live(6, 0) != "" and Game.s.cash == Story.GIFT[6], "ödenen tutar söylenen tutardır")
	play.call([0, 0, 1])
	check(Story.cash(4, 0) == -7000, "Vehbi sözünü tutanın masrafını paylaşır")
	Game.s.cash = -500
	check(Story.can(4, 1), "kasa eksideyken de hikâye tıkanmaz")
	var ends := {}
	for bits in 8:
		var l := []
		for i in 11:
			l.append(0)
		l[5] = bits & 1
		l[7] = bits >> 1 & 1
		l[9] = bits >> 2 & 1
		play.call(l)
		ends[Story.end()] = true
		check(Story.text(11).contains(Story.ENDS[Story.end()][1]) and Story.ally() == ["cirak", "ortak"][l[9]], "son %d: %s" % [bits, Story.ENDS[Story.end()][0]])
	check(ends.size() == 3, "hikâyenin üç sonu var")
	var c := Game.make_car()
	c.defects = ["oil"]
	Game.s.yol.picks = []
	var full := Game.fix_cost(c, "oil")
	Game.s.yol.picks = range(10).map(func(_i): return 0)
	check(Game.fix_cost(c, "oil") < full * 0.92 and Game.fix_cost(c, "oil") > full * 0.88, "Tayfun çırak olunca tamir ucuzlar")
	# Kayıttan sonra ve cevapların tutulmadığı eski kayıtta
	Game._open(JSON.parse_string(JSON.stringify(Game.s)))
	check(Story.ally() == "cirak", "cevaplar kayıtta durur")
	Game.s.story = {"at": 4.0, "day": 0.0}
	check(Story.tale(5) == Story.CHAPTERS[5][2], "eski kayıtta iz yoksa metin sade kalır")
	Story.finish(4, 1)
	check(Game.s.story.picks == [-1, -1, -1, -1, 1] and Story.tale(5).contains("bu kadar güvendi"), "Deniz de verdiğin cevabı hatırlar")

func _old_saves() -> void:
	for v in ["0.6", "0.7", "0.8"]:
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://tests/eski/%s.json" % v))
		var cars: Array = d.garage.map(func(c): return [c.model, c.plate, int(c.paid)])
		Game._open(d.duplicate(true))
		check(Game.s.cash == int(d.cash) and Game.s.day == int(d.day) and Game.s.garage.map(func(c): return [c.model, c.plate, int(c.paid)]) == cars, "%s kaydı açılır: para, gün, arabalar aynı" % v)
		for k in Game.FRESH:
			if not Game.s.has(k):
				check(false, "%s kaydında eksik alan: %s" % [v, k])
		for i in 3:
			Game.tick(300)
			Game.next_day()
		check(Game.s.day == int(d.day) + 3 and Game.gift_left("tow"), "%s kaydı oynanmaya devam eder" % v)
	check(not Game._good({"cash": 1}) and not Game._good(null), "yarım kayıt kabul edilmez")
	# Bozuk dosya: yedekten açılır, bozuk olan silinmez.
	check(Kilit.testing() and Game.SAVE.begins_with("user://deneme_") and Store.FILE.begins_with("user://deneme_"), "testler oyuncunun kaydına dokunmaz")
	Game.new_game()
	Game.s.cash = 4321
	Game.spare_at = -Game.SPARE_EVERY
	Game.save_game()
	Kilit.settle()
	check(FileAccess.file_exists(Game.SPARE), "ilk kayıtta yedek de yazılır")
	Game.s.cash = 5555
	Game.save_game()
	check(Kilit.read(Game.SPARE).cash == 4321 and Kilit.read(Game.SAVE).cash == 5555, "yedek her kayıtta değil, birkaç dakikada bir yenilenir")
	var f := FileAccess.open(Game.SAVE, FileAccess.WRITE)
	f.store_string("{\"cash\": 12")
	f.close()
	Game.s = {}
	check(Game.load_game() and int(Game.s.cash) == 4321 and FileAccess.file_exists(Game.SAVE + ".bozuk"), "bozuk kayıt yerine yedek açılır")
	DirAccess.remove_absolute(Game.SAVE + ".bozuk")
	Game.s.cash = 6666
	Game.spare_at -= Game.SPARE_EVERY
	Game.save_game()
	check(Kilit.read(Game.SPARE).cash == 6666, "süre dolunca yedek yenilenir")
	# Arka arkaya gelen kayıtların en sonuncusu dosyada kalır, yarım dosya kalmaz.
	for i in 60:
		Game.s.cash = 7000 + i
		Game.save_game()
	check(Kilit.read(Game.SAVE).cash == 7059 and not FileAccess.file_exists(Game.SAVE + ".tmp"), "art arda kayıtta son hâl yazılır")

## Kasa açıkları: hiçbir düğme art arda basınca ya da eksideyken para basmaz.
func _guards() -> void:
	Game.new_game()
	Game.rng.seed = 11
	Game.s.cash = 5000
	check(not Game.pay(-1000) and Game.s.cash == 5000, "eksi tutar ödenmez")
	for q in [[0, 40.0], [-9000, 40.0], [50000, 100.0], [50000, 130.0], [50000, -20.0], [700, 10.0]]:
		var c := Game.make_car()
		Game.s.cash = q[0]
		c["fuel"] = q[1]
		var paid := Game.refuel(c)
		check(paid >= 0 and paid <= maxi(0, q[0]) and Game.s.cash == q[0] - paid and c.fuel >= clampf(q[1], 0, 100) and c.fuel <= 100.0, "benzin: kasa %d, depo %d" % q)
	var c := Game.make_car()
	c.merge({"defects": ["dent"], "known": ["dent"], "listed": 300000, "buyers": []}, true)
	Game.s.garage = [c]
	var b := {"name": "x", "offer": 200000, "max": 230000.0, "seen": ["dent"], "mood": 3}
	Game.reassure(c, b, "dent")
	var was := [b.offer, b.max, b.mood]
	for i in 50:
		Game.reassure(c, b, "dent")
		Game.reassure(c, b, "rust")
	check([b.offer, b.max, b.mood] == was, "aynı kusur ikinci kere anlatılınca teklif artmaz")
	var cash: int = Game.s.cash
	var n: int = Game.s.sold
	Game.sell(c, {"name": "x", "offer": 0, "max": 0.0, "seen": []})
	check(Game.s.garage.size() == 1 and Game.s.sold == n, "sıfır teklife araba gitmez")
	Game.sell(c, b)
	var got := [Game.s.cash, Game.s.xp, Game.s.sold, Game.s.deals.size()]
	Game.sell(c, b)
	Game.counter_buyer(c, b, 1000)
	check(Game.s.cash == cash + int(was[0]) and got == [Game.s.cash, Game.s.xp, Game.s.sold, Game.s.deals.size()], "aynı araba iki kere satılmaz")
	# İç içe yeni alanlar eklenir, var olan ilerleme durur.
	Game.new_game()
	Game.s.fiyat = {"until": 9, "renew": true}
	Game.s.faith.erase("seen")
	Game.s.faith.respect = 33
	var old: Dictionary = JSON.parse_string(JSON.stringify(Game.s))
	Game._open(old)
	check(int(Game.s.fiyat.plan) == 0 and int(Game.s.fiyat.until) == 9 and int(Game.s.faith.respect) == 33 and Game.s.faith.has("seen"), "eski kaydın içindeki eksik alanlar tamamlanır")
	# Göçük kayıttan aynen döner.
	c = Game.make_car()
	Game.s.garage = [c]
	Game.add_dent(c, Vector3(1.8, 0.6, 0.2), 0.12)
	Game.add_dent(c, Vector3(1.8, 0.6, 0.2), 0.25)
	var dents := str(c.dents[0].map(func(x): return snappedf(x, 0.001)))
	Game._open(JSON.parse_string(JSON.stringify(Game.s)))
	check(c.dents.size() == 1 and str(Game.s.garage[0].dents[0].map(func(x): return snappedf(float(x), 0.001))) == dents, "derinleşen göçük kayıtta durur")

func _money() -> void:
	Game.new_game()
	Store.owned = []
	check(not Store.sells("motor") and not Store.trial() and not Store.can_gift("tow") and not Store.can_break(), "eklenti yokken reklam çıkmaz, bir şey satılmaz")
	var a := Sahte.Rek.new()
	var b := Sahte.Mag.new()
	check(Store.price("hepsi") == "1.199,99 TL" and Store.price("reklamsiz") == "349 TL", "mağazasız sürümde kararlaştırılan fiyat görünür")
	Store.setup(a, b)
	check(Store.sells("reklamsiz") and Store.prices.reklamsiz == "79,99 TL", "fiyatı mağaza söyler")
	Game.s.day = 2
	check(not Store.can_break(), "ilk iki gün araya reklam girmez")
	Game.s.day = 3
	var ran := [0]
	Store.rest(func(): ran[0] += 1)
	Store.rest(func(): ran[0] += 1)
	check(a.shown == ["ara"] and ran[0] == 2, "ara reklam bir kere çıkar, hemen ardından çıkmaz, oyun hep sürer")
	Store.last_full = -INF
	a.finish = false
	var got := []
	Store.gift("tow", func(w): got.append(w))
	check(got == [false] and Game.gift_left("tow"), "yarıda kalan reklam hak yemez, ödül vermez")
	a.finish = true
	Store.gift("tow", func(w): got.append(w))
	check(got == [false, true] and not Store.can_gift("tow") and Store.can_gift("fuel"), "izleyen ödülü alır, aynı hak günde bir kere")
	check(not Store.can_break(), "ödüllü reklam izleyene ara reklam hemen çıkmaz")
	Game.s.day += 1
	check(Store.can_gift("tow"), "ertesi gün hak yenilenir")
	a.stock = false
	check(not Store.can_gift("tow"), "yüklenmiş reklam yoksa düğme çıkmaz")
	a.stock = true
	a.hold = true
	Store.gift("tow", func(_w): pass)
	check(Store.busy and AudioServer.is_bus_mute(0) and not Store.can_gift("fuel"), "reklam açıkken ses kapalı, ikincisi açılmaz")
	a.open.call(true)
	check(not Store.busy and not AudioServer.is_bus_mute(0), "reklam bitince ses geri gelir")
	Store.today.reward = Store.DAY_REWARD
	check(not Store.can_gift("fuel"), "günlük reklam sınırı")
	Store.today.reward = 0
	b.next = "iptal"
	Store.buy("reklamsiz")
	check(not Store.has("reklamsiz") and Store.said.begins_with("Satın alma iptal") and not Store.busy, "vazgeçilen satın alma hak vermez")
	b.next = "bekliyor"
	Store.buy("reklamsiz")
	check(not Store.has("reklamsiz"), "bekleyen ödeme hak vermez")
	b.next = "ok"
	Store.buy("reklamsiz")
	Store.last_reward = -INF
	Store.last_full = -INF
	Game.s.day += 1
	var n := a.shown.size()
	Store.rest(func(): ran[0] += 1)
	Store.gift("fuel", func(w): got.append(w))
	check(Store.has("reklamsiz") and a.off and a.shown.size() == n and got[-1] and ran[0] == 3, "reklamsız paket: hiç reklam yok, haklar reklamsız verilir")
	Game.new_game()
	check(Store.has("reklamsiz"), "baştan başlamak satın alınanı silmez")
	Store.buy("koleksiyon")
	b.account = ["reklamsiz"]
	b.restore()
	check(Store.owned == ["reklamsiz"], "iade edilen paket geri gider, öteki kalır")
	# Google Play cevaplarının okunması
	var gp := Sahte.Gp.new()
	var p := Billing.Play.new()
	p.c = gp
	var seen := {"b": [], "f": [], "p": {}, "all": []}
	p.bought.connect(func(id): seen.b.append(id))
	p.failed.connect(func(k): seen.f.append(k))
	p.prices.connect(func(d): seen.p = d)
	p.all_owned.connect(func(l): seen.all = l)
	gp.query_product_details_response.connect(p._details)
	gp.on_purchase_updated.connect(p._updated)
	p._details({"response_code": 0, "product_details": [{"product_id": "reklamsiz", "one_time_purchase_offer_details_list": [{"formatted_price": "₺79,99"}]}]})
	check(seen.p == {"reklamsiz": "₺79,99"}, "Google fiyatı okunur")
	gp.on_purchase_updated.emit({"response_code": 0, "purchases": [{"purchase_state": 2, "is_acknowledged": false, "purchase_token": "x", "product_ids": ["reklamsiz"]}]})
	check(seen.b.is_empty() and seen.f == ["bekliyor"] and gp.ok.is_empty(), "Google: ödenmemiş sipariş onaylanmaz")
	gp.on_purchase_updated.emit({"response_code": 0, "purchases": [{"purchase_state": 1, "is_acknowledged": false, "purchase_token": "x", "product_ids": ["reklamsiz"]}]})
	check(seen.b == ["reklamsiz"] and gp.ok == ["x"], "Google: ödenen sipariş verilir ve onaylanır")
	gp.on_purchase_updated.emit({"response_code": 1})
	check(seen.f[-1] == "iptal", "Google: iptal anlaşılır")
	gp.free()
	Store.owned = []
	Store.prices = {}
	Store.ads = null
	Store.bill = null
	# Ödüllerin kendisi
	Game.s.cash = 1000
	var c := Game.make_car()
	c.fuel = 10
	var spent: int = c.spent
	Game.refuel(c, true)
	check(c.fuel == 100.0 and Game.s.cash == 1000 and int(c.spent) == spent, "bedava depo para almaz")
	c.defects = []
	c.known = []
	Game.s.garage = [c]
	Game.s.time = 660.0
	Game.list_car(c, int(Game.known_value(c) * 0.8), true)
	Game.boost(c)
	Game.tick(12)
	check(Game.s.chats.size() >= 2, "öne çıkan ilana alıcılar hemen yazar (%d)" % Game.s.chats.size())

## Özel paketler: herkes görür, alan takar; değer ve oyun parası üretmez, iade edilince geri gider.
func _packs() -> void:
	Game.new_game()
	Store.owned = []
	var b := Sahte.Mag.new()
	for id in Store.ITEMS:
		b.list[id] = "1 TL"
		check(id == "hepsi" or id == "reklamsiz" or Store.contents(id).size() >= 3, "%s paketinin içi dolu: %d" % [id, Store.contents(id).size()])
	Store.setup(null, b)
	Game.s.cash = 0
	for model in Data.MODELS:
		var top: Array = Game.engines_for({"model": model})
		check(not top.any(func(k): return Data.ENGINES[k].has("pack")) and Data.ENGINES.anka.hp > Data.MODELS[model].hp, "%s: özel motor oyun parasıyla satılmaz, en güçlüsü yine özel" % model)
	var c := Game.make_car()
	c.model = "poyraz"
	c.defects = ["oil"]
	c.known = ["oil"]
	c.erase("engine")
	c.mods = {"turbo": 1}
	Game.s.garage = [c]
	var hp := Game.power(c)
	var v := Game.real_value(c)
	var q := Game.quarter(c)
	check(not Game.set_special(c, "engine", "anka") and Game.power(c) == hp and Game.power(Game.with_special(c, "engine", "anka")) > hp * 3, "almayan takamaz ama ne kazandıracağını görür")
	c["ozel"] = {"engine": "anka"}
	check(Game.power(c) == hp, "kayda elle yazılan özel parça çalışmaz")
	c.erase("ozel")
	Store.buy("motor")
	Store.buy("yukseltme")
	check(Game.set_special(c, "engine", "anka") and Game.power(c) > hp * 3 and Game.s.cash == 0 and Voice.voice_of(c) == "anka", "alan bedava takar, ses değişir (%d beygir)" % Game.power(c))
	# Dinletirken yola çıkınca eski ses sürmesin, takılan motor orijinalden belirgin duyulsun.
	var vo := Voice.new()
	add_child(vo)
	vo.demo(c)
	vo.setup(c)
	check(vo.layers[0].stream.resource_path.contains("anka") and not vo.is_processing() and vo.clear > 5000 and vo.lift > 0, "yolda takılan motorun sesi çalar")
	vo.setup(bare_car(c))
	check(vo.clear == 0.0 and not vo.layers[0].stream.resource_path.contains("anka"), "sökünce orijinal ses döner")
	vo.queue_free()
	for k in ["turbo", "ecu", "tires", "brakes", "susp"]:
		check(Game.set_special(c, k, "ozel") and Game.mod(c, k) == 3 and Game.own_mod(c, k) == (1 if k == "turbo" else 0), "%s özel parçası takılır" % k)
	Game.set_special(c, "exhaust", "ejderha")
	var q2 := Game.quarter(c)
	check(q2 < q - 3 and q2 > 6.0, "gerçekten hızlandırır: %.1f → %.1f sn" % [q, q2])
	check(Game.real_value(c) > v * 1.4 and Game.real_value(c) < v * 2.0 and not Game.sick(c, "oil"), "özel parçalar arabanın değerini artırır: %d → %d" % [v, Game.real_value(c)])
	var bare: Dictionary = c.duplicate(true)
	for k in bare.ozel.keys():
		var one := bare.duplicate(true)
		one.ozel = {k: bare.ozel[k]}
		check(Game.clean_value(one) > Game.clean_value(c) - Game.special_worth(c), "%s tek başına da değer katar" % k)
	var r := Game.make_rival(c, "bet")
	check(r.time > q2 and r.time < q2 + 8 and not Data.RIMS[r.car.rim].has("pack"), "rakip yine yarışabilir: %.1f sn" % r.time)
	check(not Game.set_special(c, "rim", "kral"), "alınmayan paketin jantı takılmaz")
	b.account = ["yukseltme"]
	b.restore()
	check(Game.engine(c) == "stok" and Game.mod(c, "turbo") == 3, "iade edilen paketin motoru gider, öteki kalır")
	b.account = []
	b.restore()
	Game.check_gifts()
	check(Game.real_value(c) == v, "iade edilince değer de eski hâline döner")
	check(absf(Game.power(c) - hp) < 0.01, "hepsi iade edilince araba eski hâline döner")
	Store.buy("hepsi")
	check(["motor", "yukseltme", "vitrin", "govde", "efsane", "arazi", "koleksiyon", "reklamsiz"].all(Store.has) and not Store.sells("motor"), "büyük paket hepsini açar")
	Game.set_special(c, "rim", "kral")
	var x := Net.rival(Net.unpack(Net.pack(Net.challenge(c, 12.0, range(1, 60).map(func(i): return i * 7.0))), "yaris"))
	check(x.car.rim == "kral" and x.car.exhaust == "ejderha", "arkadaş özel parçaları görür")
	Game.s.cash = 100000
	Game.s.xp = Game.xp_for(20)
	check(Game.set_rim(c, "yildiz") and Game.rim(c) == "yildiz", "başka jant takınca özel jant sökülür")
	var data = JSON.parse_string(JSON.stringify(Game.s))
	Game._open(data)
	check(Game.engine(Game.s.garage[0]) == "anka", "kayıttan sonra özel motor durur")
	c = Game.s.garage[0]
	var y := {"name": "Ali", "offer": 100000, "seen": []}
	Game.sell(c, y)
	check(not c.has("ozel") and Store.has("motor"), "satılan arabayla özel parça gitmez")
	check(b.account.size() == 1 and Store.price("motor") == "1 TL", "fiyat mağazadan gelir")
	Store.owned = []
	Store.prices = {}
	Store.bill = null

## Tampon, kanat, havalı süspansiyon ve paketle gelen arabalar.
func _kits() -> void:
	Game.new_game()
	Store.owned = []
	for k in Data.MODELS:
		var l := Game.kits_for(k)
		check(l.size() >= 4 and l.size() == CarMeta.M[k].kit.size(), "%s: %d özel parça: %s" % [k, l.size(), ", ".join(l)])
		for id in l:
			if Data.KITS[id].has("clash"):
				check(Data.KITS[Data.KITS[id].clash].clash == id, "çakışma iki yönlü: " + id)
	var c := Game.make_car()
	c.model = "poyraz"
	c.defects = []
	Game.s.garage = [c]
	Game.s.cash = 0
	check(not Game.set_kit(c, "dudak", true) and not c.has("kit"), "parasız parça takılmaz")
	Game.s.cash = 1000000
	var v := Game.clean_value(c)
	var cost := Game.kit_cost(c, "dudak")
	check(Game.set_kit(c, "dudak", true) and Game.s.cash == 1000000 - cost and c.spent >= cost, "ön dudak takılır, parası düşer (%d)" % cost)
	check(not Game.set_kit(c, "dudak", true) and Game.s.cash == 1000000 - cost, "aynı parça iki kere satılmaz")
	check(Game.clean_value(c) > v and Game.clean_value(c) - v < cost, "değer artar ama takıp satmak para basmaz")
	check(not Game.set_kit(c, "kanat", true) and not Game.set_stance(c, "ride", "hava"), "paketsiz özel parça ve havalı süspansiyon takılmaz")
	Store.owned = ["govde"]
	cost = Game.s.cash
	check(Game.set_kit(c, "kanat", true) and Game.set_stance(c, "ride", "hava") and Game.s.cash == cost, "paketi alan bedava takar")
	# Kural: her parçanın ilk takılışı bedava, sonraki arabada oyun parası; aynı arabada söküp takmak bedava.
	Game.set_kit(c, "kanat", false)
	check(Game.set_kit(c, "kanat", true) and Game.s.cash == cost, "aynı arabada söküp takmak bedava")
	var c2 := Game.make_car()
	c2.model = "poyraz"
	c2.defects = []
	Game.s.garage.append(c2)
	var fee := Game.kit_fee(c2, "kanat")
	var v2 := Game.clean_value(c2)
	check(fee > 0 and Game.set_kit(c2, "kanat", true) and Game.s.cash == cost - fee and Game.clean_value(c2) - v2 < fee, "ikinci arabada oyun parası ister (%d)" % fee)
	var air := Game.air_cost(c2)
	check(air > 0 and Game.set_stance(c2, "ride", "hava") and Game.s.cash == cost - fee - air, "havalı süspansiyon da ikinci arabada paralı (%d)" % air)
	Store.owned = ["govde", "motor"]
	check(Game.special_cost(c, "engine", "anka") == 0 and Game.set_special(c, "engine", "anka"), "özel motorun ilk takılışı bedava")
	fee = Game.special_cost(c2, "engine", "anka")
	Game.s.cash = fee - 1
	check(fee > 0 and not Game.set_special(c2, "engine", "anka"), "ikinci arabada parasız takılmaz (%d)" % fee)
	Game.s.cash = fee
	check(Game.set_special(c2, "engine", "anka") and Game.s.cash == 0 and Game.special_worth(c2) > fee, "parası olan takar, değeri ödediğinden çok artar")
	var twice: Dictionary = JSON.parse_string(JSON.stringify(Game.s))
	check("engine:anka" in twice.ilk, "ilk takılış kayda geçer")
	Game.set_special(c, "engine", "")
	Game.s.garage = [c]
	Game.s.cash = cost
	Store.owned = []
	Game.check_gifts()
	check(c.kit == ["dudak"] and c.ride == "stok", "iade edilince paketin parçaları sökülür, parayla alınan kalır")
	Store.owned = ["efsane"]
	c.model = "sahin"
	c.kit = ["dudak"]
	check(Game.set_kit(c, "on", true) and c.kit == ["on"], "spor tampon ön dudağı indirir")
	check(not Game.set_kit(c, "snorkel", true), "bu arabaya olmayan parça takılmaz")
	Game.set_kit(c, "kanat", true)
	var x := Net.rival(Net.unpack(Net.pack(Net.challenge(c, 15.0, range(1, 70).map(func(i): return i * 6.0))), "yaris"))
	check(x.car.kit == ["on", "kanat"], "arkadaş özel tamponu görür")
	check(Game.set_kit(c, "on", false) and c.kit == ["kanat"], "sökülür")
	check(not Game.set_air(c, 0), "havalı süspansiyon yoksa inip kalkmaz")
	Game.set_stance(c, "ride", "hava")
	Game.set_air(c, 0)
	var low := Game.ride_y(c)
	var stiff := CarPhysics.new().setup(c).stiff
	Game.set_air(c, 2)
	check(Game.ride_y(c) - low > 0.15 and CarPhysics.new().setup(c).stiff < stiff, "düğmeyle iner kalkar, inince sertleşir")
	# Paket arabaları
	Game.s.xp = Game.xp_for(20)
	Store.owned = []
	for i in 300:
		if Data.MODELS[Game.make_car().model].has("pack"):
			check(false, "alınmayan paketin arabası ilana düştü")
	check(Game.bring("sahin") == "paket" and not Game.kits_for("sahin").is_empty(), "paketsiz araba gelmez")
	Store.owned = ["efsane"]
	Game._fill_market()
	Game.pack_ads()
	var has_pack := func(): return Game.s.market.any(func(q): return Data.MODELS[q.model].has("pack"))
	check(not has_pack.call() and Game.pack_tick(235).is_empty() and not has_pack.call(), "alınır alınmaz ilana düşmez")
	check(Game.pack_tick(70, false).is_empty() and Data.MODELS[Game.pack_tick(1).model].pack == "efsane" and has_pack.call() and Game.pack_tick(400).is_empty(), "4-5 dakika sonra bir kere düşer")
	Game._fill_market()
	var ad: Array = Game.s.market.filter(func(q): return q.model in ["sahin", "toros", "serce"])
	var spots := {}
	for q in Game.s.market:
		spots[int(q.spot)] = true
	check(spots.size() == Game.s.market.size(), "her ilan ayrı yerde durur")
	check(not ad.is_empty(), "paketi alanın ilanına özel araba düşer")
	Game.s.garage = []
	Game.s.cash = 9000000
	ad[0].counter = 0
	Game._buy(ad[0], ad[0].ask)
	Game.list_car(ad[0], 100000, true)
	check(ad[0].listed == 100000 and Game.sell(ad[0], {"name": "Ali", "offer": 300000, "seen": []}) != 0 and not ad[0] in Game.s.garage, "ilandan alınan özel araba normal satılır")
	var seen := {}
	for i in 600:
		seen[Game.make_car().model] = true
	check(seen.has("sahin") and seen.has("toros") and seen.has("serce") and not seen.has("yirtici"), "yalnız alınan paketin modelleri ilana karışır")
	Game.s.garage = []
	Game.s.park = 2
	var cash: int = Game.s.cash
	check(["sahin", "toros", "serce"].all(func(k): return Game.bring(k) == "ok") and Game.bring("sahin") == "var" and Game.bring("yirtici") == "paket" and Game.s.cash == cash, "üç araba bedava, birer kere gelir")
	for k in Data.GIFTS:
		var g: Dictionary = Data.GIFTS[k]
		check(g.kit.all(func(q): return q in Game.kits_for(k)) and Data.RIMS.has(g.rim) and Data.RIDES.has(g.ride) and Data.TREADS.has(g.tread) and Data.EXHAUSTS.has(g.exhaust) and (Data.PAINTS.has(g.color) or Data.COLORS.has(g.color)), k + ": hazır parçaları oyunda var")
	var s := Game.gift_of("sahin")
	Game.list_car(s, 100000, true)
	Game.scrap(s)
	check(s.listed == 0 and s in Game.s.garage and Game.sell(s, {"name": "Ali", "offer": 500000, "seen": []}) == 0 and Game.race_block(s, "pink") != "" and Game.s.cash == cash, "paket arabası satılmaz, hurdaya ve ruhsatına gitmez")
	Game.set_kit(s, "kanat", false)
	check(Game.put_away(s) and Game.gift_of("sahin").is_empty(), "koleksiyona kalkar")
	var data = JSON.parse_string(JSON.stringify(Game.s))
	Game._open(data)
	check(Game.bring("sahin") == "ok" and not "kanat" in Game.gift_of("sahin").kit, "kayıttan sonra bıraktığın gibi gelir")
	Store.owned = []
	check(Game.check_gifts() and Game.s.garage.is_empty() and Game.s.vault.size() == 3, "iade edilince üçü de koleksiyona kalkar")
	Store.owned = ["hepsi"]
	Game.s.park = 0
	check(Game.bring("yirtici") == "ok" and Game.bring("toros") == "ok" and Game.bring("sahin") == "full", "yer yoksa bekler")
	Store.owned = []

func _codes() -> void:
	Game.new_game()
	Net._me = {"id": "abc", "name": "Usta [b]Ali[/b]"}
	var code := "Selam!\n" + Net.pack(Net.letter("kayit", Kilit.wrap(Game.s))) + "\nbunu dene"
	var q := Net.unpack(code, "kayit")
	check(not q.is_empty() and q.name == "Usta bAli/b", "kayıt kodu mesajın içinden okunur, ad temizlenir")
	var cash: int = Game.s.cash
	Game.s.cash = 5
	check(Game.import_save(Kilit.unwrap(q.data)) and Game.s.cash == cash, "taşınan kayıt aynen açılır (%d harf)" % code.length())
	check(Net.unpack(code, "yaris").is_empty() and Net.unpack(code.replace("ASU:e", "ASU:f"), "kayit").is_empty() and Net.unpack(code.left(300), "kayit").is_empty() and Net.unpack("merhaba", "kayit").is_empty(), "yanlış, bozuk ve yarım kod açılmaz")
	check(not Game.import_save({"cash": 1, "xp": 0, "day": 1, "market": [], "garage": [{"model": "yok"}]}) and Game.s.cash == cash, "tanınmayan araba kaydı bozmaz")
	# Yarış kaydı: aynı süreyle ve aynı arabayla geri gelir.
	var c := Game.make_car()
	c.model = "poyraz"
	c.merge({"skin": "alev", "color": "Beyaz", "finish": "krom"}, true)
	var p := CarPhysics.new().setup(c)
	var trace := []
	var t := 0.0
	while p.pos.x < Game.RACE_M:
		p.step(1.0 / 60, 1, 0, 0)
		t += 1.0 / 60
		if t >= (trace.size() + 1) * Net.STEP:
			trace.append(p.pos.x)
	var msg := Net.unpack(Net.pack(Net.challenge(c, t, trace)), "yaris")
	var r := Net.rival(msg)
	check(not r.is_empty() and absf(r.time - t) < 0.01 and r.car.model == "poyraz" and r.car.skin == "alev" and r.trace.size() == trace.size() + 1, "arkadaş yarışı kodu: araba ve sürüş aynı")
	var race := Race.new()
	race.c = c
	race.me = CarPhysics.new().setup(c)
	race.me.manual = true
	race.rival = r
	race.foe = CarPhysics.new().setup(r.car)
	for i in 60 * 40:
		race.sim(1.0 / 60)
	check(absf(race.foe_time - t) < 0.02, "arkadaşın kaydı aynı sürede bitirir (%.2f, %.2f)" % [race.foe_time, t])
	race.free()
	for bad_ in [{"model": "yok", "p": [1]}, {"model": "poyraz", "p": "x"}, {"model": "poyraz", "p": [{}, 2]}, {"model": "poyraz", "p": [100, 200]}]:
		check(Net.rival({"name": "x", "data": bad_}).is_empty(), "uydurma yarış kaydı alınmaz")
	msg.data.hp = 999999999
	msg.data.skin = "../../x"
	r = Net.rival(msg)
	check(r.hp == 3000 and not r.car.has("skin") or r.car.get("skin") != "../../x", "kayıttaki garip değerler düzeltilir")
	Net._me = {}

func _end() -> void:
	print("SONUÇ: ", "HEPSİ GEÇTİ" if bad == 0 else "%d HATA" % bad)
	get_tree().quit(bad)

## Mesajlara dürüst cevap verip kapıya gelen ilk alıcıyı döndürür; gün biterse boş.
func _talk(c: Dictionary, honest := true) -> Dictionary:
	while Game.s.time < 1300:
		Game.tick(10)
		for q in Game.s.chats.duplicate():
			if q.car != c.id or q.done:
				continue
			while q.wait:
				var r := Game.replies(q)
				Game.reply(q, {"var": "evet", "masraf": "durust" if honest else r[mini(1, r.size() - 1)][0], "fiyat": "gelince", "zaman": "olur"}[q.stage])
			if q.b.get("here", false):
				return q.b
	return {}

func _grown() -> int:
	Game.s.cash += 90000000
	while Game.grow_garage() or Game.grow_gallery():
		pass
	return Game.slots()

func _worth() -> void:
	print("  -- kilometre, hasar, piyasa, defter")
	Game.rng.seed = 21
	Game.new_game()
	Game.s.trend = {}
	var c := Game.make_car()
	c.merge({"model": "ruzgar", "year": 2012, "defects": [], "known": [], "dents": []}, true)
	c.km = 40000
	var low := Game.clean_value(c)
	c.km = 300000
	check(Game.clean_value(c) < low * 0.62, "çok kilometre değeri yarıya yakın düşürür")
	Game.add_dent(c, Vector3(2, 0.5, 0), 0.05)
	Game.dent(c)
	var one := Game.real_value(c)
	for i in 5:
		Game.add_dent(c, Vector3(-2 + i * 0.8, 0.5, 0.8), 0.25)
	check(Game.real_value(c) < one * 0.9 and Game.scarred(c), "çok vurulan daha çok kaybeder")
	Game.s.garage = [c]
	Game.s.cash = 900000
	check(Game.repair(c, "dent") and "hood" in c.defects and c.dents.is_empty(), "ağır vuruk onarılsa da boyalı görünür")
	Game.s.trend = {"ruzgar": -0.1}
	var bad_day := Game.clean_value(c)
	Game.s.trend = {"ruzgar": 0.1}
	check(Game.clean_value(c) > bad_day * 1.2, "rağbet fiyatı oynatır")
	c.paid = 900000
	var p0: int = Game.s.profit
	var p := Game.sell(c, {"name": "x", "offer": 400000, "seen": []})
	check(p < 0 and Game.s.deals[0].profit == p and Game.s.profit == p0 + p, "zararına satış deftere eksi yazılır")
	check(Game.s.complaints.size() == 1, "saklı kusur şikâyet olur")
	Game.s.complaints[0].day = 0
	var fine := 0
	for i in 30:
		Game.rng.seed = i
		if Game.s.deals[0].fine == 0 and Game.s.complaints.is_empty():
			Game.s.complaints.append({"id": int(c.id), "day": 0, "who": "x", "car": "x", "cost": 5000})
		Game.next_day()
		if Game.s.cases.any(func(q): return q.stage == "kayip"):
			break
	fine = Game.s.deals[0].fine
	check(fine > 0 and Game.s.deals[0].profit == p - fine, "tazminat defterdeki kârdan düşer")
	for i in 14:
		var x := Game.make_car()
		Game.s.garage.append(x)
		Game.scrap(x)
	check(Game.s.deals.size() == 10, "defter son 10 aracı tutar")
	# Eski kayıt: seviyeyle açılmış yerler geri alınmaz.
	Game.s.xp = Game.xp_for(18)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Game.s))
	for k in ["park", "gal", "deals", "trend", "staff", "reviews", "soon", "votes", "faith"]:
		d.erase(k)
	Game._open(d)
	check(Game.slots() == 5 and Game.s.deals.is_empty() and Game.s.gal == 0, "eski kayıtta garaj yerleri korunur")
	check(Game.garage_block() == "para" or Game.garage_block() == "", "18. seviyede dördüncü genişletme açık")

func _said(who: String) -> int:
	for q in Game.s.chats:
		if q.who == who:
			return q.log.size()
	return 0

func _voices() -> void:
	print("  -- Konuşma, niyet, ezan")
	check(Konus.number(145000) == "yüz kırk beş bin" and Konus.number(1001) == "bin bir" and Konus.number(2300150) == "iki milyon üç yüz bin yüz elli" and Konus.number(0) == "sıfır", "sayılar okunur")
	check(Konus.clean("“Son ne olur? Ben 145.000 TL veririm.”") == "Son ne olur? Ben yüz kırk beş bin lira veririm.", "para okunur")
	check(Konus.clean("Elif: %20 indirim, saat 13:00'te gel.") == "yüzde yirmi indirim, saat on üç'te gel.", "ad, yüzde ve saat okunur")
	var all := ["tr-tr-x-ama-local", "tr-tr-x-cfs-local", "tr-tr-x-efu-local", "tr-tr-x-tmc-local"]
	var ok := true
	for q in Data.BUYERS:
		ok = ok and Konus.sex(Konus.voice_for(q.look, all)[0]) == int(q.look in Human.WOMEN) and Konus.TONE.has(q.look)
	check(ok, "kadın kadın sesiyle, erkek erkek sesiyle konuşur")
	# Kayıtlı sözler: listedeki her sözün kaydı var, kalıplar ve cümle cümle arama çalışıyor.
	var eksik := []
	var soz := {}
	for q in load("res://tools/ses_listesi.gd").lines():
		var t := Sesli.spoken(q[1])
		if t == "":
			continue
		soz[q[0] + t] = true
		if Sesli.path(q[0], t) == "":
			eksik.append(q[0] + ": " + t)
	check(eksik.is_empty() and soz.size() > 500, "her sözün kaydı var (%d söz, %d eksik: %s)" % [soz.size(), eksik.size(), str(eksik.slice(0, 6))])
	check(Sesli.find("“Lastikler kabak, dişi kalmamış. Son ne olur? Ben 145.000 TL veririm.”", "mert", true).size() == 2, "pazarlık sözü iki kayıttan kurulur")
	check(Sesli.find("Alo evlat! Şahin S hazır, kapının önünde seni bekliyor.", "necati").size() == 1, "adı geçen arabanın sözü kayıttan")
	check(Sesli.find("Böyle bir söz kayıtlarda yok.", "necati").is_empty(), "kaydı olmayan söz telefona kalır")
	check(Sesli.play(Sesli.find("Hayrını gör!", "y10")) > 0.4, "kaydın süresi bilinir")
	Sesli.stop()
	check(Konus.voice_for("ece", ["tr-TR"])[1] > 1.3 and Konus.voice_for("riza", ["tr-TR"])[1] < 0.7, "tek ses varsa rengi değişir")
	check(Konus.secs(Cami.niyet(0), "oyuncu") < Cami.PRAYER[0][2] and Konus.secs("Bismillah. Niyet ettim Allah rızası için abdest almaya.", "oyuncu") < Cami.WASH[0][2], "niyet hareketten önce biter")
	check("nafile" in Cami.niyet(-1) and "ikindi namazının" in Cami.niyet(1) and not "imama" in Cami.niyet(-1), "niyet vakte göre")
	for i in Cami.WORDS:
		var room: float = Cami.PRAYER[i][1] + Cami.PRAYER[i][2]
		if Konus.secs(Cami.WORDS[i], "imam") > room + 0.6:
			check(false, "söz harekete sığmıyor: %s %.1f > %.1f" % [Cami.WORDS[i], Konus.secs(Cami.WORDS[i], "imam"), room])
	check(Ezan.loud(20, false, false) > Ezan.loud(150, false, false) and Ezan.loud(150, false, false) > Ezan.loud(150, false, true), "ezan uzaklaştıkça kısılır")
	var iz := Skid.new()
	add_child(iz)
	iz.set_process(false)
	for i in 40:
		iz.mark(0, Vector3(i * 0.3, 0, 0), 0.2, 1.0)
	var drawn := iz.multimesh.visible_instance_count
	iz._process(Skid.KEEP)
	check(drawn > 20 and iz.multimesh.visible_instance_count == drawn, "lastik izi önce kalır")
	iz._process(Skid.FADE + 0.5)
	check(iz.multimesh.visible_instance_count == 0, "lastik izi sonra silinir")
	iz.free()

func _people() -> void:
	print("  -- Selim'in maaşı, yorumlar, cami")
	Game.rng.seed = 31
	Game.new_game()
	Game.s.xp = Game.xp_for(20)
	Game.s.cash = 2000000
	check(Game.grow_gallery() and Game.s.staff.due == Game.s.day + 30, "maaş günü bir ay sonra")
	Game.s.cash = 5000000
	for i in 26:
		Game.next_day()
	check(_said("Galeri: Selim") == 0, "ay içinde maaş istenmez")
	Game.next_day()
	check(_said("Galeri: Selim") == 1, "üç gün önce haber gelir")
	Game.next_day()
	Game.next_day()
	Game.s.staff.sold = 9
	var news := Game.next_day()
	check(news.any(func(t): return "maaşı ödendi" in t) and Game.s.staff.ask == "prim" and Game.s.staff.due == Game.s.day + 30, "maaş ayda bir ödenir, çok satınca prim ister")
	var pay := Game.wages()
	var cash: int = Game.s.cash
	check(Game.answer_staff(true) and Game.s.cash == cash - Game.bonus() and Game.s.staff.mood == 1, "prim verilince keyfi yerine gelir")
	Game.s.staff.ask = "zam"
	check(Game.answer_staff(true) and Game.wages() > pay, "zam maaşı artırır")
	Game.s.staff.due = Game.s.day + 1
	for i in 5:
		Game.s.cash = 0
		Game.s.garage = [Game.make_car()]
		Game.next_day()
	check(Game.staffed() and Game.s.staff.mood == -1, "maaş gecikince bekler ama keyfi kaçar")
	Game.s.cash = 0
	Game.next_day()
	check(not Game.staffed(), "beş gün ödenmezse işi bırakır")
	Game.s.cash = Game.wages()
	check(Game.rehire() and Game.staffed() and Game.s.cash == 0, "alacağı ödenince döner")
	# Yorumlar
	Game.new_game()
	check(absf(Game.trust()) < 0.01, "yorumsuzken güven nötr")
	for i in 12:
		var c := Game.make_car()
		c.defects = []
		c.known = []
		c["disclosed"] = true
		Game.s.garage = [c]
		Game.sell(c, {"name": "Alıcı %d" % i, "offer": 100000, "max": 108000.0, "seen": []})
		Game.next_day()
	check(Game.s.reviews.size() == 12 and Game.s.votes == 12 and Game.rating() > 4.2 and Game.trust() > 0.2, "dürüst satışlar yüksek puan getirir: %.1f" % Game.rating())
	var good := Game.rating()
	for i in 14:
		var c := Game.make_car()
		c.defects = ["gearbox", "brakes"]
		c.known = ["gearbox", "brakes"]
		c["disclosed"] = false
		Game.s.garage = [c]
		Game.sell(c, {"name": "Alıcı %d" % i, "offer": 100000, "max": 108000.0, "seen": []})
		Game.next_day()
		Game.next_day()
	check(Game.rating() < good - 0.7 and Game.s.reviews.any(func(q): return q.stars == 1), "saklanan kusur puanı düşürür: %.1f" % Game.rating())
	# Cami
	Game.new_game()
	check(Game.respect() == 0 and not Game.washed(), "baştan saygı sıfır")
	cash = Game.s.cash
	var xp: int = Game.s.xp
	Game.s.time = 780.0
	Game.wash_up()
	Game.pray()
	var one := Game.respect()
	check(one > 0 and Game.s.cash == cash and Game.s.xp == xp and Game.s.time >= 804, "namaz para ve seviye vermez, yirmi dakika sürer")
	Game.pray()
	check(Game.respect() == one, "aynı vakit iki kere sayılmaz")
	check(Game.charity(500) and Game.s.cash == cash - 500 and Game.respect() == one, "sadakanın karşılığı görünmez")
	Game.next_day()
	check(not Game.washed() and Game.respect() == one, "abdest güne özel, gitmeyince saygı eksilmez")
	var n := 0
	while Game.respect() < 75 and n < 60:
		n += 1
		for v in Game.VAKIT:
			Game.s.time = float(v[1] + 5)
			Game.pray()
		Game.next_day()
	check(n >= 6 and n < 25 and _said("Bakkal Hüseyin") == 1 and _said("Cami cemaati") == 1, "mahalle zamanla fark eder: %d gün" % n)
	var tips := [0, 0]
	for k in 2:
		Game.s.faith.respect = [0, 100][k]
		for i in 300:
			var b := {"name": "x", "offer": 300000, "max": 310000.0, "seen": []}
			Game._thanks({}, b)
			tips[k] += int(b.get("tip", 0))
	check(tips[1] > tips[0] * 3 and tips[1] < 300 * 7500 / 2, "saygı bahşişi artırır: %s, %s" % [Data.money(tips[0]), Data.money(tips[1])])
	Game.s.faith.respect = 80
	Game._review("x", "Poyraz", 1, true)
	check(Game.respect() == 55 and ("ami" in Game.s.reviews[0].text or "amaz" in Game.s.reviews[0].text), "kusur saklayan yüzüne vurulur")
	Game._open(JSON.parse_string(JSON.stringify(Game.s)))
	check(Game.respect() == 55 and Game.s.reviews.size() == 1, "kayıttan aynen döner")
	_church()
	_yard()
	_sellers()
	_care()
	_her()

## Bakım ve evrak: aşınma, yolda kalma, muayene, sigorta, polis.
func _care() -> void:
	Game.rng.seed = 5
	Game.new_game()
	Game.s.xp = Game.xp_for(10)
	Game.s.cash = 2000000
	var c := Game.make_car("yoruk")
	c.merge({"defects": [], "known": [], "told": [], "huy": "durust"}, true)
	var b := Bakim.of(c)
	check(b.yag > 20 and c.has("muayene") and c.has("sigorta"), "her arabanın bakımı ve evrakı vardır")
	var d := c.duplicate(true)
	d.erase("bakim")
	d.erase("muayene")
	d.erase("sigorta")
	check(is_equal_approx(Bakim.of(d).yag, b.yag) and d.muayene == c.muayene, "aynı şasi hep aynı durumdadır")
	Game.s.market = [c]
	Game.s.garage = []
	Game._buy(c, 100000)
	check(c.sigorta == Game.s.day + 5, "eski sigorta devirden sonra beş gün geçer")
	for k in Bakim.PARTS:
		c.bakim[k] = 100.0
	var seen := []
	for i in 400:
		var w := Bakim.wear(c, 100, 0.0, 0.0)
		if w != "":
			seen.append(w)
	check(seen == ["yag_az", "yag_az", "yag_bitti"] and c.defects.is_empty(), "yağ önce iki kere haber verir, sonra biter: %s" % str(seen))
	check(c.bakim.teker > 0 and c.bakim.fren > 50, "frensiz giden balata yemez")
	check(Bakim.rescue(c) and c.bakim.yag == 60, "yola yağ getirtilir")
	_bumps()
	c.bakim.yag = 0.0
	Bakim.break_it(c, "yag")
	check("oil" in c.defects, "yağsız sürülen motor yanar")
	Game.mend(c, "oil")
	check(Bakim.of(c).yag == 100.0, "motoru yapılan arabanın yağı yenidir")
	c.bakim.teker = 0.5
	check(Bakim.wear(c, 400, 0, 0) == "teker_bitti" and "tires" in c.defects and not Bakim.can(c, "teker"), "dişi biten lastik patlar")
	Game.repair(c, "tires")
	check(not "tires" in c.defects and Bakim.of(c).teker == 100.0, "yeni lastik sıfırdan başlar")
	c.bakim.fren = 50.0
	var cash: int = Game.s.cash
	var price := Bakim.cost(c, "fren")
	check(Bakim.renew(c, "fren") and Game.s.cash == cash - price and c.bakim.fren == 100.0 and not Bakim.renew(c, "fren"), "balata yenilenir, parası bir kere alınır")
	check(Bakim.cost(c, "yag", true) < Bakim.cost(c, "yag"), "kendin değiştirmek ucuzdur")
	# Evrak
	c.muayene = int(Game.s.day) - 1
	c.sigorta = int(Game.s.day) - 1
	var low := Game.known_value(c)
	check("Aracın" in Bakim.check(c).text and Bakim.check(c).is_empty(), "polis günde bir kere sorar")
	c.cevrildi = 0
	check(Bakim.check(c).cost == 4000, "ikinci yakalanışta ikisine de ceza")
	c.defects = ["brakes"]
	check(Bakim.inspect(c) == ["brakes"] and not Bakim.valid(c, "muayene"), "freni bozuk araba muayeneden kalır")
	c.defects = []
	c.known = []
	cash = Game.s.cash
	check(Bakim.inspect(c).is_empty() and Game.s.cash == cash and Bakim.valid(c, "muayene"), "tekrar muayene bedava")
	check(Game.known_value(c) > low * 1.04, "muayeneli araba daha çok eder")
	check(Bakim.insure(c) and Bakim.check(c).is_empty() and Bakim.left(c, "sigorta") == Bakim.INSURE_DAYS, "sigorta yapılır")
	var q1: int = Game.sue_hit("x", 50, false, false, c).claim
	var q2: int = Game.sue_hit("x", 50, false, true, c).claim
	check(q1 * 3 < q2, "sigorta tazminatın çoğunu öder, kaçana ödemez")
	c.muayene = int(Game.s.day) + 2
	var news := []
	Bakim.morning(news)
	check(news.size() == 1 and "iki gün" in news[0], "bitmeden haber verilir")
	Game.s.xp = 0
	c.muayene = 0
	check(Bakim.check(c).is_empty() and Bakim.rate(c) == 1.0, "ilk seviyelerde evrak sorulmaz")
	var x: Dictionary = c.duplicate(true)
	for k in ["bakim", "muayene", "sigorta"]:
		x.erase(k)
	Game.s.garage = [x]
	Game._open(JSON.parse_string(JSON.stringify(Game.s)))
	check(Bakim.of(Game.s.garage[0]).yag == 85.0 and Bakim.missing(Game.s.garage[0]).is_empty(), "eski kayıttaki araba bakımlı ve evraklı başlar")

## Satıcılar: ilk arabada hile yok; sonra kimi saklar, kimi kapora alıp kaçar. Hesabı sorulur.
func _sellers() -> void:
	Game.rng.seed = 21
	Game.new_game()
	Game.s.xp = Game.xp_for(12)
	Game.s.cash = 5000000
	for i in 40:
		var c := Game.make_car()
		if c.huy != "durust":
			check(false, "ilk araba satılana kadar kimse kandırmaz")
			break
	Game.s.sold = 3
	var n := {"durust": 0, "bilmeyen": 0, "yarim": 0, "kazikci": 0}
	var shut := 0
	for i in 600:
		var c := Game.make_car()
		n[c.huy] += 1
		if c.huy == "kazikci" and c.known.any(func(d): return Data.DEFECTS[d].spot != ""):
			shut += 1
	check(n.durust > 200 and n.kazikci > 40 and n.yarim > 40 and n.bilmeyen > 40 and shut == 0, "satıcıların çoğu dürüst, kimi kazıkçı: %s" % str(n))
	var traps := 0
	var hurry := 0
	var rare := 0
	for d in 300:
		Game.s.day += 1
		Game._fill_market()
		for c in Game.s.market:
			traps += int(c.huy == "kapora")
			hurry += int(c.has("who") and c.huy == "durust")
			rare += int(c.has("nadir"))
	check(traps > 25 and traps < 80 and hurry > 25 and hurry < 80 and rare > 5 and rare < 40, "300 günde %d kaporacı, %d acil satan, %d nadir araba" % [traps, hurry, rare])
	# Kaporacı: şasi, fotoğraf ve yer vermez; kaporayı alan kaçar.
	var t := Satici.trap()
	Game.s.market = [t]
	for id in ["var", "foto", "sasi", "konum"]:
		Game.message(t, id)
	check(not t.vin_known and not t.loc and t.kapora > 0 and t.ask < Game.clean_value(t) * 0.7, "kaporacı ucuza koyar, hiçbir şey göstermez")
	var cash: int = Game.s.cash
	check(Satici.send_deposit(t) == "kacti" and Game.s.cash == cash - t.kapora and Satici.send_deposit(t) == "" and Game.s.kacan.size() == 1, "kaporayı alıp kaçar")
	var back := 0
	for i in 60:
		Game.s.kacan = [{"who": "x", "car": "y", "n": 1000, "day": 1, "state": ""}]
		Satici.report(Game.s.kacan[0])
		Game.s.day += 5
		Satici.morning([])
		back += int(Game.s.kacan[0].state == "yakalandi")
	check(back > 10 and back < 40, "şikâyet edilen bazen yakalanır: %d / 60" % back)
	# Dürüst adamın küçük kaporası arabayı yarına tutar, paradan düşer.
	var h := Game.make_car("yoruk")
	h.huy = "durust"
	h.id = 400
	h.kapora = 4000
	h.ask = 300000
	h.floor = 280000.0
	Game.s.market = [h]
	check(Satici.send_deposit(h) == "ok" and h.ask == 296000, "dürüst satıcı kaporayı paradan düşer")
	Game.s.day += 1
	Game._fill_market()
	check(h in Game.s.market, "kaporası verilen araba yarına kalır")
	Game.s.garage = []
	check(Game.offer(h, h.ask) == "ok" and h.paid == 300000, "ödenen toplam doğru")
	# Sabır
	var p := Game.make_car("yoruk")
	p.huy = "durust"
	p.patience = Satici.patience(p)
	var z := p.duplicate(true)
	z.huy = "kazikci"
	check(p.patience > Satici.patience(z), "kazıkçının acelesi var")
	var was: int = p.patience
	check(Satici.sweeten(p, "cay") != "" and Satici.sweeten(p, "soz") != "" and p.patience == was + 2 and Satici.sweeten(p, "cay") == "", "çay ve güzel söz birer hak verir, bir kere")
	# Gizlediği sonradan çıkar: telefon, dava, yıldız.
	var w := Game.make_car("yoruk")
	w.merge({"huy": "kazikci", "seller": 1, "defects": ["gasket", "dirt"], "known": ["dirt"], "told": ["dirt"]}, true)
	w.erase("who")
	Game.s.garage = []
	Game.s.market = [w]
	Game.message(w, "kusur")
	Game.offer(w, w.ask)
	check(not Satici.cheated(w), "almak tek başına gizliyi göstermez")
	Game.checkup(w)
	check(Satici.cheated(w) and w.from.found == ["gasket"] and w.from.zarar > 0 and w.from.proof, "usta bulunca satıcının sakladığı belli olur")
	check(Satici.call_up(w).back == 0 and Satici.call_up(w).is_empty(), "kazıkçı telefonu açmaz")
	check(Satici.sue(w) and not Satici.sue(w) and not Game.make_peace(Game.s.cases[0]), "dava bir kere açılır")
	check(absf(Satici.odds(Game.s.cases[0]) - 0.75) < 0.01, "yazışma kanıttır")
	var news := []
	Game._judge(Game.s.cases[0], news)
	check(Game.s.cases[0].stage in ["kazandi", "red"] and news.size() == 1 and Game.guilty() == 0, "dava sonuçlanır, oyuncunun siciline yazılmaz")
	var old := Satici.stars(w)
	check(Satici.rate(w, 1) and not Satici.rate(w, 1) and Satici.stars(w) != old, "verdiğin yıldız görünür")
	# Nadir araba ve taklidi
	var r := Satici.rare()
	r.defects.erase("sahte")
	var clean := Game.real_value(r)
	r.defects.append("sahte")
	check(Game.real_value(r) < clean * 0.85, "taklit nadir, normal araba kadar eder")
	r.q = {}
	Game.query(r, "sahip")
	check("sahte" in r.known and "taklit" in Satici.badge(r), "şasi sorgusu taklidi yakalar")
	Game._open(JSON.parse_string(JSON.stringify(Game.s)))
	check(Game.s.kacan.size() == 1 and Game.s.garage[0].from.huy == "kazikci", "satıcı hesabı kayıttan döner")


## Hurdalık: parça hurdadan eksilir, elde bekler, motor takılır, araba satılır.
func _yard() -> void:
	Game.rng.seed = 5
	Game.new_game()
	Game.s.xp = Game.xp_for(12)
	Game.s.cash = 900000
	var c := Game.make_car("yoruk")
	c.defects = ["olu", "gasket", "brakes"]
	c.known = ["olu", "gasket", "brakes"]
	c["dents"] = []
	c["paid"] = 1
	c["spent"] = 0
	Game.s.garage = [c]
	var full := 0
	for d in 40:
		Game.s.day = 50 + d
		full += Hurda.cars().size()
		if Hurda.cars().size() > Hurda.MOST:
			check(false, "hurdalık taşmaz")
	check(full / 40.0 > 5.0, "hurdalık boş kalmaz: ortalama %.1f" % (full / 40.0))
	var w := {}
	while w.is_empty() or "fren" in w.sokuk or "motor" in w.sokuk or "kaput" in w.sokuk:
		Game.s.day += 1
		w = Hurda.donor("yoruk")
	check(str(Hurda.cars()) == str(Hurda.cars()), "gün içinde aynı hurdalar durur")
	check(Hurda.buy(w, "fren") == "ok" and c.parts.brakes == "used" and Hurda.sold(w, "fren") and Hurda.buy(w, "fren") == "gone", "parça arabaya gider, hurdadan eksilir")
	check(Hurda.buy(w, "kaput") == "ok" and Game.s.raf.size() == 1, "lazım olmayan parça rafta bekler")
	c.defects.append("dent")
	c.known.append("dent")
	check(Hurda.claim() == ["Kaput"] and c.parts.dent == "used" and Game.s.raf.is_empty(), "lazım olunca raftan iner")
	w.motor = {"km": 210000, "tired": false, "dead": false, "heard": true}
	var cash: int = Game.s.cash
	check(Hurda.buy_motor(w) == "ok" and Game.s.cash == cash - Hurda.motor_price("yoruk") - Hurda.TOW, "motor çekiciyle gider")
	check(Hurda.motors_for(c).size() == 1 and Hurda.fits("fistik", c) not in ["ayni", "uyar"] and Hurda.fits("firtina", c) == "uyar", "uymayan motor takılmaz")
	c["takas"] = Hurda.motors_for(c)[0]
	check(Hurda.labour(c) < Game.fix_cost(c, "olu"), "motor elindeyse usta yalnız işçilik alır")
	check(Tamir.drop(c, ["takas", "brakes"]) == "" and not Game.s.raf.any(func(q): return not q.get("bad", false)), "motor ustaya verilir")
	Game.s.day += 3
	Tamir.step()
	check(Tamir.ready(c) and not "olu" in c.defects and not "gasket" in c.defects and c.swap.km == 210000, "motor takılır, dertleri gider")
	check(Game.s.raf.size() == 1 and Game.s.raf[0].bad and Hurda.motors_for(c).is_empty(), "eski motor sana kalır, yeniden takılmaz")
	cash = Game.s.cash
	Hurda.sell_part(Game.s.raf[0])
	check(Game.s.cash > cash and Game.s.raf.is_empty(), "eski motor hurdaya satılır")
	# Başka modelin motoru: güç, ses ve değer değişir; yorgunsa yağ yakar.
	Tamir.collect(c)
	var v := Game.clean_value(c)
	c["takas"] = {"key": "motor", "model": "firtina", "km": 99000, "tired": true, "heard": false}
	Game.s.raf.append(c.takas)
	check(Tamir.express(c, ["takas"]).is_empty() and Game.base_hp(c) == 145.0 and Voice.voice_of(c) == Data.MODELS.firtina.voice, "çıkma motorun gücü ve sesi gelir")
	check("oil" in c.defects and not "oil" in c.known and absf(Game.clean_value(c) / v - 1.0) < 0.11, "dinlenmeyen yorgun motor sonradan belli olur")
	# Arabayı hurdaya satmak
	var price: int = Hurda.offer(c).price
	check(price > 0 and price <= Game.real_value(c) * 0.5 + 500, "hurdacı en az veren: %s" % Data.money(price))
	while not Hurda.offer(c).done:
		Hurda.ask_more(c)
	check(Hurda.offer(c).price >= price and Hurda.offer(c).price < price * 1.2, "pazarlık biraz artırır")
	cash = Game.s.cash
	var got := Hurda.sell(c)
	check(Game.s.cash == cash + got and Game.s.garage.is_empty() and Hurda.cars().any(func(x): return x.id == c.id), "satılan araba hurdalıkta durur")
	Game.s.day += 6
	check(not Hurda.cars().any(func(x): return x.id == c.id), "birkaç gün sonra preslenir")
	# Beklenen model gelince arar.
	Game.s.ister = ["toros"]
	var n := 0
	while Game.s.seref == "" and n < 60:
		n += 1
		Game.s.day += 1
		Hurda.morning([])
	Game.s.time = 700.0
	check(Hurda.call_due() == "toros" and Game.s.ister.is_empty(), "beklenen model gelince Şeref arar")
	Game._open(JSON.parse_string(JSON.stringify(Game.s)))
	check(Hurda.has("toros") and Hurda.call_due() == "toros", "hurdalık kayıttan aynen döner")

## Kilise camiyle eşittir: aynı ibadet aynı saygıyı getirir, ikisi bir arada günlük sınırı aşmaz.
func _church() -> void:
	var got := []
	for k in 2:
		Game.new_game()
		Game.s.faith.respect = 0
		for d in 3:
			Game.s.day = 1 + d
			for h in [800.0, 1000.0]:
				Game.s.time = h
				if k == 0:
					Game.pray()
				else:
					Game.worship()
		got.append(Game.respect())
	check(is_equal_approx(got[0], got[1]) and got[0] > 0, "kilise ve cami eşit: %s" % str(got))
	check(Game.by_church() and Game.worshipped(), "kiliseye giden oradan tanınır")
	var r := Game.respect()
	Game.s.time = 1000.0
	Game.worship()
	check(Game.respect() == r, "aynı vakitte ikinci dua sayılmaz")
	for i in 14:
		Game.light_candle()
	check(Game.candles() == 10, "mumlukta en çok on mum")
	Game.s.day += 1
	check(Game.candles() == 0, "ertesi gün mumlar söner")
	check(Ezan.BELL.all(func(b): return Game.VAKIT.all(func(v): return absf(v[1] - b) >= 40.0)), "çan ezan vaktine denk gelmez")

func _manage() -> void:
	print("  -- garajın adı, kapısı, hesabı")
	Game.rng.seed = 41
	Game.new_game()
	check(Game.book_sum(30).is_empty(), "defter boş başlar")
	check(not Game.rename("   ") and Game.place_name() == "Usta Garaj", "boş ad olmaz")
	check(Game.rename("  işçi   kardeşler\noto galeri  ") and Game.place_name().length() <= 20 and Game.place_name().begins_with("işçi kardeşler") and Game.caps("ışık işi") == "IŞIK İŞİ", "ad temizlenir, Türkçe büyür: " + Game.place_name())
	var cash: int = Game.s.cash
	var c := Game.make_car()
	c.defects = []
	c.known = []
	Game._buy(c, 50000)
	Game.list_car(c, int(Game.clean_value(c) * 0.9), true)
	check(Game.book_sum(1).alim == [0, 50000], "alım yazılır")
	check(Game.set_shut(true) and Game.shut(), "garaj kapanır")
	Game.s.time = 560.0
	for i in 60:
		Game.tick(10)
	check(Game.s.chats.is_empty(), "kapalıyken kimse yazmaz")
	var news := Game.next_day()
	check(news.any(func(t): return "Garajın kapalı" in t), "sabah hatırlatır")
	check(Game.book_sum(1).kira == [0, Game.rent()] and not Game.book_sum(1).has("alim") and Game.book_sum(7).has("alim"), "kira yeni güne yazılır, haftada ikisi de görünür")
	Game.set_shut(false)
	Game.s.time = 560.0
	for i in 40:
		if Game.s.chats.all(func(x): return x.car == -1):
			Game.tick(10)
	var from_buyers: Array = Game.s.chats.filter(func(x): return x.car != -1)
	check(not from_buyers.is_empty(), "açılınca alıcı yazar")
	var q: Dictionary = from_buyers[0]
	Game._on_way(q, Game.now() + 30)
	check(Game.shut_block() != "" and not Game.set_shut(true), "alıcı yoldayken kapanmaz")
	Game.s.place.shut = true
	Game.tick(40)
	check(q.done and "kapalıydı" in q.log[-1][1] and c.buyers.is_empty(), "kapalı garaja gelen döner")
	Game.set_shut(false)
	Game.sell(c, {"name": "x", "offer": 90000, "max": 95000.0, "seen": []})
	Game.pay(1000, "tamir")
	for i in 40:
		Game.next_day()
	Game.s.cash += 777
	Game.commit()
	check(Game.s.book.days.size() == 30, "defter 30 gün tutar")
	# Kasa ile defter birbirini tutar.
	Game.new_game()
	cash = Game.s.cash
	Game.s.xp = Game.xp_for(20)
	Game.s.cash += 3000000
	Game.grow_garage()
	Game.grow_gallery()
	Game.take_loan(20000, 14)
	Game.charity(500)
	for i in 12:
		Game.next_day()
	var net := 0
	var sum := Game.book_sum(30)
	for k in sum:
		net += sum[k][0] - sum[k][1]
	check(net == Game.s.cash - cash and sum.yatirim[1] > 0 and sum.banka[0] == 20000 and sum.sadaka[1] == 500, "defterin toplamı kasayla aynı")
	var d: Dictionary = JSON.parse_string(JSON.stringify(Game.s))
	Game._open(d.duplicate(true))
	check(Game.book_sum(30).kira[1] == sum.kira[1], "defter kayıttan döner")
	d.erase("book")
	d.erase("place")
	Game._open(d)
	Game.commit()
	check(Game.place_name() == "Usta Garaj" and not Game.shut() and Game.book_sum(30).is_empty(), "eski kayıt açık garajla başlar")

func _member() -> void:
	print("  -- Kaç Eder? paketleri ve Deniz'in hikâyesi")
	Game.rng.seed = 5
	Game.new_game()
	Game.s.cash = 3000000
	Game.commit()
	check(not Game.member() and not Game.join(0), "seviye 5'ten önce kapalı")
	Game.s.xp = Game.xp_for(5)
	check(not Game.join(1) and not Game.join(2), "üst paketler kapalı")
	var fee: int = Game.PLANS[0].fee
	Game.s.cash = fee - 1
	check(not Game.join(0), "para yetmezse olmaz")
	Game.s.cash = 3000000
	Game.commit()
	var out0: int = Game.book_sum(1).get("uyelik", [0, 0])[1]
	check(Game.join(0) and Game.join(0) and Game.s.cash == 3000000 - fee and Game.book_sum(1).uyelik[1] == out0 + fee, "bir kere ödenir, deftere yazılır")
	var d0: int = Game.s.day
	while Game.s.day < d0 + 29:
		Game.next_day()
	check(Game.member() and Game.s.fiyat.until == d0 + 29, "30 gün sürer")
	Game.next_day()
	check(Game.member() and Game.s.fiyat.until == d0 + 59, "kendisi yenilenir")
	Game.quit_member()
	while Game.s.day < d0 + 59:
		Game.next_day()
	check(Game.member(), "iptal edince kalan gün kullanılır")
	Game.next_day()
	check(not Game.member(), "iptalden sonra yenilenmez")
	Game.s.cash = 3000000
	Game.join(0)
	Game.s.fiyat.until = Game.s.day
	Game.s.cash = 0
	Game.s.day += 1
	Game._member_day([])
	check(not Game.member() and Game.s.cash == 0, "para yoksa borç yazmaz, biter")
	# Paketler: tanıdığı model ve yanılma payı.
	Game.s.xp = Game.xp_for(20)
	Game.s.cash = 3000000
	var width := []
	for i in 3:
		check(Game.join(i), Game.PLANS[i].name + " paketi alınır")
		var e := Game.estimate("poyraz", 2000, 50000)
		width.append(e[1] - e[0])
		check(e[1] > Game.estimate("poyraz", 2000, 250000)[1], "çok kilometre ucuz eder")
		check(Game.estimate("simsek", 2020, 50000).is_empty() == (i == 0), "tanıdığı modeller")
		var ok := true
		for k in 60:
			var c := Game.make_car()
			if Data.MODELS[c.model].level > Game.PLANS[i].top:
				continue
			var g := Game.estimate(c.model, c.year, c.km, c)
			var v: float = Game.known_value(c) if i == 2 else Game.stock_value(c)
			ok = ok and v >= g[0] - 1000 and v <= g[1] + 1000
		check(ok, "tahmin gerçek değeri kapsar")
	check(width[0] > width[1] and width[1] > width[2], "pahalı paket daha az yanılır")
	check(Game.bargains().all(func(c): return c.ask < Game.known_value(c)), "kelepirler gerçekten ucuz: %d" % Game.bargains().size())
	# Hikâye: bölümler seviyeyle, günde bir.
	Game.new_game()
	check(Story.due() == -1, "hikâye seviye 1'de başlamaz")
	Game.s.xp = Game.xp_for(30)
	var read := 0
	for i in 12:
		if Story.due() >= 0:
			check(Story.finish(Story.due(), i % 2) != "" and Story.due() == -1, "bölüm: " + Story.CHAPTERS[read][1])
			read += 1
		Game.s.day += 1
	check(read == Story.CHAPTERS.size() and Story.half_price() and Game.plan_fee(2) == Game.PLANS[2].fee / 2, "hikâye biter, üyelik yarı fiyat")
	for p in Game.PLANS:
		check(Story.CHAPTERS.any(func(q): return q[0] == p.level), "paketin hikâyesi var: " + p.name)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Game.s))
	d.erase("fiyat")
	d.erase("story")
	Game._open(d)
	check(not Game.member() and Game.s.story.at == 0, "eski kayıt açılır")

## Düğün, ortak ev, çocuk.
func _aile() -> void:
	print("  -- düğün, ev, çocuk")
	for her in [false, true]:
		Game.rng.seed = 21
		Game.new_game()
		Game.s.cash = 3000000
		Game.s.xp = Game.xp_for(8)
		if her:
			Soz.pick("ortulu")
		var l: Dictionary = Bonds.love()
		var a: Dictionary = Aile.data()
		check(Aile.plan(0) == "yok" and not Aile.can_child() and not Aile.breakfast_on(), "nişansız düğün yok")
		l.met = true
		l.ring = true
		l.engaged = true
		l.pts = 90
		var cash: int = Game.s.cash
		check(Aile.plan(1) == "ok" and Game.s.cash == cash - Aile.TIERS[1].cost and Aile.plan(0) == "yok", "salon tutulur, iki kere tutulmaz")
		check(Aile.marry() == 0, "günü gelmeden evlenilmez")
		for i in Aile.WAIT + 1:
			Game.next_day()
		check(Aile.planned() and a.wed == Game.s.day + 1, "düğüne gitmeyince yarına ertelenir")
		while not Aile.today():
			Game.next_day()
		Game.s.time = 700.0
		check(not Aile.hall_open() and not Aile.dressed(), "salon 13:00'te açılır")
		Game.s.time = 800.0
		var c := Game.make_car("sahin")
		Game.s.garage = [c]
		check(Aile.decorate(c) and Aile.is_bridal(c), "gelin arabası süslenir")
		Aile.fetch()
		check(Aile.dressed() and Bonds.with_me() and Aile.hall_open(), "birlikte çıkılır")
		cash = Game.s.cash
		var got := Aile.marry()
		check(got > 0 and got < Aile.TIERS[1].cost and Game.s.cash == cash + got and Aile.married() and Aile.marry() == 0, "takı masrafı aşmaz: %d" % got)
		# Ev
		Game.next_day()
		check(Aile.breakfast_on() and Aile.breakfast() and not Aile.breakfast(), "günde bir kahvaltı")
		check(Aile.flowers() and not Aile.flowers(), "günde bir çiçek")
		check(Aile.can_talk(), "sohbet")
		Aile.talked(5)
		check(not Aile.can_talk(), "günde bir sohbet")
		var asked := false
		for i in 12:
			Aile.visited()
			if a.bread_day == Game.s.day:
				Game.s.time = 1000.0
				Aile.step()
				asked = true
				check(a.bread == "istedi" and not Aile.give_bread() and Aile.buy_bread() and Aile.give_bread() and a.bread == "", "ekmek istenir, alınır, verilir")
				break
			Game.next_day()
		check(asked, "ekmek isteyen gün gelir")
		while Aile.days() < Aile.MONTH:
			Game.next_day()
			Aile.visited()
		check(Aile.anniversary() and Aile.celebrate() and not Aile.anniversary(), "yıl dönümü kutlanır")
		while Aile.days() < Aile.MONTH * 2 + 1:
			Game.next_day()
			Aile.visited()
		check(a.sulk == "yil" and not Aile.can_talk() and not Aile.breakfast_on() and Aile.make_up() and a.sulk == "", "unutulan yıl dönümü küstürür, gönlü alınır")
		cash = Game.s.cash
		check(Aile.buy_home() and not Aile.buy_home() and Game.s.cash == cash - Aile.PRICE, "ev bir kere alınır")
		# Çocuk
		l.pts = 90
		check(Aile.can_child() and Aile.want_child() and not Aile.can_child(), "çocuk istenir")
		var b: Dictionary = Aile.baby()
		for i in 12:
			Game.next_day()
			Aile.visited()
		check(b.state == "bebek" and b.kim in ["kiz", "oglan"], "bebek gelir: " + b.state)
		check(not Aile.child_name("  ") and Aile.child_name(" Ali\nCan ") and b.name == "Ali Can", "adı konur")
		check(Aile.play() and not Aile.play(), "günde bir oyun")
		for i in Aile.GROW + 1:
			Game.next_day()
			Aile.visited()
		check(Aile.has_kid(), "büyür")
		var came := false
		for i in 15:
			Game.next_day()
			Aile.visited()
			Game.s.time = 960.0
			if Aile.kid_here():
				came = true
				c = Game.make_car("toros")
				c.defects = ["dirt", "lamp"]
				c.known = ["dirt"]
				Game.s.garage = [c]
				check(Aile.kid_help() == c and c.defects == ["lamp"] and c.known.is_empty() and Aile.kid_help().is_empty(), "garajda bir arabayı yıkar")
				check(Aile.pocket() and not Aile.pocket(), "günde bir harçlık")
				break
		check(came, "okuldan sonra garaja uğrar")
		if her:
			check(Soz.k(Aile.KID[0]).begins_with("Anne,") and l.name == "Emre", "kadın oyuncuya anne der, eşi Emre")
		Game.s = JSON.parse_string(JSON.stringify(Game.s))
		check(Aile.married() and Aile.baby().name == "Ali Can", "kayda yazılır")
	Game.new_game()

func _bonds() -> void:
	print("  -- kuaför, sevgili, Züleyha Sare")
	Game.rng.seed = 14
	Game.new_game()
	Game.s.cash = 500000
	var l: Dictionary = Game.s.love
	for i in 4:
		Game.next_day()
	check(not l.met and l.state == "" and not Bonds.at_salon(), "tanışmadan mesaj gelmez")
	Game.s.time = 800.0
	Bonds.meet()
	check(Bonds.at_salon() and l.pts == 0, "tanışınca kuaförde bekler")
	Game.s.time = 1210.0
	check(not Bonds.at_salon(), "kuaför akşam kapanır")
	Game.s.time = 800.0
	var cash: int = Game.s.cash
	check(Bonds.pay_hair() and not Bonds.pay_hair() and Game.s.cash == cash - Bonds.HAIR, "kuaför bir kere ödenir")
	Bonds.pick_up()
	check(Bonds.with_me() and not Bonds.glowing(), "yanında")
	Bonds.answer(5)
	Bonds.date_done("sahil")
	var p: int = l.pts
	Bonds.date_done("sahil")
	check(l.pts == p and Bonds.glowing(), "aynı yer iki kere saymaz, keyif gelir")
	check(Bonds.flower() and not Bonds.flower(), "günde bir çiçek")
	Game.next_day()
	check(not Bonds.with_me(), "gece evine döner")
	var n := 0
	while l.state != "kuafor" and n < 6:
		Game.next_day()
		n += 1
	check(l.state == "kuafor" and Game.s.chats.any(func(q): return q.who == l.name and q.car == -1), "birkaç günde bir mesaj atar")
	p = l.pts
	Game.next_day()
	check(l.pts == p - 1 and l.state != "kuafor", "almazsan az kırılır")
	check(not Bonds.buy_ring() and not Bonds.propose(), "yüzük için erken")
	l.pts = 72
	check(Bonds.love_step() == 3 and Bonds.buy_ring() and Bonds.propose() and Bonds.love_title() == "Nişanlısınız", "yüzük ve nişan")
	check(Bonds.rename("  Ayşe\nNur  ") and l.name == "Ayşe Nur" and not Bonds.rename("  "), "adı değişir")
	# Her soru sorulur, her cevabın karşılığı vardır.
	for list in [Bonds.TALKS, Bonds.CHATS]:
		var q := {"asked": []}
		var seen := {}
		for i in list.size():
			seen[Bonds.ask(q, list)] = true
		check(seen.size() == list.size() and list.all(func(x): return x[1].size() == 3 and x[1].all(func(a): return a.size() == 3)), "%d konuşma tekrarsız" % list.size())
	# Buluşmaya hep gidince kaç günde ciddileşir?
	Game.new_game()
	Game.s.cash = 900000
	l = Game.s.love
	Bonds.meet()
	var d0: int = Game.s.day
	while Bonds.love_step() < 3 and Game.s.day < d0 + 90:
		Game.s.time = 800.0
		if Bonds.at_salon():
			Bonds.pick_up()
			for at in Bonds.SPOTS:
				for i in 2:
					Bonds.answer(3)
				Bonds.date_done(at)
			Bonds.flower()
		Game.next_day()
	check(Game.s.day - d0 >= 10 and Game.s.day - d0 <= 30, "ciddi ilişki %d günde" % (Game.s.day - d0))
	# Züleyha Sare
	var k: Dictionary = Game.s.cafe
	check(k.deal.is_empty() and Bonds.cafe_step() == 0, "müşteriye araba söylenmez")
	cash = Game.s.cash
	check(Bonds.order(0) and Bonds.order(1) and k.pts == 1 and Game.s.cash == cash - 160, "günde bir ikram sayılır")
	check(Bonds.can_chat(), "sohbet")
	Bonds.chatted(5)
	check(not Bonds.can_chat() and k.pts == 4, "günde bir sohbet")
	k.pts = 12
	n = 0
	while k.deal.is_empty() and n < 9:
		Game.next_day()
		n += 1
	check(not k.deal.is_empty() and Game.s.chats.any(func(q): return q.who == "Züleyha Sare"), "tanıdığa %d günde araba haberi" % n)
	var worth := []
	for step in [12, 35, 70]:
		k.pts = step
		var sum := 0.0
		for i in 60:
			Game.s.cash = 200000 + i * 90000
			Bonds.make_deal()
			var c: Dictionary = k.deal.c
			sum += c.ask / Game.real_value(c)
			if c.ask >= Game.real_value(c) * 0.93 or not c.model in Bonds.LUX or i > 5 and c.ask > Game.s.cash * 1.3 or step >= 35 and c.known.size() != c.defects.size():
				check(false, "fırsat bozuk: %s %d" % [c.model, c.ask])
		worth.append(sum / 60)
	check(worth[0] > worth[1] and worth[1] > worth[2] and worth[2] > 0.75, "dostluk ucuzlatır: %.2f %.2f %.2f" % worth)
	Game.s.garage = []
	Game.s.cash = k.deal.c.ask - 1
	check(Bonds.deal_buy() == "cash" and not k.deal.is_empty(), "para yetmezse durur")
	Game.s.cash = k.deal.c.ask + 5
	var deal_c: Dictionary = k.deal.c
	check(Bonds.deal_buy() == "ok" and Game.s.cash == 5 and Game.s.garage == [deal_c] and k.deal.is_empty() and Bonds.deal_buy() == "yok", "araba alınır")
	Bonds.make_deal()
	k.deal.until = Game.s.day
	Game.next_day()
	check(k.deal.is_empty(), "beklemeyen fırsat gider")
	Bonds.make_deal()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Game.s))
	Game._open(d.duplicate(true))
	check(Game.s.cafe.deal.c.id is int and Game.s.love.met, "kayıttan döner")
	d.erase("love")
	d.erase("cafe")
	Game._open(d)
	Game.commit()
	check(not Game.s.love.met and Game.s.cafe.deal.is_empty(), "eski kayıtta tanışma baştan")

func _rules() -> void:
	_worth()
	_member()
	_bonds()
	_aile()
	_manage()
	_people()
	print("  -- 0.8 kuralları")
	Game.rng.seed = 11
	Game.new_game()
	var seen := {}
	for l in range(1, 36):
		check(not Game.unlocks(l).is_empty(), "seviye %d: %s" % [l, ", ".join(Game.unlocks(l).map(func(q): return q[1]))])
	Game.s.xp = Game.xp_for(35) + 99999
	check(Game.level() == 35 and Game.level_progress() == 1.0 and _grown() == 7 and Game.listings() == 10, "en son seviye 35")
	Game.s.xp = 0
	check(Game.level() == 1 and Data.MODELS.keys().filter(func(k): return Data.MODELS[k].level == 1 and not Data.MODELS[k].has("pack")).size() == 1, "başta tek model")
	for i in 40:
		seen[Game.make_car().model] = true
	check(seen.size() == 1, "kapalı araba ilana düşmez")
	# Saatler
	Game.s.time = 540.0
	check(Game.open("parts") and not Game.open("scrap") and Game.awake_ok(), "sabah dokuz: parçacı açık, hurdacı kapalı")
	Game.s.time = 700.0
	check(Game.open("scrap"), "hurdacı onda açılır")
	Game.s.time = 1000.0
	check(not Game.open("scrap") and Game.night() == 0.0, "hurdacı dörtte kapanır")
	Game.s.time = 1300.0
	check(Game.night() == 1.0 and not Game.open("bank"), "gece banka kapalı")
	# Gece mesaj gelmez
	var c := Game.make_car()
	Game.s.garage = [c]
	Game.list_car(c, int(Game.known_value(c) * 0.8), true)
	Game.tick(250)
	check(Game.s.chats.is_empty(), "gece kimse yazmaz")
	# Mezat ilk seviyelerde yok
	Game.next_day(); Game.next_day()
	check(Game.auction_in() == 0 and Game.s.lots.is_empty(), "ilk seviyelerde mezat yok")
	# Banka
	Game.s.xp = Game.xp_for(3)
	var a := Game.bank_limit()
	Game.s.xp = Game.xp_for(20)
	check(Game.bank_limit() > a * 8 and a > 50000, "kredi seviyeyle büyür: %s, %s" % [Data.money(a), Data.money(Game.bank_limit())])
	Game.s.cash = 1000000
	check(Game.take_loan(700000, 14) and not Game.take_loan(1000, 7) and Game.s.loan.left > 700000, "kredi faizli, tek kredi")
	var d0: int = Game.s.loan.left
	Game.next_day()
	check(Game.s.loan.left == d0 - Game.s.loan.daily, "her gün taksit")
	Game.s.cash = -100000
	Game.s.garage = [Game.make_car()]
	Game.next_day(); Game.next_day()
	Game.next_day()
	check(Game.s.garage.is_empty(), "üç taksit ödenmezse banka arabayı alır")
	Game.s.cash = 5000000
	check(Game.close_loan() and Game.s.loan.is_empty(), "kredi erken kapanır")
	# Kitler ve aletler
	check(Game.buy_item("far_kit") == "ok" and Game.use_kit("far_kit") and Game.use_kit("far_kit") and Game.use_kit("far_kit") and not Game.use_kit("far_kit"), "far kiti üç kullanımlık")
	check(Game.missing("lamp") == "anahtar" and Game.buy_item("tamir_kit") == "ok" and Game.missing("lamp") == "" and Game.missing("engine") == "usta", "tamir çantası küçük işe yeter, motoru yalnız usta indirir")
	_tamir()
	# Motorlar
	c = {"model": "karayel", "defects": ["oil"], "known": ["oil"], "mods": {}, "year": 2005, "km": 100000, "spent": 0, "color": "Beyaz", "plate": "34 A 1", "id": 5}
	var f0 := Game.figures(c)
	check(Game.set_engine(c, "v6") == "ok" and Game.power(c) == 330 and c.defects.is_empty(), "V6 takılır, eski motorun derdi biter")
	check(Game.figures(c)[0] < f0[0] and Game.figures(c)[1] > f0[1], "V6 hızlandırır: 0-100 %.1f -> %.1f, son hız %d -> %d" % [f0[0], Game.figures(c)[0], f0[1], Game.figures(c)[1]])
	check(Game.set_engine(c, "v12") != "ok" and not "v12" in Game.engines_for({"model": "cekirge"}), "V12 küçük arabaya sığmaz")
	check(Game.set_exhaust(c, "titan") == "ok" and Game.power(c) > 330, "egzoz takılır")
	# Görünüm
	var look := Game.look_of(c)
	look.color = "Mor"; look.skin = "alev"; look.num = 34
	check(Game.look_cost(c, look, true) < Game.look_cost(c, look) and Game.set_look(c, look) and c.skin == "alev" and c.color == "Mor", "sticker ve boya")
	check(Game.set_plate(c, "sari", "34 KRAL 34") and c.plate == "34 KRAL 34", "özel plaka")
	# Yarış: orijinal araba yenilir, güçlenen yener.
	for k in ["poyraz", "firtina", "lodos"]:
		var x := {"model": k, "defects": [], "known": [], "mods": {}, "year": 2000, "km": 90000, "id": 9, "color": "Beyaz"}
		var hard := true
		var fair := true
		for kind in Data.RACES:
			hard = hard and Game.make_rival(x, kind).time < Game.quarter(x)
		var y := x.duplicate(true)
		y["engine"] = Game.engines_for(y)[-1]
		y.mods = {"turbo": 1, "ecu": 1, "tires": 2}
		for kind in Data.RACES:
			fair = fair and Game.make_rival(y, kind).time > Game.quarter(y)
		check(hard and fair, "%s: orijinal %.1f sn yenilir, güçlü %.1f sn yener (rakip %.1f)" % [k, Game.quarter(x), Game.quarter(y), Game.make_rival(y, "bet").time])
	c.defects = ["heavy"]
	Game.s.garage = [c]
	check(Game.race_block(c, "pink") != "" and Game.race_block(c, "fun") == "", "pert araba ruhsatına giremez")
	c.defects = []
	var r := Game.make_rival(c, "pink")
	Game.finish_race(c, r, "pink", 0, true)
	check(Game.s.garage.size() == 2, "ruhsatına kazanınca araba senin")
	Game.finish_race(c, r, "pink", 0, false)
	check(Game.s.garage.size() == 1 and not c in Game.s.garage, "kaybedince araban gider")
	# Hurdacı
	check(Game.s.wrecks.size() == 2 and Game.s.wrecks.all(func(w): return "heavy" in w.defects), "hurdacıda iki pert araba")
	var n: int = Game.s.garage.size()
	Game.s.xp = Game.xp_for(20)
	check(Game.buy_wreck(Game.s.wrecks[0]) == "ok" and Game.s.garage.size() == n + 1, "pert araba alınır")
	Game.scrap(Game.s.garage[-1])
	check(Game.s.garage.size() == n, "araba hurdaya verilir")

## Ekonomi dengesi: iki farklı oyuncu 40 gün oynar. Dikkatli olan bakar, sorar, tamir eder, alet alır; öteki ilk fiyata alıp satar.
func _simulate(label: String, careful: bool, mid := false) -> void:
	var ends := []
	var lv := 0.0
	var loans := 0
	var track := {}
	const N := 40
	var deals := [0, 0, 0, 0]
	var paid := 0.0
	for run in N:
		Game.rng.seed = 1000 + run
		Game.new_game()
		for day in 40:
			for c in Game.s.market.duplicate():
				if Game.s.garage.size() >= Game.slots() or c.ask * 0.9 > Game.s.cash:
					continue
				if careful:
					# Orta oyuncu üç yere bakar, şasi sorgulatmaz, kâr payını az bırakır.
					for sp in (["engine", "exhaust", "wheels"] if mid else ["engine", "exhaust", "under", "seat", "obd", "hood", "door", "wheels"]):
						Game.inspect(c, sp)
					if not mid:
						Game.query(c, "hepsi")
					for d in c.known:
						Game.argue(c, d)
					var limit: float = Game.known_value(c) * (0.97 if mid else 0.92)
					for t in 3:
						var want: int = int(minf(limit, (c.counter if c.counter > 0 else c.ask * 0.85)))
						if Game.offer(c, want) != "counter" or c.counter > limit:
							break
				else:
					Game.offer(c, c.ask)
			if careful:
				for id in Data.ITEMS:
					if not Game.has(id) and Data.ITEMS[id].price < Game.s.cash * 0.2:
						Game.buy_item(id)
			for c in Game.s.garage.duplicate():
				if c.listed == 0:
					if careful:
						if not c.get("mastered", false):
							Game.checkup(c)
						for d in c.known.duplicate():
							if d == "dirt" or d == "fog" and Game.has("far_kit") or d == "rims" and Game.has("jant_kit"):
								Game.clean(c, d)
							elif Data.DEFECTS[d].fix > 0 and Data.DEFECTS[d].fix < Data.DEFECTS[d].loss * 0.8:
								Game.repair(c, d)
					Game.list_car(c, int(Game.known_value(c) * 1.06), careful)
				var b := _talk(c, careful)
				if not b.is_empty():
					var p := Game.sell(c, b)
					deals[0] += 1
					paid += c.paid + c.spent
					deals[1] += int(p < 0)
					deals[2 + int(p < 0)] += p
			Game.next_day()
			if day in [9, 19, 29, 39]:
				track.get_or_add(day + 1, []).append([Game.level(), Game.s.cash + Game.s.garage.reduce(func(x, c): return x + c.paid, 0)])
		loans += int(Game.s.debt > 0)
		ends.append(Game.s.cash - Game.s.debt + Game.s.garage.reduce(func(x, c): return x + c.paid, 0))
		lv += Game.level()
	ends.sort()
	for k in track:
		var l: Array = track[k].map(func(q): return q[1])
		l.sort()
		print("    %d. gün: seviye %.1f, varlık %s" % [k, track[k].reduce(func(x, q): return x + q[0], 0.0) / N, Data.money(l[N / 2])])
	var gain: float = 100.0 * (deals[2] + deals[3]) / maxf(paid, 1)
	print("    araba başına ortalama yüzde %.1f, %.1f satış" % [gain, deals[0] / float(N)])
	print("    satışların yüzde %d'i zararına, ortalama kâr %s, ortalama zarar %s" % [100 * deals[1] / maxi(deals[0], 1), Data.money(deals[2] / maxi(deals[0] - deals[1], 1)), Data.money(deals[3] / maxi(deals[1], 1))])
	print("  %s oyuncu, 40 gün: ortanca varlık %s, en kötü %s, en iyi %s, seviye %.1f, borçlu %d/%d" % [label, Data.money(ends[N / 2]), Data.money(ends[0]), Data.money(ends[-1]), lv / N, loans, N])
	if mid:
		var bad: float = 100.0 * deals[1] / maxi(deals[0], 1)
		check(gain > 4 and gain < 11 and bad > 20 and bad < 42, "orta oyuncu az kazanır, her üç satıştan biri zarar: yüzde %.1f, yüzde %d zararına" % [gain, bad])
		check(loans <= N / 4, "orta oyuncu batmaz")
	elif careful:
		check(gain < 20, "dikkatli oyuncu bile çok kazanmaz")
	if careful:
		check(ends[N / 2] > Game.START_CASH * 2 and lv / N > 5 and lv / N < 22, "dikkatli oyuncu yavaş yavaş kazanır")
	else:
		check(ends[N / 2] < Game.START_CASH * 1.6, "dikkatsiz oyuncu kolay kazanamaz")

## Mahalle: her satıcının yeri boş, her yere yol var, kaldırıma çıkılır.
func _town() -> void:
	var w := World.new()
	add_child(w)
	w.town()
	for i in World.PARK.size():
		var q := City.spot(i)
		var ok := true
		for x in [-2.3, 0.0, 2.3]:
			for z in [-0.8, 0.8]:
				var p: Vector3 = q.pos + Vector3(x, 0, z).rotated(Vector3.UP, q.angle)
				ok = ok and not w.blocked(p) and w.ground(p) < 0.1
		var man := w.city.man_spot(q)
		check(ok and not w.blocked(man, 0.3) and w.ground(man) > 0.1, "satıcı yeri uygun: " + q.name)
		check(w.route(w.town_pos(World.GARAGE.x, World.GARAGE.y), q.pos).size() > 2, "yol tarifi var: " + q.name)
	for i in 1500:
		w.city.step(0.05, Vector3(1000, 0, 0))
	check(w.city.traffic.all(func(a): return w.ground(a.pos) < 0.1 and not w.blocked(a.pos)), "trafik asfalttan çıkmaz")
	check(w.city.walkers.all(func(a): return w.inside(a.pos)), "yayalar mahallede kalır")
	w.queue_free()

func _run(c: Dictionary, secs: float, gas: float, brake: float, wheel: float, p: CarPhysics = null) -> CarPhysics:
	if p == null:
		p = CarPhysics.new().setup(c)
	for i in int(secs * 120):
		p.step(1.0 / 120, gas, brake, wheel)
	return p

## Çok nadir arabalar sıradan yoldan gelmez; Kartalkaya önceden duyurulan Büyük Mezat'ta çıkar.
func _rare4() -> void:
	Game.new_game()
	Game.s.xp = Game.xp_for(35)
	var seen := {}
	for i in 300:
		seen[Game.make_car().model] = true
		seen[Satici.rare().model] = true
	check(not seen.keys().any(func(k): return Data.MODELS[k].has("nadide")), "nadide araba ilana düşmez")
	var told := 0
	var days := []
	for i in 130:
		var news := []
		Game.s.day += 1
		Game._grand(news)
		Game._make_lots()
		told += news.filter(func(t): return "üç gün sonra" in t).size()
		var big: Array = Game.s.lots.filter(func(l): return l.car.get("model", "") == "kartalkaya")
		if not big.is_empty():
			days.append(int(Game.s.day))
			check(big.size() == 1 and big[0].car.defects == ["dirt"] and big[0].rivals.all(func(q): return q.max > 2000000), "Büyük Mezat'ta tek Kartalkaya, rakipler paralı")
		check(big.is_empty() == (Game.grand_in() != 0), "yalnız duyurulan gün çıkar")
	check(days.size() in [3, 4, 5] and told >= days.size(), "ayda bir kadar: %s" % str(days))
	Game.s.xp = 0
	Game.s.erase("buyuk")
	Game._grand([])
	check(not Game.s.has("buyuk"), "seviyesi yetmeyene Büyük Mezat yok")

## Her arabanın motoru ve kornası kendine ait bir kayıttır.
func _sounds() -> void:
	var seen := {}
	for k in Data.MODELS:
		for f in ["motor/m_%s_0" % k, "motor/m_%s_1" % k, "motor/m_%s_2" % k, "korna/%s" % k]:
			var w: AudioStreamWAV = load("res://audio/%s.wav" % f)
			check(w != null and not seen.has(hash(w.data)), "kendi sesi: " + f)
			if w:
				seen[hash(w.data)] = true
	var start := Data.MODELS.keys().map(func(k): return snappedf(Voice.trait_of(k).start, 0.001))
	check(start.max() - start.min() > 0.25, "marş sesleri farklı")

## Her parça gerçekte ne yapıyorsa onu yapar; karttaki sayı sürüşteki sayıdır.
func _parts() -> void:
	Store.owned = ["motor", "yukseltme", "govde"]
	var car := func(q: Dictionary) -> Dictionary: return {"model": "poyraz", "defects": [], "mods": {}}.merged(q, true)
	var stop := func(c: Dictionary, times: int) -> float:
		var p: CarPhysics = CarPhysics.new().setup(c)
		p.sel = 1
		var d := 0.0
		for k in times:
			p.set_velocity(Vector2(cos(p.angle), -sin(p.angle)) * 27.78)
			p._foot = 0.0
			p.gear = 3
			var from := p.pos
			for i in 1800:
				p.step(1.0 / 90, 0, 1, 0)
				if p.vx < 0.1:
					break
			d = from.distance_to(p.pos)
		return d
	var turn := func(c: Dictionary) -> float:
		var p: CarPhysics = CarPhysics.new().setup(c)
		p.set_velocity(Vector2(cos(p.angle), -sin(p.angle)) * 19.0)
		var m := 0.0
		for i in 270:
			p.step(1.0 / 90, 0.35, 0, 1)
			m += absf(p.ay) / 9.81 / 180.0 if i >= 90 else 0.0
		return m
	var bare: Dictionary = car.call({})
	var cold: float = stop.call(bare, 1)
	var hot: float = stop.call(bare, 6)
	var big: Dictionary = car.call({"mods": {"brakes": 2}})
	check(hot > cold + 6 and stop.call(big, 1) < cold - 0.6 and stop.call(big, 6) < cold + 1, "fabrika freni ısınınca gevşer (%.0f → %.0f m), büyük fren gevşemez (%.0f m)" % [cold, hot, stop.call(big, 6)])
	check(stop.call(car.call({"engine": "v8"}), 6) > stop.call(car.call({"engine": "v8", "mods": {"brakes": 2}}), 6) + 5, "büyük motora büyük fren lazım")
	for q in [{"mods": {"susp": 1}}, {"mods": {"susp": 2}}, {"ozel": {"susp": "ozel"}}, {"mods": {"tires": 1}}, {"tread": "genis"}, {"ride": "yer"}]:
		check(turn.call(car.call(q)) > turn.call(bare) * 1.008, "virajda daha iyi tutar: %s" % q)
	check(turn.call(car.call({"tread": "arazi"})) < turn.call(bare) * 0.95 and stop.call(car.call({"tread": "arazi"}), 1) > cold + 3, "arazi lastiği asfaltta tutunamaz")
	for q in [{}, {"mods": {"brakes": 1}}, {"mods": {"tires": 2}}, {"ozel": {"brakes": "ozel", "tires": "ozel", "susp": "ozel"}}, {"tread": "arazi"}]:
		var h := Game.handling(car.call(q))
		check(absf(h[0] - stop.call(car.call(q), 1)) < 1.5 and absf(h[2] / turn.call(car.call(q)) - 1.0) < 0.1, "karttaki fren ve viraj doğru: %s %.1f m, %.2f g" % [q, h[0], h[2]])
	check(Game.figures(car.call({"tread": "dev"}))[0] > Game.figures(bare)[0] + 0.4, "büyük çap kalkışı ağırlaştırır")
	check(Game.kg(car.call({"engine": "v8"})) > 1030 and Game.kg(bare) == 950, "V8 burna ağırlık bindirir")
	check(Game.power(car.call({"mods": {"ecu": 1}})) < 80 and Game.power({"model": "atmaca", "defects": [], "mods": {"ecu": 1}}) > 230, "yazılım turbolu motorda çok, ötekinde az kazandırır")
	# Görünüm: iki renk ve dövme
	var c: Dictionary = car.call({"color": "Beyaz", "year": 2000, "km": 90000, "id": 3, "known": [], "spent": 0, "plate": "34 A 1"})
	Game.s.cash = 1000000
	var v := Game.clean_value(c)
	var look: Dictionary = Game.look_of(c)
	look.merge({"iki": "tavan", "iki_renk": "Siyah", "dov": "kurt", "dov_yer": "yankaput"}, true)
	check(Game.look_cost(c, look) > 2000 and Game.set_look(c, look) and c.iki == "tavan" and c.dov == "kurt" and Game.clean_value(c) > v and Game.look_cost(c, Game.look_of(c)) == 0, "iki renkli boya ve dövme yapılır, değere girer")
	look = Game.look_of(c)
	look.dov = "yok"
	check(Game.look_cost(c, look) > 0 and Boya.safe({"iki": "x", "dov": 5, "dov_renk": "Siyah"}) == {"dov_renk": "Siyah"}, "dövme sildirmek de ücretli, arkadaştan gelen uydurma görünüş atılır")
	check(Boya.OLCU.keys().all(func(k): return Data.MODELS.has(k)) and Data.MODELS.keys().all(func(k): return Boya.OLCU.has(k)) and Boya.DOVME.size() == Boya.DOVME_AD.size(), "her arabanın boya ölçüsü var")
	check(not Boya.shown(Data.SKINS, "yok").has("ejder") and Boya.shown(Data.SKINS, "ejder").has("ejder"), "eski desen listede yok, üstünde olan arabada durur")
	Store.owned = []

func _physics() -> void:
	# Motorun manası olsun: güçsüz araba belirgin yavaş, motor takınca belirgin hızlı.
	var slow := Game.quarter({"model": "poyraz", "defects": [], "mods": {}})
	var swap := Game.quarter({"model": "poyraz", "defects": [], "mods": {}, "engine": "i4t"})
	var fast := Game.quarter({"model": "kasirga", "defects": [], "mods": {}})
	check(swap < slow * 0.85 and fast < slow * 0.75, "motor ve araba farkı hissedilir: poyraz %.1f, motorlu %.1f, kasırga %.1f sn" % [slow, swap, fast])
	for k in Data.MODELS:
		var c := {"model": k, "defects": [], "mods": {}}
		var p := CarPhysics.new().setup(c)
		var t := 0.0
		while p.kmh() < 100 and t < 60:
			p.step(1.0 / 120, 1, 0, 0)
			t += 1.0 / 120
		_run(c, 60, 1, 0, 0, p)
		var top := p.kmh()
		var from := p.pos
		p.set_velocity(Vector2(cos(p.angle), -sin(p.angle)) * 100 / 3.6)
		var u := 0.0
		while p.vx > 0.1 and u < 20:
			p.step(1.0 / 120, 0, 1, 0)
			u += 1.0 / 120
		var dist := from.distance_to(p.pos)
		# Tam gaz ve tam direksiyon: savrulup takla atmamalı, yanal ivme lastiği aşmamalı.
		p = _run(c, 6, 1, 0, 0)
		_run(c, 5, 0.6, 0, 1, p)
		print("  %-8s 0-100 %5.1f sn, son hız %3d km/s, 100-0 %3d m, virajda %.2f g" % [k, t, top, dist, absf(p.ay) / 9.81])
		check(t > 3 and t < 45 and top > 95 and top < 330 and dist > 30 and dist < 70 and is_finite(p.ay) and absf(p.ay) < maxf(11.0, p.mu * 1.05 * 9.81) and p.slide < 0.35, k + " gerçekçi sınırlarda")
	_parts()
	var a := {"model": "poyraz", "defects": [], "mods": {}}
	var b := {"model": "poyraz", "defects": [], "exhaust": "cift", "engine": "i4t", "mods": {"turbo": 2, "tires": 2}}
	check(_run(b, 8, 1, 0, 0).kmh() > _run(a, 8, 1, 0, 0).kmh() + 15, "modifiyeli araba belirgin hızlı")
	# Arızalar sürüşü etkiler.
	var broken := func(d: Array, id := 4) -> Dictionary: return {"id": id, "model": "poyraz", "defects": d, "mods": {}}
	for id in [4, 6]:
		var g := _run(broken.call(["gearbox"], id), 25, 1, 0, 0)
		check(g.gear == g.cap and g.cap < 4 and g.grind > 2 and g.kmh() < 125, "şanzıman arızalı: %d. vitesten yukarı çıkmaz, %d km/s" % [g.cap + 1, g.kmh()])
	var far := func(d: Array) -> float:
		var q := _run(broken.call(d), 12, 1, 0, 0)
		q.set_velocity(Vector2(cos(q.angle), -sin(q.angle)) * 80 / 3.6)
		var from := q.pos
		while q.vx > 0.1:
			q.step(1.0 / 120, 0, 0.7, 0)
		return from.distance_to(q.pos)
	check(far.call(["brakes"]) > far.call([]) * 1.5, "balata bitik: 80'den %d m yerine %d m'de durur" % [far.call([]), far.call(["brakes"])])
	var straight := absf(_run(a, 8, 0.6, 0, 0).pos.y)
	var drift := absf(_run(broken.call(["tires"]), 8, 0.6, 0, 0).pos.y)
	check(straight < 0.01 and drift > 2 and drift < 40, "kabak lastik çeker: 8 sn'de %.1f m" % drift)
	check(_run(broken.call(["tires"], 5), 8, 0.6, 0, 0).pos.y * _run(broken.call(["tires"], 4), 8, 0.6, 0, 0).pos.y < 0, "kimi araba sağa, kimi sola çeker")
	var hot := _run(broken.call(["gasket"]), 60, 1, 0, 0)
	check(hot.hot > 0.75 and hot.kmh() < _run(a, 60, 1, 0, 0).kmh() - 20, "conta yanık: hararet yapar, çekişi düşer")
	_run({}, 60, 0, 0, 0, hot)
	check(hot.hot < 0.5, "durunca soğur")
	check(_run(broken.call(["electric"]), 12, 1, 0, 0).kmh() < _run(a, 12, 1, 0, 0).kmh() - 1, "beyin arızası motoru tekletir")
	check(_run(a, 4, 0, 1, 0).vx < -2, "fren basılı kalınca geri gider")
	check(_run(a, 3, 0.5, 0, 1).angle < -0.3, "sağ direksiyon sağa döner")
	# Çim ve toprak: az tutar, yavaşlatır; arazi lastiği farkı kapatır.
	var field := func(c: Dictionary, soft: float, edge: float, secs: float, gas: float, wheel: float) -> CarPhysics:
		var q := CarPhysics.new().setup(c)
		q.soft = soft
		q.edge = edge
		return _run({}, secs, gas, 0, wheel, q)
	var halt := func(c: Dictionary, soft: float) -> float:
		var q := CarPhysics.new().setup(c)
		q.soft = soft
		q.vx = 70 / 3.6
		var n := 0
		while q.vx > 0.1 and n < 3000:
			q.step(1.0 / 120, 0, 0.9, 0)
			n += 1
		return q.pos.length()
	var off: Dictionary = a.duplicate(true)
	off.merge({"tread": "arazi", "ride": "yuksek"}, true)
	var road_v: float = field.call(a, 0.0, 0.0, 20, 1, 0).kmh()
	var grass_v: float = field.call(a, 1.0, 0.0, 20, 1, 0).kmh()
	check(grass_v < road_v * 0.8 and grass_v > 35, "çimde yavaşlar ama saplanmaz: %d yerine %d km/s" % [road_v, grass_v])
	check(field.call(off, 1.0, 0.0, 20, 1, 0).kmh() > grass_v + 8, "arazi lastiği çimde daha hızlı: %d km/s" % field.call(off, 1.0, 0.0, 20, 1, 0).kmh())
	check(halt.call(a, 1.0) > halt.call(a, 0.0) * 1.2, "çimde geç durur: %d yerine %d m" % [halt.call(a, 0.0), halt.call(a, 1.0)])
	var turn := func(soft: float) -> float:
		var q := CarPhysics.new().setup(a)
		q.soft = soft
		q.vx = 60 / 3.6
		_run({}, 1.5, 0.3, 0, 1, q)
		return absf(q.angle)
	check(turn.call(1.0) < turn.call(0.0) * 0.85, "çimde daha az döner: %d yerine %d derece" % [rad_to_deg(turn.call(0.0)), rad_to_deg(turn.call(1.0))])
	check(field.call(a, 0.5, 1.0, 6, 0.6, 0).angle < -0.02 and field.call(a, 0.5, -1.0, 6, 0.6, 0).angle > 0.02, "tek yanı çime inen araba o yana çeker")
	var again: CarPhysics = field.call(a, 1.0, 0.0, 3, 1, 0)
	again.soft = 0.0
	_run({}, 0.1, 1, 0, 0, again)
	check(is_equal_approx(again.mu, again.dry), "asfalta çıkınca tutuş geri gelir")
	var plan := World.new()
	plan.read_grid()
	check(not plan.is_soft(_at(World.GARAGE.x, World.GARAGE.y)) and not plan.is_soft(_at(64, 19)), "sokakta çim yok")
	var many := 0
	for i in World.PARK.size():
		many += int(plan.is_soft(City.spot(i).pos))
	check(many == 0 and plan.is_soft(_at(8, 9)), "kır yumuşak, satıcıların durduğu yer sert")
	plan.free()

func _auctions() -> void:
	Game.new_game()
	Game.s.cash = 9000000
	Game.s.xp = Game.xp_for(10)
	check(Game.auction_in() == 2 and Game.s.lots.is_empty(), "mezat günü bekleniyor")
	Game.next_day()
	Game.next_day()
	check(Game.s.lots.size() in [5, 6], "mezat günü 5-6 depo açılır")
	var c: Dictionary = Game.make_car()
	c.mods = {}
	var v0 := Game.clean_value(c)
	check(Game.tune(c, "ecu") == "ok" and Game.power(c) > Data.MODELS[c.model].hp and Game.clean_value(c) > v0, "yazılım gücü ve değeri artırır")
	check(Game.tune(c, "ecu") == "level", "ikinci kademe seviye ister")
	c.fuel = 50
	check(Game.refuel(c) == 1250 and c.fuel == 100, "yarım depo benzin 1.250 TL")
	# Üç ayrı mezat oyuncusu: ölçülü olan kazanmalı, gözü kara olan kaybetmeli.
	for limit in [0.65, 0.78, 1.15]:
		var won := 0
		var n := 0
		var gain := 0.0
		for run in 400:
			Game.rng.seed = 5000 + run
			Game.s.garage = []
			Game.s.cash = 9000000
			Game.s.day = 3
			Game._make_lots()
			for l in Game.s.lots:
				n += 1
				Game.s.garage = []
				var top: float = Game.lot_guess(l)[1] * limit
				var call := 0
				while call < 3:
					if l.leader != "me" and l.price + Game.bid_step(l) <= top and Game.my_bid(l, false):
						call = 0
					call = 0 if not Game.rival_bid(l, call).is_empty() else call + 1
				var v := Game.lot_value(l)
				if not Game.settle(l).is_empty():
					won += 1
					gain += v - l.price
		print("  mezat, sınır %.2f: %d/%d depo aldı, depo başı kazanç %s" % [limit, won, n, Data.money(gain / maxf(1, won))])
		if limit < 0.8:
			check(gain > 0 and won > n * 0.05 and won < n * 0.95, "ölçülü mezatçı kazanır ama hepsini alamaz")
		else:
			check(gain / maxf(1, won) < 60000, "gözü kara mezatçı az kazanır ya da kaybeder")

func bare_car(c: Dictionary) -> Dictionary:
	var x := c.duplicate(true)
	x.erase("ozel")
	return x

## Neon, gardırop, tabela ve usta kartı.
func _style() -> void:
	Game.new_game()
	Store.owned = []
	var c := Game.make_car()
	c.model = "poyraz"
	Game.s.garage = [c]
	Game.s.cash = 100000
	var was := Game.mods_cost(c)
	var q := Game.glow_of(c)
	check(Game.glow_cost(c, q, q) == 0, "aynı ışık bedava")
	q.neon = "mavi"
	q.yazi = "[b]Selam[/b]"
	var cost := Game.glow_cost(c, Game.glow_of(c), q)
	check(cost > 0 and Game.set_glow(c, q) and Game.s.cash == 100000 - cost, "neon parayla")
	check(not "[" in c.yazi, "cam yazısı temizlenir: " + c.yazi)
	check(Game.mods_cost(c) - was == cost, "neon arabanın değerine yazılır")
	q = Game.glow_of(c)
	q.neon_mode = "gokkusagi"
	check(not Game.set_glow(c, q) and c.neon_mode == "sabit", "gökkuşağı paketsiz takılmaz")
	Store.owned = ["vitrin"]
	check(Game.set_glow(c, q), "gökkuşağı paketle takılır")
	Store.owned = []
	q = Game.glow_of(c)
	q.far = "mavi"
	Game.s.cash = 10
	check(not Game.set_glow(c, q) and Game.s.cash == 10 and c.far == "stok", "parasız takılmaz")
	# Gardırop
	Game.s.cash = 500000
	Game.s.xp = Game.xp_for(35)
	var w := Dress.PLAIN.duplicate()
	w.merge({"ust": "Kırmızı", "bas": "sapka", "goz": "gunes", "sirt": true}, true)
	cost = Game.wear_cost(w)
	check(cost > 0 and Game.wear(w) and Game.s.cash == 500000 - cost and Game.wear_cost(w) == 0, "kıyafet bir kere alınır")
	check(Game.wear(Dress.PLAIN.duplicate()) and Game.wear(w) and Game.s.cash == 500000 - cost, "dolaptaki bedava giyilir")
	Game.s.xp = 0
	w.bas = Data.HATS.keys().filter(func(k): return Data.HATS[k].get("level", 1) > 3)[0]
	check(not Game.wear(w), "seviyesi gelmeyen şapka alınmaz")
	# Hazır takımlar ve her giysi: dosyası, rengi, fiyatı var; alınır, bir daha para istemez.
	Game.s.xp = Game.xp_for(35)
	for kim in ["", "kadin", "ortulu"]:
		for t in Data.SETS:
			if t.get("kim", kim) != kim:
				continue
			w = Dress.PLAIN.merged(t.on, true).merged(t.get("ek", {}).get(kim, {}), true)
			check(w.size() == Dress.PLAIN.size(), "takımda tanınmayan parça yok: " + t.name)
			Game.s.cash = 500000
			check(Game.wear(w) and Game.wear_cost(w) == 0, "takım giyilir: " + t.name)
			for id in Dress.cut_of({"": "oyuncu"}.get(kim, kim), w):
				check(Dress.TONS.has(id) and ResourceLoader.exists("res://models/insan/giysi_%s.glb" % id) and ResourceLoader.exists("res://models/insan/giysi_%s_maske.png" % id), "giysi dosyası: " + id)
	for kim in ["kadin", "ortulu"]:
		for a in Data.OUTFITS[kim].ust:
			for b in Data.OUTFITS[kim].alt:
				for id in Dress.cut_of(kim, Dress.PLAIN.merged({"kalip": a, "kalip_alt": b}, true)):
					check(Dress.TONS.has(id), "giysinin kumaşı tanımlı: " + id)
	check(Dress.cut_of("oyuncu", Dress.PLAIN.merged({"kalip": "mini"}, true)).is_empty(), "erkek kendi giysisiyle kalır")
	# Tabela
	Game.s.xp = Game.xp_for(20)
	var g: Dictionary = Game.s.sign.duplicate()
	g.merge({"zemin": "mor", "neon": true, "slogan": "Temiz araç"}, true)
	cost = Game.sign_cost(g)
	var had: int = Game.s.cash
	check(cost > 0 and Game.set_sign(g) and Game.s.cash == had - cost and Game.sign_cost(g) == 0, "tabela bir kere ödenir")
	# Kart: gidip gelince aynı kalır, uydurma kart zarar vermez.
	Net._me = {"id": "abc", "name": "Ali"}
	Game.s.sold = 7
	var k := Net.safe_card(Net.unpack(Net.pack(Net.card()), "kart"))
	check(k.name == "Ali" and k.sold == 7 and k.car.model == "poyraz" and k.car.neon == "mavi", "kart gidip gelir")
	for bad in [{}, {"data": 5}, {"data": []}]:
		check(Net.safe_card(bad).is_empty(), "boş kart alınmaz")
	k = Net.safe_card({"name": 5, "data": {"level": 1e30, "sold": "x", "rating": -4, "theme": [1], "place": {"a": 1}, "me": {"ust": 3, "bas": "bomba", "sirt": "evet"}, "car": {"model": "poyraz", "neon": 4, "yazi": 12, "cam": "res://x", "hp": "çok"}}})
	check(k.level == 35 and k.sold == 0 and k.rating == 0.0 and k.theme == "petrol" and k.me.bas == "yok" and k.me.sirt == false and k.car.get("neon", "yok") == "yok", "uydurma kart zararsız: " + str(k))
	check(Net.safe_card({"name": "x", "data": {"car": {"model": "tank"}}}).car.is_empty(), "bilinmeyen araba kartta görünmez")
	Net._me = {}
	# Eski kayıt yeni alanları kazanır.
	var old: Dictionary = JSON.parse_string(JSON.stringify(Game.s))
	for f in ["me", "sign", "card"]:
		old.erase(f)
	Game._open(old)
	check(Game.s.me.own == [] and Game.s.sign.zemin == "stok" and Game.s.card.friends == [], "eski kayıt açılır")

## Kasise hızlı girmek: yavaşta zararsız, hızlandıkça ağırlaşır, arazi arabası dayanır.
## Kadın oyuncu: hitap, adın eki, karakter seçimi, kılık parası.
func _her() -> void:
	Game.new_game()
	check(Soz.k("Yok abi, olmaz.") == "Yok abi, olmaz." and not Soz.her(), "erkek oyuncuda söz değişmez")
	Soz.pick("kadin")
	check(Soz.k("Yok abi, olmaz. Abi dur.") == "Yok abla, olmaz. Abla dur." and "“Abi bunun" in Soz.k("“Abi bunun balatası bitmiş”"), "kadına abla denir, kendi sözü değişmez")
	check(Soz.k("Mahallede ehli Müslüman adam diyorlar senin için, ona geldim.").contains("kadın"), "kadına adam denmez")
	check(Game.s.love.name == "Emre" and Social.dear() == "emre", "sevgilisi Emre'dir")
	for t in Bonds.TALKS:
		check(Soz.turn(Soz.turn(t[0])) == Soz.turn(t[0]), "söz iki kere değişmez")
	check([Soz.ek("Emre", "le"), Soz.ek("Elif", "le"), Soz.ek("Can", "le"), Soz.ek("Ali", "in"), Soz.ek("Onur", "in"), Soz.ek("Ayşe", "e")] == ["Emre'yle", "Elif'le", "Can'la", "Ali'nin", "Onur'un", "Ayşe'ye"], "adın eki sese uyar")
	Bonds.rename("Can")
	Soz.pick("")
	check(Game.s.love.name == "Can" and not Soz.her(), "elle konan ad korunur")
	Soz.pick("sahte")
	check(not Soz.her(), "bilinmeyen karakter erkek sayılır")
	Game.s.erase("me")
	Game._fill(Game.s, Game.FRESH.duplicate(true))
	check(Game.s.me.kim == "" and Dress.now().is_empty(), "eski kayıtta oyuncu erkektir")
	for k in Dress.WHO:
		check(ResourceLoader.exists("res://models/insan/%s.glb" % Dress.WHO[k].model) and ResourceLoader.exists("res://models/insan/%s_maske.png" % Dress.WHO[k].model), "karakterin modeli ve maskesi var: " + k)
	Game.new_game()

func _bumps() -> void:
	var make := func(model: String, ride := "stok") -> Dictionary:
		var c := Game.make_car(model)
		c.merge({"defects": [], "known": [], "ride": ride, "bakim": {"yag": 80.0, "teker": 80.0, "fren": 80.0, "had": {}}, "sigorta": 99, "muayene": 99}, true)
		return c
	var c: Dictionary = make.call("yoruk")
	check(Bakim.bump(c, 44, true, 0.0) == "" and c.bakim.teker == 80.0, "yavaş geçilen kasis zarar vermez")
	Bakim.bump(c, 60, true, 0.3)
	var some: float = 80.0 - c.bakim.teker
	Bakim.bump(c, 80, true, 0.3)
	check(some > 0 and 80.0 - some - c.bakim.teker > some * 2 and c.defects.is_empty(), "hızlı kasis lastiği yıpratır")
	check(Bakim.bump(c, 80, true, 0.51) == "tampon" and "bumper" in c.defects, "70'in üstünde tampon oynayabilir")
	check(Bakim.bump(c, 95, true, 0.999) == "karter" and c.bakim.yag <= 6.0, "90'ın üstünde karter delinebilir")
	check(Bakim.bump(c, 95, true, 0.0) == "teker_bitti" and "tires" in c.defects, "90'ın üstünde lastik patlayabilir")
	var wear := {}
	for q in [["yoruk", "stok"], ["yoruk", "yer"], ["keci", "stok"]]:
		var x: Dictionary = make.call(q[0], q[1])
		Bakim.bump(x, 80, true, 0.3)
		wear[q] = 80.0 - x.bakim.teker
	var v: Array = wear.values()
	check(v[1] > v[0] and v[0] > v[2], "basık araba çok, 4x4 az yıpranır")
	# 200 dingil vuruşu, hep 80 ile: araba mahvolmaz
	var bad := 0
	for i in 20:
		var x: Dictionary = make.call("yoruk")
		for k in 10:
			bad += int(Bakim.bump(x, 80, k % 2 == 0, Game.rng.randf()) == "tampon")
	check(bad < 12, "tampon her kasiste kopmaz: %d" % bad)
	var xp: int = Game.s.xp
	Game.s.xp = 0
	c = make.call("yoruk")
	check(Bakim.bump(c, 95, true, 0.999) == "" and Bakim.bump(c, 80, true, 0.51) == "", "yeni başlayana ağır arıza çıkmaz")
	Game.s.xp = xp

## Görüntü kademesi: zorlanınca hep hafifler, en ağıra kendiliğinden dönmez.
func _smooth() -> void:
	Game.new_game()
	var M = load("res://scripts/main.gd")
	check(M.first_level(null, 3.7, false) == [4, 2] and M.first_level(null, 4.4, false) == [3, 2] and M.first_level(null, 5.6, false) == [2, 1] and M.first_level(null, 7.5, false) == [1, 1], "ilk açılış telefona göre başlar")
	check(M.first_level([1, 1], 7.5, true)[0] == 3 and M.first_level([4, 4], 7.5, true)[0] == 4, "donup kapanınca hafif açılır")
	check(M.first_level(null, 0.0, false) == [3, 2], "hafızası okunamayan telefon zayıf sayılır")
	check(Kit.aa(Viewport.MSAA_4X, true) == Viewport.MSAA_DISABLED and Kit.aa(Viewport.MSAA_2X, false) == Viewport.MSAA_2X, "telefonda kenar yumuşatma kapalı")
	check(Kit.parse_memory("MemTotal:        3843212 kB\nMemFree: 100 kB\nMemAvailable:    1000000 kB\nVmRSS:\t  500000 kB\n") == [3843212 * 1024 / 1e9, 1.024, 0.512] and Kit.parse_memory("") == [0.0, 0.0, 0.0], "hafıza okunur")
	check(Kit.end_text(3, 0, 100, "1.02GB", "<null>") == "hafıza yetmedi (3/0), öndeyken, oyun 1.02GB" and Kit.end_text(99, 1, 400, "0", "x") == "başka sebep (99/1), arkadayken, x" and Kit.last_end() == "" and Kit.bad_end(3, 100) and not Kit.bad_end(3, 400) and not Kit.bad_end(10, 100) and Kit.bad_end(5, 400), "kapanma sebebi yazıya dökülür")
	var end := Kit.read_end("ApplicationExitInfo(timestamp=2027-01-01 20:11:12.345 pid=991 realUid=10 process=a.b reason=5 (APP CRASH(NATIVE)) subreason=0 (UNKNOWN) status=11 importance=100 pss=0.00 rss=1.2GB description=crash here state=empty trace=null")
	check(end.why == 5 and end.status == 11 and end.rank == 100 and end.rss == "1.2GB" and end.at == "2027-01-01 20:11" and end.more == "crash here" and Kit.read_end("<null>").why == -1, "Android'in kapanma yazısı okunur")
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			for l in FileAccess.get_file_as_string("res://scripts/" + f).split("\n"):
				check(not "msaa_3d =" in l or "Kit.aa(" in l or "thumb_vp" in l, "kenar yumuşatma Kit.aa'dan geçer: " + f)
	check(M.first_level("bozuk", 7.5, false) == [1, 1] and M.first_level([99, -5], 7.5, false) == [4, 0], "bozuk kademe kaydı zarar vermez")
	Engine.max_fps = 0

## Kayıt kilidi ve Google imzası.
func _locks() -> void:
	Game.new_game()
	Game.s.cash = 777
	var path := Kilit.at("kilit_deneme.json")
	check(Kilit.write(path, Game.s) and Kilit.read(path).cash == 777, "kilitli kayıt açılır")
	var raw := FileAccess.get_file_as_bytes(path)
	check(raw.get_string_from_ascii().find("cash") < 0 and Kilit.shut("a") != Kilit.shut("a"), "kayıt düz yazı okunmaz")
	var bad := 0
	for i in range(0, raw.size(), maxi(1, raw.size() / 60)):
		var x := raw.duplicate()
		x[i] = x[i] ^ 1
		bad += 0 if Kilit.open(x) == "" else 1
	check(bad == 0 and Kilit.open(raw.slice(0, 100)) == "" and Kilit.open(PackedByteArray()) == "", "değiştirilen ya da yarım dosya açılmaz")
	check(Kilit.open(Kilit.shut("Şahin ğüşıöç")) == "Şahin ğüşıöç", "Türkçe harfler bozulmaz")
	var t0 := Time.get_ticks_usec()
	Kilit.write(path, Game.s)
	print("    kilitli kayıt %d bayt, %.1f ms" % [raw.size(), (Time.get_ticks_usec() - t0) / 1000.0])
	# Kilitsiz dosya ve kod: denemede açılır, mağaza sürümünde açılmaz.
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(Game.s))
	f.close()
	var was := Kilit.old_ok
	Kilit.old_ok = true
	check(Kilit.read(path).cash == 777 and Kilit.unwrap(Game.s).cash == 777, "eski kilitsiz kayıt denemede açılır")
	Kilit.old_ok = false
	check(Kilit.read(path) == null and Kilit.unwrap(Game.s).is_empty() and Kilit.unwrap(Kilit.wrap(Game.s)).cash == 777, "mağaza sürümü kilitsiz kaydı almaz")
	check(Kilit.unwrap({"kilit": "bozuk"}).is_empty() and Kilit.unwrap({"kilit": 5}).is_empty(), "uydurma kod açılmaz")
	Kilit.old_ok = was
	DirAccess.remove_absolute(path)
	# Google imzası
	var rsa := Crypto.new().generate_rsa(2048)
	var pem := rsa.save_to_string(true)
	var text := pem.replace("-----BEGIN PUBLIC KEY-----", "").replace("-----END PUBLIC KEY-----", "").replace("\n", "").strip_edges()
	var gp := Sahte.Gp.new()
	var p := Billing.Play.new()
	p.c = gp
	p.google = Billing.Play.load_key(text)
	check(p.google != null and Billing.Play.load_key("") == null and Billing.Play.load_key("bozuk") == null, "Google anahtarı okunur")
	var seen := {"b": [], "f": []}
	p.bought.connect(func(id): seen.b.append(id))
	p.failed.connect(func(k): seen.f.append(k))
	var order := func(app: String, key: CryptoKey) -> Dictionary:
		var j := JSON.stringify({"packageName": app, "productId": "motor", "purchaseToken": "t1", "purchaseState": 0})
		return {"purchase_state": 1, "is_acknowledged": false, "purchase_token": "t1", "product_ids": ["hepsi"], "original_json": j,
			"signature": Marshalls.raw_to_base64(Crypto.new().sign(HashingContext.HASH_SHA1, j.sha1_buffer(), key))}
	p._updated({"response_code": 0, "purchases": [order.call(p.APP, rsa)]})
	check(seen.b == ["motor"] and gp.ok == ["t1"], "Google imzalı satın alma verilir, ürün imzalı metinden okunur")
	var fake: Array = [order.call(p.APP, Crypto.new().generate_rsa(2048)), order.call("baska.oyun", rsa), order.call(p.APP, rsa), order.call(p.APP, rsa), order.call(p.APP, rsa)]
	fake[2].original_json = fake[2].original_json.replace("motor", "hepsi")
	fake[3].purchase_token = "baska"
	fake[4].erase("signature")
	for q in fake:
		p._updated({"response_code": 0, "purchases": [q]})
	check(seen.b == ["motor"] and seen.f == ["hata", "hata", "hata", "hata", "hata"] and gp.ok == ["t1"], "sahte satın alma paket açmaz: " + str(seen))
	gp.free()

## Kaza hasarı hıza göre artar; parça hurdadan ucuza, sıfırı ustada pahalıya gelir.
func _crashes() -> void:
	Game.new_game()
	Game.s.cash = 900000
	var c := Game.make_car()
	c.merge({"model": "poyraz", "color": "Beyaz", "defects": [], "known": [], "dents": [], "parts": {}}, true)
	Game.s.garage = [c]
	check(Game.smash(c, 5.0) == [] and Game.smash(c, 7.0) == ["bumper"] and Game.smash(c, 7.0) == [], "yavaş vuran yalnız tamponu söker, bir kere")
	check(Game.smash(c, 12.0) == ["bumper_off", "lamp"] and not "bumper" in c.defects, "hızlı vurunca tampon kopar")
	check(Game.smash(c, 15.0) == ["cam", "radiator"] and Game.boils(c) and Game.smash(c, 20.0) == ["olu"], "daha hızlıda cam, radyatör, motor gider")
	check(CarPhysics.new().setup(c).leaky and Game.race_block(c, "fun") != "", "delik radyatör hararet yapar, ölü motor yarışamaz")
	var new_: int = Game.fix_cost(c, "bumper_off")
	var used: int = Game.part_cost(c, "bumper_off", true) + Game.fit_cost(c, "bumper_off")
	var fixed_: int = int(Game.clean_value(c) * Data.DEFECTS.bumper.fix)
	check(used < new_ * 0.6 and new_ > fixed_ * 1.3, "çıkma ucuz (%d), sıfır pahalı (%d), sökük tamponun tamiri arada (%d)" % [used, new_, fixed_])
	var days := 0
	for i in 200:
		Game.s.day = i
		days += int(Game.yard_has("poyraz"))
	check(days > 100 and days < 160, "hurdalıkta aynı model her gün bulunmaz: %d/200" % days)
	Game.s.day = 1
	while Game.donor(c).color == "Beyaz":
		Game.s.day += 1
	check(Game.donor(c).model == "poyraz" and Game.buy_part(c, "bumper_off", true) and Game.fit(c, "bumper_off") == "ok", "hurdadan alınan tampon takılır")
	check("renk" in c.defects and c.tampon != "Beyaz" and not "bumper_off" in c.defects, "başka renk tampon sırıtır")
	check(Game.repair(c, "renk") and not c.has("tampon") and not "renk" in c.defects, "boyanınca belli olmaz")
	var r := Game.make_car()
	r.merge({"model": "ruzgar", "defects": [], "known": []}, true)
	check(Game.smash(r, 8.0).is_empty() and Game.smash(r, 15.0) == ["bumper_off", "cam", "radiator"], "tamponu gövdeyle bir olan modelde de hasar olur")
	check(Game.repair(c, "olu") and Game.repair(c, "radiator") and not Game.boils(c), "motor ve radyatör tamir olur")
	var clean := true
	for i in 300:
		clean = clean and Game.make_car().defects.all(func(d): return not d in ["bumper_off", "cam", "radiator", "olu", "renk"])
	check(clean, "kaza hasarı kendiliğinden çıkmaz")
	var p := CarPhysics.new().setup(c)
	p.vx = 5.0; p.yaw = 2.0; p.daze = 0.5
	for i in 60:
		p.step(1.0 / 120, 1.0, 0.0, 0.0)
	check(p.daze <= 0 and p.vx < 4.0 and absf(p.angle) > 0.5, "çarpınca araba savrulur, yavaşlar")
