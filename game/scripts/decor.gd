class_name Decor
extends RefCounted
## Garajın içi ve dış yüzü. Basamak 0: eski, loş, dar dükkân. Basamak 5: parlak zeminli, neonlu büyük garaj.

const PHOTO := ["eski", "eski", "orta", "garaj", "garaj", "garaj"]
## Sağ duvarın yeri ve tavan yüksekliği.
const WIDE := [-2.0, 0.6, 3.6, 6.8, 9.8, 12.0]
const HIGH := [3.3, 3.3, 4.2, 4.3, 4.6, 4.8]
const LEFT := -12.0
const FRONT := 7.2

static func door_x(p: int) -> float:
	return minf(6.4, WIDE[p] - 2.2)

static func _flat(c: Color, rough := 1.0) -> StandardMaterial3D:
	return Car.mat(c, rough)

static func glow(c: Color) -> StandardMaterial3D:
	var m := Car.mat(c, 1.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

## Ortası koyu, kenarı silik leke: yağ, rutubet. add: ışık hâlesi.
static func spot(w: Node3D, size: Vector2, pos: Vector3, rot: Vector3, c: Color, add := false) -> MeshInstance3D:
	var g := Gradient.new()
	g.colors = [c, Color(c, 0)]
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	q.mesh.size = size
	q.material_override = m
	q.position = pos
	q.rotation = rot
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(q)
	return q

## Dört duvarın önüne y0'dan y1'e kadar şerit çeker.
static func band(w: World, y0: float, y1: float, m: Material, out := 0.03) -> void:
	var a := w.lo
	var b := w.hi
	var mid := (a + b) / 2
	var y := (y0 + y1) / 2
	for q in [[Vector3(out, y1 - y0, b.z - a.z), Vector3(a.x + out / 2, y, mid.z)], [Vector3(out, y1 - y0, b.z - a.z), Vector3(b.x - out / 2, y, mid.z)],
			[Vector3(b.x - a.x, y1 - y0, out), Vector3(mid.x, y, a.z + out / 2)], [Vector3(b.x - a.x, y1 - y0, out), Vector3(mid.x, y, b.z - out / 2)]]:
		Car.box(w, q[0], q[1], m)

static func shell(w: World, p: int) -> void:
	var a := w.lo
	var b := w.hi
	var mid := (a + b) / 2
	var sz := b - a
	var wall: Material = [w._tex("hasar", 0.4, Color("e6ddcf")), w._tex("badana", 0.5, Color("efe6da")), w._tex("boyali", 0.4, Color("f3ead9")), w._tex("boyali", 0.4, Color("f0efe9")), w._tex("boyali", 0.4, Color("e4e7e8")), w._tex("boyali", 0.4, Color("3a4046"), 0.6)][p]
	var ground: Material = [w._tex("zemin", 0.3, Color("a8a49c"), 0.85), w._tex("zemin", 0.3, Color("c0bcb4"), 0.7), w._tex("zemin", 0.3, Color("d4d2cc"), 0.5), w._tex("zemin", 0.3, Color("c3ccd3"), 0.32), w._tex("zemin", 0.3, Color("dfe6ec"), 0.2), _flat(Color("2c3238", 0.8), 0.12)][p]
	if p == 5:
		# Cila: tavandaki ışıkların aksi yarı saydam zeminin altında durur.
		ground.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ground.render_priority = -10
		Car.box(w, Vector3(sz.x * 4, 0.1, sz.z * 4), Vector3(mid.x, -b.y - 0.4, mid.z), glow(Color("14181c")))
	Car.box(w, Vector3(sz.x, 0.1, sz.z), Vector3(mid.x, -0.05, mid.z), ground)
	Car.box(w, Vector3(sz.x, 0.1, sz.z), Vector3(mid.x, b.y + 0.05, mid.z), _flat([Color("3b352d"), Color("5a5750"), Color("8d8f8c"), Color("b9bcba"), Color("d3d6d6"), Color("171a1d")][p]))
	Car.box(w, Vector3(0.2, b.y, sz.z), Vector3(a.x - 0.1, b.y / 2, mid.z), wall)
	Car.box(w, Vector3(0.2, b.y, sz.z), Vector3(b.x + 0.1, b.y / 2, mid.z), wall if p == 5 or p == 0 else w._tex("kiremit", 0.5, Color("e6dccd")))
	for z in [a.z - 0.1, b.z + 0.1]:
		Car.box(w, Vector3(sz.x, b.y, 0.2), Vector3(mid.x, b.y / 2, z), wall)
	# Tavan kirişleri.
	var beam := _flat([Color("4c3a28"), Color("4c3a28"), Color("7a2f22"), Color("2f5d67"), Color("2a3036"), Color("24292e")][p], 0.7)
	var x := a.x + 1.6
	while x < b.x - 0.8:
		Car.box(w, Vector3(0.2, 0.24, sz.z), Vector3(x, b.y - 0.12, mid.z), beam)
		x += 3.15
	# Duvar boyası.
	match p:
		0:
			band(w, 0, 0.9, _flat(Color("5d5a4e")), 0.02)
		1:
			band(w, 0, 0.16, _flat(Color("3a3630")))
		2:
			band(w, 0, 1.15, _flat(Color("2f6b73"), 0.55))
			band(w, 1.15, 1.21, _flat(Color("e9e2cf"), 0.6), 0.035)
		3:
			band(w, 0, 1.0, _flat(Color("39444b"), 0.45))
			band(w, 1.0, 1.22, _flat(Color("d2402c"), 0.45), 0.035)
		4:
			band(w, 0, 1.5, _flat(Color("2b3238"), 0.35))
			band(w, 1.5, 1.56, glow(Color("fff3d6")), 0.04)
		5:
			band(w, 0, 0.2, _flat(Color("101316"), 0.3), 0.05)
			band(w, 0.2, 0.24, glow(Color("35c9ff")), 0.055)
			band(w, b.y - 0.34, b.y - 0.29, glow(Color("fff0d0")), 0.08)

## Tavan aydınlatması.
static func lights(w: World, p: int) -> void:
	var a := w.lo
	var b := w.hi
	w.glow = [0.85, 0.9, 0.9, 1.0, 1.1, 1.0][p]
	if p == 0:
		var cable := _flat(Color("1b1b1b"))
		for q in [Vector3(-8.0, 2.35, -1.2), Vector3(-5.0, 2.35, 3.6)]:
			Car.box(w, Vector3(0.015, b.y - q.y, 0.015), Vector3(q.x, (b.y + q.y) / 2, q.z), cable)
			Car.cyl(w, 0.17, 0.1, q + Vector3(0, 0.1, 0), _flat(Color("3f5a4a"), 0.5), 0.05)
			var s := SphereMesh.new()
			s.radius = 0.06
			s.height = 0.12
			var bulb := MeshInstance3D.new()
			bulb.mesh = s
			bulb.position = q
			bulb.material_override = glow(Color("ffd98f"))
			w.add_child(bulb)
			spot(w, Vector2(1.5, 1.5), q + Vector3(0, 0.02, 0.1), Vector3.ZERO, Color(1, 0.75, 0.4, 0.35), true).material_override.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			w._lamp(q, 9.5, 1.5, Color("ffe0b8"))
		return
	var tube := glow(Color("ffeecb") if p == 1 else Color("fffaf0"))
	if p < 5:
		var n := int((b.x - a.x) / 4.6)
		for i in n:
			var x := a.x + (i + 0.5) * (b.x - a.x) / n
			for z in ([1.0] if p == 1 else [-3.2, 3.2]) + ([-9.2] if p >= 2 else []):
				Car.box(w, Vector3(1.9, 0.05, 0.26), Vector3(x, b.y - 0.3, z), _flat(Color("d9dcdc")))
				Car.box(w, Vector3(1.8, 0.05, 0.1), Vector3(x, b.y - 0.34, z), tube)
		var m := mini(4, n)
		for i in m:
			w._lamp(Vector3(a.x + (i + 0.5) * (b.x - a.x) / m, b.y - 0.9, 0.2), 10.5, [0, 1.15, 1.35, 1.4, 1.45][p], Color("ffdcae") if p == 1 else Color("fff1dc"))
		return
	# Petek ışık: her altıgen altı ince çubuk; zeminde aksi görünür.
	var bars := []
	for r in 4:
		for c in 8:
			var o := Vector3(a.x + 1.7 + c * 2.9 + (r % 2) * 1.45, b.y - 0.36, -5.6 + r * 3.3)
			if o.x > b.x - 1.2:
				continue
			for k in 6:
				var t := k * PI / 3
				bars.append(Transform3D(Basis(Vector3.UP, -t - PI / 2), o + Vector3(cos(t), 0, sin(t)) * 0.95))
	var mesh := w._bx(Vector3(1.06, 0.05, 0.07))
	w._many(mesh, glow(Color("ffffff")), bars)
	w._many(mesh, glow(Color("8fa0aa")), bars.map(func(t): return Transform3D(t.basis, Vector3(t.origin.x, -t.origin.y, t.origin.z))))
	for i in 4:
		w._lamp(Vector3(-9 + i * 6.0, 3.9, 0.4), 10.5, 1.5, Color("f4f8ff"))
	w._lamp(Vector3(0, 2.8, -10.0), 9, 1.6, Color("ff5a3c"))

static func bays(w: World, p: int) -> void:
	var paint := _flat([Color("a59d8a"), Color("d9d2bf"), Color("f2ead6"), Color("f5c21c"), Color("f7f7f2"), Color("f5b81c")][p], 0.7)
	for i in 7:
		var x := (i - 3) * 3.15
		w.bays.append(Vector3(x, 0, -3.6))
		if i >= p + 2:
			continue
		for s in [-1, 1]:
			Car.box(w, Vector3(0.08, 0.01, 5.6), Vector3(x + 1.52 * s, 0.005, -3.9), paint)
		if p >= 3:
			var l := w._text(w, str(i + 1), Vector3(x, 0.013, -0.75), 0.006, paint.albedo_color)
			l.rotation.x = -PI / 2

static func front_wall(w: World, p: int) -> void:
	var z := FRONT
	var d := door_x(p)
	for q in [[[-7.0, 3.4]], [[-6.2, 4.2]], [[-5.7, 4.0], [-1.4, 3.6]], [[-5.2, 4.2], [0.5, 4.2]], [[-3.4, 4.2], [1.8, 4.2]], [[-3.4, 4.2], [1.8, 4.2]]][p]:
		var h := 2.9 if p < 2 else 3.3
		var m: Color = [Color("7d5a3e"), Color("6f7f86"), Color("b5531f"), Color("3f6f8f"), Color("d9dde0"), Color("59646c")][p]
		if not Game.shut():
			# Açık kepenk: sokak görünür, gece kararır.
			var out := view(w, "kapi_sokak", q[0], q[1], h, z - 0.05, [-7.6, -7.6, -7.6, -7.1, -5.5, -5.5][p], true)
			(out.material_override as StandardMaterial3D).albedo_color = Color.WHITE.lerp(Color(0.1, 0.13, 0.24), Game.night())
			for e in [-1, 1]:
				Car.box(w, Vector3(0.1, h, 0.12), Vector3(q[0] + e * q[1] / 2, h / 2, z - 0.06), Car.mat(m.darkened(0.3), 0.5, 0.35))
			Car.cyl(w, 0.16, q[1], Vector3(q[0], h - 0.12, z - 0.14), Car.mat(m, 0.5, 0.35)).rotation.z = PI / 2
			continue
		var s := Car.box(w, Vector3(q[1], h, 0.08), Vector3(q[0], h / 2, z - 0.06), Car.mat(m, 0.5, 0.35))
		for i in int(h / 0.28):
			Car.box(s, Vector3(q[1], 0.05, 0.04), Vector3(0, -h / 2 + 0.2 + i * 0.28, -0.05), Car.mat(m.darkened(0.25), 0.5, 0.35))
	Car.box(w, Vector3(1.25, 2.3, 0.08), Vector3(d, 1.15, z - 0.04), Car.mat(Color("2b3a40"), 0.6, 0.3))
	Car.box(w, Vector3(1.05, 2.1, 0.1), Vector3(d, 1.05, z - 0.06), Car.mat(Color("6b4a32") if p < 2 else Color("8d2f22"), 0.45, 0.2))
	Car.box(w, Vector3(0.14, 0.04, 0.08), Vector3(d - 0.4, 1.05, z - 0.14), Car.mat(Color("d9c07a"), 0.25, 0.9))
	w._text(w, "ÇIKIŞ", Vector3(d, 2.55, z - 0.09), 0.003, Color("f5b81c")).rotation.y = PI

## Yatak köşesi: her basamakta aynı yerdedir.
static func bed(w: World, p: int) -> void:
	var wood := Car.mat(Color("6e4526"), 0.6)
	var b := Node3D.new()
	b.position = Vector3(-10.3, 0, 5.0)
	w.add_child(b)
	Car.box(b, Vector3(1.35, 0.3, 2.15), Vector3(0, 0.2, 0), wood)
	Car.box(b, Vector3(1.4, 0.95, 0.08), Vector3(0, 0.5, 1.1), wood)
	Car.box(b, Vector3(1.25, 0.2, 2.05), Vector3(0, 0.43, 0), Car.mat(Color("e8e2d4"), 1.0))
	Car.box(b, Vector3(1.32, 0.12, 1.45), Vector3(0, 0.52, -0.33), Car.mat([Color("6b6252"), Color("5c6b52"), Color("23506b"), Color("23506b"), Color("3b2f5c"), Color("7a1f24")][p], 1.0))
	Car.box(b, Vector3(1.33, 0.125, 0.28), Vector3(0, 0.525, 0.4), Car.mat(Color("d9e4ea"), 1.0))
	for x in [-0.32, 0.32]:
		Car.box(b, Vector3(0.52, 0.13, 0.34), Vector3(x, 0.59, 0.8), Car.mat(Color("f5f1e8"), 1.0)).rotation.x = 0.16
	Car.box(w, Vector3(0.5, 0.5, 0.45), Vector3(-9.25, 0.25, 5.9), wood)
	Car.cyl(w, 0.05, 0.24, Vector3(-9.25, 0.62, 5.9), Car.mat(Color("c9a35a"), 0.3, 0.8), 0.03)
	Car.cyl(w, 0.16, 0.2, Vector3(-9.25, 0.82, 5.9), glow(Color("ffd9a0")), 0.1)
	w._lamp(Vector3(-9.1, 1.2, 5.6), 4.0, 0.9, Color("ffb869"))
	if p > 0:
		for q in [[2.1, 2.9, Color("7c2d2a")], [1.8, 2.6, Color("b98a4a")], [1.55, 2.35, Color("7c2d2a")]]:
			Car.box(w, Vector3(q[0], 0.024 - q[0] * 0.002, q[1]), Vector3(-8.3, 0.012, 4.3), Car.mat(q[2], 1.0))

static func tools(w: World, p: int) -> void:
	var r := w.hi.x
	var steel := Car.mat(Color("7a4b2c") if p == 0 else Color("a8231c"), 0.4, 0.3 if p else 0.0)
	Car.box(w, Vector3(0.1, 2.1, 3.0), Vector3(r - 0.06, 1.25, 2.6), Car.mat(Color("5a6468"), 0.6, 0.3))
	Car.box(w, Vector3(0.62, 0.86, 3.0), Vector3(r - 0.35, 0.43, 2.6), steel)
	Car.box(w, Vector3(0.68, 0.05, 3.06), Vector3(r - 0.35, 0.885, 2.6), Car.mat(Color("3b4145"), 0.5, 0.6))
	for i in 3:
		for k in 3:
			Car.box(w, Vector3(0.03, 0.03, 0.6), Vector3(r - 0.67, 0.2 + k * 0.26, 1.6 + i), Car.mat(Color("d5d8da"), 0.25, 0.9))
	var j := 0
	for id in Data.ITEMS:
		if Game.has(id):
			var it := Node3D.new()
			w.add_child(it)
			Shop.item(it, id)
			it.position = Vector3(r - 0.35, 0.91, 1.35 + (j % 5) * 0.62) if j < 5 else Vector3(r - 0.9, 0, -0.1 - (j - 5) * 0.9)
			it.rotation.y = -PI / 2
			j += 1
	# Panodaki el aletleri ve tezgâhtaki yağdanlık.
	for i in 7:
		var big := i % 3 == 0
		var h := thing(w, "boru_anahtar" if big else "anahtar", Vector3(r - 0.14, 1.45 if big else 1.55, 1.45 + i * 0.38), PI / 2, 1.1)
		h.rotation.z = 0.0
	thing(w, "sprey", Vector3(r - 0.16, 0.91, 4.0), -PI / 2)
	w._text(w, "ALETLER", Vector3(r - 0.12, 2.45, 2.6), 0.003, Color("fff6e5")).rotation.y = -PI / 2
	if p < 5:
		var l := w._text(w, "DUVARIN ARKASI BOŞ\nTelefon, Garajım: genişlet", Vector3(r - 0.02, 1.9, -4.4), 0.0026, Color("3a2f24"))
		l.rotation.y = -PI / 2

static func board(w: World) -> void:
	var wood := Car.mat(Color("6e4526"), 0.6)
	w.board = w._text(w, "", Vector3(LEFT + 0.06, 2.1, 1.2), 0.0019, Color("f7f3e6"))
	w.board.rotation.y = PI / 2
	w.board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	Car.box(w, Vector3(0.1, 1.5, 2.6), Vector3(LEFT, 2.1, 1.2), Car.mat(Color("20352c"), 1.0))
	for z in [1.2 - 1.32, 1.2 + 1.32]:
		Car.box(w, Vector3(0.1, 1.6, 0.06), Vector3(LEFT + 0.03, 2.1, z), wood)

## Hazır eşyalar: tezgâh ve dolaplar solda, motor askısı arka atölyede.
static func props(w: World, p: int) -> void:
	var all: Node3D = load("res://models/garaj.glb").instantiate()
	w.add_child(all)
	for m in all.get_children():
		var side := String(m.name).get_slice("_", 0)
		if not (side == "back" and not String(m.name) in ["back_5", "back_7"] or side == "corner" and p >= 2):
			m.queue_free()
			continue
		for k in m.mesh.get_surface_count():
			var mt: Material = m.mesh.surface_get_material(k)
			if mt is BaseMaterial3D:
				mt.albedo_color = Color.WHITE
				mt.metallic = minf(mt.metallic, 0.3)
		if side == "back":
			m.transform = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-6.95, 0, -4.2 + 1.7)) * m.transform
		else:
			m.transform = Transform3D(Basis(Vector3.UP, 0), Vector3(-13.5, 0, -6.2)) * m.transform

