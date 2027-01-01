class_name YuvaSokak
## Sahildeki düğün salonu ile evlenince oturulan ev: sokaktaki yapıları.

const HALL := Vector3(0, 0, 68.6) # yapının ortası; yüzü denize, güneye bakar
const HOME := Vector3(-48, 0, 67.6)
const HALL_W := 18.0
const HALL_D := 10.4

static func door(id: String) -> Vector3:
	return HALL + Vector3(0, 0, HALL_D / 2 + 1.5) if id == "dugun" else HOME + Vector3(0.9, 0, 6.3)

## Yapıların kapladığı alan.
static func areas() -> Array:
	return [Rect2(HALL.x - HALL_W / 2, HALL.z - HALL_D / 2, HALL_W, HALL_D), Rect2(HOME.x - 5.6, HOME.z - 4.1, 11.2, 8.2)]

## Burada artık çay bahçesi masası ve ağaç yoktur.
static func clears(x: float, z: float) -> bool:
	return Rect2(-62, 62.6, 27, 12.0).has_point(Vector2(x, z)) or Rect2(-10.6, 62.6, 21.2, 12.0).has_point(Vector2(x, z)) or absf(x) < 6.0 and z > 75.0 and z < 78.05 and absf(x - 4.6) > 0.3 or absf(x + 47.1) < 1.0 and absf(z - 75.4) < 0.3

static func street(w: World) -> void:
	_hall(w)
	_home(w)

