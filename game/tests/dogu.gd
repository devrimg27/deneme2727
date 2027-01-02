extends Node
## Köprü yolu, ücretli test pisti, kasis ve çukurlar: araba kendi kendine sürülür. SHOTS: klasör verilirse resim de çeker.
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
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/dogu_%s.png" % [out, n])
	RenderingServer.render_loop_enabled = false

func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	RenderingServer.render_loop_enabled = out == ""
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await frames(3)
	m.modal.visible = false
	Game.s.tips = ["welcome", "drive", "smoke", "walk"]
	Game.s.cash = 1000
	var c := {"id": 900, "model": OS.get_environment("CAR") if OS.has_environment("CAR") else "poyraz", "color": "Kırmızı", "defects": [], "known": [], "plate": "34 PİST 34", "fuel": 100.0, "km": 84210, "paid": 1, "spent": 1, "listed": 0, "buyers": [], "year": 2015}
	Game.s.garage = [c]
	m.start_drive(c, [884.0, -82.2, 0.0])
	m.modal.visible = false
	m.pad.set_process(false)
	m.town.city.traffic.clear()
	m.ctl.tap("motor")
	await frames(140)
	var w: World = m.town
	_plan(w)
	await _mouth(w, c)
	await _bridge(w)
	await _track(w, c)
	await _bumps(w, c)
	print("DOĞU TAMAM" if bad == 0 else "DOĞU BOZUK %d" % bad)
	get_tree().quit(int(bad > 0))

func _plan(w: World) -> void:
	expect(load("res://models/sehir/dogu_yer.png") is Image, "yer haritası doku değil (telefonda sıkışıp bozulmaz)")
	Dogu._cell(Vector3.ZERO)
	var kinds := {}
	for v in Dogu._yer:
		kinds[v] = 1
	expect(kinds.keys().all(func(v): return v in [0, 2, 3, 255]), "yer haritasında yalnız 0, 2, 3, 255 var (%d çeşit)" % kinds.size())
	var r: Array = w.route(Harita.home_pos(), Vector3(994, 0, -28))
	expect(r.size() > 20 and r.any(func(p): return p.distance_to(Vector3(897, 0, Dogu.ZB)) < 6), "haritadan piste yol çizilir")
	r = w.route(Harita.home_pos(), Vector3(979, 20, 250))
	expect(r.any(func(p): return p.distance_to(Vector3(897, 0, Dogu.ZA)) < 6), "haritadan köprüye yol çizilir")
	r = w.route(Vector3(1300, 0, 129), Harita.home_pos())
	expect(r.any(func(p): return p.distance_to(Vector3(897, 0, Dogu.ZB)) < 6) and r[-1].distance_to(Harita.home_pos()) < 1, "pistten eve dönüş yolu")
	var last := Dogu.deck(Vector3(910, 0, Dogu.ZA))
	var steep := 0.0
	for i in range(1, 380):
		var p := _on_ramp(i)
		var h := w.ground(Vector3(p.x, last, p.z))
		steep = maxf(steep, absf(h - last))
		last = h
	expect(steep < 0.11 and absf(last - Dogu.TOP) < 0.01, "köprü yolu kesintisiz tırmanır (en dik %.3f)" % steep)
	expect(Bozuk.humps.size() >= 14 and Bozuk.holes.size() >= 28, "%d kasis, %d çukur" % [Bozuk.humps.size(), Bozuk.holes.size()])
	for q in Bozuk.holes:
		if w._val(q[0]) != 0:
			expect(false, "çukur asfaltta değil: %s" % q[0])
	expect(Dogu.val(Vector3(979, 0.0, -28)) == 0 and w.ground(Vector3(979, 0, -28)) < 0.1 and w.ground(Vector3(979, 6.5, -28)) > 5.5, "pist yolu köprünün altından geçer")

