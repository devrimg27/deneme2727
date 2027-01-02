class_name Car
extends Node3D
## Hazır 3D modelden araba kurar. x: ön, y: yukarı, z: sağ.

var paints := {}
var yay := Yay.new()
## Oynayan parçalar: ad -> menteşe düğümü (hood, trunk, doorl, doorr, bumperf, lampl, steer...).
var parts := {}
var opened := {}
var brake_mats := []
var reverse_mats := []
var lamps := {}
var extent := Vector3(2.45, 1.4, 0.8)
var mask: Image
var mask_tex: ImageTexture
var steer_axis := Vector3.RIGHT
var half := 2.45
var top := 1.4
var smoke: CPUParticles3D
var spots := {}
var chassis: Node3D
var wheels := []
var glass: ShaderMaterial
## Trafik ve park için sade model: oynayan parçası yok.
var lite := false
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

static var _skins := {}

## Döşeme, krom, lamba... malzemesi. own: ışığı değişecekse arabaya özel kopya.
static func skin(src: BaseMaterial3D, kind: String, own := false) -> ShaderMaterial:
	var id: Array = [kind, src.albedo_texture, src.albedo_color, src.roughness, src.metallic]
	var m: ShaderMaterial = _skins.get(id)
	if m == null:
		m = ShaderMaterial.new()
		m.shader = preload("res://scripts/metal.gdshader")
		m.set_shader_parameter("col", src.albedo_texture)
		if src.roughness_texture:
			m.set_shader_parameter("mr", src.roughness_texture)
		m.set_shader_parameter("tint", src.albedo_color)
		m.set_shader_parameter("rough", src.roughness)
		m.set_shader_parameter("metal", src.metallic)
		if kind in ["lamp", "brake", "reverse"]:
			m.set_shader_parameter("lens", 1.0)
		if kind == "interior":
			m.set_shader_parameter("lift", 2.4 if src.albedo_texture else 0.8)
			m.set_shader_parameter("fill", 0.35 if src.albedo_texture else 0.1)
			m.set_shader_parameter("shine", 0.35)
			m.set_shader_parameter("gren", 2.0)
		elif kind == "trim":
			m.set_shader_parameter("gren", 1.0)
		_skins[id] = m
	return m.duplicate() if own else m

static func _glow(m: ShaderMaterial, c: Color, back := false) -> void:
	m.set_shader_parameter("glow_back" if back else "glow", Vector3(c.r, c.g, c.b))

## Modelin bir ağına malzemesini verir ve hangi parçaya ait olduğunu yazar.
func _dress(m: MeshInstance3D, by: Dictionary) -> void:
	var src: StandardMaterial3D = m.mesh.surface_get_material(0)
	m.owner = null
	var id := String(m.name)
	var kind := id.get_slice("_", id.get_slice_count("_") - 1)
	var part := id.get_slice("_", 0) if "_" in id and id.find("_") > 1 else ""
	if part != "":
		by.get_or_add(part, []).append(m)
	if part.begins_with("kit"):
		kits.get_or_add(part.substr(3), []).append(m)
		m.visible = false
	elif part in ["bumperf", "bumperr"]:
		stock_bumpers.get_or_add(part, []).append(m)
	if kind == "paint":
		var pm := paint(part if part != "" else "body")
		pm.set_shader_parameter("tex", src.albedo_texture)
		m.material_override = pm
	elif kind == "glass":
		if glass == null:
			glass = ShaderMaterial.new()
			glass.shader = preload("res://scripts/camlar.gdshader")
		m.material_override = glass
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif kind == "lens":
		if _lens == null:
			_lens = ShaderMaterial.new()
			_lens.shader = preload("res://scripts/camlar.gdshader")
			_lens.set_shader_parameter("tint", Color(0.55, 0.6, 0.62, 0.1))
		m.material_override = _lens
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif kind == "lamp":
		var lm := skin(src, "lamp", true)
		m.material_override = lm
		if not part.begins_with("kit"):
			lamps[part] = lm
	elif part in ["brake", "reverse"]:
		var bm := skin(src, part, true)
		m.material_override = bm
		(brake_mats if part == "brake" else reverse_mats).append(bm)
	else:
		m.material_override = skin(src, kind)
		# Yerdeki gölgeyi gövde ve tekerler çizer; iç mekân, motor ve ufak parçalar ikinci kere hesaplanmaz.
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if kind == "interior":
			if lite:
				m.visibility_range_end = 16

func build(c: Dictionary, simple := false) -> Car:
	lite = simple
	set_meta("model", c.model)
	# Konsol arkada okunmaya başlar: içeriye ilk bakışta beklenmez.
	var kok := "res://models/kokpit/%s.glb" % c.model
	if not lite and not Kit.keep.has(kok) and ResourceLoader.exists(kok):
		ResourceLoader.load_threaded_request(kok)
	var d: Dictionary = CarMeta.M[c.model]
	if c.has("body") or c.has("service"):
		set_meta("service", true)
	if c.has("body"):
		# Ambulans: yüksek tavanlı ayrı kasa, tekerleri minibüsünki.
		d = d.merged({"top": 2.55}, true)
	var n: Node3D = Kit.scene("res://models/%s%s.glb" % [c.get("body", c.model), "_s" if lite else ""]).instantiate()
	chassis = Node3D.new()
	add_child(chassis)
	chassis.add_child(n)
	base = d.axle_f - d.axle_r
	half = d.front
	top = d.top
	extent = Vector3(maxf(d.front, -d.back), d.top, d.side)
	var by := {}
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		_dress(m, by)
	_wheels(d)
	for part in by:
		if not lite and not part in ["brake", "reverse"] and not part.begins_with("kit"):
			_pivot(part, by[part], d)
	_hang(by)
	steer_axis = Vector3(d.steer[3], d.steer[4], d.steer[5]).normalized()
	for p in d.plates:
		var on: Node3D = parts.get("bumperf") if int(p[2]) > 0 else null
		_plate(on if on else chassis, Vector3(p[0], p[1], 0) - (on.position if on else Vector3.ZERO), int(p[2]), c)
	if c.model == "kervan":
		_cargo(d)
	tail = Vector3(d.back + 0.03, 0.25, d.side * 0.45)
	_detail(c)
	_blob(d.side)
	_smoke(Vector3(d.back - 0.05, 0.28, d.side * 0.45))
	if lite:
		_masks()
		refresh(c)
		# Trafik hafif çizilir: gölgeyi aşağıdaki sade gövde yapar, plaka gibi ufaklar uzaktan çizilmez.
		for q: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if q is Label3D or (q is MeshInstance3D and q.get_aabb().size.length() < 0.6):
				q.visibility_range_end = 24
		_far(c)
		return self
	var a: float = d.hood[0] if d.has("hood") else d.front - 0.75
	var y: float = d.hood[1] if d.has("hood") else 0.92
	var mid: float = (d.axle_f + d.axle_r) / 2
	var w: float = d.side
	spots = {
		"engine": Vector3(lerpf(a, d.front, 0.6), y, w * 0.45), "hood": Vector3(lerpf(a, d.front, 0.35), y + 0.02, -w * 0.5),
		"door": Vector3(mid + 0.25, 0.65, w), "wheels": Vector3(d.axle_r, d.wheel, w), "under": Vector3(mid - 0.45, 0.18, w),
		"vin": Vector3(a - 0.05, y + 0.12, -w * 0.15), "exhaust": Vector3(d.back, 0.3, w * 0.45), "obd": Vector3(mid + 0.35, d.top - 0.02, -0.3), "seat": Vector3(mid - 0.3, d.top * 0.78, w * 0.8)}
	if c.model == "kasirga":
		bay = "trunk"
		spots.engine = Vector3(-1.1, top - 0.25, w * 0.4)
	if c.model == "cekirge":
		# Motoru arkada: bagaj öndeki kaputun altındadır.
		bay = "trunk"
		spots.engine = parts.trunk.position + Vector3(-0.2, 0, -w * 0.45)
	if c.model == "kervan":
		spots.vin = Vector3(2.75, 1.45, 0.2)
		spots.door = Vector3(1.9, 1.2, w)
		spots.obd = Vector3(2.6, 1.9, -0.4)
		spots.seat = Vector3(2.1, 1.7, w)
		spots.engine = Vector3(2.9, 0.95, 0.5)
		spots.hood = Vector3(2.85, 1.2, -0.5)
	_masks()
	refresh(c)
	if Aile.is_bridal(c):
		Yuva.adorn(self)
	return self

## Bu uzaklıktan sonra cam, çıta ve tekerlekler tek hafif parça olarak çizilir (tools/make_uzak.py).
const FAR := 34.0
static var _far_mesh := {}
static var _far_mat: ShaderMaterial
static var _detail_mesh := {}

static func _vcol() -> ShaderMaterial:
	if _far_mat == null:
		_far_mat = ShaderMaterial.new()
		_far_mat.shader = preload("res://scripts/metal.gdshader")
		_far_mat.set_shader_parameter("vcol", true)
		_far_mat.set_shader_parameter("rough", 0.5)
	return _far_mat

## Cam fitili, far çerçevesi, ayna, anten gibi ufaklar tek parça (tools/make_detay.py); yalnız yakında çizilir.
func _detail(c: Dictionary) -> void:
	if _detail_mesh.is_empty():
		var n: Node = Kit.scene("res://models/detay.glb").instantiate()
		for q: MeshInstance3D in n.get_children():
			_detail_mesh[String(q.name)] = q.mesh
		n.free()
	if c.has("body") or not _detail_mesh.has(c.model):
		return
	var m := MeshInstance3D.new()
	m.name = "detay"
	m.mesh = _detail_mesh[c.model]
	m.material_override = _vcol()
	m.visibility_range_end = 20.0 if lite else 30.0
	chassis.add_child(m)

