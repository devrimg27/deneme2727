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
				# Malzeme önbellekte paylaşılır: çarpmak yerine hep aynı değer yazılır.
				mt.albedo_color = Color(1.7, 1.7, 1.7)
		m.reparent(by[String(m.name).get_slice("_", 0)])
	return self

const T := 14.0
## Harf haritası. # sokak, = çevre yolu, a-d apartman, V villa, O kule, C cami, L galeri, I depo, Z halı saha, p otopark, n kır, h tepe, f tarla, s kumsal, P meydan, tTg park.
const TOWN := [
	"hhhhhhhnhhhhhnnnhhhhhhhhhnnnhhhhhhnnnnhhhhhhhhhhhhhh",
	"hhhhhhhnhhhhhnnnhhhhhhhhhnnnhhhhhhnnnnnnnnnnnnnnnnhh",
	"hhhhhhhnhhhhhnnnnnnnnnnnnnnhhhhhhhnnn==========nnnhh",
	"hhhhhhhnhhhhhnnnnnnnnnnnnnnhhhnnnnnn==nnnnnnnn==nnnh",
	"hhhhhhhnnnnnnn=============hhhnnnnn==nffffffnnn==nnh",
	"hhnnnnnnnnnnn==nnnnn#nnnnn==nnnnnn==hnffffffnnnn==nh",
	"hhnnnnnnnnnn==nnnnnV#Vfffff==nnnn==hhnffffffnnnnn=nh",
	"hhnnnnnnnnn==nnnnnnV#Vfffffn======nhhnffffffnhhnn=nh",
	"hhnnnn======hhhhhnnV#Vfffffnnn#nnnnnnnffffffnhhnn=nh",
	"hhnnn==nnnnnhhhhhnnV#Vnnnnnnnn#nnnnnnnnnnnnnnhhnn=nh",
	"hhnn==nnnnnnhhhhhnnV###########nnnnnnnnnnnnnnnnnn=nh",
	"hnn==nnnnnnnnnnnnnnV#tZZZZnVVV#############nnnnnn=nh",
	"hn==nnnnnnnnnnnnnnnV#tZZZZnVVV#OOPOO#OOPOO#bbtnnn=nh",
	"hn=VVVVVVnnnnnnnnnnV#tZZZZnCCC#OOPOO#OOPOO#bbtnnn=nh",
	"hn=#######nnnntttTtt#TtttttCCC#ppPpp#ppPpp#bbtnnn=nh",
	"hn=VVVVVV#VnnntTcbcT#cbcTtTCCC#############bbtnnn=nh",
	"hn=nttttV#VnnnTb#########cTccc#OOTOO#OOTOO#bbtnnn=nh",
	"hn=nttttV#Vnnntc#abaPcda#btccc#OOTOO#OOTOO#bbtnnn=nh",
	"hn=nVVVVV#VnnnTd#cTYGBTb#cTccc#ppTpp#aaTaa#bbtnnn=nh",
	"hn=##############################################=nh",
	"hn=nVVVVV#VVVVTa#dab#cda#aTddd#LLLpp#ccccc#IIInnn=nh",
	"hn=nnnnnV#tttttc#TgF#PTb#ctddd#LLLpp#ggggg#IIInnn=nh",
	"hn=nnnnnV#VVVVTb#########bTddd#ppppp#bbbbb#pppppn=nh",
	"hn==nnnnV########aSW#bad#########################=nh",
	"hnn==fnnV#VVVVTa#TMX#DHc#aTaaa#IIIpp#IIIpp#IIInnn=nh",
	"hnnn==nnV#tnnntT#########Ttaaa#IIIpp#IIIpp#IIInn==nh",
	"hnnnn==nV#tnnnPPPP#PPP#PPPPttt#ttttt#ttttt#tttn==nnh",
	"hnnnnn=========###########======================nnnh",
	"ssssssssssssssPPPPPPPPPPPPPsssssssssssssssssssssssss",
]
## Dünyanın sıfır noktasındaki kare.
const ORIGIN := Vector2i(20, 21)
const COLS := 52
const ROWS := 29
const GARAGE := Vector2(20, 18)
const STATION := Vector2(18, 23)
const DEPOT := Vector2(21, 24)
const WASH := Vector2(19, 23)
const PARTS := Vector2(19, 18)
const BANK := Vector2(21, 18)
const MECHANIC := Vector2(18, 24)
const EXPERT := Vector2(19, 24)
const SCRAP := Vector2(22, 24)
const RACE := Vector2(21, 27)
const GALLERY := Vector2(32, 20)
## Satıcıların yerleri: sütun, satır, yön (0: doğu batı, 1: kuzey güney), yolun yanı, adres.
const PARK := [[18, 16, 0, -1, "Fırın Sokak"], [22, 16, 0, 1, "Çarşı Caddesi"], [24, 17, 1, 1, "Bağ Sokak"], [16, 18, 1, -1, "Dere Sokak"],
	[24, 21, 1, -1, "Okul Caddesi"], [22, 22, 0, 1, "Pazar Yolu"], [16, 21, 1, -1, "Değirmen Sokak"], [24, 24, 1, 1, "Sanayi Sokak"],
	[19, 25, 0, 1, "İskele Sokak"], [20, 21, 1, 1, "Çeşme Meydanı"], [17, 27, 0, 1, "Sahil Yolu"], [18, 19, 0, -1, "Park Karşısı"],
	[5, 14, 0, 1, "Villalar Sokağı"], [12, 23, 0, -1, "Bahçeli Evler"], [9, 17, 1, 1, "Zeytinlik Yolu"], [33, 15, 0, 1, "İş Merkezi"],
	[39, 11, 0, -1, "Kuleler Caddesi"], [30, 13, 1, -1, "Cami Sokağı"], [39, 19, 0, 1, "Yeni Mahalle"], [27, 23, 0, -1, "Galeriler Sitesi"],
	[42, 20, 1, -1, "Depolar Yolu"], [24, 10, 0, -1, "Halı Saha Yanı"]]
