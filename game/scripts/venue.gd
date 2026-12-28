class_name Venue
## Nazar Bayan Kuaförü ve Züleyha Sare Kafe: sokaktaki yapıları ve içleri.

const M := "res://models/mekan/"
const CAFE_AT := Vector2(21, 21)
const SALON_AT := Vector2(20, 17)

static func cafe_mid() -> Vector3:
	return World.new_pos(CAFE_AT.x, CAFE_AT.y)

static func salon_mid() -> Vector3:
	return World.new_pos(SALON_AT.x, SALON_AT.y)

## Kapı önleri.
static func door(id: String) -> Vector3:
	return cafe_mid() + Vector3(1.8, 0, 1.9) if id == "kafe" else salon_mid() + Vector3(-2.2, 0, -2.4)

## Kafenin önünde satılık arabanın durduğu yer: [x, z, açı]
static func car_spot() -> Array:
	var p := cafe_mid() + Vector3(-9.85, 0, -4.5)
	return [p.x, p.z, PI / 2]

## Yapıların kapladığı alan: buradaki ağaçlar dikilmez, içinden geçilmez.
static func areas() -> Array:
	var a := cafe_mid()
	var b := salon_mid()
	return [Rect2(a.x - 2.8, a.z - 6.2, 9.2, 7.0), Rect2(b.x - 5.0, b.z - 1.2, 10.0, 7.4)]

static func clears(x: float, z: float) -> bool:
	for r: Rect2 in areas():
		if r.grow(2.6).has_point(Vector2(x, z)) and (Vector2(x, z).distance_to(Vector2(cafe_mid().x, cafe_mid().z - 3.5)) < 1.5 or Vector2(x, z).distance_to(Vector2(salon_mid().x, salon_mid().z - 3.5)) < 1.5):
			return true
	return false

static func thing(p: Node3D, id: String, pos: Vector3, turn := 0.0, k := 1.0, c := Color.WHITE) -> Node3D:
	var n: Node3D = Kit.scene(M + id + ".glb").instantiate()
	p.add_child(n)
	n.position = pos
	n.rotation.y = turn
	n.scale = Vector3.ONE * k
	if c != Color.WHITE:
		for x: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for s in x.mesh.get_surface_count():
				var mt: Material = x.mesh.surface_get_material(s).duplicate()
				if mt is BaseMaterial3D:
					mt.albedo_color = c
					mt.albedo_texture = null
				x.set_surface_override_material(s, mt)
	return n

static func label(p: Node3D, w: World, t: String, pos: Vector3, px: float, c: Color, turn := 0.0) -> Label3D:
	var l := w._text(p, t, pos, px, c)
	l.rotation.y = turn
	return l

## Nazar boncuğu: iç içe dört halka. Yüzü +z yönündedir.
static func bead(p: Node3D, pos: Vector3, r: float, turn := 0.0) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = turn
	p.add_child(n)
	var i := 0
	for q in [[1.0, "123a9c"], [0.66, "f4f7fb"], [0.46, "4aa7e0"], [0.23, "0c1326"]]:
		var d := Car.cyl(n, r * q[0], 0.05, Vector3(0, 0, i * 0.012), Car.mat(Color(q[1]), 0.12), -1, 32)
		d.rotation.x = PI / 2
		i += 1

# --- Sokak ---
static func street(w: World) -> void:
	const N := TownData.N
	for r: Rect2 in areas():
		for z in range(int(((r.position.y) / World.T + World.ORIGIN.y + 0.5) * N), int((r.end.y / World.T + World.ORIGIN.y + 0.5) * N) + 1):
			for x in range(int((r.position.x / World.T + World.ORIGIN.x + 0.5) * N), int((r.end.x / World.T + World.ORIGIN.x + 0.5) * N) + 1):
				w._grid[z * World.COLS * N + x] = 2
	_pack(_cafe_out(w))
	var back := _salon_out(w)
	_pack(back)
	back.add_to_group("garaj_arkasi")