## Gerçek eşya: models/garaj içinden. solid: ayak izi kadar yer kapatır.
static func thing(w: World, id: String, pos: Vector3, turn := 0.0, k := 1.0, solid := 0.0) -> Node3D:
	var n: Node3D = Kit.scene("res://models/garaj/%s.glb" % id).instantiate()
	w.add_child(n)
	n.position = pos
	n.rotation.y = turn
	n.scale = Vector3.ONE * k
	if solid > 0:
		w.solid.append([pos.x - solid, pos.z - solid, pos.x + solid, pos.z + solid])
	return n

static func tires(w: World, at: Array) -> void:
	var n: Node3D = Kit.scene("res://models/garaj/lastik.glb").instantiate()
	var t: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	# Modelin tabanı yerde, dizilişler ise lastiğin ortasına göre verilir.
	var c := t.mesh.get_aabb().get_center()
	w._many(t.mesh, null, at.map(func(q: Transform3D): return q * Transform3D(Basis().scaled(Vector3.ONE * 1.06), -c * 1.06)))
	n.free()

## Arka atölyedeki iki direkli kaldırma aleti.
static func lift(w: World, pos: Vector3, c: Color) -> void:
	var m := Car.mat(c, 0.4, 0.2)
	var dark := Car.mat(Color("2a2e31"), 0.5, 0.5)
	for s in [-1, 1]:
		Car.box(w, Vector3(0.3, 3.0, 0.36), pos + Vector3(s * 1.55, 1.5, 0), m)
		Car.box(w, Vector3(0.5, 0.04, 0.7), pos + Vector3(s * 1.5, 0.02, 0), dark)
		Car.box(w, Vector3(0.1, 2.6, 0.12), pos + Vector3(s * 1.37, 1.5, 0), dark)
		for k in [-1, 1]:
			var arm := Car.box(w, Vector3(1.0, 0.09, 0.12), pos + Vector3(s * 0.98, 0.3, k * 0.36), dark)
			arm.rotation.y = s * k * 0.7
			Car.cyl(w, 0.08, 0.1, pos + Vector3(s * 0.62, 0.38, k * 0.66), _flat(Color("111111")))
		w.solid.append([pos.x + s * 1.55 - 0.28, pos.z - 0.35, pos.x + s * 1.55 + 0.28, pos.z + 0.35])
	Car.box(w, Vector3(3.4, 0.14, 0.2), pos + Vector3(0, 3.02, 0), m)

