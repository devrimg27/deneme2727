extends Node3D
## İnsanların ve hareketlerin görüntüsü. ONLY=ad,ad  ANIM=hareket,hareket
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
	l.rotation = Vector3(-0.7, 0.5, 0)
	l.light_energy = 1.0
	l.shadow_enabled = true
	add_child(l)
	var cam := Camera3D.new()
	cam.fov = 30
	add_child(cam)
	var who := OS.get_environment("ONLY").split(",", false)
	var an := OS.get_environment("ANIM").split(",", false)
	var i := 0
	for w in who:
		for a in an:
			var h := Human.new().build(w)
			add_child(h)
			h.position.x = i * 0.95
			h.rotation.y = 0.5
			if a in ["yuru", "kos"]:
				h.speed = 1.3 if a == "yuru" else 3.0
			elif a == "konus":
				h.talking = 1.0
			else:
				h.pose = a
			for f in 40:
				h.step(0.04)
			if OS.has_environment("KIRP"):
				h.blink = -0.08 if float(OS.get_environment("KIRP")) > 0 else 1.0
				h.gaze = Vector2.ZERO
				h.gaze_for = 9.0
				h._eyes(0.0)
			i += 1
	var mid := (i - 1) * 0.95 / 2
	cam.position = Vector3(mid, 1.0, i * 0.95 / 2 / tan(deg_to_rad(15)) / (float(get_viewport().size.x) / get_viewport().size.y) + 0.6)
	if an.size() == 1 and OS.has_environment("FACE"):
		cam.position.y = 1.7 if not OS.has_environment("BOY") else float(OS.get_environment("BOY"))
		cam.position.z *= 0.42
		l.light_energy = 0.55
		e.environment.ambient_light_energy = 0.45
		cam.position.x = float(OS.get_environment("FACE"))
	for f in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
