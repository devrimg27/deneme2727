class_name Lunapark
extends Node3D
## Şehre ara sıra gelen gezici lunapark: dönme dolap, çarpışan arabalar, gondol, fincanlar, atış, pamuk şeker.
## Mevsimde dört gün kalır, kışın gelmez. Alan her zaman oradadır. Parçalar tools/make_lunapark.py ile hazırlanır.

const AT := Vector3(287, 0, -180)
const DIR := "res://models/lunapark/"
const YEAR := 28
## Yılın hangi günleri burada: güz, bahar, yaz.
const STAYS := [[3, 6], [17, 20], [24, 27]]
const OPENS := 720.0 # 12:00
const HALF := Vector2(30.5, 32.5)
const PRICE := {"dolap": 150, "araba": 200, "gemi": 150, "fincan": 120, "atis": 200, "seker": 80}
const NAME := {"dolap": "Dönme Dolap", "araba": "Çarpışan Arabalar", "gemi": "Gondol", "fincan": "Dönen Fincanlar", "atis": "Atış", "seker": "Pamuk Şeker"}
## Nerede duruyor: [yer, dönüş, önündeki biniş yeri]
const PUT := {"dolap": [Vector3(0, 0, -25), 0.0, Vector3(0, 0, -18.4)], "araba": [Vector3(-19, 0, 2), PI / 2, Vector3(-9.9, 0, 2)], "gemi": [Vector3(18, 0, -6), -PI / 2, Vector3(11.6, 0, -6)],
	"fincan": [Vector3(18, 0, 12), 0.0, Vector3(11.2, 0, 12)], "atis": [Vector3(-16, 0, 21), PI / 2, Vector3(-13.0, 0, 21)], "seker": [Vector3(11.5, 0, 23), -PI / 2, Vector3(9.9, 0, 23)]}
const TUNES := ["c8202a", "f2b21b", "1f5fb4", "3f9b4c", "e0559a", "ee7420", "6a3fa0", "17908c"]

# --- Takvim ---
static func stay(day: int) -> Array:
	var d := (day - 1) % YEAR + 1
	for q in STAYS:
		if d >= q[0] and d <= q[1]:
			return [day - d + q[0], day - d + q[1]]
	return []

static func here(day := -1) -> bool:
	return not stay(int(Game.s.day) if day < 0 else day).is_empty()

static func open() -> bool:
	return here() and float(Game.s.time) >= OPENS

static func next_day() -> int:
	var d := int(Game.s.day)
	while not here(d):
		d += 1
	return d

static func about() -> String:
	if not here():
		var n := next_day() - int(Game.s.day)
		return "Lunapark %s" % ("yarın geliyor" if n == 1 else "%d gün sonra gelecek" % n)
	var last: bool = int(Game.s.day) == int(stay(Game.s.day)[1])
	return ("Şu an açık" if open() else "Saat 12:00'de açılır") + (", bugün son gün!" if last else ", %d. güne kadar burada" % int(stay(Game.s.day)[1]))

static func morning(news: Array) -> void:
	if not here():
		return
	var q := stay(Game.s.day)
	if int(Game.s.day) == int(q[0]):
		news.append("Şehre lunapark geldi! İş Merkezi'nin doğusundaki Panayır Alanı'nda kurulu, 12:00'de açılıyor. %d. günün gecesi toplanıp gidecek." % int(q[1]))
	elif int(Game.s.day) == int(q[1]):
		news.append("Lunaparkın son günü, bu gece toplanıyor.")

static func data() -> Dictionary:
	return Game.s.get_or_add("lunapark", {"tokus": 0, "atis": 0, "ayi": 0, "binis": 0})

## Alanın içi: ağaç dikilmez, zemini asfalttır.
static func inside(x: float, z: float, more := 0.0) -> bool:
	return absf(x - AT.x) < HALF.x + more and absf(z - AT.z + 2.5) < HALF.y + more

static func gate() -> Vector3:
	return AT + Vector3(0, 0, 31.5)

static func door(id: String) -> Vector3:
	return AT + PUT[id][2]

# --- Sahne ---
class Kutu extends RefCounted:
	var half := 1.0
	var extent := Vector3.ONE
	var lite := true

var world: Node
var things := [] # çarpışma
var parts := {} # ad -> Mesh
var up: Node3D # kurulu lunapark
var skins := {}
var key := ""
var wheel: Node3D
var ship: Node3D
var table: Node3D
var cabins: MultiMesh
var cups: MultiMesh
var cups_n: MultiMeshInstance3D
var cars_n: MultiMesh
var cans_n: MultiMesh
var balls_n: MultiMesh
var seated := [] # [düğüm, neyin üstünde, sıra]
var lights := []
var crowd := []
var tune: AudioStreamPlayer3D
var hum: AudioStreamPlayer3D
var tap: AudioStreamPlayer3D
var turn := 0.0
var swing := 0.0
var clock := 0.0
var spin := 0.0
var cup := [0.0, 0.9, 2.1, 3.3, 4.2, 5.4]
var me := Vector3.INF

static var _meshes := {}
static func meshes() -> Dictionary:
	if _meshes.is_empty():
		var n: Node = Kit.scene(DIR + "lunapark.glb").instantiate()
		for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(q.name)] = q.mesh
		n.free()
	return _meshes

func setup(w: Node) -> Lunapark:
	world = w
	_pad()
	return self

func _skin(id: String) -> Material:
	if not skins.has(id):
		if id == "boya":
			skins[id] = ShaderMaterial.new()
			skins[id].shader = preload("res://scripts/lunapark_boya.gdshader")
		elif id == "sac":
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.roughness = 0.34
			m.metallic_specular = 0.45
			m.metallic = 0.55
			m.albedo_texture = load("res://models/garaj/kap_sac.jpg")
			skins[id] = m
		else:
			var m := ShaderMaterial.new()
			m.shader = preload("res://scripts/lunapark.gdshader")
			if id != "ampul":
				m.set_shader_parameter("levha", true)
				m.set_shader_parameter("tex", load(DIR + id + ".jpg"))
			skins[id] = m
	return skins[id]

## Lunapark kurulmadan da bütün malzemeleri (açılışta hazırlansın diye).
func skin_all() -> Array:
	var out := []
	for id in meshes():
		for s in meshes()[id].get_surface_count():
			var q := _skin(meshes()[id].surface_get_material(s).resource_name)
			if q and not q in out:
				out.append(q)
	return out

func _dress(mesh: Mesh, put: Callable) -> void:
	for i in mesh.get_surface_count():
		put.call(i, _skin(mesh.surface_get_material(i).resource_name))