func _far(c: Dictionary) -> void:
	if _far_mesh.is_empty():
		var n: Node = Kit.scene("res://models/uzak.glb").instantiate()
		for q: MeshInstance3D in n.get_children():
			_far_mesh[String(q.name)] = q.mesh
		n.free()
	for q: MeshInstance3D in chassis.find_children("*", "MeshInstance3D", true, false):
		var id := String(q.name)
		if q.visibility_range_end == 0 and not id.begins_with("kit") and not id.begins_with("brake") and id.get_slice("_", id.get_slice_count("_") - 1) in ["glass", "lens", "trim", "trim2"]:
			q.visibility_range_end = FAR
	for w: MeshInstance3D in wheels:
		w.visibility_range_end = FAR + 1.5
		for l in w.get_children():
			l.visibility_range_end = FAR
	var one := MeshInstance3D.new()
	one.name = "uzak"
	one.mesh = _far_mesh[c.get("body", c.model)]
	one.material_override = _vcol()
	one.visibility_range_begin = FAR
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chassis.add_child(one)
	# Yerdeki gölgeyi de bu sade hâl düşürür (yükü onda bire iner). Kıl payı küçüktür: gövdenin kendi üstünü karartmaz.
	var dark := MeshInstance3D.new()
	dark.name = "golge"
	dark.mesh = one.mesh
	dark.material_override = _vcol()
	dark.scale = Vector3(0.97, 0.96, 0.96)
	dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	chassis.add_child(dark)

var wheel_r := 0.3
var kits := {} # modifiye parçaları: ad -> ağlar (Data.KITS)
var stock_bumpers := {} # fabrika tamponlarının ağları; spor tampon takılınca gizlenir
static var _lens: ShaderMaterial
static var _rim_glb := {}

func _wheels(d: Dictionary) -> void:
	wheel_r = d.tyre[0]
	set_meta("stock", d.rim)
	set_meta("wide", d.tyre[1])
	set_meta("base_r", wheel_r)
	for p in d.wheels:
		var w := MeshInstance3D.new()
		w.position = Vector3(p[0], p[1], p[2])
		w.set_meta("home", w.position)
		w.set_meta("sz", Vector3(wheel_r, wheel_r, d.tyre[1]))
		add_child(w)
		wheels.append(w)
	_rims("stok")

static func _turn(w: MeshInstance3D, spin: float, steer := 0.0) -> void:
	w.basis = Basis(Vector3.UP, steer) * Basis(Vector3.BACK, spin) * Basis.from_scale(w.get_meta("sz"))

## Tekerlekleri m metre yol kadar döndürür.
## jam: ön ve arka teker kilitliyse dönmez, sürünür.
func roll(m: float, steer := 0.0, jam := Vector2.ZERO) -> void:
	for w: MeshInstance3D in wheels:
		var s: float = wrapf(w.get_meta("spin", 0.0) - m / wheel_r * (1.0 - (jam.x if w.position.x > 0 else jam.y)), -PI, PI)
		w.set_meta("spin", s)
		_turn(w, s, -steer if w.position.x > 0 else 0.0)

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
			# Kasanın arka kapısı ortadan, binek arabanınki ön kenarından döner.
			at = Vector3(b.get_center().x if get_meta("model") == "kervan" else b.end.x, 0, b.end.z if part == "rearr" else b.position.z)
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

## Tek parça gövdeli modellerin kesilmiş hâli (tools/make_kapak.py). Kapaklar kapalıyken bütün gövde çizilir, fazladan yük yoktur.
var whole := [] # kapaklar kapalıyken görünen bütün ağlar
var pieces := [] # bir kapak açılınca onların yerine geçen parçalar
var bays := {} # motor ve bagajın içi: yalnız kendi kapağı açıkken çizilir
var apart := false
var _stale := false

func can_open(part: String) -> bool:
	return SWING.has(part) and (parts.has(part) or not lite and not has_meta("service") and KapakMeta.M.get(get_meta("model", ""), {}).has(part))

## Açılacak kapakları hazırlar; oyuncu arabanın başına gelince bir kere yapılır.
func split() -> void:
	var id: String = get_meta("model", "")
	if has_meta("split") or lite or not KapakMeta.M.has(id):
		return
	set_meta("split", true)
	var n: Node3D = Kit.scene("res://models/acik/%s.glb" % id).instantiate()
	var at: Dictionary = KapakMeta.M[id]
	var by := {}
	for m: MeshInstance3D in n.get_children():
		var q := String(m.name).split("__")
		m.owner = null
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if q.size() == 1:
			m.material_override = _vcol()
			m.reparent(chassis, false)
			# Motor, altında durduğu kapakla görünür.
			bays[("hood" if bay == "trunk" else "trunk") if q[0] == "bagaj" else bay] = m
			continue
		var src: MeshInstance3D = chassis.find_child(q[1], true, false)
		if src == null:
			for w: MeshInstance3D in whole:
				if String(w.name) == q[1]:
					src = w
		m.material_override = src.material_override
		m.cast_shadow = src.cast_shadow
		m.set_meta("from", src)
		if not src in whole:
			whole.append(src)
		pieces.append(m)
		by.get_or_add(q[0], []).append(m)
	for part in by:
		if part == "body":
			for m in by[part]:
				m.reparent(chassis, false)
			continue
		if parts.has(part):
			# Eski kapağın yerine yenisi geçer.
			for m in parts[part].find_children("*", "MeshInstance3D", true, false):
				if not String(m.name).begins_with("kit"):
					whole.append(m)
		var h: Array = at[part].slice(-3)
		var p := Node3D.new()
		p.set_meta("old", [parts[part]] if parts.has(part) else [])
		p.position = Vector3(h[0], h[1], h[2])
		p.set_meta("home", p.position)
		var b: AABB = by[part][0].get_aabb()
		for m in by[part]:
			b = b.merge(m.get_aabb())
			m.reparent(p, false)
			m.position = -p.position
		p.set_meta("box", AABB(b.position - p.position, b.size))
		chassis.add_child(p)
		parts[part] = p
	n.queue_free()
	# Arka plaka bagaj kapağının üstündeyse onunla kalkar; kaput ve bagaj süsleri de öyle.
	if by.has("trunk"):
		var b: AABB = parts.trunk.get_meta("box")
		b.position += parts.trunk.position
		for q in plates:
			var pl: Node3D = q[0].get_parent()
			if pl.get_parent() == chassis and pl.position.x < 0 and b.grow(0.06).has_point(pl.position):
				pl.reparent(parts.trunk)
	var hung := {}
	for k in kits:
		for m: MeshInstance3D in kits[k]:
			if m.get_parent().get_parent() == chassis or m.get_parent() == chassis:
				hung.get_or_add("kit" + k, []).append(m)
	_hang(hung)
	_stale = not dented.is_empty()

## Bütün gövde ile parçaların yerini değiştirir.
func _apart(on: bool) -> void:
	if apart == on:
		return
	apart = on
	for m in whole:
		m.visible = not on
	for m in pieces:
		m.visible = on
	if on and _stale:
		_stale = false
		_dent(pieces, dented, nosed)

func open_part(part: String, on: bool, secs := 0.45) -> void:
	if not can_open(part) or opened.get(part, false) == on:
		return
	split()
	opened[part] = on
	var sw: Array = KapakMeta.M.get(get_meta("model"), {}).get(part, SWING[part])
	var rot := Vector3.ZERO
	var slide := Vector3.ZERO
	if on:
		_apart(true)
		if bays.has(part):
			bays[part].visible = true
		if sw[0] == 3:
			slide = Vector3(sw[1], 0, sw[2])
		else:
			rot[sw[0]] = sw[1] * (0.58 if sw.size() == 2 and part in ["rearl", "rearr"] and get_meta("model") != "kervan" else 1.0)
	var t := create_tween().set_parallel()
	t.tween_property(parts[part], "rotation", rot, secs).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if on else Tween.EASE_IN)
	if sw[0] == 3:
		# Sürgü önce dışarı çıkar, sonra geriye kayar.
		var home: Vector3 = parts[part].get_meta("home")
		t.tween_property(parts[part], "position:z", home.z + slide.z, secs * 0.35).set_delay(0.0 if on else secs * 0.9)
		t.tween_property(parts[part], "position:x", home.x + slide.x, secs * 1.1).set_delay(secs * 0.2 if on else 0.0).set_trans(Tween.TRANS_SINE)
	if not on:
		t.chain().tween_callback(_closed.bind(part))

func _closed(part: String) -> void:
	if opened.get(part, false):
		return
	if bays.has(part):
		bays[part].visible = false
	for p in opened:
		if opened[p] or parts[p].position != parts[p].get_meta("home") or parts[p].rotation != Vector3.ZERO:
			return
	_apart(false)

func close_all() -> void:
	for p in opened:
		open_part(p, false)

## Parmakla dokunulan parçayı bulmak için çarpışma yüzeyleri; yalnızca gerektiğinde kurulur.
func solid() -> void:
	if has_meta("solid"):
		return
	set_meta("solid", true)
	split()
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
			if mine and not m.mesh is BoxMesh and not m in whole and not m in bays.values():
				faces.append_array((xf if not root in wheels else Transform3D(Basis.from_scale(root.get_meta("sz")))) * m.mesh.get_faces())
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
		if root in wheels:
			b.scale = Vector3.ONE / root.get_meta("sz")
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
		if m in pieces:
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
		_glow(m, Color(5.0, 0.7, 0.5) if brake else (Color(1.1, 0.15, 0.1) if get_meta("beam", false) else Color.BLACK))
	for m in reverse_mats:
		_glow(m, Color(2.6, 2.6, 2.4) if reverse else Color.BLACK)
	if brake_mats.is_empty():
		for m in lamps.values():
			_glow(m, Color(4.0, 0.9, 0.8) if brake else (Color(1.0, 0.5, 0.5) if get_meta("beam", false) else Color.BLACK), true)

func headlights(on: bool) -> void:
	set_meta("beam", on)
	for id in lamps:
		if not (id == broken and id != ""):
			_glow(lamps[id], (Color(3.4, 3.2, 2.8) if beam_c == "stok" else Color(String(Data.BEAMS[beam_c].hex)) * 3.4) if on else Color.BLACK)
	lights(false, false)

var broken := ""
## Motorun altında durduğu kapak.
var bay := "hood"

