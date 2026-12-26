class_name Car
extends Node3D
## Hazır 3D modelden araba kurar. x: ön, y: yukarı, z: sağ.

var paints := {}
## Oynayan parçalar: ad -> menteşe düğümü (hood, trunk, doorl, doorr, bumperf, lampl, steer...).
var parts := {}
var opened := {}
var brake_mats := []
var reverse_mats := []
var lamps := {}
var extent := Vector3(2.45, 1.4, 0.8)
var mask: Image
var mask_tex: ImageTexture
var stock_rims := []
var steer_axis := Vector3.RIGHT
var half := 2.45
var top := 1.4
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
	extent = Vector3(maxf(d.front, -d.back), d.top, d.side)
	var by := {}
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var src: StandardMaterial3D = m.mesh.surface_get_material(0)
		var id := String(m.name)
		var kind := id.get_slice("_", id.get_slice_count("_") - 1)
		var part := id.get_slice("_", 0) if "_" in id else ""
		if part != "":
			by.get_or_add(part, []).append(m)
		if kind == "paint":
			var pm := paint(part if part != "" else "body")
			pm.set_shader_parameter("tex", src.albedo_texture)
			m.material_override = pm
		elif kind == "glass":
			if glass == null:
				glass = src.duplicate()
			m.material_override = glass
		elif kind.begins_with("wheel"):
			m.reparent(self, false)
			wheels.append(m)
			stock_rims.append(m.mesh)
		elif kind == "lamp":
			var lm: StandardMaterial3D = src.duplicate()
			lm.emission_enabled = true
			lm.emission = Color.BLACK
			m.material_override = lm
			lamps[part] = lm
		elif part in ["brake", "reverse"]:
			var bm: StandardMaterial3D = src.duplicate()
			bm.emission_enabled = true
			bm.emission = Color.BLACK
			bm.emission_texture = src.albedo_texture
			bm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.material_override = bm
			(brake_mats if part == "brake" else reverse_mats).append(bm)
	for part in by:
		if not part in ["brake", "reverse"]:
			_pivot(part, by[part], d)
	if d.has("steer"):
		steer_axis = Vector3(d.steer[3], d.steer[4], d.steer[5]).normalized()
	for p in d.plates:
		var on: Node3D = parts.get("bumperf") if int(p[2]) > 0 else null
		_plate(on if on else chassis, Vector3(p[0], p[1], 0) - (on.position if on else Vector3.ZERO), int(p[2]), String(c.plate))
	if parts.has("rearr"):
		_cargo(d)
	tail = Vector3(d.back + 0.03, 0.25, d.side * 0.45)
	_blob(d.side)
	_smoke(Vector3(d.back - 0.05, 0.28, d.side * 0.45))
	var a: float = d.hood[0] if d.has("hood") else d.front - 0.75
	var y: float = d.hood[1] if d.has("hood") else 0.92
	var mid: float = (d.axle_f + d.axle_r) / 2
	var w: float = d.side
	spots = {
		"engine": Vector3(lerpf(a, d.front, 0.6), y, w * 0.45), "hood": Vector3(lerpf(a, d.front, 0.35), y + 0.02, -w * 0.5),
		"door": Vector3(mid + 0.25, 0.65, w), "wheels": Vector3(d.axle_r, d.wheel, w), "under": Vector3(mid - 0.45, 0.18, w),
		"exhaust": Vector3(d.back, 0.3, w * 0.45), "obd": Vector3(mid + 0.35, d.top - 0.02, -0.3), "seat": Vector3(mid - 0.3, d.top * 0.78, w * 0.8)}
	if c.model == "cekirge":
		# Motoru arkada: bagaj öndeki kaputun altındadır.
		bay = "trunk"
		spots.engine = parts.trunk.position + Vector3(-0.2, 0, -w * 0.45)
	if c.model == "kervan":
		spots.door = Vector3(1.9, 1.2, w)
		spots.obd = Vector3(2.6, 1.9, -0.4)
		spots.seat = Vector3(2.1, 1.7, w)
		spots.engine = Vector3(2.9, 0.95, 0.5)
		spots.hood = Vector3(2.85, 1.2, -0.5)
	_masks()
	refresh(c)
	return self