func _one(id: String, p: Node3D, at := Vector3.ZERO, yaw := 0.0, far := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = meshes()[id]
	_dress(n.mesh, n.set_surface_override_material)
	n.position = at
	n.rotation.y = yaw
	if far > 0:
		n.visibility_range_end = far
	p.add_child(n)
	return n

func _many(id: String, n: int, p: Node3D, far := 0.0) -> MultiMesh:
	var mesh: Mesh = meshes()[id].duplicate()
	_dress(mesh, mesh.surface_set_material)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = n
	var q := MultiMeshInstance3D.new()
	q.multimesh = mm
	if far > 0:
		q.visibility_range_end = far
	p.add_child(q)
	for i in n:
		mm.set_instance_color(i, Color(TUNES[i % TUNES.size()]).srgb_to_linear() * 1.15)
	return mm

## Alanın asfaltı ve tabelası: lunapark yokken de durur.
func _pad() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
		for v: Vector3 in [a, b, c, a, c, d]:
			st.set_normal(n)
			st.set_uv(Vector2(v.x, v.z) / 4.0)
			st.set_uv2(Vector2(0, 0))
			st.set_color(Color(0.5, 0.5, 0.51, 1.0))
			st.add_vertex(v)
	var x0 := AT.x - HALF.x
	var x1 := AT.x + HALF.x
	var z0 := AT.z - 2.5 - HALF.y
	var z1 := AT.z - 2.5 + HALF.y
	for i in 6:
		for k in 6:
			var a := Vector3(lerpf(x0, x1, i / 6.0), 0, lerpf(z0, z1, k / 6.0))
			var b := Vector3(lerpf(x0, x1, (i + 1) / 6.0), 0, lerpf(z0, z1, (k + 1) / 6.0))
			put.call(a, Vector3(b.x, 0, a.z), b, Vector3(a.x, 0, b.z), Vector3.UP)
	put.call(Vector3(AT.x - 6, 0.02, z1), Vector3(AT.x + 6, 0.02, z1), Vector3(AT.x + 6, 0.02, -147.2), Vector3(AT.x - 6, 0.02, -147.2), Vector3.UP)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	var top: ShaderMaterial = world._skin("sehir", {"col": "yuzey.jpg", "nor": "yuzey_n.jpg", "glow": "isik.jpg", "shade": "golge.jpg", "leke": "leke.jpg", "acik": true})
	top.set_shader_parameter("ground", true)
	top.render_priority = 1
	n.material_override = top
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 380
	add_child(n)
	# Beton kenar taşı
	var rim := Node3D.new()
	add_child(rim)
	var grey := Car.mat(Color("8d8a82"), 0.9)
	for q in [[Vector3(0.3, 0.34, HALF.y * 2), Vector3(x0, -0.07, (z0 + z1) / 2)], [Vector3(0.3, 0.34, HALF.y * 2), Vector3(x1, -0.07, (z0 + z1) / 2)], [Vector3(HALF.x * 2, 0.34, 0.3), Vector3(AT.x, -0.07, z0)],
		[Vector3(HALF.x - 6, 0.34, 0.3), Vector3(x0 + (HALF.x - 6) / 2, -0.07, z1)], [Vector3(HALF.x - 6, 0.34, 0.3), Vector3(x1 - (HALF.x - 6) / 2, -0.07, z1)]]:
		Car.box(rim, q[0], q[1], grey)
	var steel := Car.mat(Color("6c7277"), 0.5)
	for s in [-1.7, 1.7]:
		Car.box(rim, Vector3(0.1, 3.3, 0.1), Vector3(AT.x + 15 + s, 1.65, z1 - 0.9), steel)
	Venue._pack(rim)
	rim.get_child(-1).visibility_range_end = 260
	var b := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(4.4, 0.85)
	b.mesh = quad
	b.material_override = _skin("yazi_alan")
	b.position = Vector3(AT.x + 15, 2.85, z1 - 0.84)
	b.visibility_range_end = 200
	add_child(b)
	var back: MeshInstance3D = b.duplicate()
	back.rotation.y = PI
	back.position.z -= 0.12
	add_child(back)

func _solid(x: float, z: float, hx: float, hz: float, yaw := 0.0) -> void:
	var k := Kutu.new()
	k.half = hx
	k.extent = Vector3(hx, 2, hz)
	things.append({"pos": AT + Vector3(x, 0, z), "angle": yaw, "car": k, "man": null})

## Kurulum: duran her şey malzemesine göre tek parçada toplanır.
func _build() -> void:
	up = Node3D.new()
	add_child(up)
	up.position = AT
	var sets := {}
	var glue := func(id: String, xf: Transform3D) -> void:
		var mesh: Mesh = meshes()[id]
		for i in mesh.get_surface_count():
			var k: String = mesh.surface_get_material(i).resource_name
			if not sets.has(k):
				sets[k] = SurfaceTool.new()
			sets[k].append_from(mesh, i, xf)
	var at := func(id: String) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, PUT[id][1]), PUT[id][0])
	for q in [["dolap_ayak", "dolap"], ["pist", "araba"], ["gemi_ayak", "gemi"], ["fincan_ayak", "fincan"], ["atis", "atis"], ["seker", "seker"]]:
		glue.call(q[0], at.call(q[1]))
	glue.call("tak", Transform3D(Basis(), Vector3(0, 0, 28.5)))
	glue.call("gise", Transform3D(Basis(Vector3.UP, -0.35), Vector3(7.9, 0, 27.2)))
	for s in [-1, 1]:
		glue.call("romork", Transform3D(Basis(Vector3.UP, s * 0.2), Vector3(s * 20.5, 0, -28)))
	glue.call("isik", Transform3D())
	for z in [[26, 7], [12, 8], [-3, 8], [-16, 9]]:
		for s in [-1, 1]:
			glue.call("direk", Transform3D(Basis(), Vector3(s * z[1], 0, z[0])))
			_solid(s * z[1], z[0], 0.2, 0.2)
	var mesh := ArrayMesh.new()
	for k in sets:
		sets[k].commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _skin(k))
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.visibility_range_end = 420
	up.add_child(n)
	# Çit
	var line := []
	for i in 14:
		for s in [-1, 1]:
			line.append([s * (6.9 + i * 2.0), 29.2, 0.0] if i < 12 else [s * 29.3, 28.0 - i * 2.0, PI / 2])
	for i in 32:
		for s in [-1, 1]:
			if i < 30:
				line.append([s * 29.3, 28.0 - i * 2.0, PI / 2])
	for i in 29:
		line.append([-28.2 + i * 2.0, -32.6, 0.0])
	var cit := _many("cit", line.size(), up, 120)
	for i in line.size():
		cit.set_instance_transform(i, Transform3D(Basis(Vector3.UP, line[i][2]), Vector3(line[i][0], 0, line[i][1])))
		cit.set_instance_color(i, Color.WHITE)
	for s in [-1, 1]:
		_solid(s * 17.6, 29.2, 11.8, 0.25)
		_solid(s * 29.3, -2, 31.0, 0.25, PI / 2)
		_solid(s * 5.2, 28.5, 0.6, 0.6)
		_solid(s * 20.5, -28, 3.3, 1.3, s * 0.2)
		for k in 3: # girişteki dubalar: insan geçer, araba geçmez
			_solid(s * (0.75 + k * 1.45), 29.6, 0.12, 0.12)
	_solid(0, -32.6, 29.3, 0.25)
	_solid(7.9, 27.2, 0.85, 0.85, -0.35)
	_solid(0, -25, 6.9, 5.3)
	_solid(-19, 2, 10.9, 7.4, PI / 2)
	_solid(18, -6, 5.1, 4.9, PI / 2)
	for k in 3:
		_solid(18, 12, 5.6, 2.9, k * PI / 3)
	_solid(-16, 21, 3.25, 1.8, PI / 2)
	_solid(11.5, 23, 1.35, 0.9, PI / 2)
	var post := CylinderMesh.new()
	post.top_radius = 0.09
	post.bottom_radius = 0.11
	post.height = 0.85
	post.radial_segments = 12
	post.material = Car.mat(Color("d8231f"), 0.5)
	for x in [-3.65, -2.2, -0.75, 0.75, 2.2, 3.65]:
		var p := MeshInstance3D.new()
		p.mesh = post
		p.position = Vector3(x, 0.42, 29.6)
		p.visibility_range_end = 70
		up.add_child(p)
	# Dönenler
	wheel = Node3D.new()
	up.add_child(wheel)
	wheel.position = PUT.dolap[0] + Vector3(0, 12.6, 0)
	_one("dolap_cark", wheel, Vector3.ZERO, 0.0, 700)
	cabins = _many("kabin", 16, up, 600)
	ship = Node3D.new()
	up.add_child(ship)
	ship.position = PUT.gemi[0] + Vector3(0, 8.2, 0)
	ship.rotation.y = PUT.gemi[1]
	_one("gemi", ship, Vector3.ZERO, 0.0, 300)
	table = Node3D.new()
	up.add_child(table)
	table.position = PUT.fincan[0]
	_one("fincan_tabla", table, Vector3.ZERO, 0.0, 220)
	cups = _many("fincan", 6, table, 160)
	cars_n = _many("araba", 7, up, 120)
	cans_n = _many("teneke", 15, up, 40)
	balls_n = _many("balon", 7, up, 45)
	_cans()
	# Yolcular
	for i in 7:
		_rider("tut", i, "araba", i)
	for i in [0, 1, 3, 4, 6, 7]:
		_rider("kol" if i % 2 else "otur", i, "gemi", i)
	for i in [1, 2, 4, 6, 7, 9, 11, 14]:
		_rider("otur", i, "dolap", i)
	for i in [1, 2, 4, 5]:
		_rider("otur", i + 1, "fincan", i)
	for q in [[Vector3(0, 5.0, 18), "ffcf8a", 19.0], [Vector3(-18, 3.6, 2), "ffe2b0", 14.0], [Vector3(2, 5.4, -3), "ffc078", 19.0], [Vector3(0, 4.6, 33), "ffcf8a", 11.0], [Vector3(-12.6, 2.6, 21), "ffe2b0", 9.0], [Vector3(6, 5.4, -18), "ffb27a", 16.0]]:
		var l := OmniLight3D.new()
		l.position = q[0]
		l.light_color = Color(q[1])
		l.omni_range = q[2]
		l.omni_attenuation = 0.9
		l.light_energy = 0.0
		l.distance_fade_enabled = true
		l.distance_fade_begin = 90.0
		l.distance_fade_length = 30.0
		up.add_child(l)
		lights.append(l)
	tune = _voice("vals", Vector3(0, 6, 4), 11.0, 130.0, true)
	hum = _voice("vinlama", Vector3(-15, 1, 2), 3.0, 40.0, true)
	tap = _voice("", Vector3.ZERO, 6.0, 60.0, false)
	_line_up()
	_move(0.0)

