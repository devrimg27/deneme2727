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
	return [Rect2(a.x - 2.8, a.z - 6.2, 9.2, 7.0), Rect2(b.x - 5.0, b.z - 1.2, 10.0, 7.4)] + YuvaSokak.areas()

static func clears(x: float, z: float) -> bool:
	if YuvaSokak.clears(x, z):
		return true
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
	YuvaSokak.street(w)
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
	for i in 22:
		dots.append(pos + Vector3(sin(i * 2.4) * 0.46, 0.66 + 0.18 * absf(cos(i * 1.7)), cos(i * 3.1) * 0.21).rotated(Vector3.UP, turn))
	var mm := _flower()
	for i in dots.size():
		var o := MeshInstance3D.new()
		o.mesh = mm
		o.set_surface_override_material(0, Car.mat(bloom.lerp(Color.WHITE, 0.12 * (i % 4)).darkened(0.08 * (i % 3)), 0.85))
		o.set_surface_override_material(1, Car.mat(Color("d9a62a"), 0.9))
		p.add_child(o)
		o.position = dots[i]
		o.rotation = Vector3(0.9 * cos(i * 3.1), i * 1.9, -0.9 * sin(i * 2.4))
		o.scale = Vector3.ONE * (0.8 + 0.12 * (i % 4))

## Beş yapraklı küçük çiçek: yapraklar iki yüzlü, uçları hafif kalkık.
static func _flower() -> ArrayMesh:
	var out := ArrayMesh.new()
	for part in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ring := func(a: Vector3, b: Vector3, c: Vector3) -> void:
			for q in [a, b, c, a, c, b]:
				st.add_vertex(q)
		if part == 0:
			for i in 5:
				var t := i * TAU / 5
				var e := func(r: float, y: float, da: float) -> Vector3: return Vector3(cos(t + da) * r, y, sin(t + da) * r)
				ring.call(Vector3.ZERO, e.call(0.032, 0.012, -0.52), e.call(0.052, 0.02, -0.22))
				ring.call(Vector3.ZERO, e.call(0.052, 0.02, -0.22), e.call(0.052, 0.02, 0.22))
				ring.call(Vector3.ZERO, e.call(0.052, 0.02, 0.22), e.call(0.032, 0.012, 0.52))
		else:
			for i in 6:
				ring.call(Vector3(0, 0.016, 0), Vector3(cos(i * TAU / 6) * 0.012, 0.007, sin(i * TAU / 6) * 0.012), Vector3(cos((i + 1) * TAU / 6) * 0.012, 0.007, sin((i + 1) * TAU / 6) * 0.012))
		st.generate_normals()
		st.index() # ötekilerle tek gövdede birleşebilsin
		st.commit(out)
	return out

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
	_awning(f, -0.75, 3.7, 2.86, Color("cfc6b4"), Color("2c5c46"))
	_awning(f, 4.4, 3.8, 2.86, Color("cfc6b4"), Color("2c5c46"))
	Car.box(f, Vector3(6.4, 0.86, 0.14), Vector3(1.8, 4.02, 0.3), wood)
	label(f, w, "Züleyha Sare Kafe", Vector3(1.8, 4.06, 0.39), 0.0072, Color("fff4dc"))
	Decor.spot(f, Vector2(7.6, 1.8), Vector3(1.8, 4.0, 0.5), Vector3.ZERO, Color(1.0, 0.75, 0.4, 0.16), true)
	# Batı yüzü: caddeye bakan vitrin.
	var s := Node3D.new()
	s.position = Vector3(x0, 0, mid.z)
	s.rotation.y = -PI / 2
	n.add_child(s)
	_window(s, "vitrin_kafe", 0, 4.8, 0.6, 1.9, 0.2, 0.86, green)
	_awning(s, 0, 5.2, 2.86, Color("cfc6b4"), Color("2c5c46"))
	Car.box(s, Vector3(5.2, 0.8, 0.14), Vector3(0, 4.02, 0.3), wood)
	label(s, w, "Züleyha Sare Kafe", Vector3(0, 4.06, 0.39), 0.006, Color("fff4dc"))
	# Teras: ahşap zemin, masalar, şemsiyeler, ışık dizisi.
	Car.box(n, Vector3(9.2, 0.05, 4.2), Vector3(1.8, 0.02, 3.1), w._tex("ahsap", 1.4, Color("83796c"), 0.9))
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
## Masanın yeri; sandalyeler x yönünde karşı karşıyadır (tools/make_mekan.py ile aynı).
const TABLE := Vector3(-2.5, 0, 0.7)

static func cafe(w: World) -> void:
	Ic.build(w, "kafe")
	Ic.glass(w, Vector3(1.58, 0.4, 0.012), Vector3(-0.62, 1.3, -1.29), 0.09)
	Decor.neon(w, "iyi ki geldin", Vector3(-3.55, 2.45, -3.62), 0.0042, Color("ff7aa0"), Vector2(3.0, 1.2))
	Decor.neon(w, "Züleyha Sare", Vector3(1.3, 2.82, -3.62), 0.0036, Color("ffb648"), Vector2(3.4, 1.0))
	# Sol duvarda pencere: gündüz sokak, gece lacivert.
	var n := Node3D.new()
	n.position = Vector3(-4.97, 0, 0.8)
	n.rotation.y = PI / 2
	w.add_child(n)
	_window(n, "kapi_sokak", 0, 3.4, 0.95, 1.7, 0.1, 0.75, Car.mat(Color("234a3a"), 0.45))
	(n.get_child(0).material_override as StandardMaterial3D).albedo_color = Color(1.5, 1.5, 1.5).lerp(Color(0.12, 0.15, 0.27), Game.night())

const CHAIR := Vector3(-1.1, 0, -1.55)
const TURN := 0.45
static func salon(w: World) -> void:
	Ic.build(w, "kuafor")
	bead(w, Vector3(3.85, 2.3, -3.14), 0.3)
	Decor.neon(w, "NAZAR", Vector3(0.0, 2.68, -3.12), 0.005, Color("ff5f8d"), Vector2(3.4, 1.1))