## Parçayı kendi menteşesine bağlar.
func _pivot(part: String, ms: Array, d: Dictionary) -> void:
	var b: AABB = ms[0].get_aabb()
	for m in ms:
		b = b.merge(m.get_aabb())
	var at := b.get_center()
	match part:
		"hood":
			at = Vector3(d.hood[0], d.hood[1], 0)
		"trunk":
			at = Vector3(b.end.x, b.end.y, 0)
		"doorl", "doorr":
			at = Vector3(b.end.x, 0, b.end.z if part == "doorr" else b.position.z)
		"rearl", "rearr":
			at = Vector3(b.get_center().x, 0, b.end.z if part == "rearr" else b.position.z)
		"steer":
			at = Vector3(d.steer[0], d.steer[1], d.steer[2])
	var p := Node3D.new()
	p.position = at
	p.set_meta("home", at)
	p.set_meta("box", AABB(b.position - at, b.size))
	chassis.add_child(p)
	parts[part] = p
	for m in ms:
		m.reparent(p, false)
		m.position = -at

## Kamyonetin kasası arka kapı açılınca boş görünmesin diye içine zemin ve duvar.
func _cargo(d: Dictionary) -> void:
	var m := mat(Color("8b8377"), 0.9)
	box(chassis, Vector3(3.7, 0.04, 2.0), Vector3(-0.95, 1.0, 0), m)
	box(chassis, Vector3(0.04, 1.7, 2.0), Vector3(0.9, 1.88, 0), mat(Color("a9a294"), 0.9))

const SWING := {"hood": [2, 0.85], "trunk": [2, -1.0], "doorl": [1, -1.05], "doorr": [1, 1.05], "rearl": [1, -1.8], "rearr": [1, 1.8]}

func can_open(part: String) -> bool:
	return parts.has(part) and SWING.has(part)

func open_part(part: String, on: bool, secs := 0.45) -> void:
	if not can_open(part) or opened.get(part, false) == on:
		return
	opened[part] = on
	var r := Vector3.ZERO
	if on:
		r[SWING[part][0]] = SWING[part][1]
	create_tween().tween_property(parts[part], "rotation", r, secs).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if on else Tween.EASE_IN)

func close_all() -> void:
	for p in opened:
		open_part(p, false)

## Parmakla dokunulan parçayı bulmak için çarpışma yüzeyleri; yalnızca gerektiğinde kurulur.
func solid() -> void:
	if has_meta("solid"):
		return
	set_meta("solid", true)
	var groups := {"body": chassis}
	groups.merge(parts)
	for i in wheels.size():
		groups["wheel%d" % i] = wheels[i]
	for g in groups:
		var root: Node3D = groups[g]
		var faces := PackedVector3Array()
		var ms: Array = [root] if root is MeshInstance3D else []
		ms += root.find_children("*", "MeshInstance3D", true, false)
		for m: MeshInstance3D in ms:
			var xf := Transform3D.IDENTITY
			var q: Node = m
			var mine := true
			while q != root:
				if q in parts.values():
					mine = false
					break
				xf = q.transform * xf
				q = q.get_parent()
			if mine and not m.mesh is BoxMesh:
				faces.append_array(xf * m.mesh.get_faces())
		if faces.is_empty():
			continue
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(faces)
		var cs := CollisionShape3D.new()
		cs.shape = sh
		var b := StaticBody3D.new()
		b.set_meta("part", g)
		b.add_child(cs)
		root.add_child(b)

# --- Yüzey maskesi: köpük, su ve boya tabancasının değdiği yerler ---
const MW := 96
const MH := 32

func _masks() -> void:
	mask = Image.create(MW, MH * 4, false, Image.FORMAT_RGB8)
	mask_tex = ImageTexture.create_from_image(mask)
	for id in paints:
		paints[id].set_shader_parameter("mask", mask_tex)
		paints[id].set_shader_parameter("extent", extent)

func clear_mask() -> void:
	mask.fill(Color.BLACK)
	mask_tex.update(mask)

