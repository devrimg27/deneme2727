class_name World
extends Node3D
## Garaj ve sokak sahneleri. Kameraya ters düşen garaj duvarları gizlenir.

var walls := []

## Fotoğraf ortamı: görüntü jpg, ışık ve yansıma hdr.
var photo := ""
var city: City

func _photo(id: String, height := 1.6, radius := 30.0, gain := 1.0) -> void:
	photo = id
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/photo.gdshader")
	m.set_shader_parameter("photo", load("res://env/%s.jpg" % id))
	m.set_shader_parameter("height", height)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("gain", gain)
	var s := SphereMesh.new()
	s.radius = 60
	s.height = 120
	var i := MeshInstance3D.new()
	i.mesh = s
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)

func garage() -> World:
	_photo("garaj", 1.7, 22.0)
	var by := {}
	for w in [["back", Vector3(0, 0, -5.5), Vector3(0, 0, 1)], ["left", Vector3(-5.5, 0, 0), Vector3(1, 0, 0)],
			["right", Vector3(5.5, 0, 0), Vector3(-1, 0, 0)], ["corner", Vector3(5, 0, -5), Vector3(-1, 0, 1).normalized()]]:
		var n := Node3D.new()
		n.position = w[1]
		add_child(n)
		by[w[0]] = n
		walls.append([n, w[2]])
	var props: Node3D = load("res://models/garaj.glb").instantiate()
	add_child(props)
	for m in props.get_children():
		# Duvara asılı olanlar fotoğrafın önünde havada kalıyordu.
		if String(m.name) in ["back_5", "back_7", "left_11", "left_12", "right_9", "right_10"]:
			m.queue_free()
			continue
		for k in m.mesh.get_surface_count():
			var mt: Material = m.mesh.surface_get_material(k)
			if mt is BaseMaterial3D:
				mt.metallic = minf(mt.metallic, 0.3)
				mt.albedo_color = Color(1.7, 1.7, 1.7) * mt.albedo_color
		m.reparent(by[String(m.name).get_slice("_", 0)])
	return self

const T := 14.0
const KIT := {"a": "building-small-a", "b": "building-small-b", "c": "building-small-c", "d": "building-small-d", "G": "building-garage",
	"T": "grass-trees", "t": "grass-trees-tall", "g": "grass", "F": "pavement-fountain", "P": "pavement", "S": "pavement", "D": "pavement"}
const TOWN := [
	"tttTtttTttttt",
	"tTcbcTbcbcTtT",
	"Tb#########cT",
	"tc#abaPcda#bt",
	"Td#cTTGTTb#cT",
	"tb#########dt",
	"Ta#dab#cda#aT",
	"tc#TgF#PTb#ct",
	"Tb#########bT",
	"td#aSc#bad#dt",
	"Ta#TgT#Dgc#aT",
	"tT#########Tt",
	"PPPP#PPP#PPPP",
	"P###########P",
	"PPPPPPPPPPPPP",
]
const GARAGE := Vector2(6, 4)
const STATION := Vector2(4, 9)
const DEPOT := Vector2(7, 10)
## Satıcıların yerleri: sütun, satır, yön (0: doğu batı, 1: kuzey güney), yolun yanı, adres.
const PARK := [[4, 2, 0, -1, "Fırın Sokak"], [8, 2, 0, 1, "Çarşı Caddesi"], [10, 3, 1, 1, "Bağ Sokak"], [2, 4, 1, -1, "Dere Sokak"],
	[10, 7, 1, -1, "Okul Caddesi"], [8, 8, 0, 1, "Pazar Yolu"], [2, 9, 1, -1, "Değirmen Sokak"], [10, 10, 1, 1, "Sanayi Sokak"],
	[5, 11, 0, 1, "İskele Sokak"], [6, 7, 1, 1, "Çeşme Meydanı"], [3, 13, 0, 1, "Sahil Yolu"], [4, 5, 0, -1, "Park Karşısı"]]
