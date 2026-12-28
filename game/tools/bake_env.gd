extends Node3D
## Arabaların yansıttığı çevreyi çeker: 6 yöne kare fotoğraf (doğrusal ışık, dörtte bir pozlama).
## SHOTS=klasör godot res://tools/bake_env.tscn, sonra tools/make_env.py
func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	var out := OS.get_environment("SHOTS")
	for kind in (["sokak", "garaj", "depo"] if not OS.has_environment("YER") else [OS.get_environment("YER")]):
		var w := World.new()
		add_child(w)
		var e := WorldEnvironment.new()
		e.environment = Environment.new()
		e.environment.background_mode = Environment.BG_SKY
		e.environment.sky = Sky.new()
		e.environment.sky.sky_material = PanoramaSkyMaterial.new()
		e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		var l := DirectionalLight3D.new()
		add_child(l)
		var at := Vector3(0, 0.9, 0.5)
		if kind == "sokak":
			w.town()
			World.daylight(e.environment, l)
			e.environment.sky.sky_material.panorama = load("res://env/gok.hdr")
			at = Vector3(-30, 0.9, -28.5) # garajın sokağı
		elif kind == "garaj":
			w.garage()
			e.environment.sky.sky_material.panorama = load("res://env/garaj.hdr")
		else:
			w._photo("depo", 1.7, 34.0)
			e.environment.sky.sky_material.panorama = load("res://env/depo.hdr")
		if kind != "sokak":
			l.light_energy = 0.35
			l.rotation = Vector3(-0.95, 0.6, 0)
		e.environment.fog_enabled = false
		e.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		e.environment.tonemap_exposure = 0.25
		add_child(e)
		var cam := Camera3D.new()
		cam.fov = 90
		cam.near = 0.05
		cam.far = 3000
		add_child(cam)
		cam.make_current()
		var d := {"px": Vector3.RIGHT, "nx": Vector3.LEFT, "py": Vector3.UP, "ny": Vector3.DOWN, "pz": Vector3.BACK, "nz": Vector3.FORWARD}
		for k in d:
			cam.look_at_from_position(at, at + d[k], Vector3.UP if absf(d[k].y) < 0.5 else Vector3.BACK * -d[k].y)
			w.cull(at + Vector3(0, 0, 0))
			for f in 4:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, kind, k])
		w.free()
		e.free()
		l.free()
		cam.free()
	get_tree().quit()