## Yüzler: 0 sağ (+z), 1 sol, 2 üst, 3 ön, 4 arka. Dönüş: hücre konumu.
func _cell(face: int, p: Vector3) -> Vector2:
	var u := (p.x / extent.x * 0.5 + 0.5) * MW
	var v := clampf(p.y / extent.y, 0, 1) * MH
	var w := p.z / extent.z * 0.5 + 0.5
	match face:
		0, 1:
			return Vector2(u, v + face * MH)
		2:
			return Vector2(u, w * MH + 2 * MH)
	return Vector2(w * MW * 0.5 + (face - 3) * MW / 2, v + 3 * MH)

func _face(n: Vector3) -> int:
	var a := n.abs()
	if a.y >= a.x and a.y >= a.z:
		return 2
	if a.z >= a.x:
		return 0 if n.z > 0 else 1
	return 3 if n.x > 0 else 4

## p, n arabanın kendi ekseninde. ch: 0 temiz, 1 köpük, 2 yeni boya.
func dab(p: Vector3, n: Vector3, r: float, ch: int, add: float) -> void:
	var axes := [n.z, -n.z, n.y, n.x, -n.x]
	for f in 5:
		if axes[f] < 0.3:
			continue
		var c := _cell(f, p)
		var full := Vector2(extent.x * 2 / MW, extent.y / MH)
		if f == 2:
			full.y = extent.z * 2 / MH
		elif f > 2:
			full.x = extent.z * 4 / MW
		var rx := r / full.x
		var ry := r / full.y
		var x0 := (f - 3) * MW / 2 if f > 2 else 0
		var x1 := x0 + MW / 2 if f > 2 else MW
		var y0 := mini(f, 3) * MH
		for y in range(maxi(y0, int(c.y - ry)), mini(y0 + MH, int(c.y + ry) + 2)):
			for x in range(maxi(x0, int(c.x - rx)), mini(x1, int(c.x + rx) + 2)):
				var q := Vector2((x + 0.5 - c.x) / rx, (y + 0.5 - c.y) / ry).length()
				if q < 1:
					var k := mask.get_pixel(x, y)
					k[ch] = clampf(k[ch] + add * (1.0 - q * q), 0, 1)
					mask.set_pixel(x, y, k)
	mask_tex.update(mask)

## Boyalı sacın kapladığı hücreler: ilerleme yalnızca bunlara bakar.
func needed() -> Array:
	if has_meta("need"):
		return get_meta("need")
	var seen := {}
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if not m.material_override is ShaderMaterial or not m.material_override in paints.values():
			continue
		var xf: Transform3D = Transform3D(m.material_override.get_shader_parameter("to_car")) if m.material_override.get_shader_parameter("to_car") != null else Transform3D.IDENTITY
		var fs := m.mesh.get_faces()
		for i in range(0, fs.size(), 3):
			var a := xf * fs[i]
			var e1 := xf * fs[i + 1] - a
			var e2 := xf * fs[i + 2] - a
			var n := e2.cross(e1)
			if n.length_squared() < 1e-9:
				continue
			# İçe bakan yüzler dışarıdan görünmez.
			var f := _face(n)
			var out: float = [a.z, -a.z, a.y - extent.y * 0.35, a.x, -a.x][f]
			if out < [extent.z, extent.z, 0.2, extent.x, extent.x][f] * 0.55:
				continue
			var k := clampi(int(maxf(e1.length(), e2.length()) / 0.06), 1, 24)
			for u in k + 1:
				for v in k + 1 - u:
					var c := _cell(f, a + e1 * (float(u) / k) + e2 * (float(v) / k))
					seen[Vector2i(clampi(int(c.x), 0, MW - 1), clampi(int(c.y), 0, MH * 4 - 1))] = true
	set_meta("need", seen.keys())
	return seen.keys()

func covered(ch: int) -> float:
	var need := needed()
	var ok := 0
	for q in need:
		ok += int(mask.get_pixelv(q)[ch] > 0.45)
	return float(ok) / maxi(1, need.size())

# --- Işıklar, direksiyon ---
func lights(brake: bool, reverse: bool) -> void:
	for m in brake_mats:
		m.emission = Color(3.2, 0.5, 0.4) if brake else Color.BLACK
	for m in reverse_mats:
		m.emission = Color(2.2, 2.2, 2.0) if reverse else Color.BLACK

func headlights(on: bool) -> void:
	set_meta("beam", on)
	for id in lamps:
		if not (id == broken and id != ""):
			lamps[id].emission = Color(0.9, 0.85, 0.7) if on else Color.BLACK