func is_luggage(part: String) -> bool:
	return part in ["rearl", "rearr"] and get_meta("model") == "kervan" or part == ("hood" if bay == "trunk" else "trunk")

var dome: OmniLight3D

## Kabin içi görüntüde koltuk ve gösterge tablosu seçilsin diye tavan lambası.
func cabin_light(on: bool) -> void:
	if dome == null:
		if not on:
			return
		dome = OmniLight3D.new()
		dome.omni_range = 2.2
		dome.light_energy = 0.45
		dome.light_color = Color("fff1dc")
		dome.light_specular = 0.2
		dome.position = eye() + Vector3(-0.1, 0.05, -eye().z)
		chassis.add_child(dome)
	dome.visible = on

## Sürücünün göz noktası, arabanın kendi ekseninde.
func eye() -> Vector3:
	var s: Vector3 = parts.steer.get_meta("home")
	return Vector3(s.x - 0.52, minf(s.y + 0.34, top - 0.17) - DashMeta.M.get(get_meta("model", ""), {}).get("eye", 0.0), s.z)

## Gösterge camının ortası ve göze bakışı (tools/fit_dash.gd ölçer).
func dash_at() -> Array:
	var q: Dictionary = DashMeta.M[get_meta("model")]
	var e := eye()
	var d := (parts.steer.get_meta("home") + Vector3(0, q.up, 0) - e as Vector3).normalized()
	return [e + d * q.far, d, q.far]

## Kabin döşemesi: eskilerin kahvesi, bej, gri; yazılmayan siyahtır.
const DOSEME := {"cekirge": Color(1.2, 0.98, 0.78), "yoruk": Color(1.22, 0.96, 0.74), "serce": Color(1.35, 1.0, 0.74), "toros": Color(1.3, 1.22, 1.08), "sahin": Color(1.12, 1.1, 1.05),
	"poyraz": Color(1.2, 1.18, 1.12), "fistik": Color(1.45, 1.35, 1.18), "yayla": Color(1.6, 1.42, 1.15), "karayel": Color(1.5, 1.4, 1.22), "kafile": Color(1.4, 1.36, 1.28), "minibus": Color(1.35, 1.32, 1.26),
	"kervan": Color(1.3, 1.27, 1.2), "keci": Color(1.25, 1.12, 0.92), "makam": Color(1.7, 1.12, 0.68), "doruk": Color(1.6, 1.38, 1.05), "firtina": Color(1.2, 0.62, 0.5), "yaban": Color(1.3, 1.16, 0.92), "kartalkaya": Color(1.4, 0.88, 0.64), "zirve": Color(1.2, 1.2, 1.12)}

## Ayna camlarının ortası, göze göre: iç aynanın yüksekliği, yan aynaların yüksekliği ve yana uzaklığı.
const AYNA := {
	"cekirge": Vector3(0.07, -0.22, 0.74), "fistik": Vector3(0.07, -0.23, 0.75), "poyraz": Vector3(0.10, -0.23, 0.83), "yoruk": Vector3(0.12, -0.19, 0.80), "ruzgar": Vector3(0.04, -0.21, 0.82),
	"yayla": Vector3(0.02, -0.28, 0.89), "karayel": Vector3(0.07, -0.22, 0.88), "keci": Vector3(0.08, -0.14, 0.87), "bozkir": Vector3(0.05, -0.26, 0.93), "firtina": Vector3(0.00, -0.16, 0.83),
	"atmaca": Vector3(0.07, -0.22, 0.87), "lodos": Vector3(0.06, -0.22, 0.78), "kafile": Vector3(0.05, -0.30, 0.86), "minibus": Vector3(0.17, -0.29, 0.86), "doruk": Vector3(0.03, -0.28, 0.93),
	"kervan": Vector3(0.00, -0.05, 1.11), "akbaba": Vector3(0.07, -0.22, 0.87), "makam": Vector3(0.12, -0.22, 0.88), "kasirga": Vector3(0.07, -0.20, 0.78), "serce": Vector3(0.00, -0.18, 0.82),
	"toros": Vector3(0.15, -0.23, 0.79), "sahin": Vector3(0.00, -0.16, 0.83), "yirtici": Vector3(0.34, -0.17, 0.95), "simsek": Vector3(0.00, -0.29, 0.98),
	"yaban": Vector3(0.275, -0.14, 0.97), "kartalkaya": Vector3(0.19, -0.15, 1.03), "zirve": Vector3(0.245, -0.15, 1.02)}

## Ayna camı nerede aranacak: sürücünün gözü, parçanın kendi ekseninde (metal.gdshader).
func _ayna(m: Node3D, tur: float) -> Vector4:
	var x := Vector3.ZERO
	var n := m
	while n != self and n != chassis:
		x += n.position
		n = n.get_parent()
	return Vector4(tur, eye().x - x.x, eye().y - x.y, x.z)

## Sürerken eski kaba konsol ve direksiyon yerine ayrıntılı takım görünür (tools/make_kokpit.py).
func _konsol(on: bool) -> void:
	if not has_meta("konsol"):
		if not on or lite:
			return
		var q := dash_at()
		var p: Vector3 = q[0]
		var g: Array = DashMeta.M[get_meta("model")].glass
		var tone := Vector3.ONE
		if DOSEME.has(get_meta("model")):
			var t: Color = DOSEME[get_meta("model")]
			tone = Vector3(t.r, t.g, t.b)
		var take := {"new": [], "old": [], "skin": [], "trim": []}
		var room := 0.0
		for m: MeshInstance3D in find_children("*interior*", "MeshInstance3D", true, false):
			if parts.steer.is_ancestor_of(m):
				take.old.append(m)
				continue
			var s := (m.material_override as ShaderMaterial).duplicate()
			s.shader = preload("res://scripts/metal_kabin.gdshader")
			s.set_shader_parameter("doseme", tone)
			s.set_shader_parameter("icten", _ayna(m, 1.0))
			s.set_shader_parameter("cam", AYNA.get(get_meta("model"), Vector3(0.06, -0.22, 0.85)))
			take.skin.append([m, m.material_override, s])
			room = maxf(room, maxf(absf(m.get_aabb().position.z), absf(m.get_aabb().end.z)))
		for m: MeshInstance3D in find_children("*trim*", "MeshInstance3D", true, false) + find_children("detay", "MeshInstance3D", true, false):
			if m.material_override is ShaderMaterial and not parts.steer.is_ancestor_of(m) and not String(m.name).begins_with("kit"):
				var s := (m.material_override as ShaderMaterial).duplicate()
				s.shader = preload("res://scripts/metal_kabin.gdshader")
				s.set_shader_parameter("icten", _ayna(m, 2.0))
				s.set_shader_parameter("cam", AYNA.get(get_meta("model"), Vector3(0.06, -0.22, 0.85)))
				take.trim.append([m, m.material_override, s])
		room = clampf(maxf(room, extent.z * 0.84), 0.55, 1.0) # tools/make_kokpit.py ile aynı
		for t in take.skin:
			t[2].set_shader_parameter("kes", Vector4(minf(p.x - 0.17, parts.steer.get_meta("home").x - 0.01), p.y - 0.42, 0.5 if get_meta("model") == "simsek" else room - 0.05, 1.0))
		for id in paints: # Kasırga'nın eski konsolunun bir parçası gövde ağında
			if get_meta("model") == "kasirga":
				paints[id].shader = preload("res://scripts/paint_kabin.gdshader")
			paints[id].set_shader_parameter("goz", Vector2(eye().y, AYNA.get(get_meta("model"), Vector3(0.06, 0, 0)).x))
			paints[id].set_shader_parameter("kabin", Vector3(p.y + 0.12, p.x - 0.12, p.y - 0.02 if get_meta("model") == "kasirga" else 0.0))
		take.skin.append_array(take.trim)
		var far: float = q[2] / 0.7
		var kit: Node3D = Kit.scene("res://models/kokpit/%s.glb" % get_meta("model")).instantiate()
		var wheel_: AABB = take.old[0].get_aabb() if not take.old.is_empty() else AABB(Vector3.ZERO, Vector3.ONE * 0.37)
		var ax := steer_axis * (1.0 if steer_axis.x > 0 else -1.0)
		for m: MeshInstance3D in kit.find_children("*", "MeshInstance3D", true, false):
			var up := not String(m.name).begins_with("direksiyon")
			m.owner = null
			m.get_parent().remove_child(m)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if String(m.name).ends_with("yazi") or String(m.name).ends_with("etiket"):
				var y := StandardMaterial3D.new()
				y.albedo_texture = preload("res://models/kokpit/yazi.png")
				y.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				if String(m.name).ends_with("yazi"): # ekranlar kendi ışığıyla parlar, etiketler parlamaz
					y.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				else:
					y.emission_enabled = true
					y.emission_texture = y.albedo_texture
					y.emission_energy_multiplier = 0.3
				m.material_override = y
			else:
				var s := ShaderMaterial.new()
				s.shader = preload("res://scripts/metal_konsol.gdshader")
				s.set_shader_parameter("vcol", true)
				s.set_shader_parameter("metal", 0.0)
				s.set_shader_parameter("rough", 0.62)
				s.set_shader_parameter("lift", 4.2)
				s.set_shader_parameter("shine", 0.6)
				s.set_shader_parameter("gren", 3.0)
				s.set_shader_parameter("doseme", tone if up else Vector3.ONE)
				if m.name == "boya": # boyalı sac konsol gövdenin renginde
					var body: Vector3 = Vector3.ONE * 0.7
					for id in paints:
						var b: Variant = paints[id].get_shader_parameter("base")
						if b != null:
							body = Vector3(b.r, b.g, b.b) if b is Color else b
							break
					s.set_shader_parameter("tint", Color(body.x, body.y, body.z))
					s.set_shader_parameter("doseme", Vector3.ONE)
					s.set_shader_parameter("rough", 0.3)
				if up and g[1] > 0:
					s.set_shader_parameter("uzat", Vector2(clampf(((g[0] + 0.05 - p.x) / far - 0.09) / 0.27, 0.15, 6.0) + 0.0001, clampf((g[1] - 0.03 - p.y) / far - 0.012, -0.25, 0.06)))
				m.material_override = s
			if up:
				chassis.add_child(m)
				m.transform = Transform3D(Basis.from_scale(Vector3.ONE * far), p)
			else:
				parts.steer.add_child(m)
				m.basis = Basis(ax, Vector3.BACK.cross(ax), Vector3.BACK).orthonormalized() * Basis.from_scale(Vector3.ONE * clampf(wheel_.size.z / 0.372, 0.85, 1.25))
			take.new.append(m)
		kit.free()
		set_meta("konsol", take)
	var k: Dictionary = get_meta("konsol")
	for m in k.new:
		m.visible = on
	for m in k.old:
		m.visible = not on
	for t in k.skin:
		if is_instance_valid(t[0]):
			t[0].material_override = t[2] if on else t[1]

