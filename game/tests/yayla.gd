extends Node
## Yayla: dağ yolu, köy, Dede'nin karlı gün arabası, yolda kalanlar, elle zincir takma. Araba yolu kendi kendine çıkar. SHOTS: klasör verilirse resim de çeker.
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
	m.modal.visible = false
	RenderingServer.render_loop_enabled = true
	for i in 8:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/yayla_%s.png" % [out, n])
	RenderingServer.render_loop_enabled = false

func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	RenderingServer.render_loop_enabled = out == ""
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await frames(3)
	m.modal.visible = false
	Game.s.tips = ["welcome", "drive", "smoke", "walk", "haggle"]
	Game.s.cash = 400000
	Game.s.xp = Game.xp_for(9)
	Game.s.level_seen = 9
	Game.s.story.at = Story.CHAPTERS.size()
	m.set_world("town")
	_shape(m.town)
	_shape2(m.town)
	_deals()
	if not OS.has_environment("YOL"):
		await _hands()
	if out == "":
		await _climb()
	else:
		await _view()
	print("YAYLA TAMAM" if bad == 0 else "YAYLA BOZUK %d" % bad)
	get_tree().quit(int(bad > 0))

## Doruk: kuzeydoğudaki dağ.
func _shape2(w: World) -> void:
	w.doruk.bring()
	var r := w.doruk.rd
	var steep := 0.0
	var off := 0
	for i in range(1, r.size() - 1):
		steep = maxf(steep, absf(r[i + 1].y - r[i].y) / Vector2(r[i + 1].x - r[i].x, r[i + 1].z - r[i].z).length())
		for k in 4:
			var p := r[i].lerp(r[i + 1], k / 4.0)
			off += int(w._val(p) != 0 or absf(w.ground(p) - p.y) > 0.35 or not w.inside(p))
	expect(off == 0, "Doruk yolu boydan boya asfalt (%d bozuk)" % off)
	expect(steep > 0.12 and steep < 0.16 and r[-1].y > 135, "Doruk %.0f m, en dik %%%.1f" % [r[-1].y, steep * 100])
	var on := DorukData.TREES.filter(func(t): return Dag.val(Vector3(t[0], 0, t[2])) != 2)
	expect(on.is_empty(), "Doruk yolunda ağaç yok %s" % str(on.slice(0, 4)))
	var home := Harita.home_pos()
	for q in [[home, r[-1]], [r[-1], home], [Yayla.spot().pos, r[-1]]]:
		var way := w.route(q[0], q[1])
		var jump := 0.0
		for i in range(2, way.size() - 1):
			jump = maxf(jump, Vector2(way[i].x - way[i - 1].x, way[i].z - way[i - 1].z).length())
		if jump > 22:
			for i in range(1, way.size()):
				if way[i].distance_to(way[i - 1]) > 22:
					print(way.slice(i - 3, i + 3))
		expect(way.size() > 100 and jump < 22 and way[-1].distance_to(q[1]) < 1, "yol çizilir, kopmaz (%.0f m)" % jump)
	Hava.data()
	expect(Hava.snow_at(r[-1]) > 0.4 and Hava.snow_at(r[20]) < 0.1, "Doruk'un başında kar hiç kalkmaz")
	expect(Dag.val(Vector3(700, 0, 0)) == 255 and not Dag.near(Vector3(826, 0, -180)), "şehir dağ sayılmaz")

func _shape(w: World) -> void:
	Dag.at(Vector3.ZERO)
	var steep := 0.0
	var off := 0
	for i in range(2, Dag.road.size() - 1):
		var a: Vector3 = Dag.road[i]
		var b: Vector3 = Dag.road[i + 1]
		steep = maxf(steep, absf(b.y - a.y) / Vector2(b.x - a.x, b.z - a.z).length())
		for k in 4:
			var p := a.lerp(b, k / 4.0)
			off += int(Dag.val(p) != 0 or absf(w.ground(p) - p.y) > 0.35)
	expect(off == 0, "yol boydan boya asfalt ve yüksekliği doğru (%d bozuk)" % off)
	expect(steep > 0.1 and steep < 0.15, "en dik yer %%%.1f" % (steep * 100))
	expect(Dag.road[-1].y > 90, "köy %.0f metre yukarıda" % Dag.road[-1].y)
	var near := 0
	for t in DagData.TREES:
		near += int(Dag.val(Vector3(t[0], 0, t[2])) != 2)
	expect(near == 0, "yolda, köyde ağaç yok (%d)" % near)
	var home := Harita.home_pos()
	var r := w.route(home, Yayla.spot().pos)
	expect(r.size() > 100 and r[-1].distance_to(Yayla.spot().pos) < 1, "haritadan köye yol çizilir")
	var jump := 0.0
	for i in range(1, r.size() - 1):
		jump = maxf(jump, Vector2(r[i].x - r[i - 1].x, r[i].z - r[i - 1].z).length())
	expect(jump < 22, "çizilen yol kopmaz (en uzun adım %.0f m)" % jump)
	r = w.route(Yayla.spot().pos, home)
	expect(r[-1].distance_to(home) < 1 and r.size() > 100, "köyden eve dönüş yolu")
	var shop := Zincir.shop()
	for p in [Yayla.spot().pos, shop, Dag.road[-3]]:
		expect(not w.blocked(p, 0.3), "ayak basılır: %s" % p)