var posts: Array[Vector3] = []
var _grid: PackedByteArray

static func new_pos(col: float, row: float) -> Vector3:
	return Vector3(col - ORIGIN.x, 0, row - ORIGIN.y) * T

## Galeride araba yerleri: önce camekâna yakın dört yer. [yer, açı]
static func stand(i: int) -> Array:
	return [new_pos(GALLERY.x + 1, GALLERY.y + 0.5) + Vector3(-13.5 + (i % 4) * 9.0, 0, -0.6 + (i / 4) * 7.6), PI / 2 + 0.4]

func town_pos(col: float, row: float) -> Vector3:
	return Vector3(col - ORIGIN.x, 0, row - ORIGIN.y) * T

func _road(col: int, row: int) -> bool:
	return row >= 0 and row < TOWN.size() and col >= 0 and col < TOWN[row].length() and TOWN[row][col] in "#="

func is_road(c: Vector2i) -> bool:
	return _road(c.x, c.y)

func inside(p: Vector3) -> bool:
	return p.x > -(ORIGIN.x + 0.5) * T + 1 and p.x < (COLS - ORIGIN.x - 0.5) * T - 1 and p.z > -(ORIGIN.y + 0.5) * T + 1 and p.z < (ROWS - ORIGIN.y - 0.5) * T - 1

## Izgaradaki değer: 0 asfalt, 1 kaldırım ya da çim, 2 engel, 3 yol kenarı toprağı.
func _val(p: Vector3) -> int:
	const N := TownData.N
	var x := int((p.x / T + ORIGIN.x + 0.5) * N)
	var z := int((p.z / T + ORIGIN.y + 0.5) * N)
	if x < 0 or z < 0 or x >= COLS * N or z >= ROWS * N:
		return 1
	return _grid[z * COLS * N + x]

const KERB := 0.15
const LEVEL := [0.0, 0.15, 0.15, -0.08]

## Zemin yüksekliği; bordür kenarı yumuşak bir rampa gibidir.
func ground(p: Vector3) -> float:
	var h := 0.0
	for d in [Vector3(0.1, 0, 0.1), Vector3(-0.1, 0, 0.1), Vector3(0.1, 0, -0.1), Vector3(-0.1, 0, -0.1)]:
		h += LEVEL[_val(p + d)]
	return h / 4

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
	var at := Vector2i(roundi(p.x / T) + ORIGIN.x, roundi(p.z / T) + ORIGIN.y)
	var best := Vector2i(GARAGE.x, GARAGE.y + 1)
	var bd := INF
	# Yakından uzağa halka halka bakılır.
	for ring in 30:
		for a in range(-ring, ring + 1):
			for c in ([Vector2i(a, -ring), Vector2i(a, ring), Vector2i(-ring, a), Vector2i(ring, a)] if ring > 0 else [Vector2i.ZERO]):
				if is_road(at + c):
					var d := road_mid(at + c).distance_squared_to(p)
					if d < bd:
						bd = d
						best = at + c
		if bd < INF:
			break
	return best

const DIRS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]

## Yolun karedeki kolları (DIRS sırası).
func arms(c: Vector2i) -> Array:
	return range(4).filter(func(d): return is_road(c + DIRS[d]))

static var _tan := {}

## Çevre yolunun kavşak olmayan karesi: içinden kıvrılarak geçilir.
func chain(c: Vector2i) -> bool:
	return _road(c.x, c.y) and TOWN[c.y][c.x] == "=" and arms(c).size() == 2

