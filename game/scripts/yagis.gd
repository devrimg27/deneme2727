class_name Yagis
extends Node
## Ekrana ve kulağa gelen hava: damlalar, kar taneleri, sokağın tonu, yağmurun sesi, gök gürültüsü, şimşek, insanların şemsiyesi.

const DROPS := [2600, 2000, 1300, 800, 500] # görüntü kademesine göre
var m: Node
var drops: MeshInstance3D
var mt: ShaderMaterial
var made := -1
var toned := [] # son boyanan hava
var beds := {}
var bolt := 20.0
var flash := 0.0
var told := ""

func setup(main: Node) -> void:
	m = main
	mt = ShaderMaterial.new()
	mt.shader = preload("res://scripts/yagis.gdshader")
	drops = MeshInstance3D.new()
	drops.custom_aabb = AABB(Vector3(-9999, -99, -9999), Vector3(19998, 400, 19998))
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.material_override = mt
	drops.visible = false
	add_child(drops)
	for k in ["yagmur", "saganak", "tavan", "ruzgar"]:
		var p := AudioStreamPlayer.new()
		p.stream = Ortam.clip(k, true)
		p.bus = "Dis" if k != "tavan" else "Sahne"
		p.volume_db = -60
		add_child(p)
		beds[k] = p

func _mesh(n: int) -> void:
	made = n
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var w := PackedVector2Array()
	var c := PackedFloat32Array()
	var ix := PackedInt32Array()
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for i in n:
		var at := Vector2(r.randf(), r.randf())
		var col := [r.randf(), r.randf(), r.randf(), float(i) / n]
		for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(Vector3.ZERO)
			u.append(q)
			w.append(at)
			c.append_array(col)
		ix.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_TEX_UV2] = w
	var cs := PackedColorArray()
	for i in range(0, c.size(), 4):
		cs.append(Color(c[i], c[i + 1], c[i + 2], c[i + 3]))
	a[Mesh.ARRAY_COLOR] = cs
	a[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	drops.mesh = mesh

var hill_t := 0
func step(dt: float) -> void:
	Hava.tick()
	if Time.get_ticks_msec() > hill_t and m.world_kind == "town" and m.town:
		hill_t = Time.get_ticks_msec() + 3000
		if Yayla.offer():
			m.toast("Yaylaya kar yağdı. " + ("Hasan Dede Yaban'ın örtüsünü kaldırmış, seni bekliyor!" if Yayla.car().get("model", "") == "yaban" else "Hasan Dede ahırdan bir nadir araba çıkarmış!"), 5)
			m.town.city.sync()
		else:
			Yayla.scene(m.town.city)
			Zirve.scene(m.town.city)
	var l := Hava.look()
	var out: bool = m.world_kind == "town" and not m.screen in ["tanit"]
	# Sokağın tonu: hava, ıslaklık ya da kar gözle görülür kadar değişince yenilenir.
	if out:
		var now := [l[0], l[1], l[2], l[3], Hava.wet(), Hava.snow()]
		if toned.is_empty() or range(6).any(func(i): return absf(now[i] - toned[i]) > 0.015):
			toned = now
			m.repaint()
	else:
		toned = []
	var fall := maxf(l[1], l[2])
	drops.visible = out and fall > 0.02
	if drops.visible:
		var n: int = DROPS[clampi(m.level, 0, 4)]
		if n != made:
			_mesh(n)
		var white := 1.0 if l[2] > l[1] else 0.0
		mt.set_shader_parameter("kar", white)
		mt.set_shader_parameter("oran", clampf(0.15 + fall * 0.85, 0, 1))
		mt.set_shader_parameter("yel", Vector3(1.2, 0, 0.6) * (1.0 + fall * 1.6))
		mt.set_shader_parameter("yakin", 2.0 if m.screen == "drive" and m.cabin else 0.5)
	_sound(dt, l, out)
	_thunder(dt, l, out)

func _sound(dt: float, l: Array, out: bool) -> void:
	var on: bool = Game.s.get("sound", true) and not m.screen in ["tanit", "race"]
	var near: float = 1.0 if out or m.world_kind in ["garage", "usta", "room"] else 0.5
	var hard := smoothstep(0.45, 1.0, l[1])
	var want := {"yagmur": smoothstep(0.02, 0.4, l[1]) * (1.0 - hard * 0.6) * 0.8 * near, "saganak": hard * 0.9 * near, "ruzgar": l[2] * 0.7 * near,
		"tavan": smoothstep(0.02, 0.9, l[1]) * 0.8 if m.screen == "drive" and m.cabin else 0.0}
	for k in want:
		var p: AudioStreamPlayer = beds[k]
		var v := lerpf(db_to_linear(p.volume_db), want[k] if on else 0.0, minf(1, dt * 1.6))
		if v < 0.01 and (not on or want[k] < 0.01):
			p.stop()
			p.volume_db = -60
			continue
		p.volume_db = linear_to_db(maxf(v, 0.002))
		if not p.playing:
			p.play(randf() * 12.0)

func _thunder(dt: float, l: Array, out: bool) -> void:
	if flash > 0:
		flash -= dt
		if out:
			m.env.background_energy_multiplier = flash_base * (1.0 + 2.2 * maxf(0.0, sin(flash * 40.0)) * flash * 4.0)
		if flash <= 0:
			toned = []
	if l[1] < 0.75:
		return
	bolt -= dt
	if bolt <= 0:
		bolt = randf_range(18, 55)
		if out:
			flash_base = m.env.background_energy_multiplier
			flash = 0.28
		get_tree().create_timer(randf_range(0.8, 3.5)).timeout.connect(func():
			if m.ortam and Hava.raining() > 0.5:
				m.ortam.shot(Ortam.clip("gok%d" % (randi() % 2)), m.cam.global_position + Vector3(randf_range(-40, 40), 20, randf_range(-40, 40)), 6.0, randf_range(0.85, 1.05)))
var flash_base := 1.0

# --- Şemsiye ---
static var _cloth: ArrayMesh
const TONES := ["1c1f26", "7a1420", "20406b", "2f5a3c", "1c1f26", "b9a98a", "4a2a55", "1c1f26"]

## Sekiz dilimli kubbe, sap ve kıvrık tutamak. Elin üstünde durur.
static func umbrella(n: int) -> Node3D:
	var box := Node3D.new()
	var mi := MeshInstance3D.new()
	if _cloth == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var at := func(i: int, r: float) -> Vector3:
			var a := i * TAU / 16.0
			var tip := 1.0 if i % 2 == 0 else 0.955 # tellerin arası içeri çekilir
			var k := r * tip
			return Vector3(cos(a) * k * 0.54, 0.26 * (1.0 - r * r * 0.92) - (0.0 if i % 2 == 0 else -0.012 * r), sin(a) * k * 0.54)
		for i in 16:
			for j in 4:
				var q := [at.call(i, j / 4.0), at.call(i + 1, j / 4.0), at.call(i + 1, (j + 1) / 4.0), at.call(i, (j + 1) / 4.0)]
				for t in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(q[t])
		st.index()
		st.generate_normals()
		_cloth = st.commit()
	mi.mesh = _cloth
	var c := StandardMaterial3D.new()
	c.albedo_color = Color(TONES[n % TONES.size()])
	c.roughness = 0.55
	c.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = c
	mi.position.y = 0.56
	box.add_child(mi)
	var steel := Car.mat(Color("9aa0a4"), 0.35)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.006
	pole.bottom_radius = 0.006
	pole.height = 0.9
	pole.radial_segments = 6
	var p := MeshInstance3D.new()
	p.mesh = pole
	p.material_override = steel
	p.position.y = 0.38
	box.add_child(p)
	var g := MeshInstance3D.new()
	var grip := CylinderMesh.new()
	grip.top_radius = 0.014
	grip.bottom_radius = 0.014
	grip.height = 0.15
	grip.radial_segments = 8
	g.mesh = grip
	g.material_override = Car.mat(Color("2b1a10"), 0.5)
	box.add_child(g)
	for q in [mi, p, g]:
		q.visibility_range_end = 60.0
		if q != mi:
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return box
