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
	check(Game.unread() == 0 or Game.s.chats.all(func(q): return q.t < Game.now() - 59), "sabah dokuzdan önce mesaj gelmez")
	Game.tick(120)
	check(Game.s.chats.any(func(q): return q.wait), "gündüz alıcı mesaj atar")
	var b := _talk(c)
	check(not b.is_empty() and b.here, "yazışınca alıcı kapıya gelir")
	cash = Game.s.cash
	var o: int = b.offer
	Game.sell(c, b)
	check(Game.s.cash == cash + o and Game.s.garage.is_empty() and Game.s.complaints.is_empty(), "dürüst satış")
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
	_town()
	_end()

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

func _rules() -> void:
	print("  -- 0.8 kuralları")
	Game.rng.seed = 11
	Game.new_game()
	var seen := {}
	for l in range(1, 36):
		check(not Game.unlocks(l).is_empty(), "seviye %d: %s" % [l, ", ".join(Game.unlocks(l).map(func(q): return q[1]))])
	Game.s.xp = Game.xp_for(35) + 99999
	check(Game.level() == 35 and Game.level_progress() == 1.0 and Game.slots() == 7 and Game.listings() == 10, "en son seviye 35")
	Game.s.xp = 0
	check(Game.level() == 1 and Data.MODELS.keys().filter(func(k): return Data.MODELS[k].level == 1).size() == 1, "başta tek model")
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
	check(Game.buy_item("vinc") == "ok" and Game.buy_item("vinc") == "have" and Game.missing("engine") == "anahtar", "vinç anahtar takımı da ister")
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
func _simulate(label: String, careful: bool) -> void:
	var ends := []
	var lv := 0.0
	var loans := 0
	var track := {}
	const N := 40
	for run in N:
		Game.rng.seed = 1000 + run
		Game.new_game()
		for day in 40:
			for c in Game.s.market.duplicate():
				if Game.s.garage.size() >= Game.slots() or c.ask * 0.9 > Game.s.cash:
					continue
				if careful:
					for sp in ["engine", "exhaust", "under", "seat", "obd", "hood", "door", "wheels"]:
						Game.inspect(c, sp)
					Game.query(c, "hepsi")
					for d in c.known:
						Game.argue(c, d)
					var limit: float = Game.known_value(c) * 0.88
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
					Game.sell(c, b)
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
	print("  %s oyuncu, 40 gün: ortanca varlık %s, en kötü %s, en iyi %s, seviye %.1f, borçlu %d/%d" % [label, Data.money(ends[N / 2]), Data.money(ends[0]), Data.money(ends[-1]), lv / N, loans, N])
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
	var b := {"model": "poyraz", "defects": [], "exhaust": "cift", "engine": "i4t", "mods": {"turbo": 2, "tires": 2}}
	check(_run(b, 8, 1, 0, 0).kmh() > _run(a, 8, 1, 0, 0).kmh() + 15, "modifiyeli araba belirgin hızlı")
	check(_run(a, 4, 0, 1, 0).vx < -2, "fren basılı kalınca geri gider")
	check(_run(a, 3, 0.5, 0, 1).angle < -0.3, "sağ direksiyon sağa döner")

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