## Sürücü içerideyken göstergeler çalışır.
func cockpit(on: bool) -> void:
	if get_meta("inside", false) == on:
		return
	set_meta("inside", on)
	_konsol(on)
	for id in paints:
		paints[id].set_shader_parameter("inside", float(on))

## Farların yeri: önce sol, sonra sağ.
func lamp_spots() -> Array:
	if parts.has("lampl"):
		return [parts.lampl.position, parts.lampr.position]
	var sum := [Vector3.ZERO, Vector3.ZERO]
	var n := [0, 0]
	for m: MeshInstance3D in chassis.find_children("*", "MeshInstance3D", true, false):
		if not m.material_override in lamps.values():
			continue
		var xf := Transform3D.IDENTITY
		var q: Node = m
		while q != chassis:
			xf = q.transform * xf
			q = q.get_parent()
		for v in m.mesh.get_faces():
			var p: Vector3 = xf * v
			if p.x > half * 0.55:
				sum[int(p.z > 0)] += p
				n[int(p.z > 0)] += 1
	if n[0] == 0 or n[1] == 0:
		return [Vector3(half - 0.1, 0.65, -extent.z * 0.65), Vector3(half - 0.1, 0.65, extent.z * 0.65)]
	return [sum[0] / n[0], sum[1] / n[1]]

# --- Gözle görülen hasar ---
var dented := []

static func _amp(v: Vector3, at: Vector3, r: float, depth: float) -> float:
	var d := v.distance_to(at) / r
	if d >= 1:
		return 0.0
	var k := 1.0 - d * d
	return depth * k * k * (0.72 + 0.28 * sin(v.x * 17.0 + v.y * 23.0) * sin(v.z * 19.0 - v.y * 11.0))

## Çarpılan yerin sacını içeri göçertir. Büyük üçgenler önce bölünür ki ezik yuvarlak dursun.
## behind: hesap arka planda yapılır, parçalar bittikçe yerine konur; kaza anında oyun takılmaz.
var behind := false
## Ön tamponun hâli: 0 yerinde, 1 kopmuş, 2 yeni takılmış (ezik burunda düz durur).
var nosed := 0
## Tamponu gövdeyle bir parça olan modellerde sökülen sac buradan çıkar: (ağ, malzeme).
signal torn(mesh: ArrayMesh, mat: Material)

## Tampon bölgesi: x en derin yeri, y altı, z üstü.
func nose_box() -> Vector3:
	if not has_meta("nose"):
		var l: Array = lamp_spots()
		set_meta("nose", Vector3(half - 0.24, 0.1, clampf((l[0].y + l[1].y) * 0.5 - 0.1, 0.4, 1.0)))
	return get_meta("nose")

static func _in_nose(p: Vector3, b: Vector3, side: float) -> bool:
	return p.y > b.y and p.y < b.z and p.x > b.x - 0.2 * pow(absf(p.z) / side, 3)

## Tavanın dört köşesinin ne kadar çöktüğü (m): ön sol, ön sağ, arka sol, arka sağ.
var sunk := [0.0, 0.0, 0.0, 0.0]

## Tavan ezilmesinin ölçüleri: köşeler, camların alt çizgisi, tavan, kabinin önü ve arkası, yarı genişlik, cam mı.
func _roof() -> Array:
	var d: Dictionary = CarMeta.M[get_meta("model")]
	return [sunk[0], sunk[1], sunk[2], sunk[3], belt_of(d), float(d.top), float(d.cabin_f), float(d.cabin_r), float(d.side), false]

static func belt_of(d: Dictionary) -> float:
	return minf(maxf(d.top * 0.6, d.hood[1] + 0.04 if d.has("hood") else 0.0), d.top * 0.75)

## Tavan çökünce p noktası nereye gider: direkler yana bükülür, sac kırışır, tavan vurulan yandan içeri kayar.
static func _sink(p: Vector3, r: Array) -> Vector3:
	var u := clampf((p.y - r[4]) / (r[5] - r[4]), 0.0, 1.1) * clampf(1.0 - (p.x - r[6]) / 0.25, 0.0, 1.0) * clampf(1.0 - (r[7] - p.x) / 0.25, 0.0, 1.0)
	if u <= 0.0:
		return p
	var fx := clampf((p.x - r[7]) / (r[6] - r[7]), 0.0, 1.0)
	var fz := clampf(p.z / r[8] * 0.5 + 0.5, 0.0, 1.0)
	var d := lerpf(lerpf(r[2], r[3], fz), lerpf(r[0], r[1], fz), fx)
	if d <= 0.004:
		return p
	var lean := lerpf(r[2] - r[3], r[0] - r[1], fx)
	# Kenardaki direk ve kirişler serttir; ortadaki geniş sac çanak gibi göçer, bir iki çapraz kat izi kalır.
	var flat := 1.0 - pow(absf(fz * 2.0 - 1.0), 2.0)
	var way := p.x * 0.8 + p.z * (0.9 if lean >= 0.0 else -0.9)
	var crease := exp(-pow(fposmod(way + 0.35, 0.95) - 0.47, 2.0) * 90.0)
	var fold := flat * (0.34 + 0.22 * sin(p.x * 4.3 + 0.6) * cos(p.z * 3.6 + 0.5) - 0.42 * crease) + 0.10 * sin(p.x * 7.7 + p.z * 2.1) * sin(p.z * 6.1 + 0.9)
	var s := u * u * (3.0 - 2.0 * minf(u, 1.0))
	return p + Vector3(-0.25 * d * s, -d * s * (1.0 + fold), lean * 0.55 * s + signf(p.z) * 4.0 * u * maxf(0.0, 1.0 - u) * d * 0.22)

## Sürücünün başı çöken tavana değmesin.
func headroom(p: Vector3) -> Vector3:
	return p if sunk.max() <= 0.0 else Vector3(p.x, _sink(p + Vector3(0, 0.1, 0), _roof()).y - 0.1, p.z)

func dents(list: Array, nose := 0, roof := [0.0, 0.0, 0.0, 0.0]) -> void:
	if list == dented and nose == nosed and roof == sunk:
		return
	nosed = nose
	sunk = roof.duplicate()
	dented = list.duplicate(true)
	var flat := PackedVector4Array()
	for q in list:
		flat.append(Vector4(q[0], q[1], q[2], 0.32 + q[3] * 1.4))
	# Asfalta sürtünen tavan köşelerinin boyası kazınır.
	for i in 4:
		if sunk[i] > 0.05 and flat.size() < 8:
			var d: Dictionary = CarMeta.M[get_meta("model")]
			flat.append(Vector4(lerpf(d.cabin_f, d.cabin_r, 0.32 if i < 2 else 0.72), d.top - 0.02, d.side * (0.55 if i % 2 else -0.55), 0.35 + sunk[i] * 1.6))
	var many := flat.size()
	flat.resize(8)
	for id in paints:
		paints[id].set_shader_parameter("dents", flat)
		paints[id].set_shader_parameter("dent_n", mini(8, many))
	if not apart:
		_stale = true
	_dent(chassis.find_children("*", "MeshInstance3D", true, false).filter(func(m): return not m in bays.values() and (apart or not m in pieces)), list, nose)

func _dent(ms: Array, list: Array, nose: int) -> void:
	var own: bool = parts.has("bumperf")
	var cut := Vector4.ZERO
	if nose > 0 and not own:
		var nb := nose_box()
		cut = Vector4(nb.x, nb.y, nb.z, extent.z)
	var jobs := []
	var roof := _roof()
	var low: bool = sunk.max() > 0.004
	for m: MeshInstance3D in ms:
		if m.has_meta("orig"):
			m.mesh = m.get_meta("orig")
		if not m.mesh is ArrayMesh or m.material_override == null:
			continue
		if nose == 2 and own and parts.bumperf.is_ancestor_of(m):
			continue
		var xf := Transform3D.IDENTITY
		var q: Node = m
		while q != chassis:
			# Açık kapı eziği kaydırmasın: menteşenin durağan hâli esas.
			xf = (Transform3D(Basis.IDENTITY, q.get_meta("home")) if q.has_meta("home") else q.transform) * xf
			q = q.get_parent()
		var box_ := xf * m.mesh.get_aabb()
		var mine := list.filter(func(z): return box_.grow(0.75).has_point(Vector3(z[0], z[1], z[2])))
		if not mine.is_empty() or nose == 1 and cut.w > 0 and box_.end.x > cut.x and box_.position.y < cut.z or low and box_.end.y > roof[4]:
			var up := roof.duplicate() if low else []
			if low:
				up[9] = m.material_override == glass
			if not m.has_meta("orig"):
				m.set_meta("orig", m.mesh)
			var surf := []
			for s in m.mesh.get_surface_count():
				surf.append(m.mesh.surface_get_arrays(s))
			if behind:
				jobs.append([m, m.mesh, surf, xf, mine, cut, up])
			else:
				_bent(m, m.mesh, surf.map(func(a): return _crumple(a, xf, mine, half, cut, nose, up)))
			# Kırılan plastik ve ızgara ayna gibi parlamasın.
			if not (mine.is_empty() and low) and not m.material_override in paints.values() and m.material_override != glass and not m.has_meta("dull"):
				m.set_meta("dull", true)
				m.material_override = m.material_override.duplicate()
				if m.material_override is ShaderMaterial:
					m.material_override.set_shader_parameter("shine", 0.25)
	if not jobs.is_empty():
		_later(jobs, dented, half, get_instance_id(), nose)

