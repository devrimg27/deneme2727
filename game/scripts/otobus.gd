class_name Otobus
extends Car
## Halk otobüsü (tools/make_otobus.py): camlarından içi görünür, kapıları açılır, koltuklarında yolcu oturur.

const KOLTUK := [Vector3(1.15, 0.4, -0.9), Vector3(1.15, 0.4, -0.47), Vector3(0.38, 0.4, -0.9), Vector3(0.38, 0.4, -0.47), Vector3(-0.39, 0.4, -0.9), Vector3(-0.39, 0.4, -0.47),
	Vector3(-1.98, 0.73, -0.9), Vector3(-1.98, 0.4, -0.47), Vector3(1.15, 0.4, 0.9), Vector3(1.15, 0.4, 0.47), Vector3(-1.98, 0.73, 0.9), Vector3(-1.98, 0.4, 0.47),
	Vector3(-3.35, 0.72, -0.9), Vector3(-3.35, 0.72, -0.45), Vector3(-3.35, 0.72, 0.0), Vector3(-3.35, 0.72, 0.45), Vector3(-3.35, 0.72, 0.9)]
const AYAKTA := [[Vector3(0.12, 0.4, 0.62), 0.4], [Vector3(-0.9, 0.4, 0.1), -1.2], [Vector3(1.7, 0.4, 0.05), 2.8], [Vector3(0.62, 0.4, -0.02), 1.5]]
const OTURAN := [["yol", "y4"], ["yol", "y5"], ["yol", "y5"], ["yol", "y1"], ["yol", "y7"], ["yol", "y10"], ["yol", "y6"], ["yol", "y9"]]
const DURAN := ["y5", "y2", "y6", "y9"]
const BENIM := 8 # oyuncunun koltuğu: sağda cam kenarı
## Ön ve orta kapının yeri (sağ yanda, x).
const KAPI := [3.32, -0.01]
const RENK := ["1d6fb8", "2e8b57", "b3282d"]

var kanat := {} # kapı kanadı -> [düğüm, yön]
var acik := 0.0
var acil := 0.0 # kapıların gideceği yer
var yolcu := {} # koltuk -> oturan
var ic: ShaderMaterial
var isik := false

func build(c: Dictionary, _simple := true) -> Car:
	lite = true
	set_meta("model", c.model)
	set_meta("service", true)
	half = 4.25
	top = 3.0
	base = 4.2
	extent = Vector3(4.25, 3.0, 1.2)
	steer_axis = Vector3(-0.55, 0.83, 0).normalized()
	chassis = Node3D.new()
	add_child(chassis)
	var n: Node3D = Kit.scene("res://models/otobus.glb").instantiate()
	for m: MeshInstance3D in n.get_children():
		m.owner = null
		n.remove_child(m)
		chassis.add_child(m)
		_giydir(m, c)
	n.free()
	wheel_r = 0.46
	set_meta("stock", "celik")
	for x in [2.2, -2.0]:
		for z in [-1.03, 1.03]:
			var w := MeshInstance3D.new()
			w.position = Vector3(x, 0.46, z)
			w.set_meta("home", w.position)
			w.set_meta("sz", Vector3(0.46, 0.46, 0.27))
			w.visibility_range_end = FAR + 1.5
			add_child(w)
			wheels.append(w)
	_rims("stok")
	for p in [[4.245, 1], [-4.215, -1]]:
		_plate(chassis, Vector3(p[0], 0.5 if p[1] > 0 else 0.42, 0), p[1], c)
	var hat: String = c.get("hat", "17")
	_yazi(hat + "  " + String(c.get("yon", "ÇARŞI - SAHİL")), Vector3(4.10, 2.49, 0), PI / 2, 0.0021, Color(4.0, 2.1, 0.35))
	_yazi(hat, Vector3(-4.215, 2.49, 0), -PI / 2, 0.0028, Color(4.0, 2.1, 0.35))
	_yazi("HALK OTOBÜSÜ", Vector3(-1.6, 2.52, 1.19), 0.0, 0.0022, Color("23303c"))
	_yazi("HALK OTOBÜSÜ", Vector3(0.4, 2.52, -1.19), PI, 0.0022, Color("23303c"))
	_blob(1.2)
	var sofor := Sofor._doll("sur", ["cengiz", "y6"][absi(int(c.id)) % 2])
	_oturt(sofor, Vector3(2.74, 0.58, -0.62), PI / 2)
	for k in KOLTUK.size():
		if k != BENIM and (k * 7 + absi(int(c.id)) * 3) % 5 < 2:
			otur(k, true)
	for k in AYAKTA.size():
		if (k + absi(int(c.id))) % 2 == 0:
			otur(100 + k, true)
	return self

