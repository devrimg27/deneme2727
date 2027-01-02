class_name Salon
extends Node3D
## Garajın gerçek binası: tools/make_garaj.py ile kurulup ışığı pişirilen salon ve açılıp kapanan iki sarmal kepenk.
## Hem garajın içinde hem sokakta aynı salon durur; kepenk açılınca sokaktan içerisi görünür, araba ve insan içeri girer.

const AT := Vector3(5, 0.15, -46.2) # salonun sokaktaki yeri
const LANES := [-9.0, -4.0] # kepenklerin ortası
const HALF := 1.97
const TALL := 3.36
const FRONT := 7.2
const TIME := 1.7 # kepenk kaç saniyede açılır
## Arabanın bakım yeri: ikinci kepengin tam önü, burnu içeri bakar.
static var SPOT := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-4.0, 0, 2.6))
## Lambaların arabaya ve insana vuran hâli: [renk, güç], kepengin iç yüzünün aydınlığı.
const LAMP := [[Color("ffcf90"), 1.0], [Color("ffeccb"), 1.0], [Color("fff1dc"), 1.15], [Color("fff6ea"), 1.2], [Color("fff6ea"), 1.25], [Color("f4f8ff"), 1.15]]
const BLIND := [["kepenk_pas", Color("b98f74")], ["kepenk", Color("b9b6a2")], ["kepenk", Color("c8683a")], ["kepenk", Color("6d97b5")], ["kepenk", Color("d4d8da")], ["kepenk", Color("5a646b")]]

const BRIGHT := [1.05, 1.6, 1.5, 1.5, 1.5, 1.5]

signal moved(up: bool)
var stage := 0
var town := false
var inner: Node3D
var park: Node3D # içerideki arabalar; kepenk açılınca sokaktan da görünür
var cars := {}
var lamps: Array[OmniLight3D] = []
var busy := false # oyuncu ya da arabası içeride
var skins: Array[ShaderMaterial] = []
var blinds: Array[ShaderMaterial] = []
var lift := [0.0, 0.0] # 0 kapalı, 1 açık
var want := [false, false]
var lo := Vector3(-12, 0, -7.2)
var hi := Vector3(2, 3.9, FRONT)

func setup(p: int, street := false) -> Salon:
	stage = p
	town = street
	hi = Vector3(Decor.WIDE[p], Decor.HIGH[p], FRONT)
	lo.z = -7.2 if p < 2 else -11.6
	inner = load("res://models/garaj/salon_%d.glb" % p).instantiate()
	add_child(inner)
	park = Node3D.new()
	add_child(park)
	var light := load("res://models/garaj/salon_%d.png" % p)
	var room := load("res://env/yansima_salon_%d.jpg" % p)
	for m: MeshInstance3D in inner.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var id := m.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			if id == "isik":
				var g := StandardMaterial3D.new()
				g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				g.vertex_color_use_as_albedo = true
				g.albedo_color = Color(2.6, 2.6, 2.6)
				m.set_surface_override_material(i, g)
				continue
			var s := ShaderMaterial.new()
			s.shader = preload("res://scripts/salon.gdshader")
			s.set_shader_parameter("isik", light)
			s.set_shader_parameter("ayna", room)
			s.set_shader_parameter("lo", lo)
			s.set_shader_parameter("hi", hi)
			s.set_shader_parameter("esya", id == "esya")
			if id == "esya":
				s.set_shader_parameter("tex", load("res://models/garaj/esya.jpg"))
			elif id != "duz":
				s.set_shader_parameter("tex", load("res://models/garaj/kap_%s.jpg" % id))
			if street:
				s.set_shader_parameter("sinir", 1.93)
			m.set_surface_override_material(i, s)
			skins.append(s)
	if street: # gece içerideki arabaya ve insana vuran lambalar
		for x: float in [-9.0, -4.0]:
			var l := OmniLight3D.new()
			l.position = Vector3(x, hi.y - 1.0, 0.6)
			l.omni_range = 9.0
			l.light_color = LAMP[p][0]
			l.light_specular = 0.4
			park.add_child(l)
			lamps.append(l)
		for x: float in [-7.6, -2.6]: # tabelanın üstündeki lambalar kapının önünü aydınlatır
			var l := OmniLight3D.new()
			l.position = Vector3(x, 4.7, FRONT + 1.5)
			l.omni_range = 8.5
			l.light_color = Color("ffd9a0")
			l.light_specular = 0.4
			add_child(l)
			lamps.append(l)
	for x in LANES:
		blinds.append(_blind(self, p, x, street))
	for s in skins + blinds:
		s.set_shader_parameter("kuvvet", BRIGHT[p])
	_show()
	return self

## Bir kepenk: sac perde ve ucundaki lastikli çubuk.
static func _blind(n: Node3D, p: int, x: float, street: bool) -> ShaderMaterial:
	var q := QuadMesh.new()
	q.size = Vector2(HALF * 2, TALL)
	q.center_offset = Vector3(0, TALL / 2, 0)
	var b := MeshInstance3D.new()
	b.mesh = q
	b.position = Vector3(x, 0, FRONT + 0.1)
	b.custom_aabb = AABB(Vector3(-HALF, 0, -0.1), Vector3(HALF * 2, TALL, 0.2))
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := ShaderMaterial.new()
	s.shader = preload("res://scripts/kepenk.gdshader")
	s.set_shader_parameter("tex", load("res://models/garaj/kap_%s.jpg" % BLIND[p][0]))
	s.set_shader_parameter("boya", BLIND[p][1])
	s.set_shader_parameter("renk", 0.35 if p == 0 else 1.0)
	s.set_shader_parameter("boy", TALL)
	s.set_shader_parameter("sokak", street)
	var c: Color = LAMP[p][0]
	s.set_shader_parameter("ic", Vector3(c.r, c.g * c.g, c.b * c.b) * 0.85)
	b.material_override = s
	n.add_child(b)
	var bar := Car.box(n, Vector3(HALF * 2, 0.09, 0.07), Vector3(x, 0.045, FRONT + 0.1), Car.mat(Color("26292b"), 0.7, 0.3))
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.set_meta("bar", bar)
	return s

