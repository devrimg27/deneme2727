class_name Esya
extends Node3D
## Sokağın devrilen eşyaları. Dokunulana kadar kalabalık çizimin içinde durur, çarpılınca gerçek fizik cismi olur:
## ağırlığına göre savrulur, yuvarlanır, birbirine ve arabaya çarpar. Uzaklaşınca yerine döner.

## ağırlık (kg), sekme, sürtünme, biçim (kutu, silindir, top), yürürken itilir mi
const KINDS := {
	"cop": [9.0, 0.25, 0.5, "silindir", false], "poset": [5.0, 0.05, 0.8, "kutu", true], "lastik": [8.0, 0.45, 0.8, "kutu", false],
	"masa": [26.0, 0.2, 0.5, "kutu", false], "bank": [70.0, 0.08, 0.6, "kutu", false], "kutu": [95.0, 0.08, 0.6, "kutu", false],
	"motor": [135.0, 0.06, 0.5, "kutu", false], "skuter": [110.0, 0.06, 0.5, "kutu", false], "skuter2": [110.0, 0.06, 0.5, "kutu", false],
	"koli": [2.5, 0.08, 0.6, "kutu", true], "duba": [3.2, 0.3, 0.7, "kutu", true], "top": [0.43, 0.68, 0.5, "top", true], "sandalye": [3.0, 0.2, 0.6, "kutu", true], "tabure": [4.0, 0.2, 0.6, "kutu", true], "varil": [16.0, 0.25, 0.5, "silindir", false]}
const MOST := 26
const FAR := 75.0
const CELL := 6.0
const MAP := 48

var world: World
var cells := {}
var free_ := [] # {item, body}
var ground: StaticBody3D
var ground_at := Vector3.INF
var me: AnimatableBody3D
var others: Array[AnimatableBody3D] = []
var heard: Callable # ses: (tür, hız)
var rolling := false # yuvarlanan araba var: yer ve duvarlar kurulu kalır
var _mesh := {}

func setup(w: World) -> Esya:
	world = w
	return self

## Kalabalık çizimdeki eşyayı kaydeder.
func add(kind: String, at: Transform3D, mm: MultiMesh, i: int, local: Transform3D) -> void:
	var b: AABB = mm.mesh.get_aabb()
	var q := {"kind": kind, "at": at, "mm": mm, "i": i, "local": local, "mesh": mm.mesh, "box": b, "r": Vector2(b.size.x, b.size.z).length() / 2, "out": false, "post": null}
	for l: Vector3 in world.posts_at(at.origin):
		if Vector2(l.x - at.origin.x, l.y - at.origin.z).length() < 0.6:
			q.post = l
	cells.get_or_add(Vector2i(floori(at.origin.x / CELL), floori(at.origin.z / CELL)), []).append(q)

func near(p: Vector3) -> Array:
	var out := []
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	for x in [-1, 0, 1]:
		for z in [-1, 0, 1]:
			out.append_array(cells.get(c + Vector2i(x, z), []))
	return out

## Arabanın önündekileri yerinden söker; kaybettiği hız oranını döndürür.
func ram(p: Vector3, angle: float, half: float, wide: float, v: Vector3, mass: float, dt: float) -> float:
	var lost := 0.0
	var speed := v.length()
	_follow(p, angle, half, wide)
	if speed < 0.4:
		return 0.0
	var ahead := p + v * dt
	for q in near(p):
		if q.out:
			continue
		var kg: float = KINDS[q.kind][0]
		var at: Vector3 = q.at.origin
		var d := (at - ahead).rotated(Vector3.UP, -angle)
		var a: float = q.box.size.x / 2
		var b: float = q.box.size.z / 2
		var turn: float = q.at.basis.get_euler().y - angle
		var ex := absf(cos(turn)) * a + absf(sin(turn)) * b
		var ez := absf(sin(turn)) * a + absf(cos(turn)) * b
		if absf(d.x) > half + ex + 0.12 or absf(d.z) > wide + ez + 0.08:
			continue
		if d.normalized().rotated(Vector3.UP, angle).dot(v) < 0:
			continue
		# Momentum: araba ağırlığı oranında yavaşlar, eşya onun hızını alır.
		var share := mass / (mass + kg)
		var body := loosen(q, v * share * 1.12 + Vector3(0, minf(speed * 0.13, 2.4), 0))
		if body:
			body.angular_velocity = Vector3(v.z, randf_range(-1, 1) * speed * 0.3, -v.x) * 0.5
			lost += 1.0 - share
			if heard.is_valid():
				heard.call(q.kind, speed)
	return lost