## Aynı malzemeli bütün parçaları tek çizime toplar. Düz boyalı parçaların rengi köşelere yazılır, hepsi birkaç çizime iner. Yazılar ve saydamlar olduğu gibi kalır.
static func _pack(n: Node3D) -> void:
	var sets := {}
	for i: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var xf := i.transform
		var up := i.get_parent()
		while up != n:
			xf = up.transform * xf
			up = up.get_parent()
		var left := false
		for k in i.mesh.get_surface_count():
			var m: Material = i.get_active_material(k)
			if m == null or m is BaseMaterial3D and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				left = true
				continue
			var key := str(m.get_instance_id())
			if m is BaseMaterial3D and m.albedo_texture == null and m.normal_texture == null:
				if m.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL and not m.emission_enabled and not m.vertex_color_use_as_albedo:
					_paint_in(sets, i.mesh, k, xf, m)
					continue
				key = "%s %.2f %.2f %s %s" % [m.albedo_color.to_html(), m.roughness, m.metallic, m.shading_mode, m.emission]
			if not sets.has(key):
				sets[key] = [SurfaceTool.new(), m]
			sets[key][0].append_from(i.mesh, k, xf)
		if not left:
			i.queue_free()
	var out := ArrayMesh.new()
	for q in sets.values():
		q[0].commit(out)
		out.surface_set_material(out.get_surface_count() - 1, q[1])
	var one := MeshInstance3D.new()
	one.mesh = out
	# Süslerin gölgesi binanınkinin içinde kalır.
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(one)

static func _paint_in(sets: Dictionary, mesh: Mesh, k: int, xf: Transform3D, m: BaseMaterial3D) -> void:
	var rough := 0.35 if m.roughness < 0.5 else 0.8
	var metal := 0.8 if m.metallic > 0.5 else 0.0
	var key := "boya %s %s" % [rough, metal]
	if not sets.has(key):
		var p := Car.mat(Color.WHITE, rough, metal)
		p.vertex_color_use_as_albedo = true
		p.vertex_color_is_srgb = true
		sets[key] = [SurfaceTool.new(), p]
	var a := mesh.surface_get_arrays(k)
	var c := PackedColorArray()
	c.resize(a[Mesh.ARRAY_VERTEX].size())
	c.fill(m.albedo_color)
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	for q in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
		b[q] = a[q]
	b[Mesh.ARRAY_COLOR] = c
	var one := ArrayMesh.new()
	one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	sets[key][0].append_from(one, 0, xf)

static func _pole(w: World, p: Vector3, r: float) -> void:
	w.posts.append(Vector3(p.x, p.z, r))
	for dx in [-r - 0.5, 0.0, r + 0.5]:
		for dz in [-r - 0.5, 0.0, r + 0.5]:
			var l: Array = w._near.get_or_add(Vector2i(floori((p.x + dx) / 6), floori((p.z + dz) / 6)), [])
			if not w.posts[-1] in l:
				l.append(w.posts[-1])

## Vitrin: içeriden çekilmiş resim, çerçeve ve kayıtlar. u0..u1 resmin payı.
static func _window(n: Node3D, tex: String, x: float, wide: float, y: float, high: float, u0: float, u1: float, frame: Material) -> void:
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	q.mesh.size = Vector2(wide, high)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load("res://env/%s.jpg" % tex)
	m.uv1_scale = Vector3(u1 - u0, 1, 1)
	m.uv1_offset = Vector3(u0, 0, 0)
	m.texture_repeat = false
	q.material_override = m
	q.position = Vector3(x, y + high / 2, 0.02)
	n.add_child(q)
	for s in [-1, 1]:
		Car.box(n, Vector3(0.08, high + 0.08, 0.14), Vector3(x + s * wide / 2, y + high / 2, 0.05), frame)
		Car.box(n, Vector3(wide + 0.08, 0.08, 0.14), Vector3(x, y + high / 2 + s * high / 2, 0.05), frame)
	for i in range(1, int(roundf(wide / 1.3))):
		Car.box(n, Vector3(0.045, high, 0.09), Vector3(x - wide / 2 + i * wide / roundf(wide / 1.3), y + high / 2, 0.05), frame)
	# Camın parıltısı.
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color = Color(0.75, 0.85, 0.95, 0.07)
	g.roughness = 0.03
	g.metallic_specular = 0.9
	Car.box(n, Vector3(wide, high, 0.01), Vector3(x, y + high / 2, 0.06), g)

