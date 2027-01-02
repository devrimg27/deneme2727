extends Node
## Dört teker ve devrilme: her tekerin yükü ayrıdır, dar ve yüksek araba daha kolay devrilir,
## ters kalan araba vinçli çekici ister. SHOTS: klasör verilirse resim de çeker.
var bad := 0
var m
var out := OS.get_environment("SHOTS")

func expect(ok: bool, what: String) -> void:
	print("  tamam  " if ok else "HATA: ", what)
	bad += int(not ok)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func snap(n: String) -> void:
	if out == "":
		return
	# Çizim yalnız resim anında açık: --fixed-fps ister, GPU parçacığı olursa kaldırılmalı.
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/takla_%s.png" % [out, n])
	RenderingServer.render_loop_enabled = false

func car(k: String, extra := {}) -> Dictionary:
	var c := {"id": 900 + Data.MODELS.keys().find(k), "model": k, "color": "Kırmızı", "defects": [], "known": [], "plate": "34 TAKLA 1", "fuel": 60.0, "km": 84210, "paid": 1, "spent": 1, "listed": 0, "buyers": [], "year": 2015, "mods": {}, "dents": []}
	c.merge(extra, true)
	return c

func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	RenderingServer.render_loop_enabled = out == ""
	_wheels()
	await _street()
	print("TAKLA TAMAM" if bad == 0 else "TAKLA BOZUK %d" % bad)
	get_tree().quit(int(bad > 0))

func _wheels() -> void:
	var p := CarPhysics.new().setup(car("poyraz"))
	p.vx = 18.0
	for i in 200:
		p.step(1 / 120.0, 0.3, 0, 1)
	var sum: float = p.load[0] + p.load[1] + p.load[2] + p.load[3]
	expect(absf(sum - p.mass * 9.81) < 60 and p.load[0] > p.load[1] * 1.8 and p.load[2] > p.load[3] * 1.8, "sağa dönünce soldaki tekerlere yük biner: %d %d %d %d kg" % p.load.map(func(q): return q / 9.81))
	expect(p.tip == 0.0 and not p.over, "asfaltta sert viraj binek arabayı devirmez")
	p = CarPhysics.new().setup(car("poyraz"))
	p.vx = 18.0
	for i in 60:
		p.step(1 / 120.0, 0, 1, 0)
	expect(p.load[0] + p.load[1] > (p.load[2] + p.load[3]) * 1.5, "frende yük öne biner")
	p.road = [900.0, 0.0, 0.0, 0.0]
	p.step(1 / 120.0, 0, 0, 0)
	expect(p.load[0] > p.load[1] + 600, "tek teker tümseğe çıkınca yalnız onun yükü artar")
	# Bir yanı çimdeyken fren: asfalttaki yan daha çok tutar, araba o yana döner.
	p = CarPhysics.new().setup(car("poyraz"))
	p.vx = 22.0
	p.soft = 0.5
	p.edge = -1.0
	for i in 60:
		p.step(1 / 120.0, 0, 1, 0)
	expect(p.angle < 0.0, "sol yanı çimde frende sağa çeker (%.1f°)" % rad_to_deg(-p.angle))
	# Yana kayarken bordür: gereken hız
	var need := {}
	for k in ["simsek", "poyraz", "doruk", "minibus", "kervan"]:
		need[k] = 99.0
		for v in range(4, 40):
			p = CarPhysics.new().setup(car(k))
			p.trip(1.0, v * 0.5)
			for i in 400:
				p._tilt(1 / 120.0, 0.0)
			if p.over:
				need[k] = v * 3.6
				break
	print("  yana kayarken bordürde devrilme hızı (km/s): ", need)
	expect(need.poyraz > 28 and need.poyraz < 60 and need.minibus < need.poyraz and need.simsek > need.poyraz * 1.3, "yüksek araç kolay, alçak araç zor devrilir")
	p = CarPhysics.new().setup(car("poyraz"))
	p.trip(1.0, 2.0)
	var top := 0.0
	for i in 400:
		p._tilt(1 / 120.0, 0.0)
		top = maxf(top, absf(p.tip))
	expect(top > 0.01 and p.tip == 0.0 and p.landed > 0.0 and not p.over, "hafif takılınca iki teker kalkar, geri iner (%.1f°)" % rad_to_deg(top))
	# Ücretler
	var ek := car("cekirge")
	var kv := car("kervan")
	expect(Game.tow_cost(ek) == 6000 and Game.tow_cost(kv) == 14000 and Game.crane_cost(ek) == 12000, "çekici ağır arabaya daha pahalı, vinç ayrıca ücretli")
	Game.s.garage = [ek]
	Game.s.cash = 5000
	Game.flip(ek, true)
	var d = JSON.parse_string(JSON.stringify(Game.s))
	Game._open(d)
	expect(Game.s.cash == 5000 - 18000 and not Game.s.garage[0].has("ters"), "ters dönmüşken oyunu kapatmak masraftan kurtarmaz")
	Game.new_game()

