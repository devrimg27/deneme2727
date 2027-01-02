extends Node
## Yayaya çarpma: insan savrulur, yere düşer, hafifse kalkar, ağırsa ambulans alır; dava ve kan parası. SHOTS: klasör verilirse resim çeker.
var bad := 0
var m
var out := OS.get_environment("SHOTS")
var eye: Camera3D

func expect(ok: bool, what: String) -> void:
	print("  tamam  " if ok else "HATA: ", what)
	bad += int(not ok)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func snap(n: String) -> void:
	if out == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	RenderingServer.render_loop_enabled = false

func _ready() -> void:
	seed(5)
	Game.autosave = false
	Game.new_game()
	Game.rng.seed = 5
	RenderingServer.render_loop_enabled = out == ""
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await frames(3)
	m.modal.visible = false
	Game.s.tips = ["welcome", "drive", "smoke", "walk", "bump", "kasis"]
	var c := {"id": 900, "model": OS.get_environment("CAR") if OS.has_environment("CAR") else "poyraz", "color": "Kırmızı", "defects": [], "known": [], "plate": "34 YAYA 34", "fuel": 100.0, "km": 84210, "paid": 1, "spent": 1, "listed": 0, "buyers": [], "year": 2015}
	Game.s.garage = [c]
	m.start_drive(c, [World.new().town_pos(30, 19).x + 14.0, World.new().town_pos(30, 19).z + 1.8, 0.0])
	m.modal.visible = false
	m.pad.set_process(false)
	m.ctl.tap("motor")
	await frames(120)
	eye = Camera3D.new()
	eye.fov = 50
	add_child(eye)
	for k in [18.0, 38.0, 70.0]:
		await _hit(k, false)
	await _hit(40.0, true)
	_rules()
	print("YAYA TAMAM" if bad == 0 else "YAYA BOZUK %d" % bad)
	get_tree().quit(int(bad > 0))

func _hit(kmh: float, rescue: bool) -> void:
	var w: World = m.town
	var city: City = w.city
	if not rescue:
		city.traffic.clear()
	city.next_crash = 1e9
	city.next_ambulance = 1e9
	city.next_patrol = 1e9
	m.hurt = {}
	var o := w.town_pos(32, 19) + Vector3(-9, 0, 1.75)
	var a := {"pos": o + Vector3(18, 0, 0), "turn": 0.0, "look": ["y1", "y5", "y6"][int(kmh) % 3], "pose": "", "chat": -1, "car": null, "man": null}
	city.folk.append(a)
	m.drive.pos = Vector2(o.x, o.z)
	m.drive.angle = 0.0
	m.drive.yaw = 0.0
	m.drive.set_velocity(Vector2(kmh / 3.6, 0))
	var n := 0
	while not a.has("down") and n < 600:
		if a.man == null:
			m.drive.pos = Vector2(o.x, o.z)
		m.drive.set_velocity(Vector2(kmh / 3.6, 0))
		await frames(1)
		n += 1
	if not a.has("down"):
		expect(false, "%d km/sa çarpma algılanır" % kmh)
		return
	var s: Savrul = a.down
	var worst := 0.0
	var pic := 0
	var shots := [0, 4, 9, 15, 24, 40, 70, 130]
	for i in 420:
		if i < 150:
			m.pad.brake = 1.0
		if out != "" and i in shots and not rescue:
			eye.look_at_from_position(a.pos + Vector3(5.0 + way(i), 2.2, 8.5), Vector3(a.pos.x + 3.0 + way(i), 0.9, a.pos.z))
			eye.make_current()
			await snap("%d_%d" % [int(kmh), pic])
			pic += 1
		await frames(1)
		m.modal.visible = false
		if s.state <= Savrul.LIE and s.man and is_instance_valid(s.man):
			for r in s.rest:
				worst = maxf(worst, absf(s.p[r[0]].distance_to(s.p[r[1]]) - r[2]))
		if s.state == Savrul.LIE and s.stays:
			break
	m.pad.brake = 0.0
	print("   %d km/sa: yükseklik %.2f m, uçuş %.1f m, eklem hatası %.3f, hâl %d" % [kmh, s.top_y, s.way, worst, s.state])
	expect(worst < 0.09, "gövde dağılmaz")
	if kmh < 25:
		expect(not s.stays, "hafif çarpılan yaralı sayılmaz")
		var i := 0
		while s.state != Savrul.GONE and i < 1500:
			if out != "" and i in [20, 60, 90, 160]:
				eye.look_at_from_position(s.spot() + Vector3(1.0, 1.6, 4.5), s.spot() + Vector3(0, 0.8, 0))
				eye.make_current()
				await snap("kalk_%d" % i)
			await frames(1)
			i += 1
		expect(s.state == Savrul.GONE and a.man != null and not a.has("down") and not a.man.limp, "kalkar, yoluna döner")
		return
	expect(s.way > kmh * 0.045 and s.way < kmh * 0.75, "hızına göre savrulur (%.1f m)" % s.way)
	expect(s.top_y > 0.1, "havalanır (%.2f m)" % s.top_y)
	expect(s.state == Savrul.LIE and Array(s.p.slice(0, 3)).all(func(x): return x.y < w.ground(x) + 0.75), "yere serilir")
	expect(not m.hurt.is_empty(), "kaza kaydı açılır")
	if not rescue:
		city._carry_off(s)
		return
	m.hurt.dead = false
	m._hurt_help()
	m.hurt.stage = 1
	expect(not city.siren.is_empty(), "ambulans çıkar")
	var i := 0
	var saw := false
	while s.state != Savrul.GONE and i < 60 * 110:
		await frames(1)
		m.modal.visible = false
		if city.rescue.has("load") and not saw:
			saw = true
			await frames(45)
			if out != "":
				eye.look_at_from_position(s.spot() + Vector3(3.2, 2.0, 4.2), s.spot())
				eye.make_current()
				await snap("sedye")
		i += 1
	print("   ambulans %.0f saniyede aldı" % (i / 60.0))
	expect(saw and s.state == Savrul.GONE, "ambulans yaralıyı sedyeyle alır")

func way(i: int) -> float:
	return minf(i * 0.12, 6.0)

func _rules() -> void:
	Game.s.cases.clear()
	Game.s.cash = 500000
	var q := Game.sue_hit("Deneme Bey", 70, true, false)
	expect(q.claim >= 45000 and q.claim <= 260000, "kan parası varlığın yarısını geçmez (%d)" % q.claim)
	expect(Game.make_peace(q) and q.stage == "anlasma", "kan parası ödenince dava düşer")
	var news := []
	for i in 40:
		q = Game.sue_hit("Deneme Bey", 40, false, i % 2 == 0)
		q.side = "avukat" if i % 3 == 0 else "kendin"
		Game._judge(q, news)
	expect(news.size() == 40 and Game.guilty() == 0, "duruşma sonuçlanır, araba satışına bulaşmaz")
	expect(not Game.hit_kills(30) and not Game.hit_kills(44), "yavaş çarpma öldürmez")
	m.go("dava")
	expect(m.screen == "dava", "Mahkeme sayfası açılır")