static func _door(n: Node3D, x: float, frame: Material, wood: Material) -> void:
	Car.box(n, Vector3(1.3, 2.4, 0.1), Vector3(x, 1.2, 0.03), frame)
	Car.box(n, Vector3(1.08, 2.24, 0.08), Vector3(x, 1.12, 0.07), wood)
	Car.box(n, Vector3(0.74, 1.4, 0.03), Vector3(x, 1.42, 0.11), Decor.glow(Color("ffe2b0")))
	Car.box(n, Vector3(0.74, 0.04, 0.04), Vector3(x, 1.42, 0.12), wood)
	Car.box(n, Vector3(0.04, 0.5, 0.06), Vector3(x + 0.46, 1.1, 0.14), Car.mat(Color("d8b45a"), 0.25, 0.9))

## Çizgili tente: x ortası, genişlik.
static func _awning(n: Node3D, x: float, wide: float, y: float, a: Color, b: Color) -> void:
	var k := int(roundf(wide / 0.34))
	for i in k:
		var m := Car.mat(a if i % 2 == 0 else b, 0.9)
		var px := x - wide / 2 + (i + 0.5) * wide / k
		Car.box(n, Vector3(wide / k, 0.03, 1.25), Vector3(px, y, 0.6), m).rotation.x = 0.42
		Car.box(n, Vector3(wide / k, 0.2, 0.025), Vector3(px, y - 0.34, 1.17), m)

static func _planter(w: World, p: Node3D, pos: Vector3, turn: float, bloom: Color) -> void:
	thing(p, "saksi_uzun", pos, turn, 1.25)
	var bush := MeshInstance3D.new()
	bush.mesh = w._model("cali", {}, w._skin("yaprak", {"tex": "yaprak.png"}), Car.mat(Color("6d6254"), 1.0))
	p.add_child(bush)
	var b := bush.mesh.get_aabb()
	bush.scale = Vector3(1.05, 0.55, 0.5) / b.size
	bush.rotation.y = turn
	bush.position = pos + Vector3(0, 0.42, 0)
	var dots := []
	for i in 14:
		dots.append(pos + Vector3(sin(i * 2.4) * 0.44, 0.72 + 0.16 * absf(cos(i * 1.7)), cos(i * 3.1) * 0.2).rotated(Vector3.UP, turn))
	var mm := SphereMesh.new()
	mm.radius = 0.045
	mm.height = 0.08
	mm.radial_segments = 8
	mm.rings = 4
	for d in dots:
		var o := MeshInstance3D.new()
		o.mesh = mm
		o.material_override = Car.mat(bloom, 0.8)
		p.add_child(o)
		o.position = d