func _voice(id: String, at: Vector3, size: float, far: float, loop: bool) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "Dis"
	p.unit_size = size
	p.max_distance = far
	p.position = at
	if id != "":
		p.stream = clip(id, loop)
	up.add_child(p)
	return p

static func clip(id: String, loop := false) -> AudioStreamOggVorbis:
	var s: AudioStreamOggVorbis = load("res://audio/lunapark/%s.ogg" % id)
	s.loop = loop
	return s

func noise(id: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	if not Game.s.get("sound", true) or tap == null:
		return
	tap.stream = clip(id)
	tap.position = at
	tap.volume_db = db
	tap.pitch_scale = pitch
	tap.play()

static var _faces := {}
## Yolcunun malzemeleri: aynı insanın kendi dokuları.
static func _clothes(who: String) -> Dictionary:
	if not _faces.has(who):
		var q := {}
		var n: Node = Kit.scene("res://models/insan/%s.glb" % who).instantiate()
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var mt: BaseMaterial3D = m.mesh.surface_get_material(i).duplicate()
				if mt.resource_name.begins_with("sac"):
					mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mt.alpha_scissor_threshold = 0.4
					mt.cull_mode = BaseMaterial3D.CULL_DISABLED
				q[mt.resource_name] = mt
		n.free()
		_faces[who] = q
	return _faces[who]

const WHO := {"otur": ["y1", "y5", "y6", "y9"], "tut": ["y2", "y5", "y8", "y1"], "kol": ["y6", "y9", "y10"]}
func _rider(pose: String, i: int, on: String, seat: int) -> void:
	var who: String = WHO[pose][i % WHO[pose].size()]
	var n := MeshInstance3D.new()
	n.mesh = load(DIR + "oturan_%s_%s.res" % [pose, who])
	var c := _clothes(who)
	for k in n.mesh.get_surface_count():
		n.set_surface_override_material(k, c.get(n.mesh.surface_get_name(k)))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 46 if on != "dolap" else 60
	n.visible = false
	({"gemi": ship, "fincan": table}.get(on, up) as Node3D).add_child(n)
	seated.append([n, on, seat])
	if on == "gemi":
		n.transform = bench(seat)

## Gemideki sıra: kamera ve yolcular buna oturur (tools/make_lunapark.py ile aynı eğri).
const ROWS := [-0.72, -0.54, -0.36, -0.18, 0.18, 0.36, 0.54, 0.72]
static func bench(i: int, side := 99.0) -> Transform3D:
	var t: float = ROWS[i % 8]
	var e := -PI / 2 + t * 5.4 / 7.05 * 1.02
	var d := Vector3(cos(e), sin(e), 0)
	var f := Vector3(-sin(e), cos(e), 0) * (-1.0 if t > 0 else 1.0)
	var z := side if side < 50 else (0.34 if i % 2 else -0.34)
	return Transform3D(Basis(f.cross(d).normalized() * -1.0, -d, f).orthonormalized(), d * (7.05 - 0.62 + 0.45) + Vector3(0, 0, z))

# --- Çarpışan arabalar ---
class Tos extends RefCounted:
	var p := Vector2.ZERO
	var a := 0.0
	var v := Vector2.ZERO
	var w := 0.0
	var slip := 0.0
	var back := 0.0
	var goal := Vector2.ZERO
	var think := 0.0
	var hits := 0
	var still := 0.0
	var gas := 0.0
	var steer := 0.0

const ARENA := Vector2(10.0 - 0.98, 6.5 - 0.98)
var tos: Array[Tos] = []

func _line_up() -> void:
	tos.clear()
	for i in 7:
		var b := Tos.new()
		b.p = Vector2(-7.5 + (i % 4) * 5.0, -3.6 if i < 4 else 3.4)
		b.a = PI / 2 if i >= 4 else -PI / 2
		b.goal = Vector2(randf_range(-8, 8), randf_range(-4, 4))
		tos.append(b)

## Bir arabanın bir karesi. gas, steer: -1..1
static func roll(b: Tos, dt: float) -> float:
	b.slip = maxf(0.0, b.slip - dt)
	var f := Vector2(cos(b.a), -sin(b.a))
	var s := Vector2(-f.y, f.x)
	var vf := (b.v.dot(f) + b.gas * 6.2 * dt) * exp(-1.65 * dt)
	var vs := b.v.dot(s) * exp(-(1.4 if b.slip > 0 else 7.5) * dt)
	b.v = f * vf + s * vs
	b.w = lerpf(b.w, -b.steer * 2.5 * clampf(0.45 + absf(vf) * 0.3, 0.0, 1.0) * (-1.0 if vf < -0.3 else 1.0), minf(1.0, dt * (1.6 if b.slip > 0 else 8.0)))
	b.a += b.w * dt
	b.p += b.v * dt
	var bang := 0.0
	for k in 2:
		if absf(b.p[k]) > ARENA[k]:
			b.p[k] = signf(b.p[k]) * ARENA[k]
			if b.v[k] * b.p[k] > 0:
				bang = maxf(bang, absf(b.v[k]))
				b.v[k] *= -0.55
				b.slip = maxf(b.slip, 0.25)
	return bang

## Tokuşma: ikisi de savrulur, hızla gelen çarpmış sayılır. Dönen: [çarpan, hız] ya da boş.
static func bump(a: Tos, b: Tos) -> Array:
	var d := b.p - a.p
	var l := d.length()
	if l > 1.72:
		return []
	var n := d / maxf(l, 0.001)
	a.p -= n * (1.72 - l) / 2
	b.p += n * (1.72 - l) / 2
	var into := (a.v - b.v).dot(n)
	if into <= 0.05:
		return []
	var who := a if a.v.dot(n) > -b.v.dot(n) else b
	var j := n * into * 0.88
	a.v -= j
	b.v += j
	var hard := clampf(into / 3.0, 0.0, 1.3)
	a.w += Vector2(cos(a.a), -sin(a.a)).cross(-n) * -hard * 2.6
	b.w += Vector2(cos(b.a), -sin(b.a)).cross(n) * -hard * 2.6
	a.slip = maxf(a.slip, hard * 0.55)
	b.slip = maxf(b.slip, hard * 0.55)
	return [who, into]

func _brain(b: Tos, dt: float) -> void:
	b.think -= dt
	b.back -= dt
	if b.think < 0:
		b.think = randf_range(1.2, 3.2)
		var o: Tos = tos.pick_random()
		b.goal = o.p if o != b and randf() < 0.7 else Vector2(randf_range(-8, 8), randf_range(-4.5, 4.5))
	b.still = b.still + dt if b.v.length() < 0.5 else 0.0
	if b.still > 0.7:
		b.still = 0.0
		b.back = randf_range(0.6, 1.2)
		b.steer = [-1.0, 1.0].pick_random()
	if b.back > 0:
		b.gas = -0.8
		return
	var d := b.goal - b.p
	var turn_ := wrapf(atan2(-d.y, d.x) - b.a, -PI, PI)
	b.steer = clampf(-turn_ * 1.8, -1, 1)
	b.gas = 0.9 if absf(turn_) < 1.3 else 0.45

func _bumpers(dt: float, run: bool) -> void:
	for i in tos.size():
		var b := tos[i]
		if not run:
			b.gas = 0.0
			b.steer = 0.0
		elif not (ride == "araba" and i == 0):
			_brain(b, dt)
		var bang := roll(b, dt)
		if ride == "araba" and i == 0 and bang > 1.2:
			shake = maxf(shake, bang * 0.25)
			noise("tokus1", _pit(b.p), -6.0, randf_range(0.9, 1.1))
	for i in tos.size():
		for k in range(i + 1, tos.size()):
			var q := bump(tos[i], tos[k])
			if q.is_empty() or q[1] < 0.9:
				continue
			noise("tokus%d" % (randi() % 2), _pit(tos[i].p), clampf(q[1] * 4.0 - 14.0, -14, 2), randf_range(0.88, 1.12))
			if ride == "araba" and i == 0:
				shake = maxf(shake, q[1] * 0.3)
				if q[0] == tos[0] and left > 0:
					score += 1
					say = ["Tokuş!", "Güm!", "Aldın onu!", "Bir daha!"][randi() % 4] if q[1] < 3.6 else "Of, sağlam vurdun!"
					say_t = 0.9
	for i in tos.size():
		var b := tos[i]
		cars_n.set_instance_transform(i, Transform3D(Basis(Vector3.UP, b.a + PUT.araba[1]), _pit(b.p) + Vector3(0, 0.3, 0)))

func _pit(p: Vector2) -> Vector3:
	return PUT.araba[0] + Vector3(p.x, 0, p.y).rotated(Vector3.UP, PUT.araba[1])

# --- Atış ---
var cans := [] # {p, v, r, w, down}
var balls := []

func _cans() -> void:
	cans.clear()
	balls.clear()
	for i in 15:
		cans.append({"p": Vector3(-2.2 + (i % 5) * 1.1, [0.975, 1.525, 2.075][i / 5], -1.28), "v": Vector3.ZERO, "r": 0.0, "w": 0.0, "down": false})
		cans_n.set_instance_color(i, Color(TUNES[i % 5]).srgb_to_linear() * 1.2)
	for i in 7:
		balls.append({"p": Vector3(-2.55 + i * 0.85, 2.5, -1.38), "down": false})
	_show_targets()

func _booth(p: Vector3) -> Vector3:
	return PUT.atis[0] + p.rotated(Vector3.UP, PUT.atis[1])

func _show_targets() -> void:
	var y: float = PUT.atis[1]
	for i in cans.size():
		var q: Dictionary = cans[i]
		cans_n.set_instance_transform(i, Transform3D(Basis(Vector3.UP, y) * Basis(Vector3.BACK, q.r), _booth(q.p)))
	for i in balls.size():
		var q: Dictionary = balls[i]
		balls_n.set_instance_transform(i, Transform3D(Basis(Vector3.UP, y).scaled(Vector3.ONE * (0.001 if q.down else 1.0)), _booth(q.p + Vector3(0, sin(clock * 2.0 + i) * 0.02, 0))))

func _fall(dt: float) -> void:
	for q in cans:
		if q.down and q.p.y > 0.2:
			q.v.y -= 9.8 * dt
			q.p += q.v * dt
			q.r += q.w * dt
			if q.p.z < -1.42:
				q.p.z = -1.42
				q.v.z *= -0.3
	_show_targets()

## Namlunun doğrultusu neye değiyor? Dönen: {kind, i} ya da boş.
static func aimed(from: Vector3, d: Vector3, cans_: Array, balls_: Array) -> Dictionary:
	var best := {}
	var far := INF
	for k in 2:
		var list: Array = [cans_, balls_][k]
		for i in list.size():
			if list[i].down:
				continue
			var c: Vector3 = list[i].p + (Vector3(0, 0.088, 0) if k == 0 else Vector3.ZERO)
			var s := (c.z - from.z) / d.z
			var h := from + d * s - c
			var hit: bool = absf(h.x) < 0.072 and absf(h.y) < 0.1 if k == 0 else h.length() < 0.125
			if hit and s < far:
				far = s
				best = {"kind": ["teneke", "balon"][k], "i": i, "side": h.x}
	return best

# --- Her kare ---
func sync() -> void:
	var k := "%s" % [here()]
	if k == key:
		return
	key = k
	if here():
		_build()
		crowd = _people()
		world.city.folk.append_array(crowd)
		return
	for q in crowd:
		world.city._drop(q)
		world.city.folk.erase(q)
	crowd = []
	things.clear()
	if up:
		up.queue_free()
	up = null
	tune = null
	hum = null
	tap = null
	seated.clear()
	lights.clear()

func _people() -> Array:
	var out := []
	var spots := [[-3.0, 20.0, 1.2, 1], [3.4, 14.5, -2.0, 1], [-4.5, 7.0, 0.4, 1], [4.6, 3.5, 2.6, 1], [-2.6, -5.0, 1.0, 1], [5.5, -12.0, -0.6, 0], [-5.5, -14.5, 0.8, 0], [6.4, 18.5, -1.9, 0], [-7.2, 15.5, 2.2, 0]]
	var n := 40
	for q in spots:
		for k in 1 + q[3]:
			var p := AT + Vector3(q[0], 0, q[1]) + Vector3(sin(q[2]), 0, cos(q[2])) * (0.0 if q[3] == 0 else (0.5 if k else -0.5))
			out.append({"pos": p, "turn": q[2] + (PI if k else 0.0), "look": City.extra(n), "pose": "" if q[3] else ["mesaj", "bekle", "ara", ""][n % 4], "chat": n if q[3] else -1, "car": null, "man": null, "racer": true})
			n += 3
	# Çalışanlar: dolapçı, pistin başındaki, atışçı, şekerci
	for q in [[Vector3(2.0, 0, -18.7), 0.0], [Vector3(-10.1, 0, -5.5), PI / 2], [Vector3(-15.1, 0.12, 23.6), PI / 2], [Vector3(13.1, 0, 23.4), -PI / 2], [Vector3(11.9, 0, -2.6), -PI / 2]]:
		out.append({"pos": AT + q[0], "turn": q[1], "look": City.extra(n), "pose": "bekle", "chat": -1, "car": null, "man": null, "racer": true, "calisan": true})
		n += 5
	return out

func step(dt: float, at: Vector3) -> void:
	me = at
	sync()
	if up == null:
		return
	var d := Vector2(at.x - AT.x, at.z - AT.z).length()
	up.visible = d < 720
	if not up.visible:
		return
	var run := open()
	clock += dt
	var night: float = Game.night()
	for id in ["ampul", "boya"]:
		skins[id].set_shader_parameter("acik", 1.0 if run else 0.0)
	for id in skins:
		if id.begins_with("yazi") and id != "yazi_alan":
			skins[id].set_shader_parameter("acik", 1.0 if run else 0.0)
	for l: OmniLight3D in lights:
		l.light_energy = 4.6 * night if run and not World.lite else 0.0
		l.visible = l.light_energy > 0.05
	for q in crowd:
		q["off"] = 0 if run or q.has("calisan") else int(Game.s.day) + 1
	var loud: bool = run and Game.s.get("sound", true) and d < 135
	for p: AudioStreamPlayer3D in [tune, hum]:
		if loud != p.playing:
			if loud:
				p.play(randf() * 5.0)
			else:
				p.stop()
	tune.volume_db = (-9.0 if ride == "" else -14.0) + (-14.0 if quiet else 0.0)
	for q in seated:
		q[0].visible = run and d < 75 and not (q[1] == ride and q[2] == mine)
	if d < 420 or ride != "":
		_move(dt if run else 0.0)
	if ride != "":
		_ride(dt)

var quiet := false # ezan okunurken müzik kısılır

## Dolap, gemi, fincanlar, arabalar. Gemi kendi kendine beş dakikada bir turu gibi salınır: hızlanır, durur, yolcu değişir.
func _move(dt: float) -> void:
	turn += dt * TAU / 52.0
	wheel.rotation.z = turn
	for i in 16:
		var a := turn + i * TAU / 16
		var p := wheel.position + Vector3(cos(a), sin(a), 0) * 10.4
		# Kabin askıda hafifçe sallanır.
		cabins.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, 0.035 * sin(clock * 1.3 + i * 1.7)), p))
	if ride != "gemi":
		swing = _amp(fmod(clock, 46.0)) * sin(clock * 1.5)
	ship.rotation = Vector3(0, PUT.gemi[1], 0)
	ship.rotate_object_local(Vector3.BACK, swing)
	var k := smoothstep(0.0, 4.0, fmod(clock, 40.0)) * smoothstep(40.0, 35.0, fmod(clock, 40.0)) if ride != "fincan" else 1.0
	spin += dt * 0.75 * k
	table.rotation.y = spin
	for i in 6:
		if not (ride == "fincan" and i == 0):
			cup[i] -= dt * (1.1 + 0.25 * i) * k
		cups.set_instance_transform(i, saucer(i))
	_bumpers(minf(dt, 0.05), dt > 0)
	for q in seated:
		if not q[0].visible:
			continue
		match q[1]:
			"araba":
				var b := tos[q[2]]
				q[0].transform = Transform3D(Basis(Vector3.UP, b.a + PUT.araba[1]), _pit(b.p) + Vector3(0, 0.37, 0)) * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-0.33, 0, 0))
			"dolap":
				q[0].transform = cabin(q[2], 0.5)
			"fincan":
				q[0].transform = saucer(q[2]) * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-0.66, 0.13, 0))

