extends Node
## Mahallenin sabit köşelerinden arayüzsüz görüntü. SHOTS=klasör, H=saat (dakika)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	Game.autosave = false
	Game.rng.seed = 5
	seed(5)
	Game.new_game()
	Game.s.tips = ["welcome", "walk", "drive"]
	Game.s.park = int(OS.get_environment("PARK"))
	Game.s.place.shut = OS.get_environment("SHUT") == "1"
	if OS.has_environment("AD"):
		Game.rename(OS.get_environment("AD"))
	Game.s.time = float(OS.get_environment("H")) if OS.has_environment("H") else 660.0
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	m.quality(0)
	m.where = "out"
	m.set_world("town")
	m.town.city.sync()
	m.outside.enter()
	m.ui.visible = false
	for i in 60:
		await get_tree().process_frame
	m.set_process(false)
	m.set_physics_process(false)
	var w: World = m.world
	var g := w.town_pos(World.GARAGE.x, World.GARAGE.y + 1)
	var p: Vector3 = m.outside.place_at("parts")
	var r: Vector3 = m.outside.place_at("race")
	var k: Vector3 = m.outside.place_at("bank")
	var views := [[g + Vector3(-14, 1.9, 2.6), g + Vector3(20, 2.4, 0)], [p + Vector3(6, 2.0, 7), p + Vector3(-6, 1.8, -3)], [r + Vector3(14, 2.4, -6), r + Vector3(-30, 2.0, 14)], [k + Vector3(-8, 2.2, 9), k + Vector3(6, 3.0, -2)]]
	var c := func(col: float, row: float, h: float) -> Vector3: return w.town_pos(0, 0) * 0 + World.new_pos(col, row) + Vector3(0, h, 0)
	views = {"1": [[c.call(32.5, 18.3, 1.8), c.call(32.5, 21, 2.0)], [c.call(6, 2.1, 2.4), c.call(14, 2, 2.5)], [c.call(41, 9, 2.0), c.call(41, 2, 8.0)], [c.call(9, 19, 1.8), c.call(3, 18.5, 3)]],
		"2": [[c.call(26, 10, 160.0), c.call(26, 14, 0)], [c.call(20, 30, 30.0), c.call(24, 12, 0)], [c.call(44, 26, 14.0), c.call(24, 12, 8)], [c.call(4, 24, 12.0), c.call(28, 14, 6)]],
		"4": [[g + Vector3(3, 1.9, 3), g + Vector3(-1, 2.6, -12)], [g + Vector3(-16, 3.5, 2), g + Vector3(2, 2, -10)], [c.call(28, 14, 1.8) + Vector3(5, 0, 22), c.call(28, 14, 4.5)], [c.call(28, 14, 1.8) + Vector3(2, 0, 12.6), c.call(28, 14, 2.4)]],
		"5": [[c.call(28, 14, 1.9) + Vector3(9, 0, 25), c.call(28, 14, 8.5)], [c.call(28, 14, 1.7) + Vector3(3.5, 0, 17.6), c.call(28, 14, 2.6) + Vector3(-1, 0, 8)], [c.call(28, 14, 1.7) + Vector3(0.6, 0, 11), c.call(28, 14, 2.4) + Vector3(0, 0, 6)], [c.call(28, 14, 26.0) + Vector3(34, 0, 30), c.call(28, 14, 11)]],
		"3": [[c.call(2, 19.5, 2.2), c.call(2, 14, 1.8)], [c.call(24, 27, 2.2), c.call(36, 27, 2)], [c.call(36, 15, 1.8), c.call(33, 10, 12)], [c.call(30.2, 16, 1.8), c.call(27.8, 14, 5)]]}.get(OS.get_environment("SET"), views)
	for i in views.size():
		m.cam.fov = 62
		m.cam.look_at_from_position(views[i][0], views[i][1])
		m.town.city.step(0.016, views[i][0])
		RenderingServer.render_loop_enabled = true
		for f in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/b%d.png" % i)
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
