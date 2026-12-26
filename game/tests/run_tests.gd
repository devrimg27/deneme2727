extends Node
## Çalıştır: godot --headless --path game res://tests/tests.tscn

var bad := 0

func check(ok: bool, what: String) -> void:
	print(("  tamam  " if ok else "  HATA   ") + what)
	bad += int(not ok)

func _ready() -> void:
	Game.autosave = false
	Game.rng.seed = 7
	Game.new_game()
	check(Data.money(1234567) == "1.234.567 TL" and Data.money(-500) == "-500 TL", "para biçimi")
	check(Game.s.market.size() == 5, "beş ilan")
	var c: Dictionary = Game.s.market[0]
	c.defects = ["gasket", "dirt"]; c.known = ["dirt"]; c.patience = 1
	var fl: float = c.floor
	check(Game.inspect(c, "engine").found == ["gasket"] and c.floor < fl, "kusur bulmak fiyatı düşürür")
	check(Game.inspect(c, "obd").is_empty(), "sabır bitince kontrol yok")
	Game.s.cash = 5000000
	check(Game.offer(c, 1000) == "counter" and c.counter <= c.ask, "düşük teklife karşı teklif")
	check(Game.offer(c, 1000) == "left" and Game.offer(c, 9999999) == "gone", "satıcı küsüp gider")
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
	# Kayıt gidiş dönüş
	var snap := JSON.stringify(Game.s)
	check(JSON.stringify(Game._ints(JSON.parse_string(snap))) == snap, "kayıt bozulmadan geri gelir")
	Game.save_game()
	Game.s = {}
	check(Game.load_game() and JSON.stringify(Game.s) == snap, "kayıt dosyadan geri yüklenir")
	_simulate("dikkatli", true)
	_simulate("dikkatsiz", false)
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