func _on_ramp(i: float) -> Vector3:
	var s := i + 6.0
	if s < Dogu.L0:
		return Vector3(903.5 + s, 0, Dogu.ZA)
	if s < Dogu.L1:
		var a := (s - Dogu.L0) / Dogu.ARC
		return Vector3(Dogu.BX - Dogu.ARC + Dogu.ARC * sin(a), 0, Dogu.ZA + Dogu.ARC - Dogu.ARC * cos(a))
	return Vector3(Dogu.BX, 0, Dogu.ZA + Dogu.ARC + s - Dogu.L1)

## Noktaları izleyerek sürer; dur işlevi true dönünce ya da süre dolunca biter.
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

## Sokaktan sapağa dönülür: park etmiş arabalar yolu kapatmamalı.
func _mouth(w: World, c: Dictionary) -> void:
	for q in w.city.parked:
		if q.pos.x > 880 and (absf(q.pos.z - Dogu.ZA) < 14 or absf(q.pos.z - Dogu.ZB) < 14):
			expect(false, "sapağın ağzında park etmiş araba: %s" % q.pos)
	for z in [Dogu.ZA, Dogu.ZB]:
		for way in [["kuzeyden", [894.8, z - 45, -PI / 2], [Vector2(894.8, z - 14), Vector2(896.5, z - 4)]], ["güneyden", [899.2, z + 45, PI / 2], [Vector2(899.2, z + 11), Vector2(903, z + 0.5)]]]:
			c.dents = []
			c.defects = []
			m.start_drive(c, way[1])
			m.modal.visible = false
			m.ctl.tap("motor")
			await frames(100)
			w.city.traffic.clear()
			var ok := await follow(way[2] + [Vector2(908, z + 1.8), Vector2(925, z + 2.4), Vector2(940, z + 4)], 32, 16, func(): return m.drive.pos.x > 922)
			expect(ok and c.dents.is_empty(), "%s %s sapağına dönülür (x %.0f z %.0f)" % [way[0], "köprü" if z == Dogu.ZA else "pist", m.drive.pos.x, m.drive.pos.y])
	c.dents = []
	c.defects = []
	m.start_drive(c, [884.0, -82.2, 0.0])
	m.modal.visible = false
	m.ctl.tap("motor")
	await frames(140)

func _bridge(w: World) -> void:
	var pts := [Vector2(893, -82.2)]
	for i in range(0, 390, 10):
		var p := _on_ramp(i)
		var q := _on_ramp(i + 1.0)
		var t := Vector2(q.x - p.x, q.z - p.z).normalized()
		pts.append(Vector2(p.x, p.z) + Vector2(-t.y, t.x) * 2.4)
	var hurt: int = m.cur.get("dents", []).size()
	var ok := await follow(pts, 65, 45, func(): return m.drive.pos.y > 225)
	expect(ok and absf(m.car_node.position.y - Dogu.TOP) < 0.2, "araba köprüye çıktı (x %.0f z %.0f y %.1f)" % [m.drive.pos.x, m.drive.pos.y, m.car_node.position.y])
	expect(m.cur.get("dents", []).size() == hurt, "yolda bir yere çarpmadı")
	await snap("kopru")
	m.pad.gas = 0.0
	m.pad.brake = 1.0
	await frames(150)
	var at: Vector2 = m.drive.pos
	m.pad.brake = 0.0
	await frames(60)
	expect(at.distance_to(m.drive.pos) < 0.4, "köprüde duran araba yerinde kalır")
	# Şantiyenin betonu geçirmez.
	await follow([Vector2(976.5, 255), Vector2(978.5, 275), Vector2(979, 400)], 22, 22, func(): return m.drive.pos.y > 300)
	expect(m.drive.pos.y < Dogu.BLOCK and m.drive.pos.y > 270 and m.car_node.position.y > 19, "şantiye yolu kapatır (z %.0f)" % m.drive.pos.y)
	await snap("santiye")
	m.modal.visible = false

