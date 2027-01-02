extends Node3D
## Sticker, boya cinsi ve plaka görüntüsü. SHOTS=klasör
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	Game.autosave = false
	Game.new_game()
	RenderingServer.global_shader_parameter_set("car_env", load("res://env/yansima_sokak.jpg"))
	var we := WorldEnvironment.new()
	var e := Environment.new()
	we.environment = e
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("8a949c")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.25
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.9, 0.5, 0)
	add_child(l)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	var fins := Data.FINISHES.keys()
	var pages := int(OS.get_environment("N")) if OS.has_environment("N") else 5
	for page in pages:
		if OS.get_environment("S_") != "" and int(OS.get_environment("S_")) != page:
			continue
		var cars := []
		for i in 9:
			var c := {"id": i + 1, "model": ["poyraz", "karayel", "atmaca", "lodos", "firtina", "sahin", "simsek", "ruzgar", "cekirge"][(i * 2 + page) % 9], "color": "Beyaz", "defects": [], "plate": "34 USTA 34"}
			match page:
				0, 1:
					var u: Array = Boya.UYUM[i % 8]
					c.merge({"color": u[1], "iki_renk": u[2], "iki": u[3] if page == 0 else Boya.IKILI.keys()[1 + i % 6]}, true)
				2:
					c.merge({"finish": fins[i + 2], "color": ["Gümüş", "Lacivert", "Yarış kırmızısı", "Yarış kırmızısı", "Siyah", "Mor", "Petrol", "Kurşun gri", "Siyah"][i]}, true)
				3:
					c.merge({"color": ["Siyah", "Sedef beyaz", "Yarış kırmızısı", "Lacivert", "Beton gri", "Turuncu", "Vişne", "Krem", "Beyaz"][i], "dov": Boya.DOVME[i * 2], "dov_renk": ["Gümüş", "Siyah", "Siyah", "Altın", "Siyah", "Siyah", "Krem", "Vişne", "Lacivert"][i], "dov_yer": Boya.YER.keys()[i % 5], "dov_boy": "buyuk"}, true)
				4:
					c.merge({"skin": Boya.shown(Data.SKINS, "").keys()[i % Boya.shown(Data.SKINS, "").size()], "skin1": ["Beyaz", "Turuncu", "Siyah"][i % 3], "skin2": ["Siyah", "Limon", "Gümüş"][i % 3], "color": ["Lacivert", "Siyah", "Yarış kırmızısı"][i % 3], "num": i * 7 % 30}, true)
			var k := Car.new().build(c)
			add_child(k)
			k.position = Vector3((i % 3 - 1) * 5.0, 0, (i / 3 - 1) * 4.4)
			k.rotation.y = -0.6 if i % 2 == 0 else PI + 0.5
			cars.append(k)
		if OS.has_environment("YAKIN"):
			var y := Array(OS.get_environment("YAKIN").split_floats(","))
			cam.look_at_from_position(Vector3(y[0], y[1], y[2]), Vector3(y[3], y[4], y[5]))
			RenderingServer.render_loop_enabled = true
		else:
			cam.look_at_from_position(Vector3(0, 9, 13), Vector3(0, 0.2, 0.4))
		RenderingServer.render_loop_enabled = true
		for f in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/boya%d.png" % page)
		RenderingServer.render_loop_enabled = false
		for k in cars:
			k.queue_free()
	get_tree().quit()