static func _amp(t: float) -> float:
	return 1.02 * smoothstep(2.0, 17.0, t) * smoothstep(44.0, 32.0, t)

func cabin(i: int, back: float, yaw := 0.0) -> Transform3D:
	var a := turn + i * TAU / 16
	return Transform3D(Basis(Vector3.UP, yaw), wheel.position + Vector3(cos(a), sin(a), 0) * 10.4) * Transform3D(Basis(), Vector3(0, -1.96, -back))

func saucer(i: int) -> Transform3D:
	var a := i * TAU / 6
	return Transform3D(Basis(Vector3.UP, cup[i]), Vector3(cos(a) * 3.35, 0.37, sin(a) * 3.35))

# --- Binmek ---
var m: Node
var ride := ""
var mine := 0
var left := 0.0
var total := 0.0
var score := 0
var say := ""
var say_t := 0.0
var shake := 0.0
var look := Vector2.ZERO
var shots := 0
var cool := 0.0
var kick := 0.0
var push := 0.0
var gun: MeshInstance3D
var driver: MeshInstance3D
var glow: OmniLight3D
var ui: Ekran
var done := false
var date := false

func near(p: Vector3) -> String:
	if up == null or ride != "" or not inside(p.x, p.z):
		return ""
	for id in PUT:
		if p.distance_to(door(id)) < 2.3:
			return id
	return ""