static func poster(w: World, pos: Vector3, ry: float, size: Vector2, cell: int) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(World.SKIN + "levha.jpg")
	m.uv1_scale = Vector3(0.5, 0.0625, 1)
	m.uv1_offset = Vector3((cell % 2) * 0.5, (cell / 2) * 0.0625, 0)
	m.roughness = 0.6
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	q.mesh.size = size
	q.material_override = m
	q.position = pos
	q.rotation.y = ry
	w.add_child(q)
	Car.box(q, Vector3(size.x + 0.08, size.y + 0.08, 0.02), Vector3(0, 0, -0.015), _flat(Color("1b1f22"), 0.5))

static func extras(w: World, p: int) -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 11
	var flat := Vector3(-PI / 2, 0, 0)
	var b := w.hi
	var back := w.lo.z
	if p <= 1:
		for i in (9 if p == 0 else 4):
			spot(w, Vector2.ONE * rnd.randf_range(0.8, 2.4), Vector3(rnd.randf_range(-10.5, b.x - 1), 0.006 + i * 0.0005, rnd.randf_range(-5, 5)), flat, Color(0.05, 0.04, 0.03, 0.28))
		for i in (10 if p == 0 else 3):
			spot(w, Vector2(rnd.randf_range(1.2, 3.2), rnd.randf_range(1.0, 2.6)), Vector3(rnd.randf_range(-11, b.x - 1), rnd.randf_range(1.2, 3.0), back + 0.03 + i * 0.002), Vector3.ZERO, Color(0.13, 0.11, 0.07, 0.4))
	if p == 0:
		# Hurda yığını: eski lastikler, koliler, damlayan tavanın altında kova, tahtayla kapatılmış pencere.
		var list := []
		for i in 5:
			list.append(Transform3D(Basis(Vector3.UP, i), Vector3(-2.6 + sin(i * 2.0) * 0.06, 0.1 + i * 0.19, -6.5)))
		for i in 3:
			list.append(Transform3D(Basis(Vector3.UP, i), Vector3(-3.4 + sin(i * 3.0) * 0.05, 0.1 + i * 0.19, -6.65)))
		tires(w, list)
		w.solid.append([-3.8, -7.2, -2.2, -6.1])
		for q in [[Vector3(-2.45, 0, -5.4), 1.35, 0.2], [Vector3(-2.5, 0, -4.7), 1.15, -0.3], [Vector3(-2.45, 0.46, -5.3), 1.0, 0.5]]:
			thing(w, "koli", q[0], q[2], q[1])
		w.solid.append([-2.9, -5.8, -2.0, -4.3])
		thing(w, "kova", Vector3(-6.0, 0, 2.2), 0.4, 0.8)
		thing(w, "pasli_raf", Vector3(-10.9, 0, -6.8), 0, 1, 0.45)
		thing(w, "yagdanlik", Vector3(-10.75, 0.98, -6.8), 0.6)
		thing(w, "varil", Vector3(-8.5, 0, -6.8), 0.7, 0.95, 0.34)
		thing(w, "bidon", Vector3(-7.9, 0, -6.75), 0.5)
		thing(w, "bidon", Vector3(-4.4, 0, -6.8), -0.3)
		thing(w, "merdiven", Vector3(-5.0, 0, -6.85), 0.0, 1.3)
		var plank := _flat(Color("6d5238"))
		Car.box(w, Vector3(1.6, 1.0, 0.03), Vector3(-6.6, 2.2, back + 0.02), _flat(Color("20262a"), 0.2))
		for i in 4:
			Car.box(w, Vector3(1.9, 0.2, 0.03), Vector3(-6.6, 1.82 + i * 0.26, back + 0.05), plank).rotation.z = [0.05, -0.09, 0.03, -0.04][i]
	if p == 1:
		tires(w, range(4).map(func(i): return Transform3D(Basis(), Vector3(0.0, 0.1 + i * 0.19, -6.5))))
		w.solid.append([-0.4, -7.2, 0.6, -6.1])
		thing(w, "pasli_raf", Vector3(-10.9, 0, -6.8), 0, 1, 0.45)
		thing(w, "koli", Vector3(-10.9, 1.9, -6.8), 0.3)
		thing(w, "varil", Vector3(-8.5, 0, -6.8), 0.7, 0.95, 0.34)
		thing(w, "bidon", Vector3(-7.9, 0, -6.75), 0.5)
		thing(w, "el_arabasi", Vector3(-1.3, 0, -6.75), 0.0, 1.0, 0.3)
		thing(w, "alet_canta", Vector3(-4.7, 0, -6.85), 0.2)
		thing(w, "yangin_tupu", Vector3(-5.4, 0, -6.95), 0.0)
	if p >= 2:
		w.solid.append([-11.9, -11.6, -8.2, -8.2])
		lift(w, Vector3(-4.6, 0, -9.6), [0, 0, Color("d8a11c"), Color("c4302a"), Color("c4302a"), Color("f5b81c")][p])
		thing(w, "yangin_tupu", Vector3(-7.4, 0, -11.35), 0.0)
		thing(w, "alet_arabasi", Vector3(-2.2, 0, -10.9), 0.0, 1.0, 0.5)
		thing(w, "saat", Vector3(-4.6, 3.45, back + 0.02), 0.0, 1.5)
		if p == 2:
			thing(w, "celik_raf", Vector3(1.2, 0, -11.2), 0.0, 0.1, 0.5)
			thing(w, "koli", Vector3(1.0, 0.72, -11.2), 0.2)
			thing(w, "koli", Vector3(1.35, 1.42, -11.2), -0.3, 0.8)
			thing(w, "varil", Vector3(2.4, 0, -11.1), 0.4, 1.0, 0.34)
	if p >= 3:
		thing(w, "kompresor", Vector3(b.x - 0.7, 0, -8.6), 0.0, 1.0, 0.7)
		thing(w, "kaynak", Vector3(b.x - 0.7, 0, -10.8), -0.6, 1.0, 0.45)
		# Duvarda lastik rafı.
		var rack := Car.mat(Color("3b4145"), 0.5, 0.5)
		var list := []
		for y in [0.75, 1.75]:
			for z in [-11.3, -10.9]:
				Car.box(w, Vector3(3.2, 0.05, 0.05), Vector3(1.2, y - 0.3, z), rack)
			for i in 11:
				list.append(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.25 + i * 0.29, y + 0.05, -11.1)))
		for x in [-0.45, 2.85]:
			Car.box(w, Vector3(0.06, 2.3, 0.5), Vector3(x, 1.15, -11.1), rack)
		tires(w, list)
		w.solid.append([-0.5, -11.6, 2.9, -10.75])
		poster(w, Vector3(-1.9 - 0.4, 2.3, back + 0.05), 0, Vector2(1.7, 1.0), 2)
		poster(w, Vector3(LEFT + 0.05, 2.5, -5.4), PI / 2, Vector2(1.7, 1.0), 4)
	if p >= 4:
		lift(w, Vector3(5.6, 0, -9.6), Color("c4302a") if p == 4 else Color("f5b81c"))
		# Misafir köşesi: koltuk, sehpa, saksı.
		var o := Vector3(b.x - 1.3, 0, 6.2)
		var skin := Car.mat(Color("7a2a22") if p == 4 else Color("d8d2c4"), 0.55)
		Car.box(w, Vector3(2.0, 0.4, 0.8), o + Vector3(0, 0.25, 0), skin)
		Car.box(w, Vector3(2.0, 0.55, 0.22), o + Vector3(0, 0.65, 0.35), skin)
		for s in [-1, 1]:
			Car.box(w, Vector3(0.2, 0.6, 0.85), o + Vector3(s * 1.0, 0.35, 0), skin)
		Car.box(w, Vector3(0.9, 0.05, 0.5), o + Vector3(0, 0.4, -1.0), Car.mat(Color("2a2320"), 0.2))
		Car.cyl(w, 0.05, 0.36, o + Vector3(0, 0.2, -1.0), Car.mat(Color("c9ccce"), 0.2, 0.9), 0.2)
		w.solid.append([o.x - 1.2, 4.9, b.x, FRONT])
		var pot := Vector3(door_x(p) + 1.05, 0, 6.75)
		Car.cyl(w, 0.17, 0.42, pot + Vector3(0, 0.21, 0), _flat(Color("ececec"), 0.4), 0.22)
		var bush := MeshInstance3D.new()
		var bark := Car.mat(Color("6d6254"), 1.0)
		bush.mesh = w._model("cali", {}, w._skin("yaprak", {"tex": "yaprak.png"}), bark)
		w.add_child(bush)
		var big := bush.mesh.get_aabb()
		bush.scale = Vector3.ONE * (0.75 / maxf(big.size.x, big.size.z))
		bush.position = pot + Vector3(0, 0.4 - big.position.y * bush.scale.y, 0)
	if p == 5:
		neon(w, title(), Vector3(0.5, 3.45, back + 0.12), 0.0125 * fit(), Color("ff3b30") if Game.s.sign.yazi in ["stok", "siyah"] else Color(String(Data.SIGN_INKS[Game.s.sign.yazi].hex)), Vector2(9, 3.4))
		neon(w, "EN İYİ USTA", Vector3(8.4, 3.2, back + 0.12), 0.005, Color("35c9ff"), Vector2(4.4, 1.6))
		# Kupa rafı.
		Car.box(w, Vector3(0.3, 0.05, 2.6), Vector3(LEFT + 0.18, 2.55, -5.2 + 1.9), Car.mat(Color("2a2320"), 0.3))
		for i in 5:
			var c := Car.mat(Color("ffc93c") if i % 2 == 0 else Color("d5dade"), 0.18, 0.7)
			var q := Vector3(LEFT + 0.18, 2.58, -4.3 + i * 0.5)
			Car.box(w, Vector3(0.13, 0.08, 0.13), q + Vector3(0, 0.04, 0), _flat(Color("22262a")))
			Car.cyl(w, 0.02, 0.12, q + Vector3(0, 0.14, 0), c)
			Car.cyl(w, 0.03, 0.18, q + Vector3(0, 0.28, 0), c, 0.09)

