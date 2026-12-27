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
	"td#aSW#bad#dt",
	"Ta#TgT#Dgc#aT",
	"tT#########Tt",
	"PPPP#PPP#PPPP",
	"P###########P",
	"PPPPPPPPPPPPP",
]
const GARAGE := Vector2(6, 4)
const STATION := Vector2(4, 9)
const DEPOT := Vector2(7, 10)
const WASH := Vector2(5, 9)
## Satıcıların yerleri: sütun, satır, yön (0: doğu batı, 1: kuzey güney), yolun yanı, adres.
const PARK := [[4, 2, 0, -1, "Fırın Sokak"], [8, 2, 0, 1, "Çarşı Caddesi"], [10, 3, 1, 1, "Bağ Sokak"], [2, 4, 1, -1, "Dere Sokak"],
	[10, 7, 1, -1, "Okul Caddesi"], [8, 8, 0, 1, "Pazar Yolu"], [2, 9, 1, -1, "Değirmen Sokak"], [10, 10, 1, 1, "Sanayi Sokak"],
	[5, 11, 0, 1, "İskele Sokak"], [6, 7, 1, 1, "Çeşme Meydanı"], [3, 13, 0, 1, "Sahil Yolu"], [4, 5, 0, -1, "Park Karşısı"]]
var posts: Array[Vector3] = []
var _grid: PackedByteArray

static func new_pos(col: float, row: float) -> Vector3:
	return Vector3(col - 6, 0, row - 7) * T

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
	const N := TownData.N
	var x := int((p.x / T + 6.5) * N)
	var z := int((p.z / T + 7.5) * N)
	if x < 0 or z < 0 or x >= 13 * N or z >= 15 * N:
		return 1
	return _grid[z * 13 * N + x]

const KERB := 0.15

## Zemin yüksekliği; bordür kenarı yumuşak bir rampa gibidir.
func ground(p: Vector3) -> float:
	var h := 0
	for d in [Vector3(0.1, 0, 0.1), Vector3(-0.1, 0, 0.1), Vector3(0.1, 0, -0.1), Vector3(-0.1, 0, -0.1)]:
		h += mini(_val(p + d), 1)
	return h * KERB / 4

var _near := {}

## Yakındaki direk ve ağaçlar: 6 metrelik karelere ayrılmış liste.
func posts_at(p: Vector3) -> Array:
	return _near.get(Vector2i(floori(p.x / 6), floori(p.z / 6)), [])

func blocked(p: Vector3, r := 0.0) -> bool:
	if _val(p) == 2:
		return true
	if r > 0:
		for d in [Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]:
			if _val(p + d) == 2:
				return true
	for l: Vector3 in posts_at(p):
		var dx := l.x - p.x
		var dz := l.y - p.z
		if dx * dx + dz * dz < (l.z + r) * (l.z + r):
			return true
	return false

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

## Güneş, pişen ışıkla aynı yerden gelir (tools/make_town.py SUN); gök fotoğrafı da ona göre döner.
static func daylight(env: Environment, sun: DirectionalLight3D) -> void:
	sun.basis = Basis.looking_at(Vector3(0.52, -0.72, -0.46))
	sun.light_energy = 1.55
	sun.light_color = Color("fff1dc")
	env.sky_rotation = Vector3(0, 2.894, 0)
	env.background_energy_multiplier = 1.5
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 70
	env.fog_depth_end = 900
	env.fog_depth_curve = 1.0
	env.fog_density = 0.62
	env.fog_sky_affect = 0.0
	env.fog_light_color = Color("9db4cc")

const SKIN := "res://models/sehir/"