const ABOUT := {"dolap": "24 metreye çıkarsın, bütün şehir ayağının altında. Bir tur döner.", "araba": "75 saniye: kim kime dum duma. Kaç kişiye tokuşacaksın bakalım.", "gemi": "Gittikçe hızlanır, en tepede miden ağzına gelir.",
	"fincan": "Fincanı kendin çevirirsin: parmağını sağa sola sürt, başın dönsün.", "atis": "10 mermi. 8 vuran oyuncak ayıyı alır, 5 vurana pamuk şeker bizden.", "seker": "Taze taze, pembe pembe."}

func talk(main: Node, id: String) -> void:
	m = main
	if not open():
		m.toast("Lunapark saat 12:00'de açılıyor.", 3)
		return
	var two: bool = Bonds.with_me() and id != "atis"
	var cost: int = PRICE[id] * (2 if two else 1)
	var best := ""
	if id == "araba" and data().tokus > 0:
		best = "\n\nRekorun: %d tokuş" % int(data().tokus)
	elif id == "atis" and data().atis > 0:
		best = "\n\nRekorun: 10'da %d" % int(data().atis)
	m.ask(NAME[id], ABOUT[id] + ("\n\n%s de seninle geliyor." % Social.title() if two and id != "seker" else "") + best, [[("Al: %s" if id == "seker" else ("Oyna: %s" if id == "atis" else "Bin: %s")) % Data.money(cost), start.bind(main, id, cost)], ["Kalsın", Callable()]])