static func neon(p: Node3D, t: String, pos: Vector3, px: float, c: Color, halo: Vector2) -> void:
	spot(p, halo, pos - Vector3(0, 0, 0.05), Vector3.ZERO, Color(c, 0.55), true)
	for q in [[c, 16, 0.0], [c.lerp(Color.WHITE, 0.75), 0, 0.02]]:
		var l := Label3D.new()
		l.text = t
		l.font = preload("res://fonts/Baloo2.ttf")
		l.font_size = 96
		l.pixel_size = px
		l.outline_size = q[1]
		l.outline_modulate = Color(c, 0.9)
		l.modulate = q[0]
		l.position = pos + Vector3(0, 0, q[2])
		p.add_child(l)

static func room(w: World, p: int) -> void:
	w.lo = Vector3(LEFT, 0, -7.2 if p < 2 else -11.6)
	w.hi = Vector3(WIDE[p], HIGH[p], FRONT)
	w.photo = PHOTO[p]
	shell(w, p)
	lights(w, p)
	bays(w, p)
	front_wall(w, p)
	bed(w, p)
	tools(w, p)
	board(w)
	props(w, p)
	w.solid = w.solid + [[-11.1, 3.7, -9.5, 6.3], [-9.6, 5.6, -8.9, 6.2], [w.hi.x - 0.75, 1.0, w.hi.x, 4.2], [-12, -2.3, -9.7, 2.3]]
	extras(w, p)

