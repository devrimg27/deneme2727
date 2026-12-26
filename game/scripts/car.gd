class_name Car
extends Node3D
## Düşük poligonlu arabayı koddan üretir. x: ön, y: yukarı, z: sağ.

const WX := 1.28
const WR := 0.34
const ARCH := 0.41

const SHAPES := {
	"sedan": {"front": 2.12, "back": -2.12, "a": 0.92, "b": 0.3, "c": -0.75, "d": -1.32, "roof": 1.42, "lift": 0.0},
	"hatch": {"front": 1.95, "back": -1.78, "a": 0.95, "b": 0.32, "c": -1.2, "d": -1.68, "roof": 1.48, "lift": 0.0},
	"pickup": {"front": 2.2, "back": -2.3, "a": 0.95, "b": 0.45, "c": -0.28, "d": -0.5, "roof": 1.55, "lift": 0.12},
}

var kind := "sedan"
var sh: Dictionary
var paints := {}
var hood: Node3D
var lamp_mat: StandardMaterial3D
var smoke: CPUParticles3D
var spots := {}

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

func top_y(x: float) -> float:
	if x > sh.a:
		var t: float = (x - sh.a) / (sh.front - sh.a)
		return 0.96 - 0.05 * t - 0.13 * t * t * t
	if kind == "sedan" and x < sh.d:
		return 0.98 - 0.08 * pow((sh.d - x) / (sh.d - sh.back), 2.0)
	return lerpf(0.96, 0.98, clampf((sh.a - x) / 2.0, 0, 1))

func half_w(x: float) -> float:
	var e: float = maxf(x - (sh.front - 0.55), (sh.back + 0.4) - x)
	return 0.85 - 0.13 * pow(clampf(e / 0.55, 0, 1), 2.0)

func ring(x: float) -> Array:
	var yb := 0.26
	for wx in [WX, -WX]:
		var dx: float = absf(x - wx)
		if dx < ARCH:
			yb = maxf(yb, WR + sqrt(ARCH * ARCH - dx * dx))
	var yt := top_y(x)
	var w := half_w(x)
	var ym := maxf(0.56, yb + 0.02)
	return [Vector3(x, yb, w * 0.95), Vector3(x, ym, w), Vector3(x, yt - 0.1, w * 0.97), Vector3(x, yt - 0.02, w * 0.88), Vector3(x, yt + 0.025, 0)]

func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	var mid := (a + b + c) / 3.0
	var out := mid - Vector3(clampf(mid.x, -1.6, 1.6), 0.5, 0)
	# Godot'ta ön yüz saat yönündedir.
	if n.dot(out) < 0:
		n = -n
	else:
		var t := b
		b = c
		c = t
	for v in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(v)

func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	tri(st, a, b, c)
	tri(st, a, c, d)

func surf(parent: Node3D, m: Material, f: Callable) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	f.call(st)
	var i := MeshInstance3D.new()
	i.mesh = st.commit()
	i.material_override = m
	parent.add_child(i)
	return i

static func flip(v: Vector3) -> Vector3:
	return Vector3(v.x, v.y, -v.z)

## x0..x1 arasındaki gövde şeridi; seg: halka parçaları.
func strip(st: SurfaceTool, x0: float, x1: float, segs: Array) -> void:
	var xs := [x0]
	var x := x0
	while x < x1 - 0.045:
		x += 0.04
		xs.append(x)
	xs[-1] = x1
	for i in xs.size() - 1:
		var r0 := ring(xs[i])
		var r1 := ring(xs[i + 1])
		for k in segs:
			quad(st, r0[k], r1[k], r1[k + 1], r0[k + 1])
			quad(st, flip(r0[k]), flip(r1[k]), flip(r1[k + 1]), flip(r0[k + 1]))

func cap(st: SurfaceTool, x: float) -> void:
	var r := ring(x)
	for k in 4:
		quad(st, r[k], r[k + 1], flip(r[k + 1]), flip(r[k]))