## Yürüyen oyuncu hafif eşyayı ayağıyla iter.
func nudge(p: Vector3, v: Vector3) -> void:
	_follow(p, 0.0, 0.24, 0.24)
	if v.length() < 0.3:
		return
	for q in near(p):
		if not q.out and KINDS[q.kind][4] and Vector2(q.at.origin.x - p.x, q.at.origin.z - p.z).length() < q.r + 0.32:
			var kg: float = KINDS[q.kind][0]
			loosen(q, v * clampf(3.2 / (kg + 0.8), 0.4, 2.4) + Vector3(0, 1.3 if kg < 1 else 0.2, 0))
			if heard.is_valid():
				heard.call(q.kind, 1.5)

func _lift(q: Dictionary) -> void:
	q.out = true
	(q.mm as MultiMesh).set_instance_transform(q.i, Transform3D(Basis.from_scale(Vector3.ZERO), q.local.origin))
	if q.post != null:
		for k in world._near:
			world._near[k].erase(q.post)

## Sokak yeniden kurulunca: üstünde araban duran eşya baştan kaldırılmış olur.
func settle() -> void:
	for c in Game.s.garage:
		if c.has("out"):
			for q in near(Vector3(c.out[0], 0, c.out[1])):
				if not q.out and _taken(q):
					_lift(q)

func loosen(q: Dictionary, v: Vector3) -> RigidBody3D:
	_land(q.at.origin)
	_lift(q)
	var k: Array = KINDS[q.kind]
	var body := RigidBody3D.new()
	body.mass = k[0]
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.bounce = k[1]
	body.physics_material_override.friction = k[2]
	body.continuous_cd = true
	body.angular_damp = 0.35
	body.linear_damp = 0.12
	body.collision_layer = 2
	body.collision_mask = 7
	var b: AABB = q.box
	var s := CollisionShape3D.new()
	match k[3]:
		"silindir":
			s.shape = CylinderShape3D.new()
			s.shape.radius = maxf(b.size.x, b.size.z) / 2
			s.shape.height = b.size.y
		"top":
			s.shape = SphereShape3D.new()
			s.shape.radius = b.size.y / 2
		_:
			s.shape = BoxShape3D.new()
			s.shape.size = b.size.max(Vector3.ONE * 0.06)
	var mid := b.get_center()
	body.add_child(s)
	var m := MeshInstance3D.new()
	m.mesh = q.mesh
	m.position = -mid
	body.add_child(m)
	add_child(body)
	var turn: Basis = q.at.basis.orthonormalized()
	body.global_transform = Transform3D(turn, q.at.origin + turn * mid + Vector3(0, 0.03, 0))
	body.linear_velocity = v
	free_.append({"item": q, "body": body})
	if free_.size() > MOST:
		for f in free_:
			if not _taken(f.item):
				_back(f)
				break
	return body

## Devirdiği eşyanın yerine araba park ettiysen eşya arabanın içine geri dönmez.
func _taken(q: Dictionary) -> bool:
	return Game.s.garage.any(func(c): return c.has("out") and Vector2(c.out[0] - q.at.origin.x, c.out[1] - q.at.origin.z).length() < 2.4)

## Eşyayı yerine geri koyar.
func _back(f: Dictionary) -> void:
	free_.erase(f)
	f.body.queue_free()
	var q: Dictionary = f.item
	q.out = false
	(q.mm as MultiMesh).set_instance_transform(q.i, q.local)
	if q.post != null:
		var l: Vector3 = q.post
		for dx: float in [-1.5, 0.0, 1.5]:
			for dz: float in [-1.5, 0.0, 1.5]:
				var c := Vector2i(floori((l.x + dx * (1 + l.z)) / 6), floori((l.y + dz * (1 + l.z)) / 6))
				var a: Array = world._near.get_or_add(c, [])
				if not l in a:
					a.append(l)