## Tabelada yazan ad ve uzun adlar için küçültme payı.
static func title() -> String:
	return Game.caps(Game.place_name())

static func fit() -> float:
	var wide := preload("res://fonts/Baloo2.ttf").get_string_size(title(), HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	return minf(1.0, 640.0 / maxf(wide, 1.0))

## Kapı açıkken görünen resim: 9 metre genişlik, x0 sol kenarı. tools/kapi.gd üretir.
static func view(p: Node3D, tex: String, x: float, wide: float, high: float, z: float, x0: float, back := false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(wide, high)
	n.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_repeat = false
	m.albedo_texture = load("res://env/%s.jpg" % tex)
	m.uv1_scale = Vector3(wide / 9.0, high / 3.36, 1)
	m.uv1_offset = Vector3((x - wide / 2 - x0) / 9.0, 1.0 - high / 3.36, 0)
	n.material_override = m
	p.add_child(n)
	n.position = Vector3(x, high / 2, z)
	if back:
		n.rotation.y = PI
		m.uv1_offset.x = (x0 + 9.0 - x - wide / 2) / 9.0
	return n

## Kapının yanındaki AÇIK/KAPALI levhası; açıkken kepenkler toplanır, içerisi görünür.
static func _door_state(w: World, n: Node3D, p: int) -> void:
	var on := not Game.shut()
	var c := Color("1f9d55") if on else Color("c8372d")
	Car.box(n, Vector3(1.24, 0.46, 0.05), Vector3(4.8, 2.72, 0.13), _flat(Color("f4f1ea"), 0.5))
	Car.box(n, Vector3(1.16, 0.38, 0.03), Vector3(4.8, 2.72, 0.155), glow(c))
	w._text(n, "AÇIK" if on else "KAPALI", Vector3(4.8, 2.72, 0.18), 0.0032, Color.WHITE)
	if not on:
		return
	var steel := Car.mat([Color("7b4a2e"), Color("8c8578"), Color("8c8578"), Color("a8adb0"), Color("d9dde0"), Color("2a3036")][p], 0.45, 0.4)
	for x in [-4.0, 1.0]:
		view(n, "kapi_%d" % p, x, 3.94, 3.36, -0.09, -6.0)
		Car.cyl(n, 0.15, 3.9, Vector3(x, 3.24, -0.02), steel).rotation.z = PI / 2
		Car.box(n, Vector3(3.9, 0.07, 0.05), Vector3(x, 3.07, -0.04), steel)

# --- Dış yüz ---
## n: dükkânın ön duvarının ortası. Kepenkler -6..-2 ve -1..3, kapı 4.2..5.4 arasındadır; tabelanın yeri 3.75..4.75.
static func front(w: World, n: Node3D, p: int, look := {}) -> void:
	if look.is_empty():
		look = Game.s.sign
	_door_state(w, n, p)
	var board := func(c: Color) -> Color: return Color(String(Data.SIGN_COLORS[look.zemin].hex)) if look.zemin != "stok" else c
	var ink := func(c: Color) -> Color: return Color(String(Data.SIGN_INKS[look.yazi].hex)) if look.yazi != "stok" else c
	# Yazı: düz boya ya da ışıklı tüp.
	var write := func(at: Node3D, t: String, pos: Vector3, px: float, c: Color, halo: Vector2):
		if look.neon:
			neon(at, t, pos + Vector3(0, 0, 0.03), px, c, halo)
		else:
			w._text(at, t, pos, px, c)
	if look.slogan != "" and p <= 3:
		Car.box(n, Vector3(6.4, 0.38, 0.05), Vector3(0, [3.5, 3.5, 3.52, 3.58][p], 0.42), _flat(board.call(Color("12343b")), 0.5))
		w._text(n, look.slogan, Vector3(0, [3.5, 3.5, 3.52, 3.58][p], 0.46), 0.0036, ink.call(Color("f5e9c9")))
	var piers := [[-7.0, -6.05], [-1.95, -1.05], [3.05, 4.15], [5.45, 7.0]]
	if p <= 1:
		# Elle yazılmış eski tahta tabela.
		var s := Node3D.new()
		s.position = Vector3(-0.1, 4.26, 0.3)
		s.rotation.z = 0.03 if p == 0 else 0.0
		n.add_child(s)
		for i in 4:
			Car.box(s, Vector3(9.3 - (i % 2) * 0.12 * (1 - p), 0.27, 0.05), Vector3((i % 2) * 0.05, -0.42 + i * 0.28, 0), _flat([Color("5f4a34"), Color("6b543b"), Color("57432f"), Color("66503a")][i].lightened(0.12 * p) if look.zemin == "stok" else board.call(Color.WHITE).darkened([0.1, 0.0, 0.16, 0.05][i])))
		write.call(s, Game.place_name() if p == 0 else title(), Vector3(0, 0, 0.04), 0.0085 * fit(), ink.call(Color("d9cbaa") if p == 0 else Color("fff0c9")), Vector2(9, 1.7))
		if p == 0:
			var rust := Car.mat(Color("7b4a2e"), 0.9)
			for x in [-4.0, 1.0]:
				Car.box(n, Vector3(3.94, 3.36, 0.02), Vector3(x, 1.7, -0.13), rust)
				for i in 11:
					Car.box(n, Vector3(3.94, 0.04, 0.03), Vector3(x, 0.25 + i * 0.3, -0.12), Car.mat(Color("5b3420"), 0.9))
		return
	if p == 2:
		Car.box(n, Vector3(9.2, 1.0, 0.06), Vector3(0, 4.25, 0.24), _flat(board.call(Color("12343b")), 0.4))
		write.call(n, title(), Vector3(0, 4.25, 0.28), 0.0088 * fit(), ink.call(Color("f5b81c")), Vector2(9, 1.7))
		for x in [-5.0, 0.0, 5.0]:
			Car.cyl(n, 0.12, 0.14, Vector3(x, 4.95, 0.42), _flat(Color("22262a")), 0.05)
			Car.box(n, Vector3(0.04, 0.04, 0.4), Vector3(x, 5.03, 0.22), _flat(Color("22262a")))
		return
	var skin := Car.mat([Color("efe8d8"), Color("394148"), Color("14181b")][p - 3], [0.8, 0.4, 0.2][p - 3], [0.0, 0.2, 0.3][p - 3])
	for q in piers:
		Car.box(n, Vector3(q[1] - q[0], 3.45, 0.08), Vector3((q[0] + q[1]) / 2, 1.73, 0.04), skin)
	Car.box(n, Vector3(1.3, 1.1, 0.08), Vector3(4.8, 2.9, 0.04), skin)
	var top: float = [5.1, 6.1, 6.7][p - 3]
	Car.box(n, Vector3(14, top - 3.42, 0.3), Vector3(0, (top + 3.42) / 2, 0.12), skin)
	if p == 3:
		Car.box(n, Vector3(14, 0.14, 0.34), Vector3(0, 3.5, 0.13), _flat(Color("d2402c"), 0.5))
		Car.box(n, Vector3(9.2, 1.0, 0.14), Vector3(0, 4.3, 0.32), glow(board.call(Color("b9291f"))))
		write.call(n, title(), Vector3(0, 4.3, 0.41), 0.0092 * fit(), ink.call(Color.WHITE), Vector2(9, 1.7))
	elif p == 4:
		Car.box(n, Vector3(14, 0.07, 0.34), Vector3(0, 3.5, 0.13), glow(Color("ffe2a8")))
		if look.zemin != "stok":
			Car.box(n, Vector3(13.2, 2.1, 0.06), Vector3(0, 4.85, 0.28), _flat(board.call(Color.WHITE), 0.4))
		write.call(n, title(), Vector3(0, 5.1, 0.33), 0.0135 * fit(), ink.call(Color("ffffff")), Vector2(12, 3.0))
		w._text(n, "ALIM  SATIM  TAMİR  MODİFİYE" if look.slogan == "" else look.slogan, Vector3(0, 4.05, 0.33), 0.0036, ink.call(Color("f5b81c")))
	else:
		for y in [3.5, top - 0.1]:
			Car.box(n, Vector3(14, 0.08, 0.36), Vector3(0, y, 0.13), glow(Color("35c9ff")))
		for x in [-6.96, 6.96]:
			Car.box(n, Vector3(0.08, top, 0.36), Vector3(x, top / 2, 0.13), glow(Color("35c9ff")))
		if look.zemin != "stok":
			Car.box(n, Vector3(13.4, 2.7, 0.06), Vector3(0, 5.1, 0.28), _flat(board.call(Color.WHITE), 0.35))
		neon(n, title(), Vector3(0, 5.45, 0.36), 0.0145 * fit(), ink.call(Color("ff3b30")), Vector2(13, 3.4))
		for x in [-4.0, 1.0, 4.8]:
			spot(n, Vector2(3.4, 2.6), Vector3(x, 2.5, 0.1), Vector3.ZERO, Color(1.0, 0.85, 0.6, 0.4), true)
		w._text(n, "BÜYÜK GARAJ" if look.slogan == "" else look.slogan, Vector3(0, 4.15, 0.34), 0.0052, ink.call(Color("ffd45a")))
	for x in [-4.0, 1.0]:
		Car.box(n, Vector3(3.94, 3.36, 0.02), Vector3(x, 1.7, -0.13), Car.mat([Color("a8adb0"), Color("d9dde0"), Color("2a3036")][p - 3], 0.4, 0.4))
		for i in 11:
			Car.box(n, Vector3(3.94, 0.03, 0.03), Vector3(x, 0.25 + i * 0.3, -0.12), Car.mat([Color("7e8386"), Color("aeb4b8"), Color("171b1f")][p - 3], 0.4, 0.4))