func _winter(snow: float) -> void:
	Game.s.day = 10
	Game.s.time = 720.0
	Hava.force = "bulut"
	var d := Hava.data()
	d.an = Game.now()
	d.kar = snow
	d.islak = 0.0

func _deals() -> void:
	Game.s.day = 24
	Hava.data().kar = 0.0
	Hava.data().an = Game.now()
	expect(not Yayla.snowy() and not Yayla.offer() and Yayla.stuck().is_empty(), "yazın Dede araba satmaz")
	_winter(0.7)
	expect(Yayla.snowy() and Yayla.offer(), "karlı gün araba çıkar")
	var c := Yayla.car()
	expect(c.has("nadir") and not "sahte" in c.defects and c.known.size() == c.defects.size(), "Dede'nin arabası nadir ve dürüst")
	expect(c.ask < Game.real_value(c) * 0.9 and c.ask > Game.real_value(c) * 0.6, "fiyatı cazip: %s, değeri %s" % [Data.money(c.ask), Data.money(int(Game.real_value(c)))])
	expect(not Yayla.offer(), "günde bir araba")
	expect(Yayla.stuck().size() == 2, "yolda kalanlar var")
	var q: Dictionary = Yayla.stuck()[0]
	expect(Dag.val(q.pos) in [0, 3], "yolda kalan araba yolun kenarında")
	expect(Yayla.tow_block(q.pos) != "", "araba yanında değilken yardım edilmez")
	Game.s.garage = [{"id": 77, "model": "keci", "color": "Siyah", "defects": [], "known": [], "plate": "34 KR 1", "fuel": 80.0, "km": 9000, "paid": 1, "spent": 1, "listed": 0, "buyers": [], "year": 2005, "dents": [], "mods": {}, "out": [q.pos.x + 6.0, q.pos.z, 0.0]}]
	expect(Yayla.tow_block(q.pos) == "", "4x4 çeker")
	var had: int = Game.s.cash
	Yayla.rescue(q.i)
	expect(Game.s.cash == had + Yayla.pay() and Yayla.stuck().size() == 1, "yardımın karşılığı gelir")
	Game.s.day = 11
	Game.next_day()
	expect(Game.s.market.filter(func(x): return int(x.spot) == Yayla.SPOT and x.id == c.id).is_empty(), "ertesi gün o araba gider")
	# Yaban: güven, alışveriş ve seviye tamamlanmadan çıkmaz; bir tane alınır.
	var was: Dictionary = {"xp": Game.s.xp, "cash": Game.s.cash, "yayla": Yayla.data().duplicate(true), "garage": Game.s.garage}
	Game.s.garage = []
	Game.s.xp = Game.xp_for(20)
	Yayla.data().helped = Yayla.TRUST
	expect(not Yayla.trusted(), "Dede'den araba almadan Yaban verilmez")
	Game.s.market.append(Yayla.make())
	Game.s.cash = 50000000
	Game._buy(Yayla.car(), 1000)
	expect(int(Yayla.data().got) == 1 and Yayla.trusted(), "Dede'den alınan araba sayılır")
	_winter(0.7)
	Yayla.data().day = 0
	expect(Yayla.offer() and Yayla.car().model == "yaban" and Yayla.car().ask > 1700000 and not Yayla.car().has("nadir"), "güvenen Dede Yaban'ı verir: %s" % Data.money(Yayla.car().get("ask", 0)))
	Game._buy(Yayla.car(), int(Yayla.car().ask))
	expect(Yayla.owns("yaban") and not Yayla.yaban_due() and Yayla.make().model != "yaban", "Yaban bir tanedir")
	Game.s.garage = was.garage
	Game.s.xp = was.xp
	Game.s.cash = was.cash
	Game.s["yayla"] = was.yayla

