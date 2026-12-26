class_name Car
extends Node3D
## Hazır 3D modelden araba kurar. x: ön, y: yukarı, z: sağ.

var paints := {}
var hood: Node3D
var hinge := Vector3.ZERO
var half := 2.45
var top := 1.4
var lamp_mat: StandardMaterial3D
var smoke: CPUParticles3D
var spots := {}
var chassis: Node3D
var wheels := []
var glass: StandardMaterial3D
var base := 2.5
var tail := Vector3.ZERO
var tips := []

static func mat(color: Color, rough := 0.7, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m

static func box(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var i := MeshInstance3D.new()
	i.mesh = b
	i.position = pos
	i.material_override = m
	parent.add_child(i)
	return i

static func cyl(parent: Node3D, r: float, h: float, pos: Vector3, m: Material, r2 := -1.0, sides := 20) -> MeshInstance3D:
	var b := CylinderMesh.new()
	b.bottom_radius = r
	b.top_radius = r if r2 < 0 else r2
	b.height = h
	b.radial_segments = sides
	b.rings = 1
	var i := MeshInstance3D.new()
	i.mesh = b
	i.position = pos
	i.material_override = m
	parent.add_child(i)
	return i

func paint(id: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/paint.gdshader")
	paints[id] = m
	return m

func build(c: Dictionary) -> Car:
	if c.model == "firtina":
		return _firtina(c)
	var d: Dictionary = CarMeta.M[c.model]
	var n: Node3D = load("res://models/%s.glb" % c.model).instantiate()
	chassis = Node3D.new()
	add_child(chassis)
	chassis.add_child(n)
	base = d.axle_f - d.axle_r
	half = d.front
	top = d.top
	hood = Node3D.new()
	chassis.add_child(hood)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var src: StandardMaterial3D = m.mesh.surface_get_material(0)
		match String(m.name):
			"paint", "hood":
				var pm := paint(String(m.name))
				pm.set_shader_parameter("tex", src.albedo_texture)
				m.material_override = pm
				if m.name == "hood":
					m.reparent(hood, false)
			"glass":
				glass = src.duplicate()
				m.material_override = glass
			"wheel0", "wheel1", "wheel2", "wheel3":
				m.reparent(self, false)
				wheels.append(m)
			"lamp":
				lamp_mat = src.duplicate()
				m.material_override = lamp_mat
	for p in d.plates:
		_plate(chassis, Vector3(p[0], p[1], 0), int(p[2]), String(c.plate))
	tail = Vector3(d.back + 0.03, 0.25, d.side * 0.45)
	_blob(d.side)
	_smoke(Vector3(d.back - 0.05, 0.28, d.side * 0.45))
	var a: float = d.hood[0] if d.has("hood") else d.front - 0.75
	var y: float = d.hood[1] if d.has("hood") else 0.92
	hinge = Vector3(a, y, 0)
	var mid: float = (d.axle_f + d.axle_r) / 2
	var w: float = d.side
	spots = {
		"engine": Vector3(lerpf(a, d.front, 0.6), y, w * 0.45), "hood": Vector3(lerpf(a, d.front, 0.35), y + 0.02, -w * 0.5),
		"door": Vector3(mid + 0.25, 0.65, w), "wheels": Vector3(d.axle_r, d.wheel, w), "under": Vector3(mid - 0.45, 0.18, w),
		"exhaust": Vector3(d.back, 0.3, w * 0.45), "obd": Vector3(mid + 0.35, d.top - 0.02, -0.3), "seat": Vector3(mid - 0.3, d.top * 0.78, w * 0.8)}
	if c.model == "kervan":
		spots.door = Vector3(1.9, 1.2, w)
		spots.obd = Vector3(2.6, 1.9, -0.4)
		spots.seat = Vector3(2.1, 1.7, w)
		spots.engine = Vector3(2.9, 0.95, 0.5)
		spots.hood = Vector3(2.85, 1.2, -0.5)
	refresh(c)
	return self

## Bu modelin parça adları farklı olduğu için ayrı kurulur.
func _firtina(c: Dictionary) -> Car:
	half = 2.13
	chassis = Node3D.new()
	add_child(chassis)
	tail = Vector3(-2.12, 0.25, 0.4)
	var n: Node3D = load("res://models/firtina.glb").instantiate()
	n.scale = Vector3.ONE * 1.48
	n.rotation.y = PI / 2
	n.position.y = 0.387
	chassis.add_child(n)
	hood = Node3D.new()
	chassis.add_child(hood)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var id := String(m.name)
		if id.begins_with("body_body"):
			var pm := paint("hood" if id.begins_with("body_body2") else "main")
			var xf := Transform3D.IDENTITY
			var q: Node = m
			while q != self:
				xf = q.transform * xf
				q = q.get_parent()
			pm.set_shader_parameter("to_car", Projection(xf))
			m.material_override = pm
		elif id.begins_with("body_lens"):
			lamp_mat = m.mesh.surface_get_material(0).duplicate()
			m.material_override = lamp_mat
	_plate(chassis, Vector3(2.02, 0.56, 0), 1, String(c.plate))
	_plate(chassis, Vector3(-2.1, 0.66, 0), -1, String(c.plate))
	_blob(0.85)
	_smoke(Vector3(-2.15, 0.25, 0.4))
	spots = {
		"engine": Vector3(1.6, 0.95, 0.35), "hood": Vector3(1.2, 1.0, -0.4), "door": Vector3(-0.1, 0.65, 0.88),
		"wheels": Vector3(-1.25, 0.33, 0.9), "under": Vector3(0.2, 0.2, 0.85), "exhaust": Vector3(-2.1, 0.28, 0.4),
		"obd": Vector3(0.2, 1.35, -0.3), "seat": Vector3(-0.4, 1.1, 0.7)}
	refresh(c)
	return self

## Temas gölgesi: arabayı zemine oturtur.
func _blob(side: float) -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(half * 2 + 1.6, side * 2 + 1.6)
	var i := MeshInstance3D.new()
	i.mesh = q
	i.position.y = 0.012
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/blob.gdshader")
	m.set_shader_parameter("half_size", Vector2(half - 0.05, side))
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)

func _smoke(pos: Vector3) -> void:
	smoke = CPUParticles3D.new()
	smoke.position = pos
	smoke.amount = 26
	smoke.lifetime = 1.6
	smoke.emitting = false
	smoke.direction = Vector3(-1, 0.5, 0)
	smoke.gravity = Vector3(0, 0.5, 0)
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 1.0
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.6
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	sm.radial_segments = 8
	sm.rings = 4
	var smat := mat(Color(0.5, 0.62, 0.85, 0.35), 1.0)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	smoke.mesh = sm
	add_child(smoke)

func _plate(parent: Node3D, pos: Vector3, side: int, text: String) -> void:
	box(parent, Vector3(0.02, 0.11, 0.46), pos, mat(Color("f2f2ee")))
	box(parent, Vector3(0.021, 0.11, 0.045), pos + Vector3(0, 0, 0.2075 * side), mat(Color("1b3f9c")))
	var t := Label3D.new()
	t.text = text
	t.font_size = 48
	t.outline_size = 0
	t.modulate = Color("16181a")
	t.pixel_size = 0.0014
	t.position = pos + Vector3(0.013 * side, 0, 0)
	t.rotation.y = PI / 2 * side
	parent.add_child(t)

## Görünümü aracın kusurlarına göre günceller.
func refresh(c: Dictionary, dirt := -1.0, fog := -1.0) -> void:
	var col := Color(String(Data.COLORS[c.color]))
	for id in paints:
		var k := col
		# Boyalı parça hafif ton farkı verir: dikkatli göz için ipucu.
		if id == "hood" and "hood" in c.defects and not c.get("resprayed", false):
			k = col.lightened(0.09) if col.get_luminance() < 0.6 else col.darkened(0.08)
		paints[id].set_shader_parameter("base", k)
		paints[id].set_shader_parameter("dirt", dirt if dirt >= 0 else float("dirt" in c.defects))
		paints[id].set_shader_parameter("rust", float("rust" in c.defects))
	_mods(c)
	var fg := fog if fog >= 0 else float("fog" in c.defects)
	lamp_mat.albedo_color = Color.WHITE.lerp(Color("a08a4c"), fg)
	lamp_mat.roughness = lerpf(0.1, 0.9, fg)

## Takılan parçaların görünen hâli: basık duruş, egzoz ucu, cam filmi, mat boya.
func _mods(c: Dictionary) -> void:
	chassis.position.y = -0.035 * Game.mod(c, "susp")
	for t in tips:
		t.queue_free()
	tips.clear()
	var ex := Game.mod(c, "exhaust")
	for k in ([[1, 0.0]] if ex == 1 else ([[1, 0.0], [1, 0.11], [-1, 0.0], [-1, 0.11]] if ex == 2 else [])):
		var p := cyl(chassis, 0.045, 0.22, Vector3(tail.x, tail.y, tail.z * k[0] - k[1] * k[0]), mat(Color("d5d8da"), 0.12, 1.0), -1, 16)
		p.rotation.z = PI / 2
		tips.append(p)
	if glass:
		glass.albedo_color.a = 0.985 if Game.mod(c, "film") > 0 else 0.8
	for id in paints:
		paints[id].set_shader_parameter("matte", float(c.get("matte", false)))

## Sürüşte ağırlık aktarımı ve tekerlek dönüşü. roll: yol, steer: ön teker açısı.
func pose(p: CarPhysics, dt: float) -> void:
	var soft := 1.0 / p.stiff
	var want := Vector3(clampf(p.ay * 0.0075, -0.08, 0.08) * -soft, 0, clampf(p.ax * 0.0065, -0.055, 0.04) * soft)
	chassis.rotation = chassis.rotation.lerp(want, minf(1.0, dt * 6.0))
	for w: Node3D in wheels:
		var spin: float = w.get_meta("spin", 0.0) - p.vx * dt / 0.3
		w.set_meta("spin", wrapf(spin, -PI, PI))
		w.basis = Basis(Vector3.UP, -p.steer if w.position.x > 0 else 0.0) * Basis(Vector3(0, 0, 1), spin)

func open_hood(open: bool) -> void:
	var t := create_tween()
	t.tween_method(_hood_angle, hood.rotation.z, 0.85 if open else 0.0, 0.4).set_trans(Tween.TRANS_CUBIC)

func _hood_angle(a: float) -> void:
	hood.rotation.z = a
	hood.position = hinge - Basis(Vector3(0, 0, 1), a) * hinge