## (c) karesinden d yönüne çıkarken yolun doğrultusu.
func tangent(c: Vector2i, d: int) -> Vector3:
	if _tan.is_empty():
		for q in TownData.TANGENTS:
			_tan[Vector3i(q[0], q[1], q[2])] = Vector3(q[3], 0, q[4])
	return _tan.get(Vector3i(c.x, c.y, d), Vector3(DIRS[d].x, 0, DIRS[d].y))

func edge_mid(c: Vector2i, d: int) -> Vector3:
	return town_pos(c.x, c.y) + Vector3(DIRS[d].x, 0, DIRS[d].y) * T / 2

func road_mid(c: Vector2i) -> Vector3:
	if not chain(c):
		return town_pos(c.x, c.y)
	var a := arms(c)
	return (edge_mid(c, a[0]) + edge_mid(c, a[1])) / 2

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
		out.append(road_mid(at))
		at = prev[at]
	return out + [road_mid(to), b]

## Güneş, pişen ışıkla aynı yerden gelir (tools/make_town.py SUN); gök fotoğrafı da ona göre döner.
static func daylight(env: Environment, sun: DirectionalLight3D, night := 0.0) -> void:
	RenderingServer.global_shader_parameter_set("night", night)
	RenderingServer.global_shader_parameter_set("car_env_gain", lerpf(1.0, 0.3, night))
	sun.basis = Basis.looking_at(Vector3(0.52, -0.72, -0.46))
	sun.light_energy = lerpf(1.75, 0.3, night)
	# Akşamüstü güneş kızarır, gece ay ışığı mavidir.
	sun.light_color = Color("ffe9c8").lerp(Color("ff9a55"), sin(night * PI)).lerp(Color("8fb0ff"), smoothstep(0.6, 1.0, night))
	env.sky_rotation = Vector3(0, 2.894, 0)
	env.background_energy_multiplier = lerpf(1.5, 0.11, sqrt(night))
	env.ambient_light_energy = lerpf(0.95, 0.8, night)
	# Canlı renk: sinema tonu, az doygunluk ve kontrast. Parlamayı main.quality() telefona göre açar.
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = lerpf(1.35, 2.9, sqrt(night))
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.22
	env.adjustment_contrast = 1.06
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 70
	env.fog_depth_end = 900
	env.fog_depth_curve = 1.0
	env.fog_density = 0.62
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = lerpf(0.25, 0.0, night)
	env.fog_light_color = Color("a9c3de").lerp(Color("0b1220"), sqrt(night))

## Bu uzaklıktan sonra binaların sade hâli çizilir (m).
const DETAIL := 135.0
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
	var skins := {"yuzey": _skin("sehir", top), "zemin": _skin("sehir", top), "pencere": _skin("resim", {"tex": "pencere.png", "home": 1.0}), "tabela": _skin("resim", {"tex": "tabela.jpg", "lit": 0.12, "lit_night": 0.75}), "levha": _skin("resim", {"tex": "levha.jpg", "lit": 0.1, "lit_night": 0.7}), "kule": _skin("kule"),
		"raf": _skin("resim", {"tex": "raf.jpg", "dim": 0.42, "lit": 0.05, "lit_night": 0.6}), "vitrin": _skin("cam"), "demir": _skin("demir"), "boya": _skin("boya", top), "isik": Car.mat(Color("d8c49a"), 1.0)}
	skins.zemin.set_shader_parameter("ground", true)
	skins.isik.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var all: Node3D = load(SKIN + "mahalle.glb").instantiate()
	add_child(all)
	for m: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# p_3_2: ayrıntılı parça, p_L3_2: uzaktan görünen sade hâli, p_z3_2: zemin (hep çizilir).
		var part := String(m.name).get_slice("_", 1)
		if part.is_valid_int():
			m.visibility_range_end = DETAIL
		elif part.begins_with("L"):
			m.visibility_range_begin = DETAIL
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
	Car.box(self, Vector3(2400, 0.1, 1000), Vector3(77, -0.2, -395), Car.mat(Color("5b6644"), 1.0))
	var sea := MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	sea.mesh.size = Vector2(3000, 900)
	sea.position = Vector3(77, -1.5, 555)
	sea.material_override = _skin("deniz", {"dalga": "dalga.png"})
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	for i in 16:
		_boat(Vector3(-240 + i * 97 % 640, -1.4, 128 + i * 17 % 60), i)
	_birds()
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
			groups.get_or_add([kind + ("2" if kind == "agac" and i % 3 == 0 else ""), floori(p[0] / 56), floori(p[2] / 56)], []).append(Transform3D(Basis(Vector3.UP, p[3]).scaled(Vector3.ONE * p[4]), Vector3(p[0], p[1], p[2])))
	var meshes := {}
	var far := {}
	for k in groups:
		var tree: bool = k[0] in TREES
		_crowd(_model(k[0], meshes, leaf, bark), groups[k], 0, TREES[k[0]][1] if tree else {"lamba": 110, "cali": 80, "klima": 60}.get(k[0], 70), tree or not k[0] in ["klima", "cali"], _cell(k[1], k[2], 56))
		if tree:
			far.get_or_add([TREES[k[0]][0], k[1], k[2], TREES[k[0]][1]], []).append_array(groups[k])
	# Uzak ağaçlar: 200 metreye kadar bölge bölge, sonrası dokuz bölgelik kümeler hâlinde çizilir.
	# Küme 200 - 79 metrede başlar (bölge ile küme ortasının en çok farkı): arada boşluk kalmaz, üst üste binen yer aynı görünür.
	var wide := {}
	for k in far:
		_crowd(_model(k[0], meshes, leaf, bark), far[k], k[3], 200, false, _cell(k[1], k[2], 56))
		wide.get_or_add([k[0], floori(k[1] / 3.0), floori(k[2] / 3.0)], []).append_array(far[k])
	for k in wide:
		_crowd(_model(k[0], meshes, leaf, bark), wide[k], 120, 0, false, _cell(k[1], k[2], 168))

