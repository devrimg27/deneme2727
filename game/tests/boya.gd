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
	var models := Data.MODELS.keys()
	var skins := Data.SKINS.keys()
	var fins := Data.FINISHES.keys()
	var pages := int(OS.get_environment("N")) if OS.has_environment("N") else 2
	for page in pages:
		var cars := []
		for i in 9:
			var n: int = page * 9 + i
			var c := {"id": n + 1, "model": ["poyraz", "karayel", "atmaca", "lodos", "firtina", "kasirga", "simsek", "ruzgar", "cekirge"][(n * 2 + page) % 9], "color": Data.PAINTS.keys()[(n * 3 + 1) % 16], "defects": ["rims"] if i == 4 else [], "plate": "34 USTA 34",
				"plate_style": Data.PLATES.keys()[n % 10], "skin": skins[(n + 1) % skins.size()] if page < 2 else "yok", "skin1": ["Beyaz", "Limon", "Siyah", "Altın"][n % 4], "skin2": ["Siyah", "Turuncu", "Buz mavisi", "Fuşya"][(n + 1) % 4], "num": n * 7 % 100 if page < 2 else 0, "finish": fins[n % 7] if page > 0 else "parlak", "exhaust": "titan"}
			if OS.has_environment("PAKET"):
				c.merge({"skin": ["ebru", "kilim", "yildizli", "yok", "yok", "ebru", "kilim", "yildizli", "yok"][i], "skin1": ["Turuncu", "Beyaz", "Limon"][i % 3], "skin2": ["Beyaz", "Siyah", "Buz mavisi"][i % 3], "color": ["Kırmızı", "Siyah", "Mor", "Mor", "Siyah", "Mavi", "Beyaz", "Siyah", "Beyaz"][i], "finish": "bukalemun" if i in [3, 4, 8] else "parlak", "num": 0, "plate_style": ["nazar", "gece"][i % 2]}, true)
			if OS.has_environment("VITRIN"):
				Store.owned = ["vitrin"]
				c.merge({"skin": "yok", "num": 0, "defects": [], "color": ["Kırmızı", "Siyah", "Mor", "Beyaz", "Siyah", "Mavi"][i % 6], "finish": ["lav", "elmas"][i % 2], "ozel": {"rim": ["kral", "neon", "elmas"][i % 3]}}, true)
			var k := Car.new().build(c)
			add_child(k)
			k.position = Vector3((i % 3 - 1) * 5.6, 0, (i / 3 - 1) * 4.6)
			k.rotation.y = -0.5 if i % 2 else PI - 0.6
			cars.append(k)
		cam.look_at_from_position(Vector3(0, 9.5, 17), Vector3(0, 0.2, 0.6))
		RenderingServer.render_loop_enabled = true
		for f in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/boya%d.png" % page)
		RenderingServer.render_loop_enabled = false
		for k in cars:
			k.queue_free()
	get_tree().quit()