func start(main: Node, id: String, cost: int) -> void:
	m = main
	if not Game.pay(cost, "gezme"):
		m.toast("Paran yetmiyor.")
		return
	m.play("cash")
	date = Bonds.with_me()
	data().binis += 1
	if id == "seker":
		candy()
		_dated()
		return
	ride = id
	score = 0
	done = false
	say = ""
	shake = 0.0
	kick = 0.0
	cool = 0.0
	push = 0.0
	mine = 0
	look = Vector2.ZERO
	match id:
		"dolap":
			total = 52.0
			# En alttaki kabine binilir.
			mine = posmod(roundi((-PI / 2 - turn) / (TAU / 16)), 16)
		"araba":
			total = 75.0
			_line_up()
			_driver()
		"gemi":
			total = 46.0
			mine = 5
		"fincan":
			total = 34.0
		"atis":
			total = 0.0
			shots = 10
			_cans()
			look = Vector2(0, 0.0)
			gun = _one("tufek", m.cam, Vector3(0.13, -0.15, -0.42))
	if id in ["dolap", "gemi", "fincan"]:
		# Gece karşındakinin yüzü seçilsin: aletin kendi ampullerinin ışığı.
		glow = OmniLight3D.new()
		glow.position = Vector3(0, 0.7, -0.5)
		glow.omni_range = 5.0
		glow.light_color = Color("ffc98a")
		glow.light_specular = 0.0
		m.cam.add_child(glow)
	left = total
	m.go("lunapark")
	ui = Ekran.new()
	ui.open(self)

## Arabanın direksiyonundaki sen: arkadan görünürsün.
func _driver() -> void:
	driver = MeshInstance3D.new()
	driver.mesh = load(DIR + "oturan_tut_y5.res")
	var c := _clothes("y5")
	for k in driver.mesh.get_surface_count():
		driver.set_surface_override_material(k, c.get(driver.mesh.surface_get_name(k)))
	up.add_child(driver)

