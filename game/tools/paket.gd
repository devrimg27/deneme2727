extends Node
## Mağaza resimlerini oyunun kendi arabalarından çeker: saydam zeminde araba ve aynadaki eşi; make_paket.py birleştirir.
## OUT=dizin godot --rendering-driver opengl3 --fixed-fps 60 --resolution 960x540 res://tools/paket.tscn
# Beklerken çizim kapalı; --fixed-fps 60 ile çalışır.
var vp: SubViewport
var cam: Camera3D
var cars := []

func _sky() -> ImageTexture:
	# Yansıyan stüdyo: tavanda iki uzun ışık, yanlarda dik paneller, ufukta sıcak çizgi.
	var img := Image.create_empty(1024, 512, false, Image.FORMAT_RGBF)
	for y in 512:
		for x in 1024:
			var u := x / 1024.0
			var v := y / 512.0
			var c := Color(0.05, 0.062, 0.078).lerp(Color(0.3, 0.36, 0.42), exp(-pow((v - 0.5) * 9, 2)))
			for q in [[0.13, 0.25, 0.06, 0.1, 1.5], [0.36, 0.2, 0.09, 0.045, 1.7], [0.63, 0.25, 0.06, 0.1, 1.5], [0.86, 0.2, 0.09, 0.045, 1.7], [0.25, 0.43, 0.1, 0.02, 1.4], [0.75, 0.43, 0.1, 0.02, 1.4]]:
				var d := maxf(absf(u - q[0]) / q[2], absf(v - q[1]) / q[3])
				c += Color(1, 0.97, 0.92) * float(q[4]) * (1.0 - smoothstep(0.35, 1.7, d))
			if v > 0.52:
				c = c.lerp(Color(0.012, 0.014, 0.018), 0.9)
			img.set_pixel(x, y, Color(c.r, c.g, c.b))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _spot(at: Vector3, to: Vector3, e: float, c: Color, ang := 38.0) -> void:
	var l := SpotLight3D.new()
	l.light_energy = e; l.light_color = c; l.spot_range = 24; l.spot_angle = ang; l.spot_attenuation = 0.8
	vp.add_child(l)
	l.look_at_from_position(at, to)

func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	Game.autosave = false; Game.new_game()
	vp = SubViewport.new()
	vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var sky := _sky()
	RenderingServer.global_shader_parameter_set("car_env", sky)
	RenderingServer.global_shader_parameter_set("car_env_gain", 1.0)
	RenderingServer.global_shader_parameter_set("night", 0.0)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.013, 0.016, 0.021)
	var pm := PanoramaSkyMaterial.new(); pm.panorama = sky
	e.sky = Sky.new(); e.sky.sky_material = pm
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 2.6
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.25
	
	cam = Camera3D.new(); cam.environment = e; vp.add_child(cam); cam.current = true
	var sun := DirectionalLight3D.new(); sun.light_energy = 0.7; sun.light_color = Color(1, 0.95, 0.88); sun.shadow_enabled = true
	vp.add_child(sun); sun.look_at_from_position(Vector3(5, 8, 5), Vector3.ZERO)
	_spot(Vector3(-7, 3.4, -5), Vector3(0, 0.5, 0), 4, Color(1, 0.62, 0.25))
	_spot(Vector3(2, 3.0, -8), Vector3(0, 0.5, 0), 4, Color(0.5, 0.78, 1))
	var base := {"id": 1, "defects": [], "known": [], "told": [], "mods": {}, "dents": [], "km": 1000, "year": 2000, "fuel": 100, "air": 1, "plate": "34 HZ 001", "color": "Siyah", "gift": true}
	var mk := func(d: Dictionary) -> Dictionary:
		var c := base.duplicate(true); c.merge(d, true); return c
	var gifts := {}
	for k in Data.GIFTS:
		gifts[k] = mk.call(Data.GIFTS[k].merged({"model": k}))
	var only := OS.get_environment("ONLY").split(",", false)
	var jobs := [
		["efsane", [[gifts.toros, Vector3(-2.6, 0, -2.2), -0.12], [gifts.serce, Vector3(2.6, 0, -2.6), -0.3], [gifts.sahin, Vector3(0.2, 0, 0.9), -0.2]], Vector3(5.2, 2.1, 8.2), Vector3(0.7, 0.5, -0.9), 29],
		["arazi", [[gifts.yirtici, Vector3.ZERO, -0.12]], Vector3(5.6, 1.15, 5.6), Vector3(0, 0.95, 0), 27],
		["vitrin", [[mk.call({"model": "firtina", "finish": "elmas", "color": "Gece mavisi", "rim": "kral", "ozel": {"rim": "kral"}, "neon": "mor", "neon_mode": "sabit"}), Vector3.ZERO, -0.1]], Vector3(5.2, 1.1, 5.2), Vector3(0, 0.52, 0), 23],
		["govde", [[mk.call({"model": "atmaca", "color": "Beyaz", "kit": ["on", "yan", "arka", "kanat", "hava"], "ride": "hava", "air": 1, "tread": "genis", "rim": "turbin"}), Vector3.ZERO, -0.15]], Vector3(5.2, 1.3, 5.2), Vector3(0, 0.58, 0), 23],
		["koleksiyon", [[mk.call({"model": "kasirga", "color": "Gece mavisi", "skin": "yildizli", "rim": "turbin"}), Vector3(1.9, 0, -2.3), -0.2], [mk.call({"model": "lodos", "color": "Beyaz", "skin": "ebru", "rim": "turbin", "plate": "34 HZ 007"}), Vector3(-0.9, 0, 0.9), -0.15]], Vector3(5.4, 1.8, 7.2), Vector3(0.5, 0.5, -0.6), 28],
		["hepsi", [[gifts.toros, Vector3(-5.2, 0, -2.0), -0.1], [gifts.yirtici, Vector3(-0.6, 0, -3.0), -0.3], [gifts.serce, Vector3(3.5, 0, -2.4), -0.45], [gifts.sahin, Vector3(0.2, 0, 1.0), -0.25]], Vector3(3.6, 1.9, 10.6), Vector3(-0.1, 0.75, -1.0), 19],
	]
	for j in jobs:
		if not only.is_empty() and not j[0] in only:
			continue
		for n in cars: n.queue_free()
		cars.clear()
		vp.size = Vector2i(3000, 1000) if j[0] == "hepsi" else Vector2i(1800, 1000)
		for w in j[1]:
			var n := Car.new().build(w[0]); vp.add_child(n); n.refresh(w[0], 0.0, 0.0); n.headlights(true)
			n.rotation.y = w[2]; n.position = w[1]
			cars.append(n)
		cam.fov = j[4]
		for s in [1, -1]: # -1: yerin altındaki göz, aynadaki görüntü
			cam.look_at_from_position(j[2] * Vector3(1, s, 1), j[3] * Vector3(1, s, 1))
			for i in 60: await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			for i in 5: await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png(OS.get_environment("OUT") + "/%s_%s.png" % [j[0], "on" if s > 0 else "ayna"])
			if s > 0 and j[0] == "vitrin": # neonun yere vuran ışığı ayrı çekilir, yer saydam kalır
				for k in 2:
					cars[0].chassis.visible = k == 1; cars[0].neon.visible = k == 0
					for w in cars[0].wheels: w.visible = k == 1
					for i in 3: await RenderingServer.frame_post_draw
					vp.get_texture().get_image().save_png(OS.get_environment("OUT") + "/%s_%s.png" % [j[0], ["isik", "on"][k]])
			RenderingServer.render_loop_enabled = false
	get_tree().quit()
