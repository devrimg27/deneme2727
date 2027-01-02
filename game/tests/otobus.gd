extends Node
## Halk otobüsü: duraklar kurulur, otobüs yanaşır, yolcu iner biner; oyuncu biner, sonraki durakta iner.
var bad := 0

func expect(ok: bool, what: String) -> void:
	print("  tamam  " if ok else "HATA: ", what)
	bad += int(not ok)

func _ready() -> void:
	seed(5)
	Game.autosave = false
	Game.new_game()
	Game.rng.seed = 5
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	for i in 3:
		await get_tree().process_frame
	m.modal.visible = false
	Game.s.tips = ["welcome", "drive", "smoke", "walk", "bump", "kasis"]
	m.set_process(false)
	m.outside.enter()
	m.modal.visible = false
	var c: City = m.world.city
	var w: World = m.world
	expect(c.durak.list.size() >= 8, "şehirde %d durak var" % c.durak.list.size())
	var kotu := 0
	for z in c.durak.list:
		var geri: Vector3 = z.pos - z.f * 9.0
		kotu += int(w._val(z.pos) != 0 or not c.thing_at(z.pos, 1.0).is_empty() or not c.thing_at(geri, 1.0).is_empty())
	expect(kotu == 0, "durak yerleri boş asfalt (%d kötü)" % kotu)
	var otobusler := c.traffic.filter(func(a): return a.has("bus"))
	expect(otobusler.size() == 2, "iki otobüs seferde")
	var a: Dictionary = otobusler[0]
	# Oyuncu otobüsün yanında dolaşsın ki gerçekten çizilsin.
	var bindi := -1
	var indi := false
	var ilk := ""
	var inen := 0
	var binen := 0
	var para := int(Game.s.cash)
	var o = m.outside
	var kalkis := 0
	for n in 24000:
		if o.otobus.is_empty() and bindi < 0:
			o.pos = a.pos + Vector3(0, 0, 9)
		c.hazards = []
		c.step(0.05, o.pos)
		if not o.otobus.is_empty():
			o._yolda()
		for y in c.durak.yuruyen:
			inen += int(y.bin == null)
			binen += int(y.bin != null)
		if a.has("durakta") and a.car and a.car.acil == 1.0:
			if bindi < 0:
				o.pos = a.durakta.pos + a.durakta.sag * 2.4 + a.durakta.f * 3.0
				if c.durak.binilir(o.pos).is_empty():
					continue
				ilk = a.durakta.ad
				o.bin_(a)
				bindi = n
				expect(not o.otobus.is_empty() and int(Game.s.cash) == para - Durak.BILET, "oyuncu %s durağında bindi, biletini ödedi" % ilk)
			elif not indi and a.durakta.ad != ilk and n - bindi > 300:
				o._context()
				expect(o.act.text == "İn: " + a.durakta.ad and o.act_do.is_valid(), "düğme: %s" % o.act.text)
				var yer: String = a.durakta.ad
				o.act_do.call()
				indi = true
				expect(o.otobus.is_empty() and o.free_at(o.pos) and w._val(o.pos) == 1, "%s durağında kaldırıma indi (%d sn yolculuk)" % [yer, (n - bindi) / 20])
		if indi and inen > 0 and binen > 0:
			break
		if n % 400 == 0:
			await get_tree().process_frame
	expect(indi, "sonraki durağa vardı")
	expect(inen > 0, "otobüsten inen oldu")
	expect(binen > 0, "duraktan binen oldu")
	c.sleep()
	expect(c.durak.yuruyen.is_empty(), "şehir kapanınca yürüyen kalmaz")
	print("SONUÇ: HEPSİ GEÇTİ" if bad == 0 else "HATA %d" % bad)
	get_tree().quit(bad)