## Ağaç -> uzaktan görünen hafif hâli ve ona geçilen uzaklık.
const TREES := {"agac": ["agac_u", 75.0], "agac2": ["agac_u", 75.0], "cam": ["cam_u", 75.0], "selvi": ["selvi_u", 60.0]}

func _model(id: String, meshes: Dictionary, leaf: Material, bark: Material) -> Mesh:
	if not meshes.has(id):
		var src: Node = load(SKIN + id + ".glb").instantiate()
		var me: Mesh = src.find_children("*", "MeshInstance3D", true, false)[0].mesh
		src.free()
		for s in me.get_surface_count():
			var m := me.surface_get_material(s)
			if m.resource_name.get_slice(".", 0) == "yaprak":
				me.surface_set_material(s, leaf)
			elif m.resource_name.get_slice(".", 0) == "kabuk":
				me.surface_set_material(s, bark)
		meshes[id] = me
	return meshes[id]

static func _cell(x: int, z: int, size: float) -> Vector3:
	return Vector3((x + 0.5) * size, 0, (z + 0.5) * size)

func _crowd(mesh: Mesh, at: Array, from: float, to: float, shadow: bool, mid: Vector3) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i].translated(-mid))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.position = mid
	# Uzaklık kutunun ortasından ölçülür: aynı bölgenin yakın ve uzak hâli tam aynı yerde yer değiştirsin.
	var w := 0.0
	for t in at:
		w = maxf(w, maxf(absf(t.origin.x - mid.x), absf(t.origin.z - mid.z)) + 5)
	n.custom_aabb = AABB(Vector3(-w, -25, -w), Vector3(w * 2, 70, w * 2))
	n.visibility_range_begin = from
	n.visibility_range_end = to
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

## Mahallenin üstünde dönen martılar: tek çizim, kanadı ve yolu gölgelendirici çevirir.
func _birds() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Gövde ve ikişer parçalı iki kanat; x: kanat açıklığı, z: ileri.
	for q in [[Vector3(0, 0, 0.32), Vector3(0.07, 0, 0), Vector3(0, 0, -0.3)], [Vector3(0, 0, 0.32), Vector3(0, 0, -0.3), Vector3(-0.07, 0, 0)]]:
		for v in q:
			st.add_vertex(v)
	for s: float in [-1.0, 1.0]:
		for q in [[Vector3(0, 0, 0.14), Vector3(0.42, 0, 0.2), Vector3(0, 0, -0.08)], [Vector3(0.42, 0, 0.2), Vector3(0.42, 0, 0.0), Vector3(0, 0, -0.08)], [Vector3(0.42, 0, 0.2), Vector3(0.95, 0, -0.06), Vector3(0.42, 0, 0.0)]]:
			for v: Vector3 in q:
				st.add_vertex(Vector3(v.x * s, 0, v.z))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = 34
	var r := RandomNumberGenerator.new()
	r.seed = 8
	for i in mm.instance_count:
		# Üç sürü: ikisi mahallenin, biri sahilin üstünde.
		var mid: Vector3 = [Vector3(-20, 27, -20), Vector3(30, 31, 20), Vector3(0, 15, 112)][i % 3]
		mm.set_instance_transform(i, Transform3D(Basis(), mid + Vector3(r.randf_range(-12, 12), r.randf_range(-4, 5), r.randf_range(-12, 12))))
		mm.set_instance_custom_data(i, Color(r.randf(), r.randf_range(14, 34), r.randf_range(0.75, 1.15), 1.0 if i % 2 else -1.0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = ShaderMaterial.new()
	n.material_override.shader = load("res://scripts/marti.gdshader")
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-90, 5, -80), Vector3(180, 45, 250))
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

const ROOM := Vector3(12, 4.3, 7.2)
var solid := [] # [x0, z0, x1, z1]: gezilen garajda geçilmeyen yerler
var bays := []
var board: Label3D