static func _cafe_out(w: World) -> Node3D:
	var n := Node3D.new()
	n.position = cafe_mid() + Vector3(0, World.KERB, 0)
	w.add_child(n)
	var cream := w._tex("siva", 0.5, Color("f3e6cf"))
	var green := Car.mat(Color("234a3a"), 0.45)
	var wood := w._tex("ahsap", 0.8, Color("d8c0a0"), 0.6)
	var x0 := -2.8
	var x1 := 6.4
	var z0 := -6.2
	var z1 := 0.8
	var h := 3.7
	var mid := Vector3((x0 + x1) / 2, 0, (z0 + z1) / 2)
	Car.box(n, Vector3(x1 - x0, h, z1 - z0), mid + Vector3(0, h / 2, 0), cream)
	Car.box(n, Vector3(x1 - x0 + 0.1, 0.5, z1 - z0 + 0.1), mid + Vector3(0, 0.25, 0), green)
	Car.box(n, Vector3(x1 - x0 + 0.5, 0.22, z1 - z0 + 0.5), mid + Vector3(0, h + 0.1, 0), green)
	Car.box(n, Vector3(x1 - x0 - 0.4, 0.3, z1 - z0 - 0.4), mid + Vector3(0, h + 0.3, 0), Car.mat(Color("6d6a62"), 1.0))
	# Güney yüzü: iki vitrin ve kapı.
	var f := Node3D.new()
	f.position = Vector3(0, 0, z1)
	n.add_child(f)
	_window(f, "vitrin_kafe", -0.75, 3.3, 0.6, 1.9, 0.0, 0.42, green)
	_window(f, "vitrin_kafe", 4.4, 3.4, 0.6, 1.9, 0.56, 1.0, green)
	_door(f, 1.8, green, wood)
	_awning(f, -0.75, 3.7, 2.86, Color("f6efe0"), Color("2f6b4f"))
	_awning(f, 4.4, 3.8, 2.86, Color("f6efe0"), Color("2f6b4f"))
	Car.box(f, Vector3(6.4, 0.86, 0.14), Vector3(1.8, 4.02, 0.3), wood)
	label(f, w, "Züleyha Sare Kafe", Vector3(1.8, 4.06, 0.39), 0.0072, Color("fff4dc"))
	Decor.spot(f, Vector2(7.6, 1.8), Vector3(1.8, 4.0, 0.5), Vector3.ZERO, Color(1.0, 0.75, 0.4, 0.16), true)
	# Batı yüzü: caddeye bakan vitrin.
	var s := Node3D.new()
	s.position = Vector3(x0, 0, mid.z)
	s.rotation.y = -PI / 2
	n.add_child(s)
	_window(s, "vitrin_kafe", 0, 4.8, 0.6, 1.9, 0.2, 0.86, green)
	_awning(s, 0, 5.2, 2.86, Color("f6efe0"), Color("2f6b4f"))
	Car.box(s, Vector3(5.2, 0.8, 0.14), Vector3(0, 4.02, 0.3), wood)
	label(s, w, "Züleyha Sare Kafe", Vector3(0, 4.06, 0.39), 0.006, Color("fff4dc"))
	# Teras: ahşap zemin, masalar, şemsiyeler, ışık dizisi.
	Car.box(n, Vector3(9.2, 0.05, 4.2), Vector3(1.8, 0.02, 3.1), w._tex("ahsap", 0.5, Color("cdb798"), 0.8))
	var at := n.position
	for q in [Vector3(-1.5, 0, 3.6), Vector3(5.1, 0, 3.5)]:
		var t := MeshInstance3D.new()
		t.mesh = w._model("masa", {}, null, null)
		n.add_child(t)
		t.position = q + Vector3(0, 0.05, 0)
		t.rotation.y = q.x
		Car.cyl(n, 0.03, 2.5, q + Vector3(0, 1.25, 0), wood)
		Car.cyl(n, 1.45, 0.5, q + Vector3(0, 2.55, 0), Car.mat(Color("f2e4c6"), 1.0), 0.05, 8)
		_pole(w, at + q, 0.75)
	for q in [[Vector3(-2.5, 0, 5.4), 0.0], [Vector3(-1.1, 0, 5.4), 0.0], [Vector3(4.7, 0, 5.4), 0.0], [Vector3(6.0, 0, 5.4), 0.0]]:
		_planter(w, n, q[0], q[1], Color("d8456b") if q[0].x < 1 else Color("f2b23a"))
		_pole(w, at + q[0], 0.35)
	var bulb := Decor.glow(Color("ffdf9a"))
	for x in [-2.7, 6.3]:
		Car.cyl(n, 0.035, 3.0, Vector3(x, 1.5, 5.0), green)
		_pole(w, at + Vector3(x, 0, 5.0), 0.1)
	var pts := []
	for i in 13:
		var k := i / 12.0
		pts.append(Vector3(lerpf(-2.7, 6.3, k), 2.95 - 0.5 * sin(k * PI), 5.0))
	for sx in [-2.7, 6.3]:
		for i in range(1, 6):
			var k := i / 6.0
			pts.append(Vector3(sx, 2.95 - 0.28 * sin(k * PI), lerpf(5.0, 1.0, k)))
	w._many(w._bx(Vector3(0.07, 0.1, 0.07)), bulb, pts.map(func(p): return at + p))
	# Menü tahtası.
	var b := Node3D.new()
	b.position = Vector3(3.2, 0.02, 4.9)
	b.rotation = Vector3(-0.2, -0.25, 0)
	n.add_child(b)
	Car.box(b, Vector3(0.7, 1.05, 0.05), Vector3(0, 0.52, 0), wood)
	Car.box(b, Vector3(0.6, 0.92, 0.02), Vector3(0, 0.54, 0.03), Car.mat(Color("24302b"), 0.9))
	label(b, w, "Bugün\nÇay\nTürk kahvesi\nPasta", Vector3(0, 0.54, 0.05), 0.0014, Color("fff4dc"))
	_pole(w, at + b.position, 0.35)
	return n