func _yazi(t: String, at: Vector3, turn: float, px: float, col: Color) -> void:
	var l := Label3D.new()
	l.text = t
	l.font_size = 96
	l.outline_size = 0
	l.pixel_size = px
	l.modulate = col
	l.position = at
	l.rotation.y = turn
	l.visibility_range_end = 60
	chassis.add_child(l)

func _giydir(m: MeshInstance3D, c: Dictionary) -> void:
	var id := String(m.name)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if id.begins_with("k") and "_" in id:
		kanat.get_or_add(id.get_slice("_", 0), []).append(m)
	match id:
		"paint":
			var p := paint("body")
			p.set_shader_parameter("base", Color("e9ecea"))
			p.set_shader_parameter("iki", 4)
			p.set_shader_parameter("iki_renk", Color(RENK[absi(int(c.id)) % RENK.size()]))
			p.set_shader_parameter("iki_yer", Vector4(1.6, 4.0, -4.0, 4.2))
			p.set_shader_parameter("extent", Vector3(4.25, 3.1, 1.2))
			m.material_override = p
		"lampl", "lampr":
			lamps[id] = _lamba()
			m.material_override = lamps[id]
		"brake":
			var b := _lamba()
			brake_mats.append(b)
			m.material_override = b
		"ic":
			ic = _vcol().duplicate()
			ic.set_shader_parameter("fill", 0.5)
			m.material_override = ic
			m.visibility_range_end = FAR
		"uzak":
			m.material_override = _vcol()
			m.visibility_range_begin = FAR
		"golge":
			m.material_override = _vcol()
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_:
			if id == "glass" or id.ends_with("cam"):
				if glass == null:
					glass = ShaderMaterial.new()
					glass.shader = preload("res://scripts/camlar.gdshader")
					glass.set_shader_parameter("tint", Color(0.03, 0.04, 0.045, 0.22))
				m.material_override = glass
			else:
				m.material_override = _vcol()
			m.visibility_range_end = FAR

func _lamba() -> ShaderMaterial:
	return _vcol().duplicate()

func _oturt(d: MeshInstance3D, at: Vector3, turn: float) -> void:
	chassis.add_child(d)
	d.position = at
	d.rotation.y = turn
	d.visibility_range_end = FAR

## Koltuğa (100'den sonrası ayakta) yolcu koyar ya da kaldırır.
func otur(k: int, on: bool) -> void:
	if not on:
		if yolcu.has(k):
			yolcu[k].queue_free()
			yolcu.erase(k)
		return
	if yolcu.has(k):
		return
	var d: MeshInstance3D
	if k >= 100:
		d = Sofor._doll("asili", DURAN[k - 100])
		_oturt(d, AYAKTA[k - 100][0], AYAKTA[k - 100][1])
	else:
		var q: Array = OTURAN[(k * 3 + int(get_meta("seri", 0))) % OTURAN.size()]
		d = Sofor._doll(q[0], q[1])
		_oturt(d, KOLTUK[k] + Vector3(0.02, 0, 0), PI / 2)
	yolcu[k] = d

## Koltuktaki ya da ayaktaki kim?
func kim(k: int) -> String:
	return DURAN[k - 100] if k >= 100 else OTURAN[(k * 3 + int(get_meta("seri", 0))) % OTURAN.size()][1]

func bos() -> int:
	for k in KOLTUK.size():
		if k != BENIM and not yolcu.has(k):
			return k
	return -1

func kapi(on: bool) -> void:
	acil = float(on)

func _process(dt: float) -> void:
	if is_equal_approx(acik, acil):
		return
	acik = move_toward(acik, acil, dt * 0.9)
	var a := smoothstep(0.0, 1.0, acik)
	for id: String in kanat:
		# Kanatlar içeri katlanır: önce kenarındaki menteşeden döner.
		var yon := 1.0 if id.ends_with("0") else -1.0
		for m: MeshInstance3D in kanat[id]:
			m.rotation.y = -yon * a * 1.5
			m.position.z = 1.18 - 0.03 * a

func refresh(_c: Dictionary, _dirt := -1.0, _fog := -1.0, _fogs := []) -> void:
	pass

func dents(_list: Array, _nose := 0, _roof := [0.0, 0.0, 0.0, 0.0]) -> void:
	pass

func night_lights(on: bool) -> void:
	if on == isik:
		return
	isik = on
	headlights(on)
	ic.set_shader_parameter("glow", Vector3(0.62, 0.6, 0.54) if on else Vector3.ZERO)

func close_all() -> void:
	kapi(false)