func _tex(file: String, k: float, c := Color.WHITE, rough := 0.9) -> StandardMaterial3D:
	var m := Car.mat(c, rough)
	m.albedo_texture = load("res://models/doku/%s.jpg" % file)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * k
	return m

func _lamp(p: Vector3, reach: float, e: float, c := Color("ffe9c8")) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.omni_range = reach
	l.light_energy = e
	l.light_color = c
	l.omni_attenuation = 0.8
	add_child(l)

## İçeri kabuğu: zemin, duvar, tavan, floresanlar.
func _hall(r: Vector3, wall: Material, floor_: Material) -> void:
	photo = "garaj"
	Car.box(self, Vector3(r.x * 2, 0.1, r.z * 2), Vector3(0, -0.05, 0), floor_)
	Car.box(self, Vector3(r.x * 2, 0.1, r.z * 2), Vector3(0, r.y, 0), Car.mat(Color("4b4f50"), 1.0))
	for s in [-1, 1]:
		Car.box(self, Vector3(0.2, r.y, r.z * 2), Vector3((r.x + 0.1) * s, r.y / 2, 0), wall)
		Car.box(self, Vector3(r.x * 2, r.y, 0.2), Vector3(0, r.y / 2, (r.z + 0.1) * s), wall)
		Car.box(self, Vector3(0.03, 0.18, r.z * 2), Vector3((r.x - 0.01) * s, 0.09, 0), Car.mat(Color("2a2e30"), 0.8))
		Car.box(self, Vector3(r.x * 2, 0.18, 0.03), Vector3(0, 0.09, (r.z - 0.01) * s), Car.mat(Color("2a2e30"), 0.8))
	for i in 5:
		Car.box(self, Vector3(0.22, 0.25, r.z * 2), Vector3((i - 2) * r.x * 0.42, r.y - 0.16, 0), Car.mat(Color("7a2f22"), 0.7, 0.2))
	var tube := Car.mat(Color("fff8ea"), 1.0)
	tube.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for x in [-0.63, -0.21, 0.21, 0.63]:
		for z in [-0.45, 0.45]:
			Car.box(self, Vector3(1.9, 0.07, 0.16), Vector3(x * r.x, r.y - 0.36, z * r.z), tube)