## Süren ezme işleri. Oyun kapanırken biri yarım kalırsa motor bazen kapanamayıp donuyor.
static var _open := []

static func finish() -> void:
	for t in _open.duplicate():
		_shut(t)

static func _later(jobs: Array, state: Array, wide: float, id: int, nose: int) -> void:
	# İş bitince beklenip kapatılır, yoksa motor işin tuttuğu hafızayı bırakmaz.
	var ticket := []
	_open.append(ticket)
	ticket.append(WorkerThreadPool.add_task(Car._work.bind(jobs, state, wide, id, ticket, nose)))

static func _work(jobs: Array, state: Array, wide: float, id: int, ticket: Array, nose: int) -> void:
	for j in jobs:
		var done := []
		for a in j[2]:
			done.append(_crumple(a, j[3], j[4], wide, j[5], nose, j[6]))
		_arrive.call_deferred(id, state, j[0], j[1], done)
	_shut.call_deferred(ticket)

static func _shut(ticket: Array) -> void:
	for i in _open.size():
		if is_same(_open[i], ticket):
			_open.remove_at(i)
			WorkerThreadPool.wait_for_task_completion(ticket[0])
			return

static func _arrive(id: int, state: Array, m, src: ArrayMesh, done: Array) -> void:
	var car: Car = instance_from_id(id) if is_instance_id_valid(id) else null
	if car and is_instance_valid(m) and is_same(car.dented, state):
		car._bent(m, src, done)

## Kopan sac parçaları yalnız kaza anında istenir; kayıttan açılan arabada gerekmez.
var behind_cut := false

func _bent(m: MeshInstance3D, src: ArrayMesh, done: Array) -> void:
	var out := ArrayMesh.new()
	for s in done.size():
		if done[s].kept[Mesh.ARRAY_INDEX].size() > 0:
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, done[s].kept)
			out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(s))
		if behind_cut and done[s].has("off"):
			var piece := ArrayMesh.new()
			piece.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, done[s].off)
			torn.emit(piece, m.material_override)
	m.mesh = out

static func _crumple(a: Array, xf: Transform3D, list: Array, half: float, cut := Vector4.ZERO, nose := 0, roof := []) -> Dictionary:
	var inv := xf.affine_inverse()
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
	if uv.is_empty():
		uv.resize(vs.size())
	# Rengi köşelerinde duran parçalar (detay, uzak) ezilince beyazlamasın.
	var col: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var ps := xf * vs
	var keep := PackedInt32Array()
	var gone := PackedInt32Array()
	var straight := {}
	var nb := Vector3(cut.x, cut.y, cut.z)
	var todo := []
	for i in range(0, ix.size(), 3):
		var p0 := ps[ix[i]]
		var p1 := ps[ix[i + 1]]
		var p2 := ps[ix[i + 2]]
		var near := false
		for z in list:
			var c := Vector3(z[0], z[1], z[2])
			var r: float = 0.55 + z[3]
			var lo := p0.min(p1).min(p2)
			var hi := p0.max(p1).max(p2)
			if c.clamp(lo, hi).distance_squared_to(c) < r * r:
				near = true
				break
		if not roof.is_empty() and maxf(p0.y, maxf(p1.y, p2.y)) > roof[4]:
			# Çöken yanın camı dağılır.
			if roof[9]:
				var mid := (p0 + p1 + p2) / 3.0
				if absf(mid.z) > roof[8] * 0.6 and absf((p1 - p0).cross(p2 - p0).normalized().z) > 0.6 and mid.distance_to(_sink(Vector3(mid.x, roof[5], mid.z), roof) + Vector3(0, mid.y - roof[5], 0)) > 0.07:
					continue
			near = true
		if near or nose == 1 and cut.w > 0 and _in_nose((p0 + p1 + p2) / 3.0, nb, cut.w):
			todo.append([ix[i], ix[i + 1], ix[i + 2], 0])
		else:
			keep.append(ix[i])
			keep.append(ix[i + 1])
			keep.append(ix[i + 2])
	var mids := {}
	var fine := PackedInt32Array()
	while not todo.is_empty():
		var t: Array = todo.pop_back()
		var l := 0.0
		for k in 3:
			l = maxf(l, ps[t[k]].distance_to(ps[t[(k + 1) % 3]]))
		if l < 0.13 or t[3] >= 4 or vs.size() > 60000:
			fine.append_array(PackedInt32Array([t[0], t[1], t[2]]))
			continue
		var h := []
		for k in 3:
			var i0: int = t[k]
			var i1: int = t[(k + 1) % 3]
			var key := Vector2i(mini(i0, i1), maxi(i0, i1))
			if not mids.has(key):
				mids[key] = vs.size()
				vs.append((vs[i0] + vs[i1]) / 2)
				ps.append((ps[i0] + ps[i1]) / 2)
				ns.append((ns[i0] + ns[i1]).normalized())
				uv.append((uv[i0] + uv[i1]) / 2)
				if not col.is_empty():
					col.append(col[i0].lerp(col[i1], 0.5))
			h.append(mids[key])
		var lv: int = t[3] + 1
		todo.append([t[0], h[0], h[2], lv])
		todo.append([h[0], t[1], h[1], lv])
		todo.append([h[2], h[1], t[2], lv])
		todo.append([h[0], h[1], h[2], lv])
	var src_ := PackedVector3Array()
	if cut.w > 0:
		src_ = ps.duplicate()
		var left := PackedInt32Array()
		for i in range(0, fine.size(), 3):
			if not _in_nose((ps[fine[i]] + ps[fine[i + 1]] + ps[fine[i + 2]]) / 3.0, nb, cut.w):
				left.append_array(fine.slice(i, i + 3))
			elif nose == 1:
				gone.append_array(fine.slice(i, i + 3))
			else:
				left.append_array(fine.slice(i, i + 3))
				for k in 3:
					straight[fine[i + k]] = true
		fine = left
	var out := {}
	if not gone.is_empty():
		out["off"] = _piece(src_, ns, uv, gone, xf, col)
	var seen := {}
	for i in fine:
		if seen.has(i) or straight.has(i):
			continue
		seen[i] = true
		var p := ps[i]
		var n := (xf.basis * ns[i]).normalized()
		for z in list:
			var c := Vector3(z[0], z[1], z[2])
			var r: float = 0.5 + z[3]
			var amp := _amp(p, c, r, z[3])
			if amp <= 0:
				continue
			# İçeri doğru: uçlarda boyuna, yanlarda enine.
			var dir := Vector3(-signf(c.x), 0.12, 0) if absf(c.x) > half * 0.82 else Vector3(0, 0.05, -signf(c.z))
			var g := Vector3(_amp(p + Vector3(0.01, 0, 0), c, r, z[3]) - amp, _amp(p + Vector3(0, 0.01, 0), c, r, z[3]) - amp, _amp(p + Vector3(0, 0, 0.01), c, r, z[3]) - amp) / 0.01
			n = (n - g * dir.dot(n) / maxf(0.35, 1.0 + dir.dot(g))).normalized()
			p += dir * amp
		if not roof.is_empty() and p.y > roof[4]:
			var to := _sink(p, roof)
			var bend := Basis(_sink(p + Vector3(0.01, 0, 0), roof) - to, _sink(p + Vector3(0, 0.01, 0), roof) - to, _sink(p + Vector3(0, 0, 0.01), roof) - to)
			if absf(bend.determinant()) > 1e-8:
				n = (bend.inverse().transposed() * n).normalized()
			p = to
		vs[i] = inv * p
		ns[i] = (inv.basis * n).normalized()
	keep.append_array(fine)
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = vs
	b[Mesh.ARRAY_NORMAL] = ns
	b[Mesh.ARRAY_TEX_UV] = uv
	if not col.is_empty():
		b[Mesh.ARRAY_COLOR] = col
	b[Mesh.ARRAY_INDEX] = keep
	out["kept"] = b
	return out

## Kopan üçgenlerden küçük bir ağ, arabanın kendi ekseninde.
static func _piece(ps: PackedVector3Array, ns: PackedVector3Array, uv: PackedVector2Array, ix: PackedInt32Array, xf: Transform3D, col := PackedColorArray()) -> Array:
	var at := {}
	var c := PackedColorArray()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector2Array()
	var k := PackedInt32Array()
	for i in ix:
		if not at.has(i):
			at[i] = v.size()
			v.append(ps[i])
			n.append((xf.basis * ns[i]).normalized())
			t.append(uv[i])
			if not col.is_empty():
				c.append(col[i])
		k.append(at[i])
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = v
	b[Mesh.ARRAY_NORMAL] = n
	b[Mesh.ARRAY_TEX_UV] = t
	if not c.is_empty():
		b[Mesh.ARRAY_COLOR] = c
	b[Mesh.ARRAY_INDEX] = k
	return b

## Temas gölgesi: arabayı zemine oturtur.
func _blob(side: float) -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(half * 2 + 1.6, side * 2 + 1.6)
	var i := MeshInstance3D.new()
	i.mesh = q
	i.position.y = 0.012
	i.layers = 1 << 18 # zemin yansımasında görünmez
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/blob.gdshader")
	m.set_shader_parameter("golge", preload("res://models/golge.png"))
	var n := CarMeta.M.keys()
	n.sort()
	var k := n.size() if has_meta("service") and get_meta("service") and top > 2.5 else n.find(get_meta("model"))
	m.set_shader_parameter("at", Vector2(k % 4, k / 4))
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)

## Hasta motorun dumanı kaputun kenarından tüter: conta yanıksa beyaz buhar, yağ yakıyorsa mavi-gri.
func engine_smoke(c: Dictionary) -> CPUParticles3D:
	var steam: bool = Game.boils(c)
	if not steam and not Game.sick(c, "oil"):
		return null
	var old := smoke
	var at: Vector3 = spots.engine
	at.z = 0
	_smoke(at)
	var p := smoke
	smoke = old
	p.reparent(chassis, false)
	p.amount = 60 if steam else 46
	p.lifetime = 2.3
	p.direction = Vector3(-0.15, 1, 0)
	p.spread = 24
	p.gravity = Vector3(0, 0.7, 0)
	p.initial_velocity_min = 0.35
	p.initial_velocity_max = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.12, 0.02, extent.z * 0.6)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.8
	p.color_ramp.set_color(0, Color(1, 1, 1, 0.95))
	var mt: StandardMaterial3D = p.mesh.material
	mt.albedo_color = Color(0.97, 0.98, 1.0) if steam else Color(0.52, 0.57, 0.68)
	return p