var tiles := {}
## Karo -> [ızgara, dönüş]. Zemin yüksekliği ve duvarlar buradan okunur.
var cells := {}
var solids: Array[Rect2] = []
var posts: Array[Vector2] = []

func _tile(id: String, x: float, z: float, turn := 0) -> void:
	if not tiles.has(id):
		tiles[id] = []
	# Asfalt y=0. Kaldırım gerçek boyda (17 cm) kalsın diye yol parçası dikeyde basık, diğerleri biraz gömülü.
	var road := id.begins_with("road")
	if not cells.has(id):
		cells[id] = String(TownGrid.G[id]).to_ascii_buffer()
	cells[Vector2i(roundi(x / T) + 6, roundi(z / T) + 7)] = [cells[id], turn]
	tiles[id].append(Transform3D(Basis(Vector3.UP, turn * PI / 2).scaled(Vector3(T, T * (0.25 if road else 1.0), T)), Vector3(x, 0.0 if road else -0.525, z)))

## Aynı parçaları tek çizimde toplar.
func _flush() -> void:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://scripts/town.gdshader")
	for q in [["colors", "sehir/Textures/colormap.png"], ["asphalt", "doku/asfalt.jpg"], ["brick", "doku/tugla.jpg"], ["plaster", "doku/siva.jpg"], ["grass", "doku/cim.jpg"], ["concrete", "doku/beton.jpg"]]:
		skin.set_shader_parameter(q[0], load("res://models/" + q[1]))
	for id in tiles:
		var src: Node = load("res://models/sehir/%s.glb" % id).instantiate()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = src.find_children("*", "MeshInstance3D", true, false)[0].mesh
		src.free()
		mm.instance_count = tiles[id].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, tiles[id][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = skin
		if id.begins_with("building"):
			n.material_override = skin.duplicate()
			n.material_override.set_shader_parameter("house", 1.0)
		add_child(n)
	tiles.clear()

func town_pos(col: float, row: float) -> Vector3:
	return Vector3(col - 6, 0, row - 7) * T

func _road(col: int, row: int) -> bool:
	return row >= 0 and row < TOWN.size() and col >= 0 and col < TOWN[row].length() and TOWN[row][col] == "#"

func is_road(c: Vector2i) -> bool:
	return _road(c.x, c.y)

func inside(p: Vector3) -> bool:
	return absf(p.x) < 6.5 * T - 1 and absf(p.z) < 7.5 * T - 1

## Izgaradaki değer: 0 asfalt, 1 kaldırım ya da çim, 2 engel.
func _val(p: Vector3) -> int:
	var x := p.x / T + 6.5
	var z := p.z / T + 7.5
	var c := Vector2i(floori(x), floori(z))
	if not cells.has(c):
		return 1
	x -= c.x + 0.5
	z -= c.y + 0.5
	var q: Array = cells[c]
	var u := x
	var v := z
	match q[1]:
		1:
			u = -z
			v = x
		2:
			u = -x
			v = -z
		3:
			u = z
			v = -x
	const N := TownGrid.N
	return q[0][clampi(int((v + 0.5) * N), 0, N - 1) * N + clampi(int((u + 0.5) * N), 0, N - 1)] - 48

const KERB := 0.175

## Zemin yüksekliği; bordür kenarı yumuşak bir rampa gibidir.
func ground(p: Vector3) -> float:
	var h := 0
	for d in [Vector3(0.1, 0, 0.1), Vector3(-0.1, 0, 0.1), Vector3(0.1, 0, -0.1), Vector3(-0.1, 0, -0.1)]:
		h += mini(_val(p + d), 1)
	return h * KERB / 4

func blocked(p: Vector3, r := 0.0) -> bool:
	if _val(p) == 2:
		return true
	if r > 0:
		for d in [Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]:
			if _val(p + d) == 2:
				return true
	var q := Vector2(p.x, p.z)
	for s in solids:
		if s.grow(r).has_point(q):
			return true
	for l in posts:
		if l.distance_squared_to(q) < (0.12 + r) * (0.12 + r):
			return true
	return false

func _solid(n: Node3D, size: Vector3, pos: Vector3) -> void:
	var b: AABB = n.transform * AABB(pos - size / 2, size)
	solids.append(Rect2(b.position.x, b.position.z, b.size.x, b.size.z))

func _road_near(p: Vector3) -> Vector2i:
	var best := Vector2i.ZERO
	var bd := INF
	for row in TOWN.size():
		for col in TOWN[row].length():
			var d := town_pos(col, row).distance_squared_to(p)
			if d < bd and _road(col, row):
				bd = d
				best = Vector2i(col, row)
	return best

## Sokaklardan geçen en kısa yol.
func route(a: Vector3, b: Vector3) -> Array:
	var from := _road_near(a)
	var to := _road_near(b)
	var prev := {to: to}
	var todo := [to]
	while not todo.is_empty() and not prev.has(from):
		var c: Vector2i = todo.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if is_road(c + d) and not prev.has(c + d):
				prev[c + d] = c
				todo.append(c + d)
	var out := [a]
	var at := from
	while prev.has(at) and at != to:
		out.append(town_pos(at.x, at.y))
		at = prev[at]
	return out + [town_pos(to.x, to.y), b]

## Mahalle.
func town() -> World:
	var dirs := [Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1)]
	for row in TOWN.size():
		for col in TOWN[row].length():
			var p := town_pos(col, row)
			var k: String = TOWN[row][col]
			var open := []
			for i in 4:
				if _road(col + dirs[i].x, row + dirs[i].y):
					open.append(i)
			if k != "#":
				# Binanın kapısı (+z) komşu yola baksın.
				var turn := 0
				if k in "abcdG" and not 3 in open and not open.is_empty():
					turn = open[0] + 1
				_tile(KIT[k], p.x, p.z, turn % 4)
				continue
			var id := "road-intersection"
			var base := [0, 1, 2, 3]
			if open.size() == 3:
				id = "road-split"
				base = [0, 2, 3]
			elif open.size() == 1:
				id = "road-straight"
				base = [1, 3]
				open = [open[0] % 2, open[0] % 2 + 2]
			elif open.size() == 2 and (open[0] + open[1]) % 2 == 0:
				id = "road-straight"
				base = [1, 3]
				if (col + row) % 2:
					_lamp(p, open[0])
			elif open.size() == 2:
				id = "road-corner"
				base = [2, 3]
			for t in 4:
				var q := base.map(func(x): return (x + t) % 4)
				q.sort()
				if q == open:
					_tile(id, p.x, p.z, t)
					break
	_flush()
	Car.box(self, Vector3(700, 0.1, 400), Vector3(0, -0.6, -95), Car.mat(Color("67803f"), 1.0))
	Car.box(self, Vector3(700, 0.1, 300), Vector3(0, -1.4, 254), Car.mat(Color("2c6f8c"), 0.12, 0.2))
	for i in 9:
		_boat(Vector3(-60 + i * 33 % 130, -1.3, 116 + i * 17 % 50), i)
	_station(town_pos(STATION.x, STATION.y))
	_storage(town_pos(DEPOT.x, DEPOT.y))
	city = City.new().setup(self)
	add_child(city)
	return self