static func _salon_out(w: World) -> Node3D:
	var n := Node3D.new()
	n.position = salon_mid() + Vector3(0, World.KERB, 0)
	w.add_child(n)
	var pink := w._tex("siva", 0.5, Color("f3cfd2"))
	var white := Car.mat(Color("fbf6f2"), 0.5)
	var gold := Car.mat(Color("d9b25f"), 0.28, 0.85)
	var h := 3.7
	var mid := Vector3(0, 0, 2.5)
	Car.box(n, Vector3(10.0, h, 7.4), mid + Vector3(0, h / 2, 0), pink)
	Car.box(n, Vector3(10.1, 0.4, 7.5), mid + Vector3(0, 0.2, 0), white)
	Car.box(n, Vector3(10.4, 0.2, 7.8), mid + Vector3(0, h + 0.1, 0), white)
	Car.box(n, Vector3(9.8, 0.06, 7.2), mid + Vector3(0, h + 0.2, 0), Car.mat(Color("8f8a86"), 1.0))
	Car.box(n, Vector3(10.42, 0.05, 7.82), mid + Vector3(0, h + 0.02, 0), gold)
	var f := Node3D.new()
	f.position = Vector3(0, 0, -1.2)
	f.rotation.y = PI
	n.add_child(f)
	# Bu yüzde +x, sokaktan bakınca sağdır; kapı sağdadır.
	_window(f, "vitrin_kuafor", -1.6, 5.4, 0.55, 2.0, 0.0, 0.78, gold)
	_window(f, "vitrin_kuafor", 4.1, 1.3, 0.55, 2.0, 0.8, 1.0, gold)
	_door(f, 2.2, gold, white)
	_awning(f, -1.6, 5.8, 2.9, Color("fff7f5"), Color("e58fa0"))
	Car.box(f, Vector3(9.6, 1.15, 0.12), Vector3(0, 4.2, 0.3), white)
	Car.box(f, Vector3(9.7, 0.05, 0.16), Vector3(0, 3.64, 0.3), gold)
	Car.box(f, Vector3(9.7, 0.05, 0.16), Vector3(0, 4.78, 0.3), gold)
	bead(f, Vector3(-3.7, 4.2, 0.4), 0.48)
	bead(f, Vector3(3.7, 4.2, 0.4), 0.48)
	label(f, w, "NAZAR", Vector3(0, 4.38, 0.39), 0.0078, Color("b03558"))
	label(f, w, "BAYAN KUAFÖRÜ", Vector3(0, 3.95, 0.39), 0.0034, Color("8a6a2f"))
	Decor.spot(f, Vector2(10.5, 2.2), Vector3(0, 4.2, 0.5), Vector3.ZERO, Color(1.0, 0.7, 0.75, 0.12), true)
	var at := n.position
	for q in [Vector3(-4.1, 0, -1.9), Vector3(4.2, 0, -1.9), Vector3(2.6, 0, -1.9)]:
		_planter(w, n, q, 0.0, Color("f7f3f5") if q.x < 0 else Color("e0557c"))
		_pole(w, at + q, 0.35)
	return n