func step(p: Vector3, cars: Array) -> void:
	for f in free_.duplicate():
		if (f.body.global_position.distance_to(p) > FAR or f.body.global_position.y < -4) and not _taken(f.item):
			_back(f)
	if rolling:
		_land(p)
		if me:
			_put(me, Transform3D(Basis(), Vector3(0, -60, 0)))
	elif free_.is_empty():
		if ground:
			ground.queue_free()
			ground = null
			ground_at = Vector3.INF
		return
	# Çevredeki arabalar da eşyaya engeldir.
	for i in 6:
		if others.size() <= i:
			others.append(_mover(Vector3(4.2, 1.2, 1.7)))
		var q = cars[i] if i < cars.size() and cars[i].get("car") else null
		_put(others[i], Transform3D(Basis(Vector3.UP, q.get("angle", 0.0)), q.pos + Vector3(0, 0.75, 0)) if q else Transform3D(Basis(), Vector3(0, -50 - i * 5, 0)))

## Bir arabadan ötekine geçen gövde o an kimseye değmez; yoksa sıçrayışı hız sanılır ve değdiğini fırlatır.
func _put(b: AnimatableBody3D, at: Transform3D) -> void:
	var tik := Engine.get_physics_frames()
	if b.position.distance_to(at.origin) > 1.5:
		b.set_meta("tik", tik)
	# Fizik yeni yeri görmeden açılmaz: bir fizik adımına iki kare sığınca sandalye elli metre uçuyordu.
	(b.get_child(0) as CollisionShape3D).disabled = at.origin.y < -10 or tik - int(b.get_meta("tik", tik)) < 2
	b.transform = at

func _mover(size: Vector3) -> AnimatableBody3D:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	b.collision_layer = 4
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	s.shape = BoxShape3D.new()
	s.shape.size = size
	b.add_child(s)
	add_child(b)
	return b

func _follow(p: Vector3, angle: float, half: float, wide: float) -> void:
	if free_.is_empty() and me == null:
		return
	if me == null:
		me = _mover(Vector3.ONE)
	var walk := half < 0.5
	(me.get_child(0) as CollisionShape3D).shape.size = Vector3(half * 2, 1.5 if walk else 1.0, wide * 2)
	_put(me, Transform3D(Basis(Vector3.UP, angle), p + Vector3(0, 0.8 if walk else 0.68, 0)))

## Yerin ve duvarların fizik hâli: yalnız eşya devrilen yerin çevresinde kurulur.
func _land(p: Vector3) -> void:
	if ground and Vector2(p.x - ground_at.x, p.z - ground_at.z).length() < MAP * 0.28:
		return
	ground_at = Vector3(roundf(p.x), 0, roundf(p.z))
	if ground == null:
		ground = StaticBody3D.new()
		ground.collision_layer = 1
		ground.collision_mask = 0
		ground.add_child(CollisionShape3D.new())
		var under := CollisionShape3D.new() # haritanın dışına kaçan da yere düşer
		under.shape = WorldBoundaryShape3D.new()
		ground.add_child(under)
		add_child(ground)
	var h := HeightMapShape3D.new()
	h.map_width = MAP + 1
	h.map_depth = MAP + 1
	var d := PackedFloat32Array()
	d.resize((MAP + 1) * (MAP + 1))
	for z in MAP + 1:
		for x in MAP + 1:
			var q := Vector3(ground_at.x + x - MAP / 2.0, p.y, ground_at.z + z - MAP / 2.0)
			var v := world._val(q)
			var e := Dag.deck(q) if Dag.near(q) else (Dogu.deck(q) if q.x > 899.0 else Dogu.NONE) # köprüde yer yüksektedir
			d[z * (MAP + 1) + x] = (e if e > Dogu.NONE and v != 2 else (World.LEVEL[v] if v != 2 else 3.5 + (p.y if p.y > 1.0 else 0.0)))
	h.map_data = d
	(ground.get_child(0) as CollisionShape3D).shape = h
	ground.position = ground_at