## Arabayı yola koyar; istenen kayma ve devrilme hızıyla bırakır.
func roll(c: Dictionary, v: Vector2, tip: float) -> void:
	Game.s.garage = [c]
	var q: Vector3 = m.world.town_pos(17, 22) if m.world_kind == "town" else Vector3.ZERO
	m.start_drive(c, [q.x, q.z + 1.75, 0.0])
	m.modal.visible = false
	m.town.city.traffic.clear()
	q = m.town.town_pos(17, 22)
	m.drive.pos = Vector2(q.x, q.z + 1.75)
	await frames(4)
	m.drive.vx = v.x
	m.drive.vy = v.y
	m.drive.tipv = tip

func _street() -> void:
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await frames(3)
	m.modal.visible = false
	Game.s.tips = ["welcome", "drive", "smoke", "walk"]
	Game.s.time = 720.0
	Game.s.cash = 100000
	var ends := {}
	var no := 0
	for q in [["poyraz", 12.0, 4.0], ["kervan", 9.0, -3.4], ["poyraz", 16.0, -6.0], ["minibus", 14.0, 3.6], ["simsek", 20.0, 9.0], ["cekirge", 10.0, 5.5], ["poyraz", 12.0, 5.0], ["poyraz", 12.0, 5.6], ["poyraz", 20.0, 7.0], ["poyraz", 14.0, 6.6], ["poyraz", 12.0, 7.6]]:
		if no > 5 and ends.size() == 2:
			break
		no += 1
		var c := car(q[0])
		await roll(c, Vector2(q[1], 0), q[2])
		var n := 0
		var lo := 9.0
		var hi := 0.0
		var hits := [0] # gövdenin sacı kaç kere vurdu; tam tekerine inen ezilmez
		var seen: Takla = null
		while (m.takla != null or n < 40) and not m.modal.visible and n < 900:
			await get_tree().process_frame
			n += 1
			if m.takla and seen == null:
				seen = m.takla
				seen.bumped.connect(func(at, _n, _v): hits[0] += int(at.y > 0.3))
				seen.crushed.connect(func(_at, _d): hits[0] += 1)
			if m.takla:
				lo = minf(lo, m.takla.global_position.y)
				hi = maxf(hi, m.takla.global_position.y)
			if n in [10, 35, 60, 90] or m.takla and m.takla.done and m.upside_t > 0.2 and m.upside_t < 0.22:
				await snap("%d_%d" % [no, n])
		var upside: bool = m.takla != null
		ends[upside] = true
		expect(m.ctl.modulate.a > 0.5 or upside, "düğmeler geri gelir")
		await snap("%d_son" % no)
		print("  %s: %.1f sn, %s, gövde %.1f..%.1f m, duruş %.2f" % [q[0], n / 60.0, "ters" if upside else "teker üstünde", lo, hi, m.car_node.global_basis.y.y])
		expect(n < 900 and lo > -0.6 and hi < 6.0 and hi > 0.3, "yuvarlanır, yere batmaz, durur")
		expect("dent" in c.defects and (c.has("tavan") or not c.dents.is_empty()) or not upside and hits[0] == 0, "gövde ezilir: tavan %s" % [c.get("tavan", [])])
		if upside:
			expect(m.modal.visible and c.get("ters", false), "ters kalınca çekici sorulur")
			var cash: int = Game.s.cash
			m._drive_quit()
			var b: Button = null
			for x: Button in m.modal.find_children("*", "Button", true, false):
				if x.is_visible_in_tree() and "Garaja çeksin" in x.text:
					b = x
			expect(b != null, "garaja çektirme düğmesi")
			if b:
				b.pressed.emit()
				await frames(4)
				expect(Game.s.cash == cash - Game.tow_cost(c) - Game.crane_cost(c) and m.screen == "garage" and m.takla == null and not c.has("ters"), "vinç ve çekici %d TL, araba garajda" % (cash - Game.s.cash))
				expect(m.car_node.global_basis.y.y > 0.99, "garajda düzgün durur")
		else:
			expect(m.screen == "drive" and not c.has("ters") and m.quit_b.visible, "teker üstüne düşen sürmeye devam eder")
	await _roof()
	await _rub()
	await _tested(3.9)
	await _tested(0.0) # devrilmezse ters çevrilip bırakılır
	expect(ends.size() == 2, "kimi ters kalır, kimi teker üstüne düşer")