# --- İçeriler ---
static func _shell(w: World, size: Vector3, wall: Material, ground: Material, top: Material) -> void:
	w.photo = "garaj"
	w.lo = Vector3(-size.x / 2, 0, -size.z / 2)
	w.hi = Vector3(size.x / 2, size.y, size.z / 2)
	Car.box(w, Vector3(size.x, 0.1, size.z), Vector3(0, -0.05, 0), ground)
	Car.box(w, Vector3(size.x, 0.1, size.z), Vector3(0, size.y + 0.05, 0), top)
	for s in [-1, 1]:
		Car.box(w, Vector3(0.2, size.y, size.z), Vector3(s * (size.x / 2 + 0.1), size.y / 2, 0), wall)
		Car.box(w, Vector3(size.x, size.y, 0.2), Vector3(0, size.y / 2, s * (size.z / 2 + 0.1)), wall)

static func _frame(w: World, pos: Vector3, c: Color, k := 1.0) -> void:
	Car.box(w, Vector3(0.62, 0.82, 0.03) * k, pos, Car.mat(Color("3a2a1c"), 0.4))
	Car.box(w, Vector3(0.52, 0.72, 0.035) * k, pos, Car.mat(Color("f6f0e4"), 0.9))
	Decor.spot(w, Vector2(0.4, 0.5) * k, pos + Vector3(0, 0, 0.03), Vector3.ZERO, c)

static func pot(w: World, pos: Vector3, tall: float) -> void:
	var o := thing(w, "saksi_buyuk", pos, pos.x * 3, tall / 0.27)
	o.name = "saksi"

## Masa ve iki sandalye; sandalyeler x yönünde karşı karşıyadır.
const TABLE := Vector3(-2.5, 0, 0.7)
static func _table(w: World, pos: Vector3) -> void:
	thing(w, "yuvarlak_masa", pos, 0, 0.76)
	for s in [-1, 1]:
		thing(w, "sandalye", pos + Vector3(s * 0.78, 0, 0), -s * PI / 2, 1.0)