func _ride(dt: float) -> void:
	say_t -= dt
	shake = move_toward(shake, 0.0, dt * 2.2)
	kick = lerpf(kick, 0.0, minf(1.0, dt * 9.0))
	cool -= dt
	if glow:
		glow.light_energy = 0.9 * Game.night()
		glow.visible = glow.light_energy > 0.03
	if ride != "atis":
		left -= dt
	match ride:
		"gemi":
			var t := total - left
			var old := swing
			swing = _amp(t) * sin(t * 1.5)
			if signf(old) != signf(swing) and _amp(t) > 0.35:
				m.ortam.shot(clip("gicirti"), AT + PUT.gemi[0] + Vector3(0, 6, 0), -4.0, randf_range(0.9, 1.1))
		"fincan":
			push = move_toward(push, 0.0, dt * 0.55)
			cup[0] += (-1.0 + push) * dt
		"araba":
			if left > 0 and ui:
				var v: Vector2 = ui.stick.vec
				tos[0].steer = clampf(v.x * 1.25, -1, 1)
				tos[0].gas = -v.y if absf(v.y) > 0.22 else absf(v.x) * 0.55
			driver.transform = Transform3D(Basis(Vector3.UP, tos[0].a + PUT.araba[1]), _pit(tos[0].p) + Vector3(0, 0.37, 0)) * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-0.33, 0, 0))
		"atis":
			_fall(dt)
	if date and is_instance_valid(m.social.gf):
		_beside(m.social.gf, dt)
	if left <= 0 and ride != "atis" and not done:
		done = true
		finish()

## Sevgili karşında oturur.
func _beside(gf: Human, dt: float) -> void:
	if ride in ["araba", "atis"]:
		return
	gf.floor_at = Callable()
	gf.sk.position = Vector3.ZERO
	if not gf.ap.has_animation_library("e"):
		gf.ap.add_animation_library("e", Human._lib("erkek")) # kadınların oturma kaydı yok
	gf.pose = "e/otur"
	gf.speed = 0.0
	var xf := Transform3D()
	match ride:
		"dolap":
			xf = up.global_transform * cabin(mine, -0.02, 0.0) * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(0.55, 0, 0))
		"gemi":
			xf = ship.global_transform * bench(mine, -0.42)
		"fincan":
			xf = table.global_transform * saucer(0) * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(0.66, 0.13, 0))
	gf.global_transform = xf
	gf.look_at_me = m.cam
	gf.step(dt)

## Kamera: nereden, nereye. outside._camera her karede sorar.
func eye() -> Transform3D:
	var q := Transform3D()
	var turned := Basis(Vector3.UP, look.x) * Basis(Vector3.RIGHT, look.y)
	match ride:
		"dolap":
			q = up.global_transform * cabin(mine, 0.42) * Transform3D(Basis(Vector3.UP, PI), Vector3(-0.12 if date else 0.0, 1.17, 0)) * Transform3D(turned, Vector3.ZERO)
		"gemi":
			q = ship.global_transform * bench(mine, 0.3) * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.24, 0.24)) * Transform3D(turned * Basis(Vector3.RIGHT, -0.12), Vector3.ZERO)
		"fincan":
			q = table.global_transform * saucer(0) * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-0.6, 1.32, 0)) * Transform3D(turned * Basis(Vector3.RIGHT, -0.1), Vector3.ZERO)
		"araba":
			var b := tos[0]
			var f := Vector2(cos(b.a), -sin(b.a))
			var c := (b.p - f * 3.9).clamp(Vector2(-10.1, -6.6), Vector2(10.1, 6.6))
			var at := AT + _pit(c) + Vector3(0, 2.75, 0)
			q = Transform3D(Basis.IDENTITY, at).looking_at(AT + _pit(b.p + f * 1.6) + Vector3(0, 0.85, 0))
		"atis":
			var sway := Vector2(sin(clock * 1.1) * 0.006 + sin(clock * 2.7) * 0.002, sin(clock * 1.7) * 0.005)
			q = Transform3D(Basis(Vector3.UP, PUT.atis[1]), AT + _booth(MUZZLE)) * Transform3D(Basis(Vector3.UP, look.x + sway.x) * Basis(Vector3.RIGHT, look.y + sway.y + kick), Vector3.ZERO)
	if shake > 0.01:
		q.origin += Vector3(sin(clock * 61), sin(clock * 73 + 1), 0) * shake * 0.05
		q.basis = q.basis * Basis(Vector3.BACK, sin(clock * 47) * shake * 0.03)
	return q

const MUZZLE := Vector3(0, 1.58, 2.25)
func fov() -> float:
	return {"atis": 44.0, "gemi": 66.0, "dolap": 62.0, "fincan": 66.0}.get(ride, 60.0)

func drag(d: Vector2) -> void:
	match ride:
		"atis":
			look.x = clampf(look.x - d.x * 0.0011, -0.72, 0.72)
			look.y = clampf(look.y - d.y * 0.0011, -0.3, 0.34)
		"fincan":
			push = clampf(push + absf(d.x) * 0.0032, 0.0, 4.2)
		"dolap":
			look.x = wrapf(look.x - d.x * 0.004, -PI, PI)
			look.y = clampf(look.y - d.y * 0.003, -0.75, 0.5)
		"gemi":
			look.x = clampf(look.x - d.x * 0.004, -1.9, 1.9)
			look.y = clampf(look.y - d.y * 0.003, -0.6, 0.6)

func fire() -> void:
	if ride != "atis" or cool > 0 or shots <= 0:
		return
	cool = 0.55
	shots -= 1
	noise("mantar", _booth(MUZZLE), 0.0, randf_range(0.95, 1.06))
	var xf := eye()
	var d := (xf.basis * Vector3.FORWARD).rotated(Vector3.UP, -PUT.atis[1])
	kick = 0.035
	var h := aimed(MUZZLE, d, cans, balls)
	if h.is_empty():
		say = "Iska"
	else:
		score += 1
		say = "Vurdun!"
		if h.kind == "teneke":
			var q: Dictionary = cans[h.i]
			q.down = true
			q.v = Vector3(-float(h.side) * 14.0, 1.9, -1.6)
			q.w = randf_range(6, 12) * (1 if randf() < 0.5 else -1)
			m.ortam.shot(clip("teneke%d" % (randi() % 3)), AT + _booth(q.p), 2.0, randf_range(0.92, 1.1))
		else:
			balls[h.i].down = true
			m.ortam.shot(clip("balon"), AT + _booth(balls[h.i].p), 3.0, randf_range(0.9, 1.15))
	say_t = 0.8
	if shots == 0:
		get_tree().create_timer(1.1).timeout.connect(func():
			if ride == "atis" and shots == 0:
				finish())

