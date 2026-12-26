extends Node3D
## Her modelin önden ve arkadan resmini çeker: SHOTS=klasör
func _ready() -> void:
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("bcd0cd")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color.WHITE
	e.environment.ambient_light_energy = 0.55
	add_child(e)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.9, 0.6, 0)
	add_child(l)
	var cam := Camera3D.new()
	cam.fov = 26
	add_child(cam)
	var i := 0
	var only := OS.get_environment("ONLY").split(",", false)
	for k in Data.MODELS:
		if not only.is_empty() and not k in only:
			continue
		var c := {"model": k, "color": Data.COLORS.keys()[i % 8], "defects": [], "plate": "34 KM %d" % (100 + i)}
		var n := Car.new().build(c)
		add_child(n)
		for v in 2:
			cam.look_at_from_position(Vector3(8, 4, 9) if v == 0 else Vector3(-9, 4, -8), Vector3(0, 0.8 if n.top < 2 else 1.3, 0))
			for q in Car.SWING:
				n.open_part(q, v == 0, 0.01)
			for w in 3: await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/car_%02d.png" % [OS.get_environment("SHOTS"), i * 2 + v])
		n.free()
		i += 1
	get_tree().quit()