static func cafe(w: World) -> void:
	w.glow = 1.0
	var brick := w._tex("tugla", 0.5, Color("e2cdb8"))
	var wood := w._tex("ahsap", 0.7, Color("e8d2b4"), 0.55)
	var green := Car.mat(Color("234a3a"), 0.45)
	_shell(w, Vector3(10, 3.3, 7.4), w._tex("siva", 0.5, Color("ecdcc0")), w._tex("parke", 0.42, Color("e6d6c2"), 0.4), Car.mat(Color("f1e8d8"), 1.0))
	Car.box(w, Vector3(10, 3.3, 0.04), Vector3(0, 1.65, -3.68), brick)
	for s in [-1, 1]:
		Car.box(w, Vector3(0.04, 1.1, 7.4), Vector3(s * 4.98, 0.55, 0), green)
		Car.box(w, Vector3(0.06, 0.05, 7.4), Vector3(s * 4.97, 1.12, 0), wood)
	for x in [-3.4, 0.0, 3.4]:
		Car.box(w, Vector3(0.16, 0.18, 7.4), Vector3(x, 3.21, 0), wood)
	# Tezgâh, vitrin, raflar.
	Car.box(w, Vector3(5.2, 1.02, 0.7), Vector3(1.1, 0.51, -1.6), green)
	for i in 13:
		Car.box(w, Vector3(0.05, 0.92, 0.02), Vector3(-1.3 + i * 0.4, 0.5, -1.24), wood)
	Car.box(w, Vector3(5.4, 0.06, 0.85), Vector3(1.1, 1.05, -1.6), w._tex("mermer", 0.8, Color("f3efe8"), 0.2))
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.8, 0.92, 0.95, 0.12)
	glass.roughness = 0.05
	Car.box(w, Vector3(1.5, 0.42, 0.55), Vector3(-0.6, 1.3, -1.6), glass)
	Car.box(w, Vector3(1.54, 0.03, 0.59), Vector3(-0.6, 1.525, -1.6), wood)
	thing(w, "pasta_cilek", Vector3(-1.05, 1.09, -1.55), 0.4, 1.25)
	thing(w, "pasta_havuc", Vector3(-0.62, 1.09, -1.55), 1.0, 1.25)
	for i in 5:
		thing(w, "kruvasan", Vector3(-0.28 + (i % 3) * 0.17, 1.09 + (i / 3) * 0.05, -1.6 + (i % 2) * 0.16), i * 0.9, 0.9)
	thing(w, "cay_takimi", Vector3(2.7, 1.08, -1.6), 0.2, 0.75)
	thing(w, "vazo", Vector3(3.45, 1.08, -1.55), 0, 0.8)
	thing(w, "kahve_arabasi", Vector3(-3.55, 0, -2.9), 0, 1.0)
	for y in [1.75, 2.3]:
		Car.box(w, Vector3(4.4, 0.05, 0.3), Vector3(1.3, y, -3.5), wood)
		var cups := []
		for i in 12:
			cups.append(Vector3(-0.7 + i * 0.36, y + 0.08, -3.48))
		w._many(w._bx(Vector3(0.09, 0.11, 0.09)), Car.mat(Color("f3efe6") if y < 2 else Color("b5472f"), 0.35), cups)
	Decor.neon(w, "iyi ki geldin", Vector3(-3.2, 2.45, -3.6), 0.0042, Color("ff7aa0"), Vector2(3.0, 1.2))
	Decor.neon(w, "Züleyha Sare", Vector3(1.3, 2.78, -3.6), 0.0036, Color("ffb648"), Vector2(3.4, 1.0))
	for x in [-1.0, 3.5]:
		thing(w, "sarkit", Vector3(x, 2.3, -1.5), 0, 1.0)
		w._lamp(Vector3(x, 2.1, -1.2), 4.4, 0.8, Color("ffd49a"))
	_table(w, TABLE)
	_table(w, Vector3(3.3, 0, 1.0))
	thing(w, "cay_takimi", TABLE + Vector3(0, 0.76, 0), 0.6, 0.6)
	thing(w, "pasta_cilek", Vector3(3.3, 0.76, 1.0), 0, 1.0)
	w._lamp(TABLE + Vector3(0.2, 2.3, 0.9), 4.6, 1.0, Color("ffdcae"))
	w._lamp(Vector3(3.3, 2.4, 1.4), 4.0, 0.7, Color("ffdcae"))
	pot(w, Vector3(-4.5, 0, -1.7), 1.15)
	pot(w, Vector3(4.55, 0, -0.6), 1.0)
	_frame(w, Vector3(4.2, 1.9, -3.62), Color("c05a3a"))
	# Sol duvarda pencere: gündüz sokak, gece lacivert.
	var n := Node3D.new()
	n.position = Vector3(-4.97, 0, 0.8)
	n.rotation.y = PI / 2
	w.add_child(n)
	_window(n, "kapi_sokak", 0, 3.4, 0.95, 1.7, 0.1, 0.75, green)
	(n.get_child(0).material_override as StandardMaterial3D).albedo_color = Color.WHITE.lerp(Color(0.12, 0.15, 0.27), Game.night())