func _show() -> void:
	var sum := 0.0
	for i in 2:
		var a: float = smoothstep(0.0, 1.0, lift[i])
		var y: float = a * (TALL - 0.12)
		blinds[i].set_shader_parameter("acik", y)
		(blinds[i].get_meta("bar") as Node3D).position.y = y + 0.045
		sum += a / 2
	inner.visible = not town or sum > 0.0
	park.visible = inner.visible
	if town and is_inside_tree(): # binanın arka duvarı ve arkasındaki dükkân salonun içine düşer
		get_tree().call_group("garaj_arkasi", "set_visible", not inner.visible)
	for s in skins:
		s.set_shader_parameter("gun", sum * lerpf(1.25, 0.05, Game.night()))

static func bay(c: Dictionary) -> Vector3:
	return Vector3((int(c.get("bay", 3)) - 3) * 3.15, 0, -3.6)

## Garajdaki arabaları kurar, çağrı başına bir tane: ekran takılmaz. skip: bakım yerindeki ya da sürülen.
func fill(skip := -1) -> void:
	var want_ids := {}
	for c in Game.s.garage:
		if not c.has("out") and int(c.id) != skip:
			want_ids[int(c.id)] = c
	for id in cars.keys():
		if not want_ids.has(id):
			cars[id].queue_free()
			cars.erase(id)
	for id in want_ids:
		if not cars.has(id):
			var c: Dictionary = want_ids[id]
			var n := Car.new().build(c, want_ids.size() > 2)
			n.refresh(c)
			park.add_child(n)
			n.position = bay(c)
			n.rotation.y = PI / 2 if c.get("nose", false) else -PI / 2
			cars[id] = n
			return

## Sokaktaki ile içerideki aynı arabaları kullanır.
func take(o: Salon) -> void:
	if o == null or o == self:
		return
	for id in o.cars:
		if cars.has(id):
			cars[id].queue_free()
		o.cars[id].reparent(park, false)
		cars[id] = o.cars[id]
		cars[id].visible = true
	o.cars = {}

## Salonun parlaklığı sokağın ışık ayarına uydurulur.
func tone(env: Environment) -> void:
	var dark := Game.night()
	for l in lamps:
		l.visible = dark > 0.25
		l.light_energy = LAMP[stage][1] * dark * 1.3
	var k: float = BRIGHT[stage] * 1.15 / env.tonemap_exposure * lerpf(1.0, 1.75, dark)
	if absf(k - toned) > 0.02:
		toned = k
		for s in skins + blinds:
			s.set_shader_parameter("kuvvet", k)
var toned := 1.0

func step(dt: float) -> void:
	var go := false
	for i in 2:
		var t := 1.0 if want[i] else 0.0
		if lift[i] != t:
			if lift[i] in [0.0, 1.0]:
				moved.emit(want[i])
			lift[i] = move_toward(lift[i], t, dt / TIME)
			go = true
	if go:
		_show()

## Kepenkleri bir anda verilen hâle getirir (ekran değişirken aynı yerden sürsün).
func put(l: Array) -> void:
	lift = l.duplicate()
	want = l.map(func(x): return x > 0.0)
	_show()

## Hangi kepengin önünde durduğu (yoksa -1).
static func near(q: Vector3) -> int:
	for i in 2:
		if absf(q.x - LANES[i]) < HALF + 0.3:
			return i
	return -1

func lane(x: float, pad := 0.0) -> int:
	for i in 2:
		if absf(x - LANES[i]) < HALF - pad:
			return i
	return -1

func is_open(i: int) -> bool:
	return i >= 0 and lift[i] > 0.62

## q: salona göre yer. Yaklaşan kapı açılır, uzaklaşınca kapanır. reach: kaç metreden görür.
func watch(q: Vector3, reach: float, allow := true) -> void:
	for i in 2:
		var side := absf(q.x - LANES[i])
		var other := absf(q.x - LANES[1 - i])
		var far := absf(q.z - FRONT)
		var near := side < HALF + 1.4 and side <= other and far < reach
		if near and allow:
			want[i] = true
		elif (not allow or far > reach + 1.5 or side > HALF + 2.6) and not (side < HALF + 0.5 and far < 3.2):
			want[i] = false

## Sokaktaki haritanın garaj kısmı: 1 basılır, 2 duvar. q salona göre.
func cell(q: Vector3) -> int:
	if q.z > FRONT - 0.15:
		return 1 if is_open(lane(q.x)) else 2
	if q.x < lo.x + 0.25 or q.x > 1.7 or q.z < lo.z + 0.25 or not (busy or is_open(0) or is_open(1)):
		return 2
	for r in SalonData.SOLID[stage]:
		if q.x > r[0] and q.x < r[2] and q.z > r[1] and q.z < r[3]:
			return 2
	return 1