## Satıcının arabasını deneme sürüşünde devirmek: hepsi oyuncunun cebinden.
func _tested(tip: float) -> void:
	Game._fill_market()
	var c: Dictionary = Game.s.market.filter(func(q): return q.loc or true)[0]
	c.loc = true
	var q: Vector3 = m.town.town_pos(17, 22)
	m.start_drive(c, [q.x, q.z + 1.75, 0.0], "test")
	m.modal.visible = false
	await frames(4)
	m.drive.vx = 12.0
	m.drive.tipv = tip
	var n := 0
	var fast := 0.0
	while not (m.modal.visible and m.takla) and n < 900 and (m.takla or n < 60):
		await get_tree().process_frame
		n += 1
		if m.takla == null:
			m.modal.visible = false # ipucu gibi araya giren pencere
		if m.takla:
			fast = maxf(fast, m.takla.linear_velocity.length())
	if m.takla == null:
		m._roll_over()
		m.takla.global_transform = Transform3D(Basis(Vector3.RIGHT, PI), m.takla.global_position + Vector3(0, 1.5, 0))
		m.takla.linear_velocity = Vector3.ZERO
		m.takla.angular_velocity = Vector3.ZERO
		n = 0
		while not m.modal.visible and n < 900:
			await get_tree().process_frame
			n += 1
	expect(fast < 25.0, "devrilen arabayı hiçbir şey fırlatmaz: en çok %.0f km/s" % (fast * 3.6))
	# Araya giren başka pencere soruyu silerse, o kapanınca soru yeniden gelir.
	m.ask("Araya giren", "Deneme", [["Tamam", Callable()]])
	m.modal.visible = false
	for i in 120:
		if m.modal.visible:
			break
		await get_tree().process_frame
	expect(m.modal.visible, "ters kalan deneme arabasında ödeme sorulur (%s)" % c.model)
	var cash: int = Game.s.cash
	var due: int = Game.tow_cost(c) + Game.crane_cost(c)
	for x: Button in m.modal.find_children("*", "Button", true, false):
		if x.is_visible_in_tree() and "Hepsini öde" in x.text:
			x.pressed.emit()
	await frames(6)
	expect(cash - Game.s.cash >= due + 1000 and m.screen == "walk" and m.takla == null and not c.has("ters"), "deneme sürüşünde devirince vinç, çekici ve hasar senden: %d" % (cash - Game.s.cash))

## Orta hızda duvara çarpıp gazla dayanmak arabayı devirmez.
func _rub() -> void:
	for a in [0.0, 0.5, 1.0]:
		var c := car("minibus")
		Game.s.garage = [c]
		var at: Vector3 = m.town.town_pos(17, 22)
		m.start_drive(c, [at.x, at.z, PI / 2 + a])
		m.modal.visible = false
		m.town.city.traffic.clear()
		m.ctl.on = true
		m.pad.set_process(false)
		m.pad.gas = 1.0
		m.drive.vx = 9.0
		var most := 0.0
		for i in 420:
			await get_tree().process_frame
			if m.takla:
				break
			m.drive.vx = maxf(m.drive.vx, 8.0) if m.drive.daze <= 0.0 else m.drive.vx
			most = maxf(most, absf(m.drive.tip))
		expect(m.takla == null, "30 km hızla duvara dayanınca devrilmez (%.1f°)" % rad_to_deg(most))
		m.pad.gas = 0.0
		m._takla_end()

## Tavan yere vurduğu köşeden çöker, sürücünün başı altında kalır, kaportacı düzeltir.
func _roof() -> void:
	var c := car("sahin")
	Game.crush(c, Vector3(0.7, 1.4, -0.6), 0.1)
	var one: Array = c.tavan.duplicate()
	expect(one[0] > one[1] * 1.5 and one[0] > one[2] * 1.5 and one[3] < one[0] * 0.4, "en çok vuran köşe çöker: %s" % [one])
	for i in 60:
		Game.crush(c, Vector3(0.7, 1.4, -0.6), 0.12)
	expect(c.tavan.max() <= 0.34, "tavan sonsuza dek ezilmez: %.2f m" % c.tavan.max())
	Game.dent(c)
	expect(Game.loss(c, "dent") > 0.1, "ezik tavan değer düşürür: %%%d" % (Game.loss(c, "dent") * 100))
	var d: Dictionary = CarMeta.M.sahin
	var r := [0.2, 0.05, 0.1, 0.02, Car.belt_of(d), float(d.top), float(d.cabin_f), float(d.cabin_r), float(d.side), false]
	var a := Car._sink(Vector3(0.4, d.top, -0.5), r)
	var b := Car._sink(Vector3(0.4, d.top, 0.5), r)
	expect(d.top - a.y > 0.08 and d.top - b.y < d.top - a.y and Car._sink(Vector3(0.4, 0.5, 0.7), r) == Vector3(0.4, 0.5, 0.7), "tavan iner, kapı altı yerinde kalır")
	Game.s.garage = [c]
	m.go("garage", c)
	m.modal.visible = false
	await frames(4)
	var n: Car = m.car_node
	var e: Vector3 = n.headroom(n.eye())
	expect(e.y < n.eye().y - 0.02 and e.y > 0.7, "sürücü başını eğer: %.2f yerine %.2f" % [n.eye().y, e.y])
	Game.s.cash = 9000000
	Game.repair(c, "dent")
	expect(not c.has("tavan") and not "dent" in c.defects, "kaportacı tavanı düzeltir")
	n.refresh(c)
	expect(n.sunk.max() == 0.0, "tavan eski yerinde")
