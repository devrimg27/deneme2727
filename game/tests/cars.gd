extends Node3D
## Her modeli mahallenin ışığında yakından çeker: SHOTS=klasör ONLY=ad,ad VIEW=on,arka,yakin,teker,ic
const VIEWS := {"on": [Vector3(4.3, 1.5, 3.2), Vector3(0.3, 0.55, 0)], "arka": [Vector3(-4.6, 1.6, 3.0), Vector3(-0.3, 0.6, 0)],
	"yakin": [Vector3(3.1, 0.95, 1.5), Vector3(1.4, 0.6, 0.3)], "yan": [Vector3(0.0, 1.5, 7.0), Vector3(0, 0.9, 0)], "sol": [Vector3(0.0, 1.5, -7.0), Vector3(0, 0.9, 0)], "kaput": [Vector3(3.0, 1.9, 1.5), Vector3(1.3, 0.75, 0)], "bagaj": [Vector3(-3.3, 1.9, 1.3), Vector3(-1.5, 0.75, 0)], "motor": [Vector3(-3.4, 2.6, 0.7), Vector3(-1.0, 0.7, 0)], "kamyon": [Vector3(7.5, 2.2, 3.4), Vector3(1.0, 1.4, 0)], "kasa": [Vector3(-7.5, 2.4, 3.4), Vector3(-1.0, 1.5, 0)], "kapi": [Vector3(0.9, 1.5, 3.4), Vector3(0.0, 0.75, 0.4)],
	"teker": [Vector3(1.9, 0.6, 2.4), Vector3(1.0, 0.45, 0.8)]}
func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	var w := World.new()
	add_child(w)
	w.town()
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_SKY
	e.environment.sky = Sky.new()
	e.environment.sky.sky_material = PanoramaSkyMaterial.new()
	e.environment.sky.sky_material.panorama = load("res://env/gok.hdr")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	add_child(e)
	var l := DirectionalLight3D.new()
	add_child(l)
	World.daylight(e.environment, l)
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 30
	var cam := Camera3D.new()
	cam.fov = 42
	add_child(cam)
	cam.make_current()
	var only := OS.get_environment("ONLY").split(",", false)
	var views := OS.get_environment("VIEW").split(",", false)
	var defects := OS.get_environment("KUSUR").split(",", false)
	var at := w.town_pos(20, 27) + Vector3(5, 0, 0)
	var i := 0
	for k in Data.MODELS:
		i += 1
		if not only.is_empty() and not k in only:
			continue
		var c := {"id": 1, "model": k, "color": ["Kiremit", "Beyaz", "Gece mavisi", "Hardal", "Turkuaz"][i % 5] if not OS.has_environment("RENK") else OS.get_environment("RENK"), "defects": Array(defects), "plate": "34 KM %d" % (100 + i), "kit": Array(OS.get_environment("KIT").split(",", false)), "ride": OS.get_environment("YUK") if OS.has_environment("YUK") else "stok"}
		if OS.has_environment("ISIK"):
			c.merge({"neon": "turkuaz", "cam": "duman", "yazi": "Hatalıysam ara", "yazi_yer": "iki"})
		if OS.has_environment("HIZMET") and k in ["karayel", "minibus"]:
			c = City.service_car("polis" if k == "karayel" else "ambulans")
		var n := Car.new().build(c, OS.has_environment("SADE"))
		if OS.has_environment("HIZMET"):
			w.city._bar(n, "polis" if k == "karayel" else "ambulans")
		n.position = at
		n.rotation.y = 0.35
		add_child(n)
		# AC: açık çizilecek parçalar (hepsi: ne açılıyorsa)
		for p in (Car.SWING.keys() if OS.get_environment("AC") == "hepsi" else Array(OS.get_environment("AC").split(",", false))):
			n.open_part(p, true, 0.01)
		for v in views:
			var q: Array = VIEWS.get(v, VIEWS.on)
			if v == "ust":
				q = [Vector3(-0.2, 3.2, 0.9), Vector3(0.1, 0.7, 0)]
			elif v == "ic":
				q = [n.eye(), n.eye() + Vector3(1, -0.32, 0.14)]
			elif v == "arkaic":
				q = [n.eye() + Vector3(0.45, 0.02, 0.3), n.eye() + Vector3(-1, -0.5, 0.4)]
			cam.fov = 42 if v in VIEWS else 78
			cam.near = 0.05
			n.cockpit(v == "ic")
			if v == "ic":
				var sv := SubViewport.new()
				sv.size = Vector2i(Gauge.W, Gauge.H)
				sv.disable_3d = true
				var g := Gauge.new()
				g.size = sv.size
				g.font = load("res://fonts/Baloo2.ttf")
				g.d.merge({"on": true, "kmh": 64.0, "rpm": 2600.0, "gear": "3", "fuel": 62.0, "heat": 0.45, "km": 148250, "top": 220.0}, true)
				sv.add_child(g)
				n.add_child(sv)
				g.screen(n, sv)
			var s := maxf(1.0, n.half / 2.2)
			cam.look_at_from_position(n.to_global(q[0] * (s if v in ["on", "arka"] else 1.0)), n.to_global(q[1]))
			w.cull(cam.position)
			for f in 5:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [OS.get_environment("SHOTS"), k, v])
		n.free()
	get_tree().quit()