func _smoke(pos: Vector3) -> void:
	smoke = puffs(Color(0.62, 0.68, 0.8), 26, 1.6)
	smoke.position = pos
	add_child(smoke)

static func puffs(tone: Color, many: int, life: float) -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	smoke.amount = many
	smoke.lifetime = life
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.emission_box_extents = Vector3(0.02, 0.02, 0.02)
	smoke.emitting = false
	smoke.direction = Vector3(-1, 0.5, 0)
	smoke.gravity = Vector3(0, 0.5, 0)
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 1.0
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.6
	# Yumuşak kenarlı, kameraya dönük duman; büyüyüp dağılır.
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1))
	smoke.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.5))
	fade.set_color(1, Color(1, 1, 1, 0))
	smoke.color_ramp = fade
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(1, 1, 1, 0.8))
	g.gradient.set_color(1, Color(1, 1, 1, 0))
	g.gradient.add_point(0.45, Color(1, 1, 1, 0.38))
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1, 0.5)
	g.width = 64
	g.height = 64
	var sm := QuadMesh.new()
	sm.size = Vector2(0.5, 0.5)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = tone
	smat.albedo_texture = g
	smat.vertex_color_use_as_albedo = true
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.billboard_keep_scale = true
	# Kameraya yaklaşan duman ekranı kapatmasın.
	smat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	smat.distance_fade_min_distance = 1.2
	smat.distance_fade_max_distance = 7.0
	sm.material = smat
	smoke.mesh = sm
	return smoke

var plates := []

var plate_n: Node3D # ön plaka
func _plate(parent: Node3D, pos: Vector3, side: int, c: Dictionary) -> void:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	if side > 0:
		plate_n = n
		n.set_meta("home", pos)
	var b := MeshInstance3D.new()
	b.rotation.y = 0.0 if side > 0 else PI
	b.material_override = _vcol()
	n.add_child(b)
	var t := Label3D.new()
	plates.append([b, t])
	t.font_size = 48
	t.outline_size = 0
	t.modulate = Color("16181a")
	t.pixel_size = 0.0014
	t.position = Vector3(0.013 * side, 0, 0)
	t.rotation.y = PI / 2 * side
	n.add_child(t)
	_plates(c)

static var _plate_glb := {}

## Plaka tek parça: siyah plastik çerçeve, kabartma saç, mavi şerit ve TR harfleri. Yüzü +x, şerit solda.
static func _plate_mesh(bg: String) -> Mesh:
	if _plate_glb.has(bg):
		return _plate_glb[bg]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# kutu: [x0, x1, y0, y1, z0, z1, renk]; arkası görünmez, çizilmez
	var slab := func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, hex: String) -> void:
		var c := Color(hex).srgb_to_linear()
		c.a = 0.0
		st.set_color(c)
		st.set_uv(Vector2(-9, -9))
		var v := [Vector3(x0, y0, z1), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1)]
		for f in [[4, 5, 6, 7, Vector3.RIGHT], [3, 7, 6, 2, Vector3.UP], [0, 1, 5, 4, Vector3.DOWN], [0, 4, 7, 3, Vector3.BACK], [1, 2, 6, 5, Vector3.FORWARD]]:
			st.set_normal(f[4])
			for i in [0, 2, 1, 0, 3, 2]:
				st.add_vertex(v[f[i]])
	slab.call(-0.012, 0.005, -0.068, 0.062, -0.243, 0.243, "101112")
	slab.call(-0.002, 0.0085, -0.055, 0.055, -0.23, 0.23, bg)
	slab.call(-0.002, 0.0092, -0.053, 0.053, 0.186, 0.228, "1b3f9c")
	for q in [[-0.018, -0.013, 0.211, 0.224], [-0.034, -0.018, 0.2155, 0.2195], [-0.034, -0.013, 0.203, 0.207], [-0.018, -0.013, 0.192, 0.203], [-0.026, -0.022, 0.192, 0.203], [-0.022, -0.018, 0.191, 0.195], [-0.034, -0.026, 0.191, 0.196]]:
		slab.call(0.008, 0.0098, q[0], q[1], q[2], q[3], "f4f4f4")
	_plate_glb[bg] = st.commit()
	return _plate_glb[bg]

func _plates(c: Dictionary) -> void:
	var q: Dictionary = Data.PLATES[c.get("plate_style", "stok")]
	for p in plates:
		p[0].mesh = _plate_mesh(String(q.bg))
		p[1].modulate = Color(String(q.fg))
		p[1].text = String(c.get("plate", ""))

## Görünümü aracın kusurlarına göre günceller.
func refresh(c: Dictionary, dirt := -1.0, fog := -1.0, fogs := []) -> void:
	if not c.get("kit", []).is_empty():
		_fetch_kit()
	Zincir.show_on(self, c)
	var col := Data.rgb(c.color)
	for id in paints:
		var k := col
		# Boyalı parça hafif ton farkı verir: dikkatli göz için ipucu.
		if id == "hood" and "hood" in c.defects and not c.get("resprayed", false):
			k = col.lightened(0.09) if col.get_luminance() < 0.6 else col.darkened(0.08)
		if id == "bumperf" and c.has("tampon"):
			k = Data.rgb(c.tampon) # hurdadan takılan tampon
		paints[id].set_shader_parameter("base", k)
		paints[id].set_shader_parameter("dirt", dirt if dirt >= 0 else float("dirt" in c.defects))
		paints[id].set_shader_parameter("rust", float("rust" in c.defects))
	_mods(c)
	_look(c)
	_plates(c)
	_shine(c)
	var fg := fog if fog >= 0 else float("fog" in c.defects)
	broken = lamp_side(c) if "lamp" in c.defects else ""
	for id in lamps:
		# Cila sırasında her far ayrı açılır.
		var k: float = fg if fogs.is_empty() else (fogs[int(id == "lampr")] if id in ["lampl", "lampr"] else (fogs[0] + fogs[1]) / 2)
		lamps[id].set_shader_parameter("tint", Color("17181a") if id == broken and broken != "" else Color.WHITE.lerp(Color("a08a4c"), k))
		lamps[id].set_shader_parameter("rough", lerpf(0.1, 0.9, k))
	# Sökük tampon bir köşesinden sarkar.
	if parts.has("bumperf") and not has_meta("busy"):
		var low: bool = "bumper" in c.defects
		parts.bumperf.rotation.x = 0.13 if low else 0.0
		parts.bumperf.position = parts.bumperf.get_meta("home") + (Vector3(0.05, -0.05, 0) if low else Vector3.ZERO)
	if not has_meta("busy") and (parts.has("bumperf") or "bumper_off" in c.defects or bar_):
		_bare("bumper_off" in c.defects)
	if glass and parts.has("steer"):
		var e := eye()
		glass.set_shader_parameter("crack", Vector4(e.x + 0.6, e.y - 0.03, (0.28 if int(c.id) % 2 else -0.22), float("cam" in c.defects)))
	# Burnu ezilen arabanın kaputu tam kapanmaz.
	if parts.has("hood") and bay == "hood" and not opened.get("hood", false) and not has_meta("busy"):
		parts.hood.rotation[SWING.hood[0]] = 0.16 if "olu" in c.defects else (0.09 if "radiator" in c.defects else 0.0)
	_rims(Game.rim(c))
	dull(float("rims" in c.defects and Game.special(c, "rim") == ""))
	var dl: Array = c.get("dents", [])
	var roof: Array = c.get("tavan", [0.0, 0.0, 0.0, 0.0])
	dents([[half, 0.55, extent.z * 0.55, 0.14]] if dl.is_empty() and "dent" in c.defects and not c.has("tavan") else dl, 1 if "bumper_off" in c.defects else (2 if c.get("burun", false) else 0), roof)

## Tampon koptuysa arkasındaki çıplak sac ve demir görünür.
var bar_: Node3D
func _bare(on: bool) -> void:
	var own: bool = parts.has("bumperf")
	if own:
		parts.bumperf.visible = not on
	elif plate_n:
		plate_n.visible = not on
	if on and bar_ == null:
		var nb := nose_box() if not own else Vector3.ZERO
		var b: AABB = parts.bumperf.get_meta("box") if own else AABB(Vector3.ZERO, Vector3(0.2, nb.z - nb.y - 0.14, extent.z * 1.8))
		var at: Vector3 = parts.bumperf.get_meta("home") + b.get_center() if own else Vector3(half - 0.12, (nb.y + nb.z) / 2 + 0.05, 0)
		bar_ = Node3D.new()
		chassis.add_child(bar_)
		var x := at.x + b.size.x * 0.5 - 0.34
		box(bar_, Vector3(0.07, 0.11, b.size.z * 0.74), Vector3(x, at.y, 0), mat(Color("5c6062"), 0.55, 0.6))
		box(bar_, Vector3(0.05, b.size.y * 0.7, b.size.z * 0.8), Vector3(x - 0.12, at.y, 0), mat(Color("17191a"), 0.9))
		for z in [-1, 1]:
			box(bar_, Vector3(0.24, 0.07, 0.06), Vector3(x - 0.12, at.y, b.size.z * 0.26 * z), mat(Color("4a4d4f"), 0.6, 0.5))
	if bar_:
		bar_.visible = on

static func lamp_side(c: Dictionary) -> String:
	return "lampr" if int(c.id) % 2 else "lampl"