func paint(id: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/paint.gdshader")
	paints[id] = m
	return m

## Hazır 3D modelden araba. Boya, far ve plaka oyunun kendi sistemine bağlanır.
func _build_scene(c: Dictionary) -> Car:
	sh = {"front": 2.13, "back": -2.13, "a": 0.7, "lift": 0.0}
	var n: Node3D = load(Data.MODELS[c.model].scene).instantiate()
	n.scale = Vector3.ONE * 1.48
	n.rotation.y = PI / 2
	n.position.y = 0.387
	add_child(n)
	hood = Node3D.new()
	add_child(hood)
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
	_plate(self, Vector3(2.02, 0.56, 0), 1, String(c.plate))
	_plate(self, Vector3(-2.1, 0.66, 0), -1, String(c.plate))
	_smoke(Vector3(-2.15, 0.25, 0.4))
	spots = {
		"engine": Vector3(1.6, 0.95, 0.35), "hood": Vector3(1.2, 1.0, -0.4), "door": Vector3(-0.1, 0.65, 0.88),
		"wheels": Vector3(-1.25, 0.33, 0.9), "under": Vector3(0.2, 0.2, 0.85), "exhaust": Vector3(-2.1, 0.28, 0.4),
		"obd": Vector3(0.2, 1.35, -0.3), "seat": Vector3(-0.4, 1.1, 0.7)}
	refresh(c)
	return self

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
	var t := Label3D.new()
	t.text = text
	t.font_size = 48
	t.outline_size = 0
	t.modulate = Color("16181a")
	t.pixel_size = 0.0014
	t.position = pos + Vector3(0.013 * side, 0, 0)
	t.rotation.y = PI / 2 * side
	parent.add_child(t)

func build(c: Dictionary) -> Car:
	if Data.MODELS[c.model].has("scene"):
		return _build_scene(c)
	kind = Data.MODELS[c.model].kind
	sh = SHAPES[kind]
	var body := Node3D.new()
	body.position.y = sh.lift
	add_child(body)
	var black := mat(Color("16181a"), 0.85)
	var glass := mat(Color("1d2b33"), 0.08, 0.5)
	var chrome := mat(Color("b9c0c2"), 0.3, 0.7)
	var g := 0.006
	var main := paint("main")
	surf(body, main, func(st):
		strip(st, sh.a + g, sh.front, [0, 1, 2])
		cap(st, sh.front)
		cap(st, sh.back)
		strip(st, sh.back, -1.0 - g, [0, 1, 2])
		if kind == "sedan":
			strip(st, sh.back, sh.d, [3]))
	surf(body, paint("door"), func(st): strip(st, -0.08 + g, sh.a - g, [0, 1, 2]))
	surf(body, main, func(st):
		strip(st, -1.0 + g, -0.08 - g, [0, 1, 2])
		strip(st, maxf(sh.d, sh.back), sh.a, [3]))
	hood = Node3D.new()
	body.add_child(hood)
	surf(hood, paint("hood"), func(st): strip(st, sh.a + g, sh.front - 0.03, [3]))
	# İç kısım ve motor
	box(body, Vector3(sh.front - sh.back - 0.35, 0.42, 1.12), Vector3((sh.front + sh.back) / 2, 0.5, 0), black)
	box(body, Vector3(0.62, 0.2, 0.6), Vector3(1.4, 0.72, 0), chrome)
	box(body, Vector3(0.4, 0.06, 0.4), Vector3(1.4, 0.83, 0), mat(Color("b03a2a")))
	# Kabin
	var A := Vector3(sh.a, 0.95, 0.74)
	var B := Vector3(sh.b, sh.roof, 0.58)
	var C := Vector3(sh.c, sh.roof, 0.58)
	var D := Vector3(sh.d, 0.96, 0.74)
	surf(body, glass, func(st):
		quad(st, A, B, flip(B), flip(A))
		quad(st, D, C, flip(C), flip(D))
		quad(st, A, B, C, D)
		quad(st, flip(A), flip(B), flip(C), flip(D)))
	surf(body, main, func(st):
		var up := Vector3(0, 0.045, 0)
		var o := Vector3(0, 0, 0.012)
		var B2 := B + Vector3(0.03, 0, 0.012)
		var C2 := C + Vector3(-0.03, 0, 0.012)
		var crown := Vector3(0, 0.03, 0)
		quad(st, B2 + up * 0.6, C2 + up * 0.6, Vector3(C.x, C.y, 0) + up + crown, Vector3(B.x, B.y, 0) + up + crown)
		quad(st, flip(B2) + up * 0.6, flip(C2) + up * 0.6, Vector3(C.x, C.y, 0) + up + crown, Vector3(B.x, B.y, 0) + up + crown)
		for s in [false, true]:
			var fx := func(v: Vector3) -> Vector3: return flip(v) if s else v
			quad(st, fx.call(B2 + up * 0.6), fx.call(C2 + up * 0.6), fx.call(C2 - up), fx.call(B2 - up))
			for e in [[A, B, 0.07, 1.0], [D, C, 0.1, -1.0]]:
				var w := Vector3(e[2] * e[3], 0, 0)
				quad(st, fx.call(e[0] + o), fx.call(e[1] + o), fx.call(e[1] - w + o), fx.call(e[0] - w * 1.6 + o))
			var mid := -0.08
			quad(st, fx.call(Vector3(mid - 0.05, 0.95, 0.755)), fx.call(Vector3(mid - 0.05, sh.roof, 0.595)), fx.call(Vector3(mid + 0.05, sh.roof, 0.595)), fx.call(Vector3(mid + 0.05, 0.95, 0.755)))
		tri(st, B2 + up * 0.6, flip(B2) + up * 0.6, Vector3(B.x, B.y, 0) + up + crown)
		tri(st, C2 + up * 0.6, flip(C2) + up * 0.6, Vector3(C.x, C.y, 0) + up + crown)
		quad(st, B2 + up * 0.6, flip(B2) + up * 0.6, flip(B2) - up, B2 - up)
		quad(st, C2 + up * 0.6, flip(C2) + up * 0.6, flip(C2) - up, C2 - up))
	if kind == "pickup":
		box(body, Vector3(1.5, 0.02, 1.2), Vector3(-1.42, 1.012, 0), black)
		for z in [-0.68, 0.68]:
			box(body, Vector3(1.66, 0.14, 0.09), Vector3(-1.42, 1.03, z), main)
		box(body, Vector3(0.09, 0.14, 1.4), Vector3(-2.2, 1.03, 0), main)
	_details(body, black, chrome, String(c.plate))
	for wx in [WX, -WX]:
		for z in [0.73, -0.73]:
			_wheel(Vector3(wx, WR, z), black, chrome)
	_smoke(Vector3(sh.back - 0.05, 0.3 + sh.lift, 0.45))
	var l: float = sh.lift
	spots = {
		"engine": Vector3(1.75, 1.0 + l, 0.5), "hood": Vector3(1.3, 1.05 + l, -0.6), "door": Vector3(0.4, 0.7 + l, 0.86),
		"wheels": Vector3(-WX, WR, 0.85), "under": Vector3(-0.35, 0.2, 0.8), "exhaust": Vector3(sh.back, 0.32 + l, 0.45),
		"obd": Vector3(0.3, 1.6 + l, -0.3), "seat": Vector3(-0.5, 1.25 + l, 0.62)}
	refresh(c)
	return self

func _details(body: Node3D, black: Material, chrome: Material, plate: String) -> void:
	lamp_mat = mat(Color.WHITE, 0.1, 0.1)
	lamp_mat.emission_enabled = true
	var red := mat(Color("a81e1a"), 0.25)
	red.emission_enabled = true
	red.emission = Color("a81e1a") * 0.5
	var f: float = sh.front
	var b: float = sh.back
	box(body, Vector3(0.05, 0.13, 0.78), Vector3(f, 0.63, 0), black)
	for i in 3:
		box(body, Vector3(0.06, 0.012, 0.76), Vector3(f + 0.003, 0.59 + i * 0.04, 0), chrome)
	for z in [-0.55, 0.55]:
		box(body, Vector3(0.1, 0.15, 0.27), Vector3(f - 0.02, 0.64, z), lamp_mat)
		box(body, Vector3(0.08, 0.17, 0.24), Vector3(b + 0.02, 0.72, z), red)
	for e in [[f, 1], [b, -1]]:
		box(body, Vector3(0.16, 0.17, 1.44), Vector3(e[0] + 0.01 * e[1], 0.38, 0), black)
		_plate(body, Vector3(e[0] + 0.1 * e[1], 0.4, 0), e[1], plate)
	for z in [-1, 1]:
		box(body, Vector3(0.1, 0.1, 0.18), Vector3(sh.a - 0.17, 1.02, z * 0.86), black)
		for x in [0.12, -0.82]:
			if kind != "pickup" or x > 0:
				box(body, Vector3(0.17, 0.03, 0.03), Vector3(x, 0.83, z * 0.85), chrome)
		box(body, Vector3(1.55, 0.05, 0.05), Vector3(0, 0.55, z * 0.85), black)
	var ex := cyl(body, 0.035, 0.22, Vector3(b, 0.26, 0.45), chrome)
	ex.rotation.z = PI / 2

func _wheel(pos: Vector3, black: Material, chrome: Material) -> void:
	var w := Node3D.new()
	w.position = pos
	w.rotation.x = PI / 2 * signf(pos.z)
	add_child(w)
	cyl(w, WR, 0.2, Vector3.ZERO, black, -1, 28)
	cyl(w, 0.215, 0.205, Vector3.ZERO, mat(Color("55595c"), 0.6, 0.3), -1, 28)
	for i in 5:
		var s := box(w, Vector3(0.4, 0.02, 0.055), Vector3(0, 0.103, 0), chrome)
		s.rotation.y = PI * i / 5.0
	cyl(w, 0.055, 0.23, Vector3.ZERO, chrome, -1, 12)

## Görünümü aracın kusurlarına göre günceller.
func refresh(c: Dictionary, dirt := -1.0, fog := -1.0) -> void:
	var col := Color(String(Data.COLORS[c.color]))
	for id in paints:
		var k := col
		# Boyalı parça hafif ton farkı verir: dikkatli göz için ipucu.
		if (id == "hood" and "hood" in c.defects) or (id == "door" and "door" in c.defects):
			k = col.lightened(0.09) if col.get_luminance() < 0.6 else col.darkened(0.08)
		paints[id].set_shader_parameter("base", k)
		paints[id].set_shader_parameter("dirt", dirt if dirt >= 0 else float("dirt" in c.defects))
		paints[id].set_shader_parameter("rust", float("rust" in c.defects))
	var fg := fog if fog >= 0 else float("fog" in c.defects)
	lamp_mat.albedo_color = Color("eef6fa").lerp(Color("a08a4c"), fg)
	if Data.MODELS[c.model].has("scene"):
		lamp_mat.albedo_color = Color.WHITE.lerp(Color("a08a4c"), fg)
		return
	lamp_mat.emission = Color("dfeaf0").lerp(Color("4a3c18"), fg) * 0.6
	lamp_mat.roughness = lerpf(0.1, 0.9, fg)

func open_hood(open: bool) -> void:
	var t := create_tween()
	t.tween_method(_hood_angle, hood.rotation.z, 0.85 if open else 0.0, 0.4).set_trans(Tween.TRANS_CUBIC)

func _hood_angle(a: float) -> void:
	var p := Vector3(sh.a, 0.97, 0)
	hood.rotation.z = a
	hood.position = p - Basis(Vector3(0, 0, 1), a) * p