func _track(w: World, c: Dictionary) -> void:
	c.dents = []
	c.defects = []
	m.start_drive(c, [958.0, -26.2, 0.0])
	m.modal.visible = false
	m.ctl.tap("motor")
	await frames(140)
	await follow([Vector2(1100, -26.2)], 25, 14, func(): return false)
	expect(m.drive.pos.x < Dogu.GATE and w.dogu.open == 0.0, "ödemeden kapı açılmaz (x %.0f)" % m.drive.pos.x)
	m.pad.gas = 0.0
	await frames(60)
	expect(m._drive_near() == "pist", "kapıda giriş düğmesi çıkar")
	await snap("kapi")
	m._drive_act()
	expect(not w.dogu.paid, "parası yetmeyen giremez")
	Game.s.cash = 5000
	m._drive_act()
	expect(w.dogu.paid and Game.s.cash == 5000 - Dogu.FEE, "ücret alınır")
	m.modal.visible = false
	await frames(70)
	c.dents = []
	# Tur: pist çizgisi, girişe en yakın yerden başlanır (yön: düzlükte doğuya).
	var line := []
	for p in DoguData.TRACK:
		line.append(p)
	var best := 0
	for i in line.size():
		if line[i].distance_to(Vector2(1034, -24)) < line[best].distance_to(Vector2(1034, -24)):
			best = i
	var pts := [Vector2(1012, -27)]
	for k in line.size() * 2 + 8:
		pts.append(line[(best + 2 + k) % line.size()])
	var fines: int = Game.s.cash
	var ok := await follow(pts, 84, 150, func(): return w.dogu.laps >= 1)
	expect(ok and w.dogu.best > 30.0, "tam tur ölçülür: %s, en yüksek %d km/s" % [Dogu.clock(w.dogu.best), w.dogu.top_speed])
	expect(Game.s.pist == snappedf(w.dogu.best, 0.01) and Game.s.cash == fines, "rekor yazılır, pistte ceza yoktur")
	await snap("pist")
	if out != "":
		m.cabin = false
		await follow([Vector2(1290, 130), Vector2(1340, 129)], 60, 4, func(): return false)
		await snap("pist2")
		m.harita.open()
		m.harita.mid = Vector2(1120, -20)
		m.harita._zoom_by(0.95)
		await snap("harita")
		m.harita.close()

func _bumps(w: World, c: Dictionary) -> void:
	c.dents = []
	c.defects = []
	m.start_drive(c, [1122.0, 103.6, 0.0])
	m.modal.visible = false
	m.ctl.tap("motor")
	await frames(140)
	var pts := [Vector2(1135, 103.6), Vector2(1150, 103.6), Vector2(1182, 103.6)]
	await follow(pts, 25, 15, func():
		var q = m.car_node
		set_meta("hi", maxf(get_meta("hi", 0.0), q.position.y))
		set_meta("pit", maxf(get_meta("pit", 0.0), absf(q.get_meta("tilt").y)))
		set_meta("yay", maxf(get_meta("yay", 0.0), absf(q.yay.y)))
		return m.drive.pos.x > 1149)
	expect(get_meta("hi") > 0.02 and get_meta("pit") > 0.012 and get_meta("yay") > 0.01, "kasiste araba kalkar, yaylar çalışır (%.3f m, %.3f, %.3f m)" % [get_meta("hi"), get_meta("pit"), get_meta("yay")])
	await snap("kasis")
	m.cabin = false
	set_meta("dip", 0.0)
	await follow(pts, 25, 15, func():
		for h in m.car_node.get_meta("feet"):
			set_meta("dip", minf(get_meta("dip"), h))
		return m.drive.pos.x > 1175)
	await snap("cukur")
	expect(get_meta("dip") < -0.03, "teker çukura iner (%.3f m)" % get_meta("dip"))
	expect(m.cur.get("dents", []).is_empty() and m.takla == null, "kasis ve çukur arabayı bozmaz, devirmez")