func _hands() -> void:
	_winter(0.7)
	Game.s.garage = [_car(900, "poyraz")]
	var c: Dictionary = Game.s.garage[0]
	var p := Dag.road[14] + Vector3(0, 0, 0)
	c["out"] = [p.x, p.z, 0.0]
	m.outside.enter(p + Vector3(-1.0, 0, 3.0), PI)
	await frames(20)
	var q: Dictionary = m.town.city.stands[900]
	expect(q.car != null and absf(q.car.position.y - Dag.height(p)) < 0.5, "araba yokuşta yerinde durur")
	var i: int = Zincir.driven(c)[0]
	var at: Vector3 = q.car.to_global(q.car.wheels[i].position + Vector3(0, 0, 0.8))
	expect(Zincir.job(q.car, c, at).is_empty(), "zincir yokken takılmaz")
	var had: int = Game.s.cash
	Zincir.buy(1 - Zincir.big(c))
	expect(Zincir.job(q.car, c, at).is_empty(), "başka boy zincir olmaz")
	expect(Zincir.buy(Zincir.big(c)) and Game.s.cash == had - Zincir.PRICE[0] - Zincir.PRICE[1], "zincir pahalıdır")
	for w in Zincir.driven(c):
		at = q.car.to_global(q.car.wheels[w].position + Vector3(0, 0, 0.8 * signf(q.car.wheels[w].position.z)))
		expect(Zincir.job(q.car, c, at) == [w, true], "tekerin yanında düğme çıkar")
		m.outside.pos = at
		var z := Zincir.new()
		m.outside.work = z
		m.go("zincir")
		z.open(m, q, w, true)
		for k in 4:
			z.stroke(0)
			await frames(20)
			if k == 1:
				await snap("ser")
		expect(z.step == 1, "serildi")
		var tries := 0
		while z.step == 1 and tries < 2000:
			if z._needle() > z._zone().x + 0.02 and z._needle() < z._zone().y - 0.02:
				z.tap()
				if z.prog > 0.3 and z.prog < 0.4:
					await snap("kanca")
				await frames(20)
			tries += 1
			await frames(1)
		for k in 7:
			z.stroke(1 if k % 2 else -1)
		expect(z.step == 3, "oturdu")
		var taps := 0
		while is_instance_valid(z) and z.step == 3 and taps < 90 and not z.is_queued_for_deletion():
			z.tap()
			taps += 1
			await frames(11)
			if taps == 6:
				await snap("ger")
		expect(taps > 11 and taps < 60, "germek uğraştırır (%d dokunuş)" % taps)
		await frames(3)
	expect(Hava.chained(c) and c.gergi.values().min() >= 0.99, "zincir takıldı")
	expect(q.car.wheels[i].has_node("zincir"), "zincir tekerde görünür")
	m.outside.pos = q.car.to_global(Vector3(-1.5, 0, 3.4))
	m.outside.cyaw = PI * 0.9
	await frames(40)
	await snap("takili")
	m.outside.enter(Zincir.shop() + Vector3(2.5, 0, 4), PI)
	await frames(40)
	await snap("zincirci")
	m.outside.enter(Yayla.spot().pos + Vector3(6, 0, 5), -2.4)
	await frames(40)
	await snap("dede")
	var k: Dictionary = Yayla.stuck()[0]
	m.outside.enter(k.pos + k.side * -5.0 + Vector3(3, 0, 0), atan2(k.side.x, k.side.z))
	await frames(40)
	await snap("kalan")
	# Aşınma: uyarak gidince uzun dayanır, hızlı gidince kopar.
	var d := c.duplicate(true)
	var s := 0.0
	while Zincir.drive(d, 40.0, 0.7, 1.0) != "koptu" and s < 5000:
		s += 1
	expect(s > 400, "40 ile %.0f km dayanır" % (s * 40 / 3600))
	d = c.duplicate(true)
	s = 0
	while Zincir.drive(d, 80.0, 0.7, 1.0) != "koptu" and s < 5000:
		s += 1
	expect(s < 20 and not Hava.chained(d), "80 ile %.0f saniyede kopar" % s)
	d = c.duplicate(true)
	d.gergi[str(i)] = 0.5
	s = 0
	while Zincir.drive(d, 40.0, 0.7, 1.0) != "koptu" and s < 5000:
		s += 1
	expect(s < 200, "gevşek zincir %.0f saniyede kopar" % s)
	for w in Zincir.driven(c):
		Zincir.take(c, w)
	expect(not Hava.chained(c) and Zincir.sets(c).size() == 1, "sökülünce bagaja döner")

