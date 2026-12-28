class_name Takla
extends RigidBody3D
## Devrilen araba: sürüş hesabı bırakır, gövde gerçek bir fizik cismi olarak yuvarlanır, yere ve duvara çarpar.
## Durunca ya tekerlerinin üstündedir ya da ters kalmıştır.

signal bumped(at: Vector3, n: Vector3, speed: float) # sert değdiği yer, yüzeyin yönü, hız
signal crushed(at: Vector3, deep: float) # tavanın değdiği yer ve o anki çökme
signal rested(on_wheels: bool)

const MOST := 9.0 # sn; bundan uzun yuvarlanmaz
var car: Car
var world: World
var t := 0.0
var calm := 0.0
var done := false
var _v := Vector3.ZERO
var _wait := 0.0
var _hull := PackedVector3Array()
var _shape: ConvexPolygonShape3D
var _belt := 0.9
var _hit := Vector3.ZERO # bu karede en sert değen yer
var _force := 0.0

func setup(c: Car, w: World, p: CarPhysics) -> Takla:
	car = c
	world = w
	var d: Dictionary = CarMeta.M[c.get_meta("model")]
	mass = p.mass
	collision_layer = 8
	collision_mask = 1 | 4
	continuous_cd = true
	can_sleep = false
	linear_damp = 0.05
	angular_damp = 0.3
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.55
	physics_material_override.bounce = 0.08
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, p.high, 0)
	# Gövdenin kabuğu: tekerlerin bastığı yer, kaporta, tavan.
	var van: bool = d.top > 1.7
	for z: float in [-1.0, 1.0]:
		for x: float in [d.axle_r, d.axle_f]:
			_hull.append(Vector3(x, 0.0, z * p.side))
		for x: float in [d.back + 0.1, d.front - 0.1]:
			_hull.append(Vector3(x, 0.35, z * d.side * 0.94))
			_hull.append(Vector3(x, d.top * 0.52, z * d.side * 0.94))
		for x: float in [d.cabin_r * (0.95 if van else 0.7), d.cabin_f * (0.85 if van else 0.45)]:
			_hull.append(Vector3(x, d.top, z * d.side * (0.9 if van else 0.7)))
	var s := CollisionShape3D.new()
	s.shape = ConvexPolygonShape3D.new()
	s.shape.points = _hull
	add_child(s)
	_shape = s.shape
	_belt = Car.belt_of(d)
	contact_monitor = true
	max_contacts_reported = 8
	return self

## Araba sürüşten ayrılırken: bulunduğu duruş, hızı, savrulması ve devrilme hızı aynen sürer.
func start(p: CarPhysics) -> void:
	global_transform = car.global_transform.orthonormalized()
	var g := p.velocity()
	var f := global_basis.x
	angular_velocity = Vector3(0, -p.yaw, 0) - f * p.tipv
	linear_velocity = Vector3(g.x, absf(p.tipv) * p.side * 0.8, g.y)
	_v = linear_velocity
	# Çevredeki direk ve ağaçlar
	var posts := {}
	for x in range(-4, 5):
		for z in range(-4, 5):
			for l: Vector3 in world.posts_at(global_position + Vector3(x, 0, z) * 6.0):
				posts[l] = true
	var wall := StaticBody3D.new()
	wall.name = "direkler"
	wall.collision_layer = 4
	wall.collision_mask = 0
	wall.top_level = true
	for l: Vector3 in posts:
		var s := CollisionShape3D.new()
		s.shape = CylinderShape3D.new()
		s.shape.radius = maxf(0.1, l.z)
		s.shape.height = 4.0
		s.position = Vector3(l.x, 2.0, l.y)
		wall.add_child(s)
	add_child(wall)
	wall.global_transform = Transform3D.IDENTITY

## Değen her nokta kendi darbesini alır: tavan o noktadan, vuruşun sertliği kadar çöker.
func _integrate_forces(st: PhysicsDirectBodyState3D) -> void:
	_force = 0.0
	for i in st.get_contact_count():
		var v := st.get_contact_impulse(i).length() / mass
		var at := st.transform.affine_inverse() * st.get_contact_local_position(i)
		if v > _force:
			_force = v
			_hit = at
		if at.y > _belt and v > 0.2:
			crushed.emit(at, minf(0.12, (v - 0.2) * 0.022 + v * v * 0.006))

## Ezilen tavanla kabuk da alçalır, araba yere daha yakın yatar.
func shrink(roof: Array) -> void:
	var d: Dictionary = CarMeta.M[car.get_meta("model")]
	var r := [roof[0], roof[1], roof[2], roof[3], _belt, float(d.top), float(d.cabin_f), float(d.cabin_r), float(d.side), false]
	var l := _hull.duplicate()
	for i in l.size():
		if l[i].y > _belt:
			l[i] = Car._sink(l[i], r)
	_shape.points = l

func upright() -> bool:
	return global_basis.y.y > 0.75

func _physics_process(dt: float) -> void:
	if done:
		return
	t += dt
	_wait -= dt
	var dv := linear_velocity - _v + Vector3(0, 9.8 * dt, 0)
	_v = linear_velocity
	if dv.length() > 1.5 and _wait <= 0.0:
		_wait = 0.3
		# Çarpmaya en çok uzanan köşe
		var n := dv.normalized()
		var best := _hull[0]
		for q in _hull:
			if (global_basis * q).dot(-n) > (global_basis * best).dot(-n):
				best = q
		if _force > 0.5:
			best = _hit
		bumped.emit(best, n, dv.length())
	var slow := linear_velocity.length() < 0.35 and angular_velocity.length() < 0.35
	# Tekerlerinin üstüne düştüyse kaymasını sürüş hesabı sürdürür.
	var back := global_basis.y.y > 0.95 and Vector2(angular_velocity.x, angular_velocity.z).length() < 0.7 and global_position.y < world.ground(global_position) + 0.15
	calm = calm + dt if slow or back else 0.0
	if t > 0.5 and calm > 0.3 or t > MOST:
		done = true
		freeze = true
		rested.emit(upright())
