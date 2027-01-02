extends Node
## Garaj: kepenk yaklaşınca açılır; yürüyerek ve arabayla girilip çıkılır; her basamakta yatak, alet, kapı ve arabalar ulaşılır.
## SHOTS=klasör verilirse resim de çeker. BAK=0,2 yalnız o basamaklar; y yürüyüş, s sürüş. SAAT=1320 gece, KADEME=4 zayıf telefon.
var out := OS.get_environment("SHOTS")
var m
var bad := 0

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func expect(ok: bool, what: String) -> void:
	print("  tamam  " if ok else "HATA: ", what)
	bad += int(not ok)

func snap(n: String) -> void:
	if out == "":
		return
	await frames(3)
	RenderingServer.render_loop_enabled = true
	await frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")
	if m.lens.ayna and OS.has_environment("AYNA"):
		m.lens.ayna.get_texture().get_image().save_png(out + "/" + n + "_ayna.png")
	print("KARE ", n, " çizim ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " üçgen ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	RenderingServer.render_loop_enabled = false

func car(model: String, color: String) -> Dictionary:
	var c := Game.make_car()
	c.merge({"model": model, "defects": [], "known": [], "mastered": true, "color": color, "fuel": 60.0}, true)
	return c

func calm() -> void:
	m.modal.visible = false

func _ready() -> void:
	Game.autosave = false
	RenderingServer.render_loop_enabled = false
	Game.rng.seed = 21
	Game.new_game()
	Game.s.xp = Game.xp_for(30)
	Game.s.level_seen = 30
	Game.s.story = {"at": 99, "day": 0}
	Game.s.time = float(OS.get_environment("SAAT")) if OS.has_environment("SAAT") else 660.0
	m = load("res://main.tscn").instantiate()
	add_child(m)
	m.ctl.auto = true
	m.auto_turn = false
	if OS.has_environment("KADEME"): # zayıf telefonun görüntüsü
		Game.s.gfx = "elle"
		m.quality(int(OS.get_environment("KADEME")))
	await frames(10)
	var list := ["yoruk", "sahin", "toros", "karayel", "lodos", "doruk", "makam"]
	var ink := ["Kiremit", "Beyaz", "Gece mavisi", "Beyaz", "Kiremit", "Gece mavisi", "Beyaz"]
	var bak := OS.get_environment("BAK").split(",", false)
	Game.s.garage = [car(list[0], ink[0]), car(list[1], ink[1])]
	for p in 6:
		Game.s.park = p
		while Game.s.garage.size() < p + 2 - int(p > 0):
			var i: int = Game.s.garage.size()
			Game.s.garage.append(car(list[i], ink[i]))
		if not bak.is_empty() and not str(p) in bak:
			continue
		await _stage(p)
	if bak.is_empty() or "y" in bak:
		await _walk()
	if bak.is_empty() or "s" in bak:
		await _drive()
	print("GARAJ TAMAM" if bad == 0 else "GARAJ BOZUK %d" % bad)
	get_tree().quit(int(bad > 0))

func _stage(p: int) -> void:
	m.room.pos = Vector3(-1.6, 0, 4.4)
	m.room.cyaw = -2.45
	m.room.face = -2.45
	m.room.cpitch = 0.12
	m.go("room")
	calm()
	await frames(20)
	expect(Game.stage() == p and m.world.salon.stage == p, "basamak %d kurulur" % p)
	expect(m.room.cars.size() == Game.s.garage.size(), "%d araba içeride" % Game.s.garage.size())
	await snap("g%d_a" % p)
	m.room.pos = Vector3(-10.6, 0, 0.4)
	m.room.cyaw = 1.05
	m.room.face = 1.05
	await frames(30)
	await snap("g%d_b" % p)
	for q in [[Room.bed(), "Yat"], [Room.tools(), "Alet"], [Room.door(), "Dışarı"]]:
		m.room.pos = q[0]
		await frames(3)
		expect(m.room.clear(m.room.pos) and m.outside.act.text.begins_with(q[1]), "%s ulaşılır" % q[1])
	# Kapıdan her arabanın yanına ve yatağa engelsiz yürünür mü? (yarım metrelik karelerde arama)
	var seen := {}
	var open := [Vector2i(roundi(Room.door().x * 2), roundi((Room.door().z - 0.6) * 2))]
	while not open.is_empty():
		var c: Vector2i = open.pop_back()
		if seen.has(c) or not m.room.clear(Vector3(c.x / 2.0, 0, c.y / 2.0)):
			continue
		seen[c] = true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			open.append(c + d)
	for c in Game.s.garage:
		var a: Vector3 = m.room.at(c)
		expect(seen.keys().any(func(k): return Vector2(k.x / 2.0 - a.x, k.y / 2.0 - a.z).length() < 3.4), "%s yanına yürünür" % c.model)
	expect(seen.keys().any(func(k): return Vector2(k.x / 2.0 - Room.bed().x, k.y / 2.0 - Room.bed().z).length() < 1.0), "yatağa yürünür")
	m.go("garage", Game.s.garage[0])
	calm()
	m.yaw = 0.65
	m.pitch = 0.2
	await frames(60)
	expect(m.world.salon != null and m.world.salon.stage == p, "bakım ekranı aynı garaj")
	await snap("g%d_c" % p)

func walk_to(z: float, n: int) -> void:
	for i in n:
		m.outside.stick.vec = Vector2(0, -1)
		await frames(1)
		var y: float = m.room.pos.z if m.screen == "room" else m.outside.pos.z - Salon.AT.z
		if absf(y - z) < 0.2:
			break
	m.outside.stick.vec = Vector2.ZERO

func _walk() -> void:
	Game.s.park = 0
	Game.s.garage = Game.s.garage.slice(0, 2)
	m.room.pos = Room.door()
	m.go("room")
	calm()
	m.outside.at_door()
	calm()
	m.outside.pos = Salon.AT + Vector3(Salon.LANES[1], 0, 14.0)
	m.outside.cyaw = PI
	m.outside.face = PI
	m.outside.set_process(false)
	await frames(60)
	var gate: Salon = m.town.gate
	expect(gate.lift == [0.0, 0.0] and m.world.blocked(Salon.AT + Vector3(-4, 0, 7.2)), "uzaktayken kepenk kapalı, geçilmez")
	await snap("k1_kapali")
	await walk_to(12.4, 200)
	await frames(45)
	await snap("k2_aciliyor")
	await frames(90)
	expect(gate.lift[1] == 1.0 and gate.lift[0] == 0.0, "yaklaşınca önündeki kepenk açılır")
	await snap("k3_acik")
	await walk_to(5.0, 400)
	await snap("k4_iceride")
	await walk_to(2.0, 300)
	await frames(130)
	expect(m.screen == "room" and m.world.salon.cars.size() > 0, "yürüyerek içeri girilir, kepenk arkadan kapanır")
	calm()
	await snap("k5_oda")
	m.room.cyaw = 0.0
	await walk_to(5.4, 300)
	await frames(130)
	expect(m.screen == "walk" and gate.lift[1] == 1.0 and gate.cars.size() > 0, "içeriden de açılır")
	await snap("k6_cikis")
	await walk_to(9.0, 300)
	expect(m.screen == "walk" and m.outside.pos.distance_to(Salon.AT + Vector3(-4, 0, 7.6)) < 2.0, "yürüyerek sokağa çıkılır")
	calm()

func _drive() -> void:
	Game.s.park = 0
	Game.s.garage = Game.s.garage.slice(0, 2)
	var c: Dictionary = Game.s.garage[0]
	m.go("garage", c)
	calm()
	await frames(5)
	m.start_drive(c)
	calm()
	m.pad.set_process(false)
	m.pad.set_process_input(false)
	m.pad.gas = 0.0
	m.pad.brake = 1.0
	await frames(30)
	print(m.screen, m.drive.pos)
	expect(m.screen == "drive" and m.drive.pos.distance_to(Vector2(1, -43.6)) < 0.5, "araba garajın içinden yola çıkar")
	await snap("s1_cikis")
	await frames(100)
	expect(m.town.gate.lift[1] == 1.0, "çıkarken kepenk açılır")
	await snap("s2_cikis")
	m.pad.brake = 0.0
	m.pad.gas = 0.5
	for i in 300:
		await frames(1)
		if m.drive.pos.y > -34.5:
			break
	expect(m.drive.pos.y > -35 and "bumper_off" not in c.defects, "sürerek sokağa çıkılır")
	# Karşıdan geri dönüp sürerek içeri gir.
	m.drive.set_velocity(Vector2.ZERO)
	m.drive.pos = Vector2(1, -31)
	m.drive.angle = PI / 2
	m.drive_cam = PI / 2
	m.pad.gas = 0.0
	m.pad.brake = 1.0
	await frames(130)
	expect(m.town.gate.lift[1] == 1.0, "araba yaklaşınca kepenk açılır")
	await snap("s3_giris")
	m.pad.brake = 0.0
	m.pad.gas = 0.35
	for i in 400:
		await frames(1)
		if not m.roll.is_empty():
			break
	expect(not m.roll.is_empty(), "sürerek içeri girilir")
	await frames(70)
	await snap("s4_yanasma")
	for i in 300:
		await frames(1)
		if m.screen == "garage":
			break
	calm()
	await frames(90)
	expect(m.screen == "garage" and not c.has("out") and m.car_node.transform.is_equal_approx(Transform3D.IDENTITY) and m.world.salon.lift == [0.0, 0.0], "araba yerine yanaşır, kepenk kapanır")
	await snap("s5_yerinde")
	# Garaj doluyken dışarıdan gelen üçüncü araba içeri alınmaz.
	var x := car("toros", "Beyaz")
	Game.s.garage.append(x)
	x["out"] = [1.0, -31.0, PI / 2]
	m.start_drive(x, [1.0, -31.0, PI / 2])
	calm()
	m.pad.brake = 1.0
	m.pad.gas = 0.0
	await frames(120)
	expect(m.town.gate.lift == [0.0, 0.0], "yer yoksa kepenk açılmaz")
	x.erase("out")
