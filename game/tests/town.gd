extends Node3D
## Mahallenin görüntüsü. CAMS="x,y,z,hedefx,hedefy,hedefz;..." SHOTS=klasör FOV=açı
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var we := WorldEnvironment.new()
	var e := Environment.new()
	we.environment = e
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = PanoramaSkyMaterial.new()
	e.sky.sky_material.panorama = load("res://env/gok.hdr")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(we)
	var l := DirectionalLight3D.new()
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	l.directional_shadow_max_distance = 70
	l.shadow_enabled = true
	add_child(l)
	if OS.has_environment("GERCEK"): # oyundaki göğün ve parlamanın aynısı
		var g := ShaderMaterial.new()
		g.shader = load("res://scripts/gok.gdshader")
		g.set_shader_parameter("day", load("res://env/gok.hdr"))
		g.set_shader_parameter("stars", load("res://env/gece.jpg"))
		e.sky.sky_material = g
		e.glow_enabled = true
		e.glow_intensity = 0.55
		e.glow_bloom = 0.04
		e.glow_hdr_threshold = 0.95
		e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	World.lite = OS.has_environment("SADE")
	World.daylight(e, l, float(OS.get_environment("GECE")))
	var cam := Camera3D.new()
	cam.fov = float(OS.get_environment("FOV")) if OS.has_environment("FOV") else 60.0
	cam.far = 900
	add_child(cam)
	if OS.has_environment("SADE"):
		e.glow_enabled = false
	elif OS.has_environment("GERCEK"):
		var mk := Mercek.new()
		add_child(mk)
		mk.setup(cam)
		mk.set_level(0)
		if OS.has_environment("YOK"):
			mk.kose.visible = false
	var w := World.new()
	add_child(w)
	var t0 := Time.get_ticks_msec()
	w.town()
	w.city.sync()
	if OS.has_environment("DETAY"):
		w.detail(float(OS.get_environment("DETAY")))
	print("KURULUM ", Time.get_ticks_msec() - t0, " ms")
	var i := 0
	if OS.has_environment("KAZA"):
		w.city.next_crash = 0
		var at := Vector3(0, 1.7, 14)
		for f in 6000:
			w.city.step(0.05, at)
			if w.city.wreck.has("a") and w.city.wreck.t > 12:
				var a: Dictionary = w.city.wreck.a
				var x := Vector3(cos(a.angle), 0, -sin(a.angle))
				var q: Vector3 = a.pos + x * 2.5
				cam.look_at_from_position(q + Vector3(x.z, 0, -x.x) * 5.6 + x * 3.0 + Vector3(0, 3.4, 0), q + Vector3(0, 0.9, 0))
				RenderingServer.render_loop_enabled = true
				for k in 2:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/s9.png")
				print("KARE kaza ", f)
				break
			if f % 40 == 0:
				await get_tree().process_frame
	for q in OS.get_environment("CAMS").split(";", false):
		var v := q.split_floats(",")
		if v.size() == 1: # duran insanlardan biri
			var h: Dictionary = w.city.folk[int(v[0])]
			var e2: Vector3 = h.pos + Vector3(1.6, 1.5, 2.6).rotated(Vector3.UP, h.turn)
			v = PackedFloat64Array([e2.x, e2.y, e2.z, h.pos.x, 0.8, h.pos.z])
		cam.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
		RenderingServer.render_loop_enabled = false # yalnız kaydedilecek kareler çizilsin; --fixed-fps ister
		for f in int(OS.get_environment("STEPS")) if OS.has_environment("STEPS") else 14:
			w.city.step(0.1, cam.position)
		RenderingServer.render_loop_enabled = true
		for f in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("KARE ", i, " çizim ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " üçgen ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/s%d.png" % i)
		i += 1
	get_tree().quit()
