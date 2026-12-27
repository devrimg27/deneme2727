extends Node
## Mahallenin sabit köşelerinden arayüzsüz görüntü. SHOTS=klasör, H=saat (dakika)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	Game.autosave = false
	Game.rng.seed = 5
	seed(5)
	Game.new_game()
	Game.s.tips = ["welcome", "walk", "drive"]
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