const CHAIR := Vector3(-1.1, 0, -1.55)
const TURN := 0.45
static func salon(w: World) -> void:
	w.glow = 0.85
	var rose := Car.mat(Color("f4d3d6"), 0.9)
	var white := Car.mat(Color("fbf6f2"), 0.4)
	var gold := Car.mat(Color("d9b25f"), 0.25, 0.85)
	_shell(w, Vector3(9.0, 3.1, 6.4), rose, w._tex("mermer", 0.45, Color("f6eee8"), 0.22), Car.mat(Color("fdfaf6"), 1.0))
	for s in [-1, 1]:
		Car.box(w, Vector3(0.04, 0.95, 6.4), Vector3(s * 4.48, 0.47, 0), white)
		Car.box(w, Vector3(0.05, 0.03, 6.4), Vector3(s * 4.47, 0.96, 0), gold)
	Car.box(w, Vector3(9, 0.95, 0.04), Vector3(0, 0.47, -3.18), white)
	Car.box(w, Vector3(9, 0.03, 0.05), Vector3(0, 0.96, -3.17), gold)
	# Üç koltuk, ışıklı yuvarlak aynalar.
	for i in 3:
		var x := -3.4 + i * 2.3
		var ring := Car.cyl(w, 0.56, 0.05, Vector3(x, 1.72, -3.14), Decor.glow(Color("fff3e2")), -1, 40)
		ring.rotation.x = PI / 2
		var mir := Car.cyl(w, 0.49, 0.03, Vector3(x, 1.72, -3.1), Car.mat(Color("b9c9d2"), 0.04, 1.0), -1, 40)
		mir.rotation.x = PI / 2
		Decor.spot(w, Vector2(2.0, 2.0), Vector3(x, 1.72, -3.13), Vector3.ZERO, Color(1.0, 0.86, 0.7, 0.35), true)
		Car.box(w, Vector3(1.5, 0.06, 0.38), Vector3(x, 0.98, -2.98), w._tex("mermer", 0.8, Color("fbf8f4"), 0.2))
		var jars := []
		for k in 5:
			jars.append(Vector3(x - 0.55 + k * 0.13, 1.08, -3.0))
		for k in 5:
			Car.cyl(w, 0.03, 0.12 + 0.03 * (k % 3), jars[k], Car.mat([Color("e58fa0"), Color("f3efe6"), Color("7fb3c8"), Color("d9b25f"), Color("9a6fb0")][(k + i) % 5], 0.2))
		w._lamp(Vector3(x, 2.3, -1.6), 3.2, 0.55, Color("fff0dc"))
	thing(w, "kuafor_koltuk", CHAIR, TURN, 1.0)
	thing(w, "kuafor_koltuk", CHAIR + Vector3(2.3, 0, 0), PI, 1.0)
	thing(w, "kuafor_koltuk", CHAIR - Vector3(2.3, 0, 0), PI, 1.0)
	# Bekleme köşesi.
	thing(w, "kanepe", Vector3(3.95, 0, 0.9), -PI / 2, 1.0, Color("f0a9b6"))
	thing(w, "yuvarlak_masa", Vector3(2.8, 0, 1.0), 0, 0.45)
	thing(w, "antoryum", Vector3(2.8, 0.45, 1.0), 0, 0.26)
	thing(w, "raf_ahsap", Vector3(4.2, 0, -1.6), -PI / 2, 1.1)
	pot(w, Vector3(-4.1, 0, -2.6), 1.1)
	pot(w, Vector3(4.1, 0, 2.6), 0.9)
	bead(w, Vector3(3.3, 2.05, -3.14), 0.42)
	bead(w, Vector3(3.3, 1.3, -3.14), 0.2)
	Decor.neon(w, "NAZAR", Vector3(0.0, 2.72, -3.12), 0.005, Color("ff5f8d"), Vector2(3.4, 1.1))
	w._lamp(Vector3(0.6, 2.6, 1.2), 6.5, 0.9, Color("fff0e2"))