func _text(p: Node3D, t: String, pos: Vector3, px: float, c := Color.WHITE) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = preload("res://fonts/Baloo2.ttf")
	l.font_size = 96
	l.pixel_size = px
	l.outline_size = 0
	l.modulate = c
	l.position = pos
	p.add_child(l)
	return l

## Benzinlik: sundurma, iki pompa ve büfe. Yola (-z) bakar.
func _station(pos: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos + Vector3(0, 0.3, 0)
	n.rotation.y = PI
	add_child(n)
	var white := Car.mat(Color("e8e6df"), 0.5)
	var red := Car.mat(Color("b8321f"), 0.45)
	Car.box(n, Vector3(10.5, 0.7, 6.5), Vector3(0, 4.6, 1.6), white)
	Car.box(n, Vector3(10.6, 0.35, 6.6), Vector3(0, 4.6, 1.6), red)
	_text(n, "PETROL 27", Vector3(0, 4.62, 4.92), 0.008)
	for x in [-3.2, 3.2]:
		Car.cyl(n, 0.16, 4.3, Vector3(x, 2.1, 1.6), white)
		_solid(n, Vector3(1.4, 1, 3.2), Vector3(x, 0.1, 1.6))
		Car.box(n, Vector3(1.4, 0.2, 3.2), Vector3(x, 0.1, 1.6), Car.mat(Color("8f9190")))
		Car.box(n, Vector3(0.8, 1.7, 0.6), Vector3(x, 1.0, 2.5), red)
		Car.box(n, Vector3(0.6, 0.5, 0.64), Vector3(x, 1.45, 2.5), Car.mat(Color("1a2226"), 0.1, 0.4))
	_solid(n, Vector3(9, 3.2, 3.6), Vector3(0, 1.6, -4.6))
	Car.box(n, Vector3(9, 3.2, 3.6), Vector3(0, 1.6, -4.6), white)
	Car.box(n, Vector3(6.5, 1.8, 0.1), Vector3(0, 1.4, -2.78), Car.mat(Color("22323a"), 0.06, 0.5))
	_text(n, "MARKET", Vector3(0, 2.75, -2.76), 0.006, Color("b8321f"))

func _shutter(p: Node3D, pos: Vector3, w: float, h: float) -> MeshInstance3D:
	var d := Car.box(p, Vector3(w, h, 0.08), pos, Car.mat(Color("b5531f"), 0.5, 0.35))
	for i in int(h / 0.28):
		Car.box(d, Vector3(w, 0.05, 0.04), Vector3(0, -h / 2 + 0.2 + i * 0.28, 0.05), Car.mat(Color("8f3f16"), 0.5, 0.35))
	return d

## Haritadaki mezat deposu.
func _storage(pos: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos + Vector3(0, 0.3, 0)
	n.rotation.y = -PI / 2
	add_child(n)
	_solid(n, Vector3(13, 4, 7), Vector3(0, 2, -3))
	Car.box(n, Vector3(13, 4, 7), Vector3(0, 2, -3), Car.mat(Color("a9a396"), 0.9))
	Car.box(n, Vector3(13.4, 0.4, 7.6), Vector3(0, 4.1, -3), Car.mat(Color("4d5456"), 0.6, 0.4))
	for i in 4:
		_shutter(n, Vector3(-4.8 + i * 3.2, 1.4, 0.55), 2.7, 2.8)
	_text(n, "DEPO MEZADI", Vector3(0, 3.4, 0.6), 0.008, Color("17262b"))

var units := []

## Mezat günü içerisi: yan yana depolar, her birinin kepengi ayrı açılır.
func depot(lots: Array) -> World:
	_photo("depo", 1.7, 34.0)
	var floor_m := Car.mat(Color("d8d4cc"), 0.8)
	floor_m.albedo_texture = load("res://models/doku/beton.jpg")
	floor_m.uv1_triplanar = true
	floor_m.uv1_scale = Vector3.ONE * 0.3
	Car.box(self, Vector3(70, 0.1, 30), Vector3(12, -0.06, 3), floor_m)
	var wall := Car.mat(Color("c2bbab"), 0.95)
	wall.albedo_texture = load("res://models/doku/siva.jpg")
	wall.uv1_triplanar = true
	wall.uv1_scale = Vector3.ONE * 0.4
	var dark := Car.mat(Color("8d877c"), 1.0)
	for i in lots.size():
		var l: Dictionary = lots[i]
		var u := Node3D.new()
		u.position.x = i * 5.0
		add_child(u)
		Car.box(u, Vector3(0.5, 4.2, 7), Vector3(-2.5, 2.1, -3.5), wall)
		Car.box(u, Vector3(5, 4.2, 0.2), Vector3(0, 2.1, -7), dark)
		Car.box(u, Vector3(5, 0.2, 7), Vector3(0, 4.1, -3.5), dark)
		Car.box(u, Vector3(5, 1.0, 0.3), Vector3(0, 3.7, 0.05), wall)
		_text(u, str(l.n), Vector3(0, 3.65, 0.22), 0.007, Color("17262b"))
		var inside := Node3D.new()
		u.add_child(inside)
		# Depo lambası: içerisi kepenk açılınca seçilsin.
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, 3.4, -1.6)
		lamp.omni_range = 8
		lamp.light_energy = 2.2
		lamp.light_color = Color("ffe2b8")
		inside.add_child(lamp)
		var r := RandomNumberGenerator.new()
		r.seed = l.n
		if not l.car.is_empty():
			var c := Car.new().build(l.car)
			c.rotation.y = -PI / 2
			c.position = Vector3(0.1, 0, -3.3)
			inside.add_child(c)
		var brown := [Color("9b7447"), Color("86613a"), Color("ab8656")]
		for k in l.loot.size() * 3:
			var sz := r.randf_range(0.4, 0.75)
			var x: float = r.randf_range(-1.9, 1.9) if l.car.is_empty() else (-1.85 if k % 2 else 1.85)
			Car.box(inside, Vector3(sz, sz * 0.8, sz), Vector3(x, sz * 0.4, r.randf_range(-6.3, -0.9 if l.car.is_empty() else -4.0)), Car.mat(brown[k % 3], 1.0)).rotation.y = r.randf_range(-0.3, 0.3)
		var d := _shutter(u, Vector3(0, 1.6, -0.1), 4.5, 3.2)
		units.append({"door": d, "inside": inside})
		inside.visible = false
	Car.box(self, Vector3(0.5, 4.2, 7), Vector3(lots.size() * 5.0 - 2.5, 2.1, -3.5), wall)
	return self

func open_unit(i: int, open := true) -> void:
	var u: Dictionary = units[i]
	u.inside.visible = true
	var t := create_tween()
	t.tween_property(u.door, "position:y", 4.75 if open else 1.6, 1.1).set_trans(Tween.TRANS_CUBIC)
	if not open:
		t.tween_callback(func(): u.inside.visible = false)

func cull(cam: Vector3) -> void:
	for w in walls:
		w[0].visible = (cam - w[0].position).dot(w[1]) > 0

func _lamp(p: Vector3, along: int) -> void:
	var side := Vector3(5.9, 0, 0) if along == 1 else Vector3(0, 0, 5.9)
	posts.append(Vector2(p.x + side.x, p.z + side.z))
	var m := Car.mat(Color("5b6366"), 0.4, 0.7)
	Car.cyl(self, 0.09, 6.5, p + side + Vector3(0, 3.2, 0), m, 0.06, 8)
	var arm := Car.box(self, Vector3(1.8, 0.1, 0.16), p + side * 0.86 + Vector3(0, 6.4, 0), m)
	arm.rotation.y = 0.0 if along == 1 else PI / 2

func _boat(pos: Vector3, i: int) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = i * 1.3
	add_child(n)
	Car.box(n, Vector3(5, 1, 1.8), Vector3(0, 0.4, 0), Car.mat(Color("e9e4d8")))
	Car.box(n, Vector3(5.1, 0.3, 1.9), Vector3(0, 0.7, 0), Car.mat(Color("8f3a2a") if i % 2 else Color("1f5a63")))
	Car.box(n, Vector3(1.6, 1.1, 1.2), Vector3(-0.8, 1.3, 0), Car.mat(Color("e9e4d8")))