## Biniş bitti: kapının önüne inilir, sonucu söylenir.
func finish() -> void:
	if ride == "":
		return
	var id := ride
	leave()
	Game.tick({"dolap": 15, "atis": 8}.get(id, 10))
	Game.s.xp += 3
	match id:
		"araba":
			var best := score > int(data().tokus)
			data().tokus = maxi(data().tokus, score)
			m.toast("%d kere tokuştun!%s" % [score, " Yeni rekorun." if best and score > 0 else ""], 3.5)
		"atis":
			var best := score > int(data().atis)
			data().atis = maxi(data().atis, score)
			if score >= 8:
				m.play("good")
				if Bonds.with_me():
					Bonds._add(Bonds.love(), 4)
					m.ask("10'da %d!" % score, "Koca oyuncak ayıyı kazandın ve %s verdin. Yüzü güldü, bütün yol bırakmaz." % Soz.ek(Social.title(), "e"), [["Ne güzel", Callable()]])
				else:
					data().ayi += 1
					m.ask("10'da %d!" % score, "Koca oyuncak ayıyı kazandın! Garajda duvardaki rafa koydun.", [["Helal bana", Callable()]])
			elif score >= 5:
				m.toast("10'da %d%s: pamuk şeker bizden!" % [score, ", yeni rekorun" if best else ""], 3.5)
				candy()
			else:
				m.toast("10'da %d. Nişan almayı öğrenince yine gel." % score, 3.5)
		"dolap":
			m.toast("Şehir yukarıdan bambaşka.", 3)
		"gemi":
			m.toast("Bacakların biraz titriyor ama değdi.", 3)
		"fincan":
			m.toast("Dünya hâlâ dönüyor...", 3)
	_dated()
	Game.commit()

func _dated() -> void:
	if not Bonds.with_me() or "lunapark" in Bonds.love().done:
		return
	Bonds.date_done("lunapark")
	Bonds._add(Bonds.love(), 3)
	m.toast("%s: Çocukluğuma döndüm, iyi ki geldik!" % Social.title(), 3.5)

func leave() -> void:
	var id := ride
	ride = ""
	mine = -1
	if gun:
		gun.queue_free()
		gun = null
	if driver:
		driver.queue_free()
		driver = null
	if glow:
		glow.queue_free()
		glow = null
	if is_instance_valid(ui):
		ui.queue_free()
	ui = null
	if m.social and is_instance_valid(m.social.gf):
		m.social.gf.pose = ""
		m.social.trail = []
	if m.screen == "lunapark":
		m.outside.pos = door(id)
		m.go("walk")

# --- Pamuk şeker: yürürken elinde, yedikçe küçülür ---
var sweet := 0.0
var fluff: MeshInstance3D
const EAT := 75.0

func candy() -> void:
	sweet = EAT
	m.play("good")

## Yaya her karede: şeker sağ elde, arada ağza gider.
func hold(h: Human, dt: float) -> void:
	if sweet <= 0:
		return
	sweet -= dt
	if fluff == null or not is_instance_valid(fluff):
		fluff = _one("pamuk", h)
	if sweet <= 0:
		fluff.queue_free()
		fluff = null
		return
	var bite := smoothstep(0.7, 1.0, sin(sweet * 0.9))
	h._aim("Bip01 R UpperArm", "Bip01 R Forearm", Vector3(-0.3, -0.85, 0.35).lerp(Vector3(-0.25, -0.5, 0.75), bite))
	h._aim("Bip01 R Forearm", "Bip01 R Hand", Vector3(0.05, 0.55, 0.85).lerp(Vector3(0.45, 0.85, 0.2), bite))
	var i := h.sk.find_bone("Bip01 R Hand")
	fluff.position = h.to_local(h.sk.global_transform * h.sk.get_bone_global_pose(i).origin) + Vector3(0.02, 0.03, 0.06)
	fluff.scale = Vector3.ONE * lerpf(0.45, 1.0, sweet / EAT)

# --- Ekran ---
class Ekran extends Control:
	var g: Lunapark
	var stick: Stick
	var out: Button
	var shot: Button
	var big: Label
	var small: Label
	var finger := -1

	func open(p: Lunapark) -> void:
		g = p
		var m: Node = g.m
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		if g.ride == "araba":
			mouse_filter = Control.MOUSE_FILTER_IGNORE
			stick = Stick.new()
			stick.set_anchors_preset(Control.PRESET_FULL_RECT)
			stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stick.edge = m.edge
			add_child(stick)
		big = m.label("", 46, m.YELLOW, true)
		small = m.label("", 32, m.CREAM)
		for l: Label in [big, small]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.add_theme_constant_override("outline_size", 12)
			l.add_theme_color_override("font_outline_color", Color(m.INK, 0.8))
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(l)
		out = m.button("Bırak" if g.ride == "atis" else "İn", g.finish if g.ride != "atis" else g.leave, m.PETROL)
		out.size = Vector2(190, 84)
		add_child(out)
		if stick:
			stick.blockers = [out]
		if g.ride == "atis":
			shot = m.button("Ateş", g.fire, m.RED)
			shot.size = Vector2(250, 150)
			add_child(shot)
		m.ui.add_child(self)
		m.ui.move_child(self, m.modal.get_index())

	func _process(_dt: float) -> void:
		if g.ride == "" or g.m.screen != "lunapark":
			if g.ride != "":
				g.leave()
			return
		out.position = Vector2(size.x - g.m.edge - 190, 24)
		if shot:
			shot.position = Vector2(size.x - g.m.edge - 270, size.y - 190)
			shot.disabled = g.cool > 0 or g.shots <= 0
		match g.ride:
			"araba":
				big.text = "%d tokuş" % g.score
				small.text = g.say if g.say_t > 0 else "%d saniye" % maxi(0, ceili(g.left))
			"atis":
				big.text = "%d vuruş" % g.score
				small.text = g.say if g.say_t > 0 else "%d mermi kaldı" % g.shots
			"fincan":
				big.text = ""
				small.text = "Fincanı çevirmek için parmağını sağa sola sürt" if g.push < 0.6 else ["Dönüyor!", "Daha hızlı!", "Başın dönecek!"][clampi(int(g.push / 1.5), 0, 2)]
			"dolap":
				small.text = "Etrafına bakmak için ekranı kaydır" if g.total - g.left < 6 else ""
			_:
				small.text = ""
		big.size.x = size.x
		big.position = Vector2(0, 22)
		small.size.x = size.x
		small.position = Vector2(0, 84 if big.text != "" else 30)
		queue_redraw()

	func _draw() -> void:
		if g.ride != "atis":
			return
		var c := size / 2
		var col := Color(1, 1, 1, 0.9)
		draw_arc(c, 26, 0, TAU, 40, Color(0, 0, 0, 0.5), 6, true)
		draw_arc(c, 26, 0, TAU, 40, col, 2.5, true)
		draw_circle(c, 3.5, Color("ff4a3a"))
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_line(c + d * 18, c + d * 38, col, 2.5, true)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			g.drag(e.relative)