## Senin garajın: içinde yürünür. Park yerleri, yatak, alet dolabı, tezgâh.
func room() -> World:
	var r := ROOM
	_hall(r, _tex("tugla", 0.45, Color("e3d6c8")), _tex("beton", 0.32, Color("c9c8c4"), 0.55))
	for x in [-0.6, 0.0, 0.6]:
		_lamp(Vector3(x * r.x, 3.5, 0.6), 11, 1.5)
	var paint := Car.mat(Color("e9e2cf"), 0.8)
	var n := Game.slots()
	for i in 7:
		var x := (i - 3) * 3.15
		bays.append(Vector3(x, 0, -3.6))
		for s in [-1, 1]:
			Car.box(self, Vector3(0.08, 0.01, 5.6), Vector3(x + 1.52 * s, 0.005, -3.9), paint)
		if i >= n:
			for z in [-2.0, -4.6]:
				for s in [-0.8, 0.8]:
					Car.cyl(self, 0.16, 0.5, Vector3(x + s, 0.27, z), Car.mat(Color("e8631a"), 0.7), 0.03)
					Car.box(self, Vector3(0.36, 0.03, 0.36), Vector3(x + s, 0.02, z), Car.mat(Color("22262a")))
			var l := _text(self, "GENİŞLET", Vector3(x, 0.02, -3.2), 0.0052, Color("8a8478"))
			l.rotation.x = -PI / 2
	# Kepenkler ve çıkış kapısı ön duvarda.
	for x in [-3.4, 1.8]:
		_shutter(self, Vector3(x, 1.65, r.z - 0.06), 4.2, 3.3)
	Car.box(self, Vector3(1.25, 2.3, 0.08), Vector3(6.4, 1.15, r.z - 0.04), Car.mat(Color("2b3a40"), 0.6, 0.3))
	Car.box(self, Vector3(1.05, 2.1, 0.1), Vector3(6.4, 1.05, r.z - 0.06), Car.mat(Color("8d2f22"), 0.45, 0.2))
	Car.box(self, Vector3(0.14, 0.04, 0.08), Vector3(6.0, 1.05, r.z - 0.14), Car.mat(Color("d9c07a"), 0.25, 0.9))
	_text(self, "ÇIKIŞ", Vector3(6.4, 2.55, r.z - 0.09), 0.003, Color("f5b81c")).rotation.y = PI
	# Yatak: ahşap somya, döşek, yorgan, yastık, başucu lambası, halı.
	var wood := Car.mat(Color("6e4526"), 0.6)
	var b := Node3D.new()
	b.position = Vector3(-10.3, 0, 5.0)
	add_child(b)
	Car.box(b, Vector3(1.35, 0.3, 2.15), Vector3(0, 0.2, 0), wood)
	Car.box(b, Vector3(1.4, 0.95, 0.08), Vector3(0, 0.5, 1.1), wood)
	Car.box(b, Vector3(1.25, 0.2, 2.05), Vector3(0, 0.43, 0), Car.mat(Color("e8e2d4"), 1.0))
	Car.box(b, Vector3(1.32, 0.12, 1.45), Vector3(0, 0.52, -0.33), Car.mat(Color("23506b"), 1.0))
	Car.box(b, Vector3(1.33, 0.125, 0.28), Vector3(0, 0.525, 0.4), Car.mat(Color("d9e4ea"), 1.0))
	for x in [-0.32, 0.32]:
		Car.box(b, Vector3(0.52, 0.13, 0.34), Vector3(x, 0.59, 0.8), Car.mat(Color("f5f1e8"), 1.0)).rotation.x = 0.16
	Car.box(self, Vector3(0.5, 0.5, 0.45), Vector3(-9.25, 0.25, 5.9), wood)
	Car.cyl(self, 0.05, 0.24, Vector3(-9.25, 0.62, 5.9), Car.mat(Color("c9a35a"), 0.3, 0.8), 0.03)
	var shade := Car.mat(Color("ffd9a0"), 1.0)
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Car.cyl(self, 0.16, 0.2, Vector3(-9.25, 0.82, 5.9), shade, 0.1)
	_lamp(Vector3(-9.1, 1.2, 5.6), 4.0, 0.9, Color("ffb869"))
	Car.box(self, Vector3(2.1, 0.02, 2.9), Vector3(-8.3, 0.01, 4.3), Car.mat(Color("7c2d2a"), 1.0))
	Car.box(self, Vector3(1.8, 0.022, 2.6), Vector3(-8.3, 0.011, 4.3), Car.mat(Color("b98a4a"), 1.0))
	Car.box(self, Vector3(1.55, 0.024, 2.35), Vector3(-8.3, 0.012, 4.3), Car.mat(Color("7c2d2a"), 1.0))
	# Alet dolabı: aldığın aletler rafında görünür.
	var steel := Car.mat(Color("a8231c"), 0.4, 0.3)
	Car.box(self, Vector3(0.1, 2.1, 3.0), Vector3(r.x - 0.06, 1.25, 2.6), Car.mat(Color("5a6468"), 0.6, 0.3))
	Car.box(self, Vector3(0.62, 0.86, 3.0), Vector3(r.x - 0.35, 0.43, 2.6), steel)
	Car.box(self, Vector3(0.68, 0.05, 3.06), Vector3(r.x - 0.35, 0.885, 2.6), Car.mat(Color("3b4145"), 0.5, 0.6))
	for i in 3:
		for k in 3:
			Car.box(self, Vector3(0.03, 0.03, 0.6), Vector3(r.x - 0.67, 0.2 + k * 0.26, 1.6 + i), Car.mat(Color("d5d8da"), 0.25, 0.9))
	var j := 0
	for id in Data.ITEMS:
		if Game.has(id):
			var it := Node3D.new()
			add_child(it)
			Shop.item(it, id)
			it.position = Vector3(r.x - 0.35, 0.91, 1.35 + (j % 5) * 0.62) if j < 5 else Vector3(r.x - 0.9, 0, -0.1 - (j - 5) * 0.9)
			it.rotation.y = -PI / 2
			j += 1
	_text(self, "ALETLER", Vector3(r.x - 0.12, 2.45, 2.6), 0.003, Color("fff6e5")).rotation.y = -PI / 2
	board = _text(self, "", Vector3(-r.x + 0.03, 2.1, 1.2), 0.0022, Color("f7f3e6"))
	board.rotation.y = PI / 2
	board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	Car.box(self, Vector3(0.06, 1.5, 2.6), Vector3(-r.x + 0.02 - 0.02, 2.1, 1.2), Car.mat(Color("20352c"), 1.0))
	for z in [1.2 - 1.32, 1.2 + 1.32]:
		Car.box(self, Vector3(0.1, 1.6, 0.06), Vector3(-r.x + 0.03, 2.1, z), wood)
	var props: Node3D = load("res://models/garaj.glb").instantiate()
	add_child(props)
	for m in props.get_children():
		var side := String(m.name).get_slice("_", 0)
		if side != "back" or String(m.name) in ["back_5", "back_7"]:
			m.queue_free()
			continue
		for k in m.mesh.get_surface_count():
			var mt: Material = m.mesh.surface_get_material(k)
			if mt is BaseMaterial3D:
				mt.albedo_color = Color.WHITE
				mt.metallic = minf(mt.metallic, 0.3)
		# Tezgâh sol duvara dayanır.
		m.transform = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-6.95, 0, -4.2 + 1.7)) * m.transform
	solid = [[-11.1, 3.7, -9.5, 6.3], [-9.6, 5.6, -8.9, 6.2], [r.x - 0.75, 1.0, r.x, 4.2], [-12, -2.3, -9.7, 2.3]]
	return self