static func _at(w: World, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = p + Vector3(0, World.KERB, 0)
	w.add_child(n)
	return n

## Üstü yuvarlak pencere başlığı: çerçeveyle aynı düzlemde yarım halka.
static func _arch(n: Node3D, x: float, y: float, r: float, m: Material) -> void:
	for i in 14:
		var p := Vector2.from_angle(i * PI / 14) * Vector2(r, r * 0.62)
		var q := Vector2.from_angle((i + 1) * PI / 14) * Vector2(r, r * 0.62)
		Car.box(n, Vector3(0.14, p.distance_to(q) + 0.05, 0.16), Vector3(x + (p.x + q.x) / 2, y + (p.y + q.y) / 2, 0.06), m).rotation.z = (q - p).angle() - PI / 2

static func _hall(w: World) -> void:
	var n := _at(w, HALL)
	var wall := w._tex("siva", 0.4, Color("f4ebdd"))
	var white := Car.mat(Color("fbf8f1"), 0.55)
	var gold := Car.mat(Color("d3a954"), 0.3, 0.85)
	var stone := w._tex("mermer", 0.5, Color("e9e2d6"), 0.5)
	var h := 6.4
	var hx := HALL_W / 2
	var hz := HALL_D / 2
	Car.box(n, Vector3(HALL_W, h, HALL_D), Vector3(0, h / 2, 0), wall)
	Car.box(n, Vector3(HALL_W + 0.16, 0.7, HALL_D + 0.16), Vector3(0, 0.35, 0), stone)
	Car.box(n, Vector3(HALL_W + 0.9, 0.3, HALL_D + 0.9), Vector3(0, h + 0.05, 0), white)
	Car.box(n, Vector3(HALL_W + 0.92, 0.05, HALL_D + 0.92), Vector3(0, h - 0.06, 0), gold)
	Car.box(n, Vector3(HALL_W + 0.3, 0.75, HALL_D + 0.3), Vector3(0, h + 0.5, 0), white)
	Car.box(n, Vector3(HALL_W - 0.4, 0.06, HALL_D - 0.4), Vector3(0, h + 0.9, 0), Car.mat(Color("8f8a80"), 1.0))
	# Deniz yüzü: girinti, sütunlar, üç kemerli cam ve kapı.
	var f := Node3D.new()
	f.position = Vector3(0, 0, hz)
	n.add_child(f)
	for s in [-1, 1]:
		for q in [[3.15, 2.3, 0.02, 0.3], [6.65, 2.6, 0.02, 0.32]]:
			var x: float = s * q[0]
			var u := 0.02 if s < 0 else 0.68
			Venue._window(f, "vitrin_dugun", x, q[1], 0.95, 2.9, u + (0.0 if q[0] > 5 else 0.0), u + q[3], gold)
			_arch(f, x, 3.95, q[1] / 2 + 0.06, white)
			Car.box(f, Vector3(q[1] + 0.5, 0.14, 0.3), Vector3(x, 0.84, 0.1), white)
		for x in [1.72, 4.95, 8.55]:
			Car.cyl(f, 0.2, 5.1, Vector3(s * x, 3.05, 0.42), white, 0.17, 18)
			Car.cyl(f, 0.3, 0.5, Vector3(s * x, 0.3, 0.42), stone, 0.26, 18)
			Car.cyl(f, 0.19, 0.28, Vector3(s * x, 5.66, 0.42), gold, 0.3, 18)
			Venue._pole(w, n.position + Vector3(s * x, 0, hz + 0.42), 0.3)
	Car.box(f, Vector3(HALL_W + 0.1, 0.34, 1.0), Vector3(0, 5.97, 0.35), white)
	# Kapı: iki kanat, üstünde yarım ay cam.
	Car.box(f, Vector3(2.5, 3.3, 0.16), Vector3(0, 1.65, 0.02), white)
	for s in [-1, 1]:
		Car.box(f, Vector3(1.02, 2.8, 0.1), Vector3(s * 0.55, 1.42, 0.08), Car.mat(Color("5a3420"), 0.35))
		Car.box(f, Vector3(0.66, 1.75, 0.03), Vector3(s * 0.55, 1.68, 0.14), Decor.glow(Color("ffdca6")))
		for y in [1.1, 1.68, 2.26]:
			Car.box(f, Vector3(0.68, 0.035, 0.04), Vector3(s * 0.55, y, 0.15), gold)
		Car.cyl(f, 0.022, 0.75, Vector3(s * 0.12, 1.35, 0.2), gold)
	_arch(f, 0, 3.25, 1.3, gold)
	# Basamaklar ve saçak.
	for i in 2:
		Car.box(f, Vector3(4.4 - i * 0.5, 0.09, 1.5 - i * 0.45), Vector3(0, 0.045 + i * 0.09, 0.75 - i * 0.22), stone)
	Car.box(f, Vector3(1.9, 0.012, 2.9), Vector3(0, 0.02, 2.6), Car.mat(Color("5e0d16"), 1.0))
	Car.box(f, Vector3(1.9, 0.012, 1.1), Vector3(0, 0.19, 0.55), Car.mat(Color("5e0d16"), 1.0))
	Venue.label(f, w, "SAHİL DÜĞÜN SALONU", Vector3(0, 6.95, 0.28), 0.0098, Color("7d5212"))
	Decor.spot(f, Vector2(16.0, 2.6), Vector3(0, 6.9, 0.6), Vector3.ZERO, Color(1.0, 0.76, 0.42, 0.16), true)
	# Yan yüzler: kör kemerler.
	for s in [-1, 1]:
		var k := Node3D.new()
		k.position = Vector3(s * hx, 0, 0)
		k.rotation.y = s * PI / 2
		n.add_child(k)
		for x in [-3.1, 0.0, 3.1]:
			Venue._window(k, "vitrin_dugun", x, 1.9, 0.95, 2.9, 0.1, 0.34, gold)
			_arch(k, x, 3.95, 1.0, white)
	var b := Node3D.new()
	b.position = Vector3(0, 0, -hz)
	b.rotation.y = PI
	n.add_child(b)
	for x in [-6.6, -3.3, 0.0, 3.3, 6.6]:
		Venue._window(b, "vitrin_dugun", x, 1.9, 0.95, 2.9, 0.4, 0.64, gold)
		_arch(b, x, 3.95, 1.0, white)
	# Kapının iki yanında çiçekli saksı, ışık dizileri.
	var at := n.position
	for q in [Vector3(-2.5, 0, hz + 1.3), Vector3(2.5, 0, hz + 1.3), Vector3(-6.65, 0, hz + 1.1), Vector3(6.65, 0, hz + 1.1)]:
		Venue._planter(w, n, q, 0.0, Color("f6eef2") if absf(q.x) < 3 else Color("e7a3b8"))
		Venue._pole(w, at + q, 0.4)
	var pts := []
	for s in [-1, 1]:
		Car.cyl(n, 0.04, 3.2, Vector3(s * 4.6, 1.6, hz + 4.0), gold)
		Venue._pole(w, at + Vector3(s * 4.6, 0, hz + 4.0), 0.12)
		for i in 9:
			var t := i / 8.0
			pts.append(at + Vector3(s * 4.6 + 0.02 * s, 3.15, hz + 4.0).lerp(Vector3(s * 1.72, 5.4, hz + 0.6), t) - Vector3(0, 0.55 * sin(t * PI), 0))
	for i in 13:
		var t := i / 12.0
		pts.append(at + Vector3(lerpf(-4.6, 4.6, t), 3.15 - 0.6 * sin(t * PI), hz + 4.0))
	w._many(w._bx(Vector3(0.08, 0.11, 0.08)), Decor.glow(Color("ffdf9a")), pts)
	Venue._pack(n)

static func _home(w: World) -> void:
	var n := _at(w, HOME)
	var wall := w._tex("siva", 0.4, Color("f2e6d2"))
	var base := w._tex("tugla", 0.55, Color("c9b8a4"))
	var white := Car.mat(Color("f7f3ea"), 0.6)
	var green := Car.mat(Color("3f6650"), 0.5)
	var wood := w._tex("ahsap", 0.8, Color("b98a5e"), 0.6)
	var roof := w._tex("kiremit", 0.45, Color("d98a66"), 0.9)
	var iron := Car.mat(Color("2b3034"), 0.5, 0.6)
	var hx := 5.5
	var hz := 4.0
	var h := 5.7
	Car.box(n, Vector3(hx * 2, h, hz * 2), Vector3(0, h / 2, 0), wall)
	Car.box(n, Vector3(hx * 2 + 0.12, 0.75, hz * 2 + 0.12), Vector3(0, 0.375, 0), base)
	Car.box(n, Vector3(hx * 2 + 0.08, 0.16, hz * 2 + 0.08), Vector3(0, 2.95, 0), white)
	# Kırma çatı.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ex := hx + 0.65
	var ez := hz + 0.65
	var a := Vector3(-ex, h, ez)
	var b := Vector3(ex, h, ez)
	var c := Vector3(ex, h, -ez)
	var d := Vector3(-ex, h, -ez)
	var r0 := Vector3(-ex + ez, h + 2.1, 0)
	var r1 := Vector3(ex - ez, h + 2.1, 0)
	for q in [[a, r0, r1], [a, r1, b], [c, r1, r0], [c, r0, d], [b, r1, c], [d, r0, a]]:
		for p in q:
			st.add_vertex(p)
	st.generate_normals()
	st.index() # ötekilerle tek gövdede birleşebilsin
	var tile := MeshInstance3D.new()
	tile.mesh = st.commit()
	tile.material_override = roof
	n.add_child(tile)
	Car.box(n, Vector3(ex * 2, 0.16, ez * 2), Vector3(0, h - 0.02, 0), white)
	Car.box(n, Vector3((ex - ez) * 2 + 0.3, 0.14, 0.3), Vector3(0, h + 2.1, 0), roof)
	Car.box(n, Vector3(0.75, 1.7, 0.6), Vector3(-2.2, h + 1.7, -1.3), base)
	Car.box(n, Vector3(0.9, 0.12, 0.75), Vector3(-2.2, h + 2.6, -1.3), white)
	# Denize bakan yüz: kapı, pencereler, balkon.
	var f := Node3D.new()
	f.position = Vector3(0, 0, hz)
	n.add_child(f)
	for q in [[-3.1, 1.0, 2.5, 1.5], [3.9, 1.0, 1.5, 1.5], [-3.5, 3.75, 1.5, 1.4], [3.9, 3.75, 1.5, 1.4]]:
		_shutters(f, q[0], q[1], q[2], q[3], green, white)
	Venue._window(f, "pencere_ev", 0.9, 2.2, 3.2, 2.0, 0.0, 1.0, white)
	Car.box(f, Vector3(1.24, 2.34, 0.1), Vector3(0.9, 1.17, 0.03), white)
	Car.box(f, Vector3(1.0, 2.16, 0.08), Vector3(0.9, 1.08, 0.07), green)
	for y in [0.55, 1.15]:
		Car.box(f, Vector3(0.7, 0.42, 0.03), Vector3(0.9, y, 0.12), Car.mat(Color("375a46"), 0.5))
	Car.box(f, Vector3(0.66, 0.5, 0.03), Vector3(0.9, 1.76, 0.12), Decor.glow(Color("ffe2b0")))
	Car.cyl(f, 0.03, 0.05, Vector3(1.28, 1.08, 0.14), Car.mat(Color("d8b45a"), 0.25, 0.9)).rotation.x = PI / 2
	Venue.bead(f, Vector3(0.9, 2.58, 0.06), 0.13)
	Car.box(f, Vector3(0.3, 0.2, 0.02), Vector3(1.85, 1.75, 0.03), Car.mat(Color("23467e"), 0.4))
	Venue.label(f, w, "28", Vector3(1.85, 1.76, 0.05), 0.0016, Color("ffffff"))
	for i in 2:
		Car.box(f, Vector3(1.9 - i * 0.3, 0.08, 1.0 - i * 0.4), Vector3(0.9, 0.04 + i * 0.08, 0.5 - i * 0.2), base)
	# Balkon.
	Car.box(f, Vector3(4.4, 0.16, 1.35), Vector3(0.9, 3.02, 0.68), white)
	Car.box(f, Vector3(4.4, 0.05, 0.05), Vector3(0.9, 4.02, 1.3), wood)
	for s in [-1, 1]:
		Car.box(f, Vector3(0.05, 0.05, 1.3), Vector3(0.9 + s * 2.17, 4.02, 0.66), wood)
		Car.box(f, Vector3(0.14, 2.95, 0.14), Vector3(0.9 + s * 2.05, 1.48, 1.22), white)
		Venue._pole(w, n.position + Vector3(0.9 + s * 2.05, 0, hz + 1.22), 0.12)
		for i in 5:
			Car.box(f, Vector3(0.025, 0.95, 0.025), Vector3(0.9 + s * 2.17, 3.55, 0.15 + i * 0.25), iron)
	for i in 23:
		Car.box(f, Vector3(0.025, 0.95, 0.025), Vector3(0.9 - 2.1 + i * 0.191, 3.55, 1.3), iron)
	for x in [-0.4, 2.2]:
		Venue._planter(w, f, Vector3(x, 2.98, 1.02), 0.0, Color("e0456b"))
	# Yan ve arka pencereler.
	for s in [-1, 1]:
		var k := Node3D.new()
		k.position = Vector3(s * hx, 0, 0)
		k.rotation.y = s * PI / 2
		n.add_child(k)
		for q in [[-2.0, 1.0], [1.8, 1.0], [-2.0, 3.75], [1.8, 3.75]]:
			_shutters(k, q[0], q[1], 1.3, 1.4, green, white)
	var k2 := Node3D.new()
	k2.position = Vector3(0, 0, -hz)
	k2.rotation.y = PI
	n.add_child(k2)
	for q in [[-3.4, 1.0], [0.0, 1.0], [3.4, 1.0], [-3.4, 3.75], [0.0, 3.75], [3.4, 3.75]]:
		_shutters(k2, q[0], q[1], 1.3, 1.4, green, white)
	# Bahçe: çit, kapı, taş yol, saksılar, posta kutusu.
	Car.box(n, Vector3(1.3, 0.02, 3.0), Vector3(0.9, 0.01, hz + 2.3), w._tex("beton", 0.6, Color("cfc6b6")))
	var rail := []
	for q in [[-7.4, 0.1, hz + 3.1], [1.75, 7.4, hz + 3.1]]:
		var wide: float = q[1] - q[0]
		for y in [0.35, 0.75]:
			Car.box(n, Vector3(wide, 0.06, 0.04), Vector3((q[0] + q[1]) / 2, y, q[2]), white)
		for i in int(wide / 0.17) + 1:
			rail.append(n.position + Vector3(q[0] + i * 0.17, 0.5, q[2] + 0.035))
		for x in range(0, int(wide / 0.7) + 1):
			Venue._pole(w, n.position + Vector3(minf(q[0] + x * 0.7, q[1]), 0, q[2]), 0.36)
	w._many(w._bx(Vector3(0.09, 0.98, 0.025)), white, rail)
	Car.box(n, Vector3(0.07, 1.1, 0.07), Vector3(2.1, 0.55, hz + 3.35), wood)
	Car.box(n, Vector3(0.26, 0.24, 0.4), Vector3(2.1, 1.2, hz + 3.35), Car.mat(Color("b8382e"), 0.4))
	for q in [Vector3(-1.1, 0, hz + 0.6), Vector3(-3.1, 0, hz + 0.6), Vector3(4.1, 0, hz + 0.6), Vector3(-5.2, 0, hz + 2.6)]:
		Venue._planter(w, n, q, 0.0, [Color("e0456b"), Color("f2b23a"), Color("f6eef2"), Color("b56ad0")][absi(int(q.x)) % 4])
		Venue._pole(w, n.position + q, 0.4)
	Venue._pack(n)

static func _shutters(f: Node3D, x: float, y: float, wide: float, high: float, c: Material, white: Material) -> void:
	Venue._window(f, "pencere_ev", x, wide, y, high, 0.0, 1.0, white)
	Car.box(f, Vector3(wide + 0.3, 0.09, 0.26), Vector3(x, y - 0.08, 0.1), white)
	for s in [-1, 1]:
		var px: float = x + s * (wide / 2 + 0.3)
		Car.box(f, Vector3(0.44, high + 0.1, 0.06), Vector3(px, y + high / 2, 0.05), c)
		for i in 7:
			Car.box(f, Vector3(0.36, 0.05, 0.03), Vector3(px, y + 0.12 + i * (high - 0.2) / 6.5, 0.09), c).rotation.x = 0.5
