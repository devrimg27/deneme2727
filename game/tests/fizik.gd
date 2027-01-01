extends Node
## Fizik: yaylar durulur, frende burun dalar, virajda dışa yatar; kova, masa, top gerçekten devrilir ve yere oturur.
var out := OS.get_environment("SHOTS")
var bad := 0

func expect(ok: bool, what: String) -> void:
	print("  tamam  " if ok else "HATA: ", what)
	bad += int(not ok)

func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	_springs()
	await _street()
	print("FİZİK TAMAM" if bad == 0 else "FİZİK BOZUK %d" % bad)
	get_tree().quit(int(bad > 0))

func _springs() -> void:
	var y := Yay.new()
	for i in 120:
		y.step(1 / 60.0, Vector3.ZERO, -9.0, 0, 0)
	expect(y.pitch < -0.03, "frende burun dalar (%.1f°)" % rad_to_deg(y.pitch))
	y = Yay.new()
	for i in 120:
		y.step(1 / 60.0, Vector3.ZERO, 0, 8.0, 0)
	expect(y.roll < -0.04 and y.roll > -0.12, "virajda yatar (%.1f°)" % rad_to_deg(y.roll))
	var swings := []
	for dead in [false, true]:
		y = Yay.new()
		y.step(1 / 60.0, Vector3.ZERO, 0, 0, 0)
		var t := 0.0
		var top := 0.0
		for i in 900:
			y.step(1 / 60.0, Vector3(-0.15 if i > 0 else 0.0, 0, 0), 0, 0, 0, 1.0, dead)
			top = maxf(top, absf(y.y))
			if not y.still():
				t = i / 60.0
		swings.append(t)
		expect(top > 0.05 and t < 9.0, "bordürden inince sallanıp durulur: %.1f sn" % t)
	expect(swings[1] > swings[0] * 1.5, "bitik amortisör daha uzun sallar")
	for dt in [1 / 20.0, 1 / 60.0, 1 / 120.0]:
		y = Yay.new()
		for i in 600:
			y.step(dt, Vector3(0.15 * float(i % 40 < 20), 0, 0), 5, -5, 40, 1.8)
		expect(is_finite(y.y) and absf(y.y) <= Yay.TRAVEL + 0.001, "hesap patlamaz (%.0f kare/sn)" % (1 / dt))

## En çok bu kadar savrulur (metre): araba gövdesi bir anda yer değiştirince eşya elli metre uçuyordu.
const FARTHEST := {"top": 22.0}

func _street() -> void:
	var w := World.new()
	add_child(w)
	w.town()
	var cam := Camera3D.new()
	cam.far = 900
	add_child(cam)
	cam.current = true
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	World.daylight(env.environment, sun)
	var kinds := {}
	for list in w.loose.cells.values():
		for q in list:
			if not kinds.has(q.kind) and w.inside(q.at.origin) and w._val(q.at.origin) != 2:
				kinds[q.kind] = q
	for k in Esya.KINDS:
		if not kinds.has(k):
			expect(false, k + " sokakta yok")
			continue
		var q: Dictionary = kinds[k]
		w.loose.step(Vector3(5000, 0, 5000), []) # önceki deneme komşusunu da devirmiş olabilir
		var p: Vector3 = q.at.origin
		# Yola doğru vur: duvara gömülmesin.
		var dir := Vector3.RIGHT
		var room := -1.0
		for i in 8:
			var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8)
			var free := 0.0
			for s in 30:
				if w._val(p + d * s * 0.4) == 2:
					break
				free += 0.4
			if free > room:
				room = free
				dir = d
		var v := dir * 9.0
		seed(1) # dönüşü hep aynı
		var lost := w.loose.ram(p - dir * (2.0 + q.r), atan2(-dir.z, dir.x), 2.1, 0.85, v, 1100, 0.05)
		if not q.out:
			expect(false, "%s araba çarpınca sökülmedi" % k)
			continue
		var b: RigidBody3D = w.loose.free_[-1].body
		var car: Vector3 = p - dir * (2.0 + q.r)
		for i in 240:
			car += dir * maxf(0.0, 9.0 - i * 0.15) / 60
			w.loose._follow(car, atan2(-dir.z, dir.x), 2.1, 0.85)
			if out != "" and k == "cop" and i % 12 == 0 and i < 96:
				cam.global_position = p + dir.cross(Vector3.UP) * 6 + Vector3(0, 2.2, 0) + dir * 2
				cam.look_at(b.global_position)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/cop_%d.png" % [out, i / 12])
			await get_tree().physics_frame
		var g: float = w.ground(b.global_position)
		var moved := Vector2(b.global_position.x - p.x, b.global_position.z - p.z).length()
		expect(lost > 0 and lost < 0.12 and moved > 1.0 and moved < FARTHEST.get(k, 14.0) and b.global_position.y > g - 0.12 and b.global_position.y < g + 1.6, "%s: %.1f m savruldu, yerde (%.2f), araba %%%.1f yavaşladı, hızı %.2f" % [k, moved, b.global_position.y - g, lost * 100, b.linear_velocity.length()])
		if q.post != null:
			expect(not q.post in w.posts_at(p), k + " eski yerinde engel bırakmaz")
	w.loose.step(Vector3(5000, 0, 5000), [])
	expect(w.loose.free_.is_empty(), "uzaklaşınca hepsi yerine döner")
	# Topa ayakla vurmak
	var ball: Dictionary = kinds.top
	w.loose.nudge(ball.at.origin - Vector3(0.35, 0, 0), Vector3(3, 0, 0))
	expect(ball.out, "top ayakla itilir")
	for i in 90:
		await get_tree().physics_frame
	print("   top ", ball.at.origin, " -> ", w.loose.free_[0].body.global_position)
	expect(w.loose.free_[0].body.global_position.x > ball.at.origin.x + 1, "top yuvarlanır")