func hits(p: Vector3, rad: float) -> bool:
	if absf(p.x) > ROOM.x - rad or absf(p.z) > ROOM.z - rad:
		return true
	for q in solid:
		if p.x > q[0] - rad and p.x < q[2] + rad and p.z > q[1] - rad and p.z < q[3] + rad:
			return true
	return false

## Oto yedek parça dükkânı: raflar, tezgâh, tezgâhtar.
func shop() -> World:
	var r := Vector3(5.2, 3.4, 4.5)
	_hall(r, _tex("siva", 0.5, Color("f0e7d6")), _tex("beton", 0.4, Color("bfb7a8"), 0.6))
	_lamp(Vector3(-2, 2.7, 1.6), 9, 1.3)
	_lamp(Vector3(2, 2.7, 1.6), 9, 1.3)
	var wood := Car.mat(Color("8a5a30"), 0.6)
	var back := MeshInstance3D.new()
	back.mesh = QuadMesh.new()
	back.mesh.size = Vector2(10.2, 3.0)
	back.position = Vector3(0, 1.6, -r.z + 0.04)
	var goods := Car.mat(Color(0.75, 0.75, 0.75), 0.9)
	goods.albedo_texture = load(SKIN + "raf.jpg")
	back.material_override = goods
	add_child(back)
	# Aletlerin durduğu raf: üç kat, dokununca alınır.
	for k in 3:
		Car.box(self, Vector3(2.4, 0.06, 0.62), Vector3(-0.5, 0.78 + k * 0.78, -3.35), wood)
	for s in [-1, 1]:
		Car.box(self, Vector3(0.07, 2.6, 0.62), Vector3(1.2 * s - 0.5, 1.3, -3.35), wood)
	Car.box(self, Vector3(2.4, 2.6, 0.04), Vector3(-0.5, 1.3, -3.68), Car.mat(Color("3a3f42"), 0.9))
	return self

## Banka şubesi: banko, vezne camı, tabela.
func bank() -> World:
	var r := Vector3(5.6, 3.5, 4.6)
	var marble := _tex("siva", 0.4, Color("eceff1"), 0.4)
	_hall(r, _tex("siva", 0.4, Color("dfe7ec")), marble)
	_lamp(Vector3(-2, 2.8, 1.4), 9, 1.3, Color("f3f7ff"))
	_lamp(Vector3(2, 2.8, 1.4), 9, 1.3, Color("f3f7ff"))
	var navy := Car.mat(Color("123a6b"), 0.45, 0.1)
	Car.box(self, Vector3(6.4, 1.05, 0.7), Vector3(0, 0.52, -1.5), navy)
	Car.box(self, Vector3(6.6, 0.06, 0.95), Vector3(0, 1.07, -1.5), Car.mat(Color("d9c9a8"), 0.35))
	Car.box(self, Vector3(8.6, 0.95, 0.06), Vector3(0, 2.75, -4.45), navy)
	_text(self, "MAHALLE BANKASI", Vector3(0, 2.75, -4.4), 0.0034, Color("ffd45a"))
	for x in [-2.6, 2.6]:
		Car.cyl(self, 0.2, 0.45, Vector3(x * 1.55, 0.22, -3.7), Car.mat(Color("6b6f72"), 0.7), 0.24)
		for i in 9:
			Car.box(self, Vector3(0.05, 1.0, 0.16), Vector3(x * 1.55, 0.95, -3.7) + Vector3(sin(i * 0.7), 0, cos(i * 0.7)) * 0.16, Car.mat(Color("2f6b35"), 0.8)).rotation = Vector3(cos(i * 0.7) * 0.35, i * 0.7, -sin(i * 0.7) * 0.35)
	Car.box(self, Vector3(1.7, 1.0, 0.03), Vector3(-3.6, 1.75, -4.45), Car.mat(Color("fdfaf0"), 0.8))
	_text(self, "KREDİ\nHemen onay", Vector3(-3.6, 1.75, -4.42), 0.0026, Color("c4402c"))
	return self

