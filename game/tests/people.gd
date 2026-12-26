extends Node3D
## İnsan modellerinin önden, arkadan ve yürürken görüntüsü.
func _ready() -> void:
	var out := OS.get_environment("SHOTS")
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("b9c4c2")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("cfd3d6")
	e.environment.ambient_light_energy = 0.6
	e.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(e)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.8, 0.5, 0)
	l.light_energy = 0.8
	l.shadow_enabled = true
	add_child(l)
	var cam := Camera3D.new()
	cam.fov = 30
	add_child(cam)
	var i := 0
	var who := OS.get_environment("ONLY").split(",", false)
	for w in who:
		for k in 3:
			var h := Human.new().build(w)
			add_child(h)
			h.position.x = i * 0.95
			h.rotation.y = [0.3, 2.6, 1.2][k]
			h.speed = 1.4 if k == 2 else 0.0
			h.talking = 1.0 if k == 1 else 0.0
			h.step(0.1)
			h.step(0.35)
			i += 1
		var c := Human.new().build(w)
		add_child(c)
		c.scale = Vector3.ONE * 3.6
		c.position = Vector3(i * 0.95 + 0.2, -5.0, 0)
		c.rotation.y = 0.35
		i += 1
	var mid := (i - 1) * 0.95 / 2
	cam.position = Vector3(mid, 1.0, i * 0.95 / 2 / tan(deg_to_rad(15)) / (float(get_viewport().size.x) / get_viewport().size.y) + 1.2)
	for f in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