## Jant takımı: başka modellerin tekerleği bu arabanın çapına ölçeklenir.
func _rims(id: String) -> void:
	if get_meta("rim", "") == id:
		return
	set_meta("rim", id)
	set_meta("dull", 0.0)
	remove_meta("dull_mat")
	var style: String = Data.RIMS[id].from if id != "stok" else get_meta("stock")
	# Trafikteki arabaların jantı hafif modeldir.
	if lite:
		style += "_s"
	if not _rim_glb.has(style):
		var n: Node3D = Kit.scene("res://models/jant_%s.glb" % style).instantiate()
		_rim_glb[style] = [n.get_node("l").mesh, n.get_node("r").mesh]
		var m: ShaderMaterial = skin(n.get_node("r").mesh.surface_get_material(0), "wheel")
		m.set_shader_parameter("vcol", true)
		if id != "stok" and Data.RIMS[id].has("glow"):
			# Malzeme jantlar arasında ortak; ışıklı olan kendi kopyasını alır.
			m = m.duplicate()
			m.set_shader_parameter("neon", Data.RIMS[id].glow)
		_rim_glb[style].append(m)
		n.free()
	for w: MeshInstance3D in wheels:
		w.mesh = _rim_glb[style][int(w.position.z > 0)]
		w.material_override = _rim_glb[style][2]
		_turn(w, w.get_meta("spin", 0.0))

static var _lugs: Mesh

## Lastik ölçüsü: büyük teker arabayı kaldırır, geniş teker dışarı doğru büyür.
func _tread(id: String) -> void:
	if get_meta("tread", "") == id:
		return
	set_meta("tread", id)
	var q: Dictionary = Data.TREADS[id]
	var base: float = get_meta("base_r")
	wheel_r = base * q.r
	set_meta("grow", wheel_r - base)
	for w: MeshInstance3D in wheels:
		var h: Vector3 = w.get_meta("home")
		w.set_meta("sz", Vector3(wheel_r, wheel_r, get_meta("wide") * q.w))
		yay.feet = [0.0, 0.0, 0.0, 0.0]
		w.position = h + Vector3(0, wheel_r - base, signf(h.z) * get_meta("wide") * (q.w - 1.0) * 0.32)
		_turn(w, w.get_meta("spin", 0.0))
		for l in w.get_children():
			l.queue_free()
		if q.get("lug", false) or id == "stok" and get_meta("model") in ["yirtici", "yaban", "zirve"]:
			if _lugs == null:
				_lugs = _lug_mesh(w.mesh.get_aabb())
			var n := MeshInstance3D.new()
			n.mesh = _lugs
			n.material_override = mat(Color("17181a"), 0.95)
			if not q.get("lug", false):
				n.scale = Vector3(0.968, 0.968, 0.99) # fabrika arazi lastiği: dişleri daha kısa
			w.add_child(n)

## Arazi lastiğinin dişleri: ortada iki sıra çapraz takoz, omuzlarda yanağa dönen iri takozlar.
static func _lug_mesh(b: AABB) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := b.end.y
	var z0 := b.get_center().z
	var hw := b.size.z / 2
	const N := 22
	for i in N:
		for row in 4:
			var side := -1.0 if row % 2 == 0 else 1.0
			var edge := row > 1
			var box := BoxMesh.new()
			box.size = Vector3(0.09, 0.16 if edge else 0.115, hw * (0.38 if edge else 0.44))
			var a := (i + (0.5 if (row % 2 == 0) != edge else 0.0)) * TAU / N
			var t := Transform3D(Basis(Vector3.BACK, a), Vector3.ZERO) * Transform3D(Basis(Vector3.UP, side * (0.12 if edge else 0.5)), Vector3(0, r - (0.05 if edge else 0.03), z0 + side * hw * (0.84 if edge else 0.3)))
			st.append_from(box, 0, t)
	return st.commit()

## Jantların matlığı 0..1. Mat arabanın jantı kendi malzemesini alır.
func dull(v: float) -> void:
	if v == get_meta("dull", 0.0):
		return
	set_meta("dull", v)
	var m: ShaderMaterial = _rim_glb[(Data.RIMS[get_meta("rim")].from if get_meta("rim") != "stok" else get_meta("stock")) + ("_s" if lite else "")][2]
	if v > 0:
		if not has_meta("dull_mat"):
			set_meta("dull_mat", m.duplicate())
		m = get_meta("dull_mat")
		m.set_shader_parameter("dull", v)
	for w in wheels:
		w.material_override = m

## Renk cinsi, sticker ve kapı numarası.
func _look(c: Dictionary) -> void:
	var q := Game.look_of(c)
	var key := str(q)
	if get_meta("look", "") == key:
		return
	set_meta("look", key)
	for id in paints:
		var p: ShaderMaterial = paints[id]
		p.set_shader_parameter("finish", Data.FINISHES[q.finish].kind)
		p.set_shader_parameter("matte", {"mat": 1.0, "saten": 0.55}.get(q.finish, 0.0))
		p.set_shader_parameter("skin_on", q.skin != "yok")
		if q.skin != "yok":
			p.set_shader_parameter("skin", load("res://models/sticker/%s.png" % q.skin))
			p.set_shader_parameter("skin_left", q.skin in ["polis", "ambulans"])
		p.set_shader_parameter("skin1", Data.rgb(q.skin1))
		p.set_shader_parameter("skin2", Data.rgb(q.skin2))
		p.set_shader_parameter("num", int(q.num))
		if int(q.num) > 0:
			p.set_shader_parameter("digits", load("res://models/sticker/sayi.png"))
			p.set_shader_parameter("num_at", Vector3(-0.12, extent.y * 0.44, minf(0.3, extent.y * 0.2)))
	Boya.apply(paints, get_meta("model"), q)

var beam: MeshInstance3D
static var _beam_mat: StandardMaterial3D

## Gece farları: lambalar yanar, önüne ışık düşer.
func night_lights(on: bool) -> void:
	if on == get_meta("glow", false):
		return
	set_meta("glow", on)
	headlights(on)
	if on and beam == null:
		if _beam_mat == null:
			var g := GradientTexture2D.new()
			g.gradient = Gradient.new()
			g.gradient.set_color(0, Color.WHITE)
			g.gradient.set_color(1, Color.BLACK)
			g.gradient.add_point(0.35, Color(0.4, 0.4, 0.4))
			g.fill = GradientTexture2D.FILL_RADIAL
			g.fill_from = Vector2(0.28, 0.5)
			g.fill_to = Vector2(0.28, 1.0)
			_beam_mat = StandardMaterial3D.new()
			_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_beam_mat.albedo_color = Color(0.34, 0.31, 0.24)
			_beam_mat.albedo_texture = g
			_beam_mat.disable_fog = true
		var q := PlaneMesh.new()
		q.size = Vector2(11, 6.5)
		q.subdivide_width = 1
		beam = MeshInstance3D.new()
		beam.mesh = q
		beam.position = Vector3(half + 3.6, 0.05, 0)
		beam.material_override = _beam_mat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)
	if beam:
		beam.visible = on
		_beam_color()

var beam_c := "stok"
func _beam_color() -> void:
	if beam_c == "stok":
		beam.material_override = _beam_mat
		return
	var m: StandardMaterial3D = _beam_mat.duplicate()
	m.albedo_color = Color(String(Data.BEAMS[beam_c].hex)) * 0.36
	beam.material_override = m

# --- Neon ve cam yazısı ---
var neon: Node3D
var banners := []

func _shine(c: Dictionary) -> void:
	var q := Game.glow_of(c)
	if q.far != beam_c:
		beam_c = q.far
		if beam:
			_beam_color()
		if get_meta("beam", false):
			headlights(true)
	var on: bool = q.neon != "yok" or q.neon_mode == "gokkusagi"
	if on and neon == null:
		neon = Node3D.new()
		add_child(neon)
		var hs := Vector2(half - 0.1, extent.z)
		for k in 3:
			var m := ShaderMaterial.new()
			m.shader = preload("res://scripts/neon.gdshader")
			m.set_shader_parameter("half_size", hs)
			m.set_shader_parameter("tube", k > 0)
			m.render_priority = 2
			var n := MeshInstance3D.new()
			if k == 0:
				var p := PlaneMesh.new()
				p.size = hs * 2 + Vector2(2.4, 2.4)
				n.mesh = p
				n.position.y = 0.03
			else:
				var b := BoxMesh.new()
				b.size = Vector3(base * 0.62, 0.018, 0.018)
				n.mesh = b
				n.position = Vector3((CarMeta.M[get_meta("model")].axle_f + CarMeta.M[get_meta("model")].axle_r) / 2, wheel_r * 0.62, (hs.y - 0.13) * (1 if k == 1 else -1))
			n.material_override = m
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			neon.add_child(n)
	if neon:
		neon.visible = on
		for n: MeshInstance3D in neon.get_children():
			n.material_override.set_shader_parameter("color", Color(String(Data.NEONS[q.neon].hex)))
			n.material_override.set_shader_parameter("mode", ["sabit", "nefes", "gokkusagi", "takip"].find(q.neon_mode))
	var key := "%s|%s|%s" % [q.yazi, q.yazi_renk, q.yazi_yer]
	if not lite and get_meta("banner", "||") != key:
		set_meta("banner", key)
		for l in banners:
			l.queue_free()
		banners.clear()
		if q.yazi != "":
			for side in {"on": [1], "arka": [-1], "iki": [1, -1]}[q.yazi_yer]:
				_banner(q.yazi, Color(String(Data.SIGN_INKS[q.yazi_renk].hex)) if q.yazi_renk != "stok" else Color("f4f4ee"), side)