var broken := ""
## Motorun altında durduğu kapak.
var bay := "hood"

func is_luggage(part: String) -> bool:
	return part in ["rearl", "rearr"] or part == ("hood" if bay == "trunk" else "trunk")

var dome: OmniLight3D

## Kabin içi görüntüde koltuk ve gösterge tablosu seçilsin diye tavan lambası.
func cabin_light(on: bool) -> void:
	if dome == null:
		if not on:
			return
		dome = OmniLight3D.new()
		dome.omni_range = 2.2
		dome.light_energy = 1.1
		dome.light_color = Color("fff1dc")
		dome.light_specular = 0.2
		dome.position = eye() + Vector3(-0.1, 0.05, -eye().z)
		chassis.add_child(dome)
	dome.visible = on

## Sürücünün göz noktası, arabanın kendi ekseninde.
func eye() -> Vector3:
	var s: Vector3 = parts.steer.get_meta("home")
	return Vector3(s.x - 0.5, minf(s.y + 0.33, top - 0.2), s.z)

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
	extent = Vector3(2.13, 1.32, 0.86)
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
			lamps["lamp"] = m.mesh.surface_get_material(0).duplicate()
			m.material_override = lamps["lamp"]
	_plate(chassis, Vector3(2.02, 0.56, 0), 1, String(c.plate))
	_plate(chassis, Vector3(-2.1, 0.66, 0), -1, String(c.plate))
	_blob(0.85)
	_smoke(Vector3(-2.15, 0.25, 0.4))
	spots = {
		"engine": Vector3(1.6, 0.95, 0.35), "hood": Vector3(1.2, 1.0, -0.4), "door": Vector3(-0.1, 0.65, 0.88),
		"wheels": Vector3(-1.25, 0.33, 0.9), "under": Vector3(0.2, 0.2, 0.85), "exhaust": Vector3(-2.1, 0.28, 0.4),
		"obd": Vector3(0.2, 1.35, -0.3), "seat": Vector3(-0.4, 1.1, 0.7)}
	_masks()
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
	broken = lamp_side(c) if "lamp" in c.defects else ""
	for id in lamps:
		lamps[id].albedo_color = Color("17181a") if id == broken and broken != "" else Color.WHITE.lerp(Color("a08a4c"), fg)
		lamps[id].roughness = lerpf(0.1, 0.9, fg)
	# Sökük tampon bir köşesinden sarkar.
	if parts.has("bumperf") and not has_meta("busy"):
		var low: bool = "bumper" in c.defects
		parts.bumperf.rotation.x = 0.13 if low else 0.0
		parts.bumperf.position = parts.bumperf.get_meta("home") + (Vector3(0.05, -0.05, 0) if low else Vector3.ZERO)
	_rims(String(c.get("rim", "stok")))

static func lamp_side(c: Dictionary) -> String:
	return "lampr" if int(c.id) % 2 else "lampl"

## Jant takımı: başka modellerin tekerleği bu arabanın çapına ölçeklenir.
func _rims(id: String) -> void:
	if wheels.is_empty() or get_meta("rim", "stok") == id:
		return
	set_meta("rim", id)
	var from: String = Data.RIMS[id].from
	if from == "":
		for i in wheels.size():
			wheels[i].mesh = stock_rims[i]
			wheels[i].scale = Vector3.ONE
		return
	var n: Node3D = load("res://models/%s.glb" % from).instantiate()
	var src := n.find_children("wheel*", "MeshInstance3D", true, false)
	for w: MeshInstance3D in wheels:
		for q: MeshInstance3D in src:
			if signf(q.position.z) == signf(w.position.z):
				var k: float = stock_rims[0].get_aabb().size.y / q.mesh.get_aabb().size.y
				w.mesh = q.mesh
				w.scale = Vector3.ONE * k
				w.set_meta("k", k)
				break
	n.free()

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
		w.basis = Basis(Vector3.UP, -p.steer if w.position.x > 0 else 0.0) * Basis(Vector3(0, 0, 1), spin) * Basis.from_scale(Vector3.ONE * w.scale.x)
	if parts.has("steer"):
		parts.steer.basis = Basis(steer_axis, p.steer * 5.0)

func open_hood(open: bool) -> void:
	open_part(bay, open)