func _skin(shader: String, tex := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/%s.gdshader" % shader)
	m.set_shader_parameter("sky", load("res://env/gok.hdr"))
	for k in tex:
		m.set_shader_parameter(k, load(SKIN + tex[k]) if tex[k] is String else tex[k])
	return m

## Mahalle: binalar ve yollar tools/make_town.py ile hazırlanır, ışıkları önceden pişmiştir.
func town() -> World:
	var img := Image.new()
	img.load_png_from_buffer(Marshalls.base64_to_raw(TownData.GRID))
	img.convert(Image.FORMAT_L8)
	_grid = img.get_data()
	for p in TownData.POSTS:
		posts.append(Vector3(p[0], p[1], p[2]))
		var seen := {}
		for dx: float in [-1.5, 0.0, 1.5]:
			for dz: float in [-1.5, 0.0, 1.5]:
				seen[Vector2i(floori((p[0] + dx * (1 + p[2])) / 6), floori((p[1] + dz * (1 + p[2])) / 6))] = true
		for k in seen:
			_near.get_or_add(k, []).append(posts[-1])
	var top := {"col": "yuzey.jpg", "nor": "yuzey_n.jpg", "glow": "isik.jpg", "shade": "golge.jpg"}
	var skins := {"yuzey": _skin("sehir", top), "zemin": _skin("sehir", top), "pencere": _skin("resim", {"tex": "pencere.png"}), "tabela": _skin("resim", {"tex": "tabela.jpg", "lit": 0.12}),
		"raf": _skin("resim", {"tex": "raf.jpg", "lit": 0.22}), "vitrin": _skin("cam"), "demir": _skin("demir"), "boya": _skin("boya", top), "isik": Car.mat(Color("fff6e4"), 1.0)}
	skins.zemin.set_shader_parameter("ground", true)
	skins.isik.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var all: Node3D = load(SKIN + "mahalle.glb").instantiate()
	add_child(all)
	for m: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, skins[m.mesh.surface_get_material(i).resource_name.get_slice(".", 0)])
	# Canlı gölge: arabalar ve insanlar binanın gölgesine girince kararsın diye kaba kutular.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in TownData.BLOCKS:
		var box := BoxMesh.new()
		box.size = Vector3(b[2] - b[0] - 0.3, b[5] - b[4] - 0.3, b[3] - b[1] - 0.3)
		st.append_from(box, 0, Transform3D(Basis(), Vector3(b[0] + b[2], b[4] + b[5], b[1] + b[3]) / 2))
	var sh := MeshInstance3D.new()
	sh.mesh = st.commit()
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(sh)
	_props()
	Car.box(self, Vector3(900, 0.1, 400), Vector3(0, -0.12, -96), Car.mat(Color("6d6f63"), 1.0))
	var sea := MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	sea.mesh.size = Vector2(1500, 640)
	sea.position = Vector3(0, -1.5, 425)
	sea.material_override = _skin("deniz", {"dalga": "dalga.png"})
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	for i in 9:
		_boat(Vector3(-60 + i * 33 % 130, -1.4, 116 + i * 17 % 50), i)
	city = City.new().setup(self)
	add_child(city)
	return self

## Ağaçlar ve sokak eşyaları: 56 metrelik bölgelere ayrılır, uzaktaki küçükler çizilmez.
func _props() -> void:
	var leaf := _skin("yaprak", {"tex": "yaprak.png"})
	var bark := Car.mat(Color("8d8274"), 1.0)
	bark.albedo_texture = load(SKIN + "kabuk.jpg")
	bark.vertex_color_use_as_albedo = true
	var groups := {}
	for kind in TownData.PLACES:
		if kind == "fiskiye":
			var f: Array = TownData.PLACES[kind][0]
			_fountain(Vector3(f[0], f[1], f[2]))
			continue
		var i := 0
		for p in TownData.PLACES[kind]:
			i += 1
			var k := [kind + ("2" if kind == "agac" and i % 3 == 0 else ""), floori(p[0] / 56), floori(p[2] / 56)]
			if not groups.has(k):
				groups[k] = []
			groups[k].append(Transform3D(Basis(Vector3.UP, p[3]).scaled(Vector3.ONE * p[4]), Vector3(p[0], p[1], p[2])))
	var meshes := {}
	for k in groups:
		if not meshes.has(k[0]):
			var src: Node = load(SKIN + k[0] + ".glb").instantiate()
			meshes[k[0]] = src.find_children("*", "MeshInstance3D", true, false)[0].mesh
			src.free()
			var me: Mesh = meshes[k[0]]
			for s in me.get_surface_count():
				var m := me.surface_get_material(s)
				if m.resource_name == "yaprak":
					me.surface_set_material(s, leaf)
				elif m.resource_name == "kabuk":
					me.surface_set_material(s, bark)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[k[0]]
		mm.instance_count = groups[k].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, groups[k][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		if not k[0].begins_with("agac"):
			n.visibility_range_end = 95 if k[0] == "lamba" else 70
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if k[0] == "klima" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(n)

func _fountain(p: Vector3) -> void:
	var f := CPUParticles3D.new()
	f.position = p
	f.amount = 90
	f.lifetime = 0.9
	f.preprocess = 1
	f.direction = Vector3.UP
	f.spread = 16
	f.initial_velocity_min = 2.6
	f.initial_velocity_max = 3.6
	f.mesh = QuadMesh.new()
	f.mesh.size = Vector2(0.05, 0.12)
	var m := Car.mat(Color(0.9, 0.96, 1, 0.5), 0.2)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	f.mesh.material = m
	f.visibility_range_end = 45
	add_child(f)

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

func _shutter(p: Node3D, pos: Vector3, w: float, h: float) -> MeshInstance3D:
	var d := Car.box(p, Vector3(w, h, 0.08), pos, Car.mat(Color("b5531f"), 0.5, 0.35))
	for i in int(h / 0.28):
		Car.box(d, Vector3(w, 0.05, 0.04), Vector3(0, -h / 2 + 0.2 + i * 0.28, 0.05), Car.mat(Color("8f3f16"), 0.5, 0.35))
	return d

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

func _boat(pos: Vector3, i: int) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = i * 1.3
	add_child(n)
	Car.box(n, Vector3(5, 1, 1.8), Vector3(0, 0.4, 0), Car.mat(Color("e9e4d8")))
	Car.box(n, Vector3(5.1, 0.3, 1.9), Vector3(0, 0.7, 0), Car.mat(Color("8f3a2a") if i % 2 else Color("1f5a63")))
	Car.box(n, Vector3(1.6, 1.1, 1.2), Vector3(-0.8, 1.3, 0), Car.mat(Color("e9e4d8")))