func _car(id: int, model: String) -> Dictionary:
	return {"id": id, "model": model, "color": "Kırmızı", "defects": [], "known": [], "plate": "34 YYL 34", "fuel": 100.0, "km": 84210, "paid": 1, "spent": 1, "listed": 0, "buyers": [], "year": 2010, "dents": [], "mods": {}}

func follow(pts: Array, speed: float, secs: float, stop: Callable) -> bool:
	var i := 0
	for f in int(secs * 60):
		var p := Vector2(m.drive.pos)
		while i < pts.size() - 1 and p.distance_to(pts[i]) < 9.0:
			i += 1
		var d := (pts[i] - p) as Vector2
		var err := wrapf(-d.angle() - m.drive.angle, -PI, PI)
		m.pad.steer = clampf(-err * 2.2, -1, 1)
		var want := speed * clampf(1.15 - absf(err) * 1.4, 0.35, 1.0)
		m.pad.gas = clampf((want - m.drive.kmh()) * 0.12, 0, 1)
		m.pad.brake = clampf((m.drive.kmh() - want - 6) * 0.06, 0, 0.8)
		await get_tree().process_frame
		if stop.call():
			return true
	return false

func _line(r: PackedVector3Array, from: Vector2) -> Array:
	var pts := [from]
	for i in range(2, r.size() - 4):
		var t := ((r[i + 1] - r[i]) * Vector3(1, 0, 1)).normalized()
		pts.append(Vector2(r[i].x - t.z * 1.9, r[i].z + t.x * 1.9))
	return pts

func _climb() -> void:
	for q in [["zirve", 0.8, false, 42.0, true, true], ["toros", 0.0, false, 46.0, true, true], ["poyraz", 0.0, false, 55.0, true], ["poyraz", 0.8, false, 40.0, false], ["poyraz", 0.8, true, 40.0, true], ["keci", 0.8, false, 38.0, true]]:
		_winter(q[1])
		var north: bool = q.size() > 5
		var pts := _line(m.town.doruk.rd, Vector2(827.9, -184)) if north else _line(Dag.road, Vector2(-254, -26.2))
		if q[1] == 0.0:
			Game.s.day = 24
			Hava.data().an = Game.now()
		var c := _car(900, q[0])
		if q[2]:
			c.merge({"gergi": {}, "zincir": 1})
			for i in Zincir.driven(c):
				c.gergi[str(i)] = 1.0
		Game.s.garage = [c]
		Yayla.data().kurtar = {"day": Game.s.day, "done": [0, 1]}
		Zirve.data().merge({"day": Game.s.day, "done": [0, 1]}, true)
		m.start_drive(c, [827.9, -178.0, PI / 2] if north else [-247.0, -26.2, PI])
		m.modal.visible = false
		m.pad.set_process(false)
		m.town.city.traffic.clear()
		m.ctl.tap("motor")
		await frames(120)
		if Data.MODELS[c.model].get("four", false):
			m.drive.mode = 1
		var top := [0.0, 0.0]
		var hits := []
		var ok := await follow(pts, q[3], 260.0 if q[4] or north else 90.0, func():
			top[0] = maxf(top[0], m.car_node.position.y)
			top[1] += 1.0 / 60
			if c.dents.size() > hits.size():
				hits.append([m.drive.pos.round(), roundi(m.drive.kmh())])
			m.town.city.traffic.clear()
			return m.drive.pos.distance_to(pts[-1]) < 12)
		var said := "%s %s%s: %.0f m'ye çıktı, %.0f sn, %d ezik (x %.0f z %.0f)" % [q[0], "karda" if q[1] > 0 else "kuruda", " zincirli" if q[2] else "", top[0], top[1], c.dents.size(), m.drive.pos.x, m.drive.pos.y] + ("" if hits.is_empty() else " " + str(hits))
		expect(ok == q[4] and (c.dents.is_empty() or not q[4]), said)
	Hava.force = ""

## Resim: karda dağ yolunda sürüş.
func _view() -> void:
	_winter(0.8)
	Hava.force = "kar"
	var c := _car(900, "keci")
	Game.s.garage = [c]
	var i := 60
	for q in [["surus", false], ["ic", true]]:
		var a: Vector3 = Dag.road[i]
		var t: Vector3 = (Dag.road[i + 1] - a).normalized()
		m.start_drive(c, [a.x - t.z * -1.0 * -1.9, a.z + t.x * 1.9, atan2(-t.z, t.x)])
		m.modal.visible = false
		m.ctl.tap("motor")
		m.cabin = q[1]
		await frames(90)
		await snap(q[0])
		i = 92
