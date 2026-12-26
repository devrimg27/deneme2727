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
	if not part in ["", "kurallar"]:
		_end()
		return
	Game.rng.seed = 7
	Game.new_game()
	check(Data.money(1234567) == "1.234.567 TL" and Data.money(-500) == "-500 TL", "para biçimi")
	check(Game.s.market.size() == Game.LISTINGS, "sekiz ilan")
	var where := {}
	for x in Game.s.market:
		where[x.spot] = true
	check(where.size() == Game.LISTINGS, "her satıcı ayrı yerde")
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
	check(Game.inspect(c, "obd").is_empty(), "sabır bitince kontrol yok")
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
	check(Game.master_check(c).size() == 2, "usta her şeyi bulur")
	check(Game.repair(c, "brakes") and not Game.repair(c, "door"), "tamir edilebilen ve edilemeyen")
	Game.list_car(c, 50000, true)
	Game.next_day()
	check(c.buyers.size() > 0, "ucuz araca alıcı gelir")
	cash = Game.s.cash
	var o: int = c.buyers[0].offer
	Game.sell(c, c.buyers[0])
	check(Game.s.cash == cash + o and Game.s.garage.is_empty() and Game.s.complaints.is_empty(), "dürüst satış")
	# Elle yapılan işler
	c = Game.make_car()
	c.defects = ["brakes", "lamp", "oil"]; c.known = ["brakes"]; c.patience = 3
	Game.s.cash = 5000000
	check(Game.part_cost(c, "brakes", true) < Game.part_cost(c, "brakes", false) and Game.part_cost(c, "brakes", false) < Game.fix_cost(c, "brakes"), "çıkma < sıfır < usta")
	check(Game.hand_fix(c, "brakes", false) == "ok" and not "brakes" in c.defects, "sıfır parça hep sağlam")
	var tries := 0
	while "lamp" in c.defects and tries < 40:
		Game.hand_fix(c, "lamp", true)
		tries += 1
	check(not "lamp" in c.defects and Game.hand_fix(c, "lamp", true) == "cash", "çıkma parça sonunda tutar")
	Game.s.cash = 0
	check(Game.hand_fix(c, "oil", false) == "cash" and not Game.set_rim(c, "pist"), "parasız parça yok")
	Game.s.cash = 5000000
	check(Game.set_rim(c, "turbin") and Game.mods_cost(c) >= Game.rim_cost(c, "turbin"), "jant takılır")
	check(Game.start_test(c) and c.patience == 1 and not Game.start_test(c), "test sürüşü bir kere, iki hak")
	check(Game.feel(c) == "oil" and Game.feel(c) == "", "sürüş yağ yakmayı ele verir")
	Game.trunk_find(c)
	check(Game.trunk_find(c) == -2, "bagaja bir kere bakılır")
	Game.s.cash = cash + o
	# Kayıt gidiş dönüş
	var snap := JSON.stringify(Game.s)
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
	_physics()
	_town()
	_end()

func _end() -> void:
	print("SONUÇ: ", "HEPSİ GEÇTİ" if bad == 0 else "%d HATA" % bad)
	get_tree().quit(bad)

## Ekonomi dengesi: iki farklı oyuncu 30 gün oynar.
func _simulate(label: String, careful: bool) -> void:
	var ends := []
	var lv := 0.0
	var loans := 0
	for run in 200:
		Game.rng.seed = 1000 + run
		Game.new_game()
		for day in 30:
			for c in Game.s.market.duplicate():
				if Game.s.garage.size() >= Game.slots() or c.ask * 0.9 > Game.s.cash:
					continue
				if careful:
					for sp in ["engine", "exhaust", "under", "seat", "obd"]:
						Game.inspect(c, sp)
					Game.query(c, "hepsi")
					for d in c.known:
						Game.argue(c, d)
					var limit: float = Game.known_value(c) * 0.93
					for t in 3:
						var want: int = int(minf(limit, (c.counter if c.counter > 0 else c.ask * 0.88)))
						if Game.offer(c, want) != "counter" or c.counter > limit:
							break
				else:
					Game.offer(c, c.ask)
			for c in Game.s.garage.duplicate():
				if careful:
					Game.master_check(c)
					for d in c.known.duplicate():
						if Data.DEFECTS[d].fix >= 0:
							Game.repair(c, d)
				if c.listed == 0:
					Game.list_car(c, int(Game.known_value(c) * 1.08), careful)
				var best := {}
				for b in c.buyers:
					if best.is_empty() or b.offer > best.offer:
						best = b
				if not best.is_empty():
					Game.sell(c, best)
			Game.next_day()
			loans += int(Game.s.debt > 0 and day == 29)
		ends.append(Game.s.cash - Game.s.debt)
		lv += Game.level()
	ends.sort()
	print("  %s oyuncu, 30 gün: ortanca kasa %s, en kötü %s, en iyi %s, seviye %.1f, borçlu %d/200" % [label, Data.money(ends[100]), Data.money(ends[0]), Data.money(ends[199]), lv / 200, loans])
	if careful:
		check(ends[100] > Game.START_CASH * 1.5, "dikkatli oyuncu kazanır")
	else:
		check(ends[100] < Game.START_CASH * 1.2, "dikkatsiz oyuncu kolay kazanamaz")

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

func _physics() -> void:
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
		check(t > 3 and t < 45 and top > 95 and top < 330 and dist > 30 and dist < 70 and is_finite(p.ay) and absf(p.ay) < 11 and p.slide < 0.35, k + " gerçekçi sınırlarda")
	var a := {"model": "poyraz", "defects": [], "mods": {}}
	var b := {"model": "poyraz", "defects": [], "mods": {"engine": 3, "turbo": 2, "exhaust": 2, "tires": 2}}
	check(_run(b, 8, 1, 0, 0).kmh() > _run(a, 8, 1, 0, 0).kmh() + 15, "modifiyeli araba belirgin hızlı")
	check(_run(a, 4, 0, 1, 0).vx < -2, "fren basılı kalınca geri gider")
	check(_run(a, 3, 0.5, 0, 1).angle < -0.3, "sağ direksiyon sağa döner")

func _auctions() -> void:
	Game.new_game()
	Game.s.cash = 9000000
	check(Game.auction_in() == 2 and Game.s.lots.is_empty(), "mezat günü bekleniyor")
	Game.next_day()
	Game.next_day()
	check(Game.s.lots.size() in [5, 6], "mezat günü 5-6 depo açılır")
	var c: Dictionary = Game.make_car()
	c.mods = {}
	var v0 := Game.clean_value(c)
	check(Game.tune(c, "exhaust") == "ok" and Game.power(c) > Data.MODELS[c.model].hp and Game.clean_value(c) > v0, "egzoz gücü ve değeri artırır")
	check(Game.tune(c, "exhaust") == "level", "ikinci kademe seviye ister")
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