func _many(mesh: Mesh, m: Material, at: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i] if at[i] is Transform3D else Transform3D(Basis.IDENTITY, at[i]))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func _bx(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b

func _lit(c: Color) -> StandardMaterial3D:
	var m := Car.mat(c, 1.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

## Gece yarışının düz yolu: x boyunca, başlangıç çizgisi 0'da, bitiş 402 metrede.
func strip() -> World:
	var road := _tex("asfalt", 0.22, Color("8d9096"), 0.75)
	var goal := 402.0
	for i in 18:
		Car.box(self, Vector3(40, 0.1, 13), Vector3(-60 + i * 40, -0.05, 0), road)
	Car.box(self, Vector3(760, 0.3, 5), Vector3(300, 0.0, -9), _tex("beton", 0.25, Color("9a9a98")))
	Car.box(self, Vector3(760, 0.3, 5), Vector3(300, 0.0, 9), _tex("beton", 0.25, Color("9a9a98")))
	Car.box(self, Vector3(760, 0.1, 60), Vector3(300, -0.1, -41), Car.mat(Color("3c4238"), 1.0))
	var white := Car.mat(Color("f2f2ea"), 0.7)
	var dash := []
	for i in 84:
		dash.append(Vector3(-50 + i * 8, 0.012, 0))
	_many(_bx(Vector3(3.6, 0.01, 0.16)), white, dash)
	for z in [-6.0, 6.0]:
		Car.box(self, Vector3(740, 0.01, 0.16), Vector3(300, 0.012, z), white)
	var sq := []
	for x in [2.4, 2.9, goal, goal + 0.5, goal + 1.0]:
		for k in 24:
			if (k + int(x * 2)) % 2:
				sq.append(Vector3(x, 0.014, -5.75 + k * 0.5))
	_many(_bx(Vector3(0.5, 0.01, 0.5)), white, sq)
	# Sokak lambaları, yerdeki ışık havuzları, korkuluk.
	var poles := []
	var arms := []
	var heads := []
	var pools := []
	var rails := []
	for i in 28:
		var x := -52.0 + i * 24
		for s in [-1, 1]:
			poles.append(Vector3(x, 3.6, 7.4 * s))
			arms.append(Vector3(x, 7.15, 6.4 * s))
			heads.append(Vector3(x, 7.08, 5.4 * s))
			pools.append(Vector3(x, 0.03, 4.0 * s))
		rails.append(Vector3(x, 0.75, 11.2))
	var steel := Car.mat(Color("5c666c"), 0.5, 0.5)
	_many(_bx(Vector3(0.14, 7.2, 0.14)), steel, poles)
	_many(_bx(Vector3(0.1, 0.1, 2.2)), steel, arms)
	_many(_bx(Vector3(0.35, 0.08, 0.7)), _lit(Color(1.0, 0.86, 0.6)), heads)
	_many(_bx(Vector3(24, 0.35, 0.08)), steel, rails)
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(1.0, 0.78, 0.45, 0.5))
	g.gradient.set_color(1, Color(1.0, 0.7, 0.35, 0.0))
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 64
	g.height = 64
	var glow := _lit(Color.WHITE)
	glow.albedo_texture = g
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var disc := PlaneMesh.new()
	disc.size = Vector2(21, 13)
	_many(disc, glow, pools)
	# Karşı kıyı: ışıklı apartman silueti.
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var town_ := []
	var win := []
	for i in 46:
		var h := r.randf_range(9, 30)
		var w := r.randf_range(9, 15)
		var p := Vector3(-60 + i * 16, h / 2, -r.randf_range(24, 48))
		town_.append(Transform3D(Basis.from_scale(Vector3(w, h, 9)), p))
		for k in 16:
			if r.randf() < 0.55:
				win.append(Vector3(p.x - w / 2 + 1.2 + (k % 4) * (w - 2.4) / 3, 2.5 + (k / 4) * (h - 4) / 4, p.z + 4.53))
	_many(_bx(Vector3.ONE), Car.mat(Color("4c4f5c"), 1.0), town_)
	_many(_bx(Vector3(0.9, 1.2, 0.05)), _lit(Color(1.0, 0.76, 0.4)), win)
	var sea := MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	sea.mesh.size = Vector2(1500, 500)
	sea.position = Vector3(300, -1.5, 262)
	sea.material_override = _skin("deniz", {"dalga": "dalga.png"})
	add_child(sea)
	# Bitiş takı ve pankartlar.
	for q in [[goal, "BİTİŞ"], [-7.0, "GECE YARIŞLARI"]]:
		for s in [-1, 1]:
			Car.box(self, Vector3(0.35, 6.4, 0.35), Vector3(q[0], 3.2, 7.0 * s), Car.mat(Color("c4261d"), 0.5))
		if q[0] > 0:
			Car.box(self, Vector3(0.3, 1.3, 14), Vector3(q[0], 5.8, 0), Car.mat(Color("c4261d"), 0.5))
			var l := _text(self, q[1], Vector3(q[0] - 0.17, 5.8, 0), 0.011, Color("fff6e5"))
			l.rotation.y = -PI / 2
	_lamp(Vector3(-4, 5.0, 0), 13, 2.4, Color("ffe0b0"))
	get_child(-1).name = "follow"
	return self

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