## Ön ya da arka camın üst kenarına yazı: camın ağı yoklanır, eğimi ve genişliği oradan bulunur.
func _banner(text: String, col: Color, side: int) -> void:
	var tris := _glass_tris(side)
	if tris.is_empty():
		return
	var high := 0.0
	for t in tris:
		if minf(t[0].z, minf(t[1].z, t[2].z)) < 0.12 and maxf(t[0].z, maxf(t[1].z, t[2].z)) > -0.12:
			high = maxf(high, maxf(t[0].y, maxf(t[1].y, t[2].y)))
	var hit := {}
	var y := high - 0.12
	while hit.is_empty() and y > high - 0.4:
		hit = _ray(tris, y, 0.0, side)
		y -= 0.03
	if hit.is_empty():
		return
	y += 0.03
	var wide := 0.0
	while wide < 1.1 and not _ray(tris, y + 0.05, wide + 0.04, side).is_empty() and not _ray(tris, y - 0.05, wide + 0.04, side).is_empty():
		wide += 0.04
	if wide < 0.2:
		return
	# Cam kavislidir: yazı düz levha değil, cama yatan bir şerittir.
	var font: Font = preload("res://fonts/Baloo2.ttf")
	text = Dil.c(text)
	var ratio := (font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 92).x + 30.0) / 96.0
	var tall := minf(0.19, wide * 1.68 / ratio)
	var w := tall * ratio
	var on: Node3D = hit.m
	var inv := _to_chassis(on).affine_inverse()
	var n: Vector3 = hit.n
	var up := (Vector3.UP - n * n.y).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLS := 14
	const ROWS := 3
	var last := hit
	for j in ROWS + 1:
		for i in COLS + 1:
			var u := i / float(COLS)
			var v := j / float(ROWS)
			var z := (u - 0.5) * w * -side
			var h := _ray(tris, y + (0.5 - v) * tall * up.y, z, side)
			if h.is_empty():
				h = {"p": Vector3(last.p.x, y + (0.5 - v) * tall * up.y, z), "n": last.n}
			last = h
			st.set_uv(Vector2(u, v))
			st.set_normal((inv.basis * h.n).normalized())
			st.add_vertex(inv * (h.p + h.n * 0.008))
	for j in ROWS:
		for i in COLS:
			var k := j * (COLS + 1) + i
			for q in [k, k + 1, k + COLS + 1, k + 1, k + COLS + 2, k + COLS + 1]:
				st.add_index(q)
	var l := MeshInstance3D.new()
	l.mesh = st.commit()
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mt := StandardMaterial3D.new()
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.render_priority = 3
	mt.roughness = 0.6
	mt.albedo_color = Color(1, 1, 1, 0)
	l.material_override = mt
	on.add_child(l)
	banners.append(l)
	Dress.printed(text, col, Vector2i(roundi(96 * ratio), 96), 92, func(t):
		mt.albedo_texture = t
		mt.albedo_color = Color.WHITE)

func _to_chassis(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != chassis and n != null:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t

func _glass_tris(side: int) -> Array:
	var out := []
	for m: MeshInstance3D in chassis.find_children("*", "MeshInstance3D", true, false):
		if m.material_override != glass or glass == null or m in pieces:
			continue
		var t := _to_chassis(m)
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix = a[Mesh.ARRAY_INDEX]
			var count: int = ix.size() if ix != null and not ix.is_empty() else v.size()
			for i in range(0, count - 2, 3):
				var p: Array = [0, 1, 2].map(func(k): return t * v[ix[i + k] if ix != null and not ix.is_empty() else i + k])
				var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
				if absf(n.x) > 0.16 and absf(n.z) < 0.6 and (p[0].x + p[1].x + p[2].x) * side > -extent.x * 0.9:
					out.append([p[0], p[1], p[2], m])
	return out

## Dışarıdan içeri bakınca ilk değen cam.
func _ray(tris: Array, y: float, z: float, side: int) -> Dictionary:
	var best := {}
	var from := Vector3(side * 6.0, y, z)
	for t in tris:
		var h = Geometry3D.ray_intersects_triangle(from, Vector3(-side, 0, 0), t[0], t[1], t[2])
		if h != null and (best.is_empty() or h.x * side > best.p.x * side):
			var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
			best = {"p": h, "n": n if n.x * side > 0 else -n, "m": t[3]}
	return best

## Gövde yeni yüksekliğine göz önünde, hava yastığı gibi yavaşça gelir. İlk kuruluşta hemen oturur.
var lift_t: Tween
func _lift(y: float) -> void:
	var was: float = get_meta("ride_y", y)
	if is_equal_approx(was, y) and has_meta("ride_y"):
		return
	var first := not has_meta("ride_y") or lite or not is_inside_tree()
	set_meta("ride_y", y)
	if lift_t:
		lift_t.kill()
	if first:
		_seat(y)
		return
	lift_t = create_tween()
	lift_t.tween_method(_seat, ride, y, 0.35 + absf(y - was) * 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

var ride := 0.0 # takılan süspansiyonun yüksekliği
func _seat(v: float) -> void:
	ride = v
	chassis.position.y = v + yay.y

## Kapağa takılan parçalar kapakla birlikte açılır.
func _hang(by: Dictionary) -> void:
	for q in [["kithava", "hood"], ["kitkanat", "trunk"], ["kiton", "bumperf"], ["kitdudak", "bumperf"], ["kitsis", "bumperf"]]:
		if by.has(q[0]) and parts.has(q[1]) and is_instance_valid(parts[q[1]]):
			for m: MeshInstance3D in by[q[0]]:
				m.reparent(parts[q[1]], false)
				m.position = -parts[q[1]].get_meta("home")

## Hazır modellerin modifiye parçaları ayrı dosyadadır, yalnız takılınca yüklenir (tools/make_kits.py).
func _fetch_kit() -> void:
	var f := "res://models/kit_%s.glb" % get_meta("model")
	if kits.is_empty() and ResourceLoader.exists(f):
		var n: Node3D = Kit.scene(f).instantiate()
		chassis.add_child(n)
		var by := {}
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			_dress(m, by)
		_hang(by)

## Takılan parçaların görünen hâli: basık duruş, egzoz ucu, cam filmi, mat boya.
func _mods(c: Dictionary) -> void:
	var on: Array = c.get("kit", [])
	for k in kits:
		for m in kits[k]:
			m.visible = k in on
	for q in [["bumperf", "on"], ["bumperr", "arka"]]:
		for m in stock_bumpers.get(q[0], []):
			m.visible = not (kits.has(q[1]) and q[1] in on)
	var up: Array = CarMeta.M[c.model].get("plate_on", [])
	if plate_n and not up.is_empty():
		var at: Array = CarMeta.M[c.model].plates[0]
		plate_n.position = plate_n.get_meta("home") + (Vector3(up[0] - at[0], up[1] - at[1], 0) if "on" in on else Vector3.ZERO)
	var ride: String = c.get("ride", "stok")
	_tread(c.get("tread", "stok"))
	_lift(Game.ride_y(c) + get_meta("grow", 0.0) * 2.0 if ride != "stok" else get_meta("grow", 0.0) * 2.0 - 0.035 * mini(Game.mod(c, "susp"), 2))
	for t in tips:
		t.queue_free()
	tips.clear()
	var ex := Game.exhaust(c)
	for k in {"spor": [[1, 0.0]], "varex": [[1, 0.0], [1, 0.11]], "cift": [[1, 0.0], [1, 0.11], [-1, 0.0], [-1, 0.11]], "titan": [[1, 0.0], [-1, 0.0]], "duz": [[1, 0.0]]}.get(ex, []):
		var p := cyl(chassis, 0.055 if ex in ["duz", "titan"] else 0.042, 0.2, Vector3(tail.x + 0.05, tail.y, tail.z * k[0] - k[1] * k[0]), mat(Color("8f86c9") if ex == "titan" else Color("d5d8da"), 0.25, 0.35), -1, 16)
		p.rotation.z = PI / 2
		tips.append(p)
	if glass:
		var cam: String = Game.glow_of(c).cam
		glass.set_shader_parameter("tint", Color(Color(String(Data.TINTS[cam].hex)) * 0.6, 0.72 if cam == "duman" else 0.9) if cam != "stok" else (Color(0.02, 0.025, 0.03, 0.9) if Game.mod(c, "film") > 0 else Color(0.03, 0.045, 0.05, 0.4)))

## Sürüşte ağırlık aktarımı ve tekerlek dönüşü. roll: yol, steer: ön teker açısı.
var kar_tut := 1.0
var kar_was := 1.0
func pose(p: CarPhysics, dt: float) -> void:
	yay.step(dt, get_meta("tilt", Vector3.ZERO), p.ax, p.ay, p.vx, p.stiff, p.tired, p.soft)
	if p.landed > 0.0: # kalkan tekerler yere düştü
		yay.vy -= clampf(p.landed * 0.5, 0.0, 0.8)
		p.landed = 0.0
	_feet(p, dt)
	_seat(ride)
	chassis.rotation = Vector3(yay.roll, 0, yay.pitch)
	roll(p.vx * dt, p.steer, Vector2(p.jam, maxf(p.jam * 0.6, float(p.hand))))
	parts.steer.basis = Basis(steer_axis, p.steer * 5.0)
	# Giden arabanın üstündeki kar uçar, duranınki birikir.
	if Hava.snow() > 0.02:
		kar_tut = clampf(kar_tut - maxf(0.0, absf(p.vx) - 4.0) * dt * 0.006, 0.0, 1.0)
		if absf(kar_tut - kar_was) > 0.03:
			kar_was = kar_tut
			for id in paints:
				paints[id].set_shader_parameter("kar_tut", kar_tut)

## Her teker kendi altındaki zemine iner; yük azalınca yayı onu aşağı iter, gövde o yana yatar.
func _feet(p: CarPhysics, dt: float) -> void:
	var h: Array = get_meta("feet", [])
	if h.is_empty():
		return
	var k := minf(1.0, dt * 22.0)
	var twist: float = (h[0] - h[1] - h[2] + h[3]) / 4.0
	var spring: float = p.mass * yay.w0 * yay.w0 * p.stiff
	for w: MeshInstance3D in wheels:
		var i := (0 if w.position.x > 0 else 2) + int(w.position.z > 0)
		var want: float = twist * (1.0 if i in [0, 3] else -1.0)
		p.road[i] = spring * 0.25 * (want - yay.y)
		# Havada kalan teker yayın ucuna kadar sarkar.
		if p.tip != 0.0 and (i % 2 == 1) == (p.tip > 0.0):
			want -= 0.07
		var old: float = yay.feet[i]
		yay.feet[i] = lerpf(old, clampf(want, -0.09, 0.09), k)
		w.position.y += yay.feet[i] - old

func open_hood(open: bool) -> void:
	open_part(bay, open)
