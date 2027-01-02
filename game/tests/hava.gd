extends Node
## Hava: mevsimler, yağışın yolu ıslatıp kurutması, karın birikip erimesi, kaygan yolda fren ve yokuş, dört çeker, zincir, trafik.
var bad := 0

func expect(ok: bool, what: String) -> void:
	print("  tamam  " if ok else "HATA: ", what)
	bad += int(not ok)

func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	_plan()
	_road()
	_drive()
	_old()
	print("HAVA TAMAM" if bad == 0 else "HAVA BOZUK %d" % bad)
	get_tree().quit(int(bad > 0))

func _plan() -> void:
	expect(Hava.season(1) == 0 and Hava.season(8) == 1 and Hava.season(15) == 2 and Hava.season(22) == 3 and Hava.season(29) == 0, "mevsimler haftada bir döner")
	expect(Hava.kind(1, 1) == "acik" and Hava.kind(2, 1) == "acik", "ilk iki gün açık")
	var n := {}
	var snow := 0
	var same := true
	for year in 60:
		Hava.data().tohum = year * 77 + 5
		Hava._plan.clear()
		for d in range(3, 29):
			for p in 4:
				var k := Hava.kind(d, p)
				same = same and k == Hava.kind(d, p)
				var s := Hava.season(d)
				if k in ["kar", "tipi"]:
					expect(s == 1 and Hava.temp(d, p) <= 0, "kar yalnız kışın, sıfırın altında") if s != 1 or Hava.temp(d, p) > 0 else null
					snow += 1
				if s == 3 and k in ["yagmur", "saganak"]:
					n["yaz"] = n.get("yaz", 0) + 1
				if s == 0 and k in ["yagmur", "saganak"]:
					n["guz"] = n.get("guz", 0) + 1
	expect(same, "aynı gün aynı hava")
	expect(snow / 60.0 > 5 and snow / 60.0 < 14, "kışta ortalama %.1f dilim kar" % (snow / 60.0))
	expect(n.guz > n.yaz * 2, "güz yazdan yağışlı (%d, %d)" % [n.guz, n.yaz])
	# Tahmin: bugün kesin, yarın çoğu kez tutar.
	var hit := 0
	for d in range(3, 200):
		Game.s.day = d
		expect(Hava.forecast(d, 2)[0] == Hava.NAMES[Hava.kind(d, 2)], "bugünün tahmini") if Hava.forecast(d, 2)[0] != Hava.NAMES[Hava.kind(d, 2)] else null
		hit += int(Hava.forecast(d + 1, 2)[2] == Hava.kind(d + 1, 2))
	expect(hit > 197 * 0.8 and hit < 197, "yarının tahmini %%%d tutar" % (hit * 100 / 197))
	Game.s.day = 3

func _at(hours: float) -> void:
	Game.s.time += hours * 60
	while Game.s.time >= 1440:
		Game.s.time -= 1440
		Game.s.day += 1
	Hava.tick()

func _road() -> void:
	Game.s.day = 3
	Game.s.time = 600
	Hava.data().an = Game.now()
	Hava.force = "yagmur"
	_at(2)
	expect(Hava.wet() > 0.9, "iki saat yağmurda yol ıslanır (%.2f)" % Hava.wet())
	Hava.force = "acik"
	_at(3)
	expect(Hava.wet() < 0.1, "açınca kurur (%.2f)" % Hava.wet())
	Hava.force = "kar"
	_at(5)
	expect(Hava.snow() > 0.6, "beş saatte kar tutar (%.2f)" % Hava.snow())
	Game.s.day = 15
	Game.s.time = 600
	Hava.data().an = Game.now()
	Hava.force = "acik"
	_at(70)
	expect(Hava.snow() < 0.2, "baharda erir (%.2f)" % Hava.snow())
	Hava.force = ""

func _stop(yol: float, model := "sahin", mode := 0, zincir := 0.0) -> float:
	var c := Game.make_car(model)
	c.year = Data.MODELS[model].years[1] # ABS yıla göre: iki deneme aynı arabayla
	c.defects = []
	c["cekis"] = mode
	var p := CarPhysics.new().setup(c)
	p.yol = yol
	p.zincir = zincir
	p.vx = 50 / 3.6
	for i in 3000:
		p.step(1 / 120.0, 0, 1, 0)
		if p.vx < 0.1:
			break
	return p.pos.length()

## Yokuşta duran araba bu sürede kaç metre çıkar (eksi: geri kayar)?
func _climb(model: String, grade: float, yol: float, mode := 0, zincir := 0.0) -> float:
	var c := Game.make_car(model)
	c.defects = []
	c["cekis"] = mode
	var p := CarPhysics.new().setup(c)
	p.yol = yol
	p.zincir = zincir
	p.grade = grade
	p.sel = 1
	for i in 1200:
		p.step(1 / 120.0, 1, 0, 0)
	return p.pos.x

func _drive() -> void:
	var w := World.new()
	add_child(w)
	w.town()
	var d := Hava.data()
	var main := w.town_pos(10, 19)
	var back := Vector3.INF
	for y in range(10, 27):
		if w.is_road(Vector2i(17, y)) and not y in [19, 27]:
			back = w.town_pos(17, y)
			break
	d.islak = 0.0
	d.kar = 0.0
	Hava.force = "acik"
	var dry := Hava.hold(w, main)
	d.islak = 1.0
	var wet := Hava.hold(w, main)
	d.kar = 1.0
	Hava.force = "kar"
	var snow := Hava.hold(w, back)
	var salt := Hava.hold(w, main)
	expect(is_equal_approx(dry, 1.0) and wet < 0.85 and snow < 0.4 and salt > snow + 0.15, "tutuş kuru %.2f ıslak %.2f kar %.2f tuzlu %.2f" % [dry, wet, snow, salt])
	var a := _stop(1.0)
	var b := _stop(wet)
	var k := _stop(snow)
	expect(b > a * 1.15 and k > a * 2.2 and k < 90, "50'den durma: kuru %.0f, ıslak %.0f, kar %.0f m" % [a, b, k])
	var k4 := _stop(snow, "keci", 1)
	var k2 := _stop(snow, "keci", 0)
	expect(absf(k4 - k2) < 1.5, "dört çeker frenlemeye yaramaz (%.0f, %.0f m)" % [k4, k2])
	var up := 0.14
	var two := _climb("sahin", up, snow)
	var chain := _climb("sahin", up, snow, 0, Hava.hold(w, back, 0, true))
	var rear := _climb("keci", up, snow, 0)
	var all := _climb("keci", up, snow, 1)
	var low := _climb("keci", up, snow, 2)
	expect(chain > 15 and chain > two + 12, "karlı yokuş: zincirsiz %.0f, zincirli %.0f m" % [two, chain])
	expect(all > 15 and all > rear + 12, "karlı yokuş: arka çeker %.0f, 4x4 %.0f m, ağır %.0f m" % [rear, all, low])
	expect(low > 10, "ağır vites de çıkar")
	expect(_climb("sahin", 0.1, salt) > 15, "tuzlu caddede zincirsiz de gidilir")
	expect(Hava.pace() < 0.7, "karda trafik ağırlaşır (%.2f)" % Hava.pace())
	Hava.force = ""
	w.queue_free()

## Eski kayıtta hava yoktur: kendiliğinden kurulur.
func _old() -> void:
	Game.s.erase("hava")
	Hava.tick()
	expect(Game.s.has("hava") and Hava.wet() == 0.0, "eski kayıt bozulmaz")
