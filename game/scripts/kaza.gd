class_name Kaza
extends Node3D
## Kazanın gözle görülen yanı: kıvılcım, cam kırığı, savrulan parça, toz, kopan tampon, sarsılan ve ağırlaşan görüntü.

const G := 9.8
var loose := [] # savrulan parçalar: {n, v, w, t}
var shake := 0.0 # kamera sarsıntısı 0..1
var slow := 0.0 # ağır çekimin kalan süresi
var jolt := 0.0 # gövdenin zıplaması, kalan 1..0
var tip := Vector2.ZERO # zıplarken yatış: x burun, y yan
var hop := 0.0

## Zamanın akışı: sert kazada bir an ağırlaşır.
func pace(dt: float) -> float:
	if slow <= 0:
		return dt
	slow -= dt
	return dt * 0.32

## at: dünyada çarpma yeri, n: duvardan dışarı bakan yön, into: dik hız (m/sn), glass: cam kırıldı mı.
func burst(at: Vector3, n: Vector3, into: float, glass: bool) -> void:
	var k := clampf(into / 18.0, 0.15, 1.0)
	shake = maxf(shake, k)
	if into > 9:
		slow = 0.45 * k
	_bits(at, n, int(10 + 40 * k), 1.5 + into * 0.35, Vector3(0.05, 0.02, 0.09), Car.mat(Color("23272a"), 0.6), 2.2)
	if into > 5:
		_sparks(at, n, int(16 + 44 * k), 3.0 + into * 0.5)
	if into > 9:
		_bits(at + Vector3(0, 0.15, 0), n, 46 if glass else 22, 2.0 + into * 0.3, Vector3(0.022, 0.006, 0.026), Car.mat(Color("d3e2e6"), 0.08, 0.4), 2.6)
	if into > 7:
		var p := Car.puffs(Color(0.78, 0.75, 0.7, 0.75), 14, 1.5)
		p.one_shot = true
		p.explosiveness = 0.92
		p.emission_box_extents = Vector3(0.5, 0.2, 0.5)
		p.scale_amount_min = 2.0
		p.scale_amount_max = 5.0
		p.direction = n + Vector3(0, 0.5, 0)
		p.spread = 60
		p.initial_velocity_max = 2.4
		_put(p, at)

func _put(p: CPUParticles3D, at: Vector3) -> void:
	add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(p.lifetime + 0.8).timeout.connect(p.queue_free)

func _bits(at: Vector3, n: Vector3, many: int, v: float, size: Vector3, m: Material, life: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = many
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.35, 0.18, 0.35)
	p.direction = (n + Vector3(0, 0.75, 0)).normalized()
	p.spread = 62
	p.initial_velocity_min = v * 0.3
	p.initial_velocity_max = v
	p.gravity = Vector3(0, -G, 0)
	p.angular_velocity_min = -500
	p.angular_velocity_max = 500
	p.angle_max = 360
	p.particle_flag_rotate_y = true
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.8
	var b := BoxMesh.new()
	b.size = size
	b.material = m
	p.mesh = b
	_put(p, at)

func _sparks(at: Vector3, n: Vector3, many: int, v: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = many
	p.lifetime = 0.55
	p.direction = (n + Vector3(0, 0.6, 0)).normalized()
	p.spread = 70
	p.initial_velocity_min = v * 0.4
	p.initial_velocity_max = v
	p.gravity = Vector3(0, -G, 0)
	p.particle_flag_align_y = true
	var b := BoxMesh.new()
	b.size = Vector3(0.012, 0.13, 0.012)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	b.material = m
	p.mesh = b
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.86, 0.5))
	g.set_color(1, Color(0.9, 0.2, 0.0, 0.0))
	p.color_ramp = g
	_put(p, at)

## Kopan parça (tampon) yola savrulur, seker, kayar, orada kalır.
func tear(part: Node3D, v: Vector3) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_transform = part.global_transform
	for m: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
		if not m.is_visible_in_tree():
			continue
		var c := MeshInstance3D.new()
		c.mesh = m.mesh
		c.material_override = m.material_override.duplicate() if m.material_override else null
		n.add_child(c)
		c.global_transform = m.global_transform
	_fly(n, v)

## Tamponu gövdeyle bir olan modelde sac arka planda ayrılır; parçalar geldikçe savrulana eklenir.
func peel(car: Car, v: Vector3) -> void:
	var b := car.nose_box()
	var mid := Vector3(car.half - 0.1, (b.y + b.z) / 2, 0)
	var n := Node3D.new()
	add_child(n)
	n.global_transform = car.chassis.global_transform * Transform3D(Basis.IDENTITY, mid)
	car.behind_cut = true
	car.torn.connect(func(mesh: ArrayMesh, mt: Material):
		if not is_instance_valid(n):
			return
		var c := MeshInstance3D.new()
		c.mesh = mesh
		c.material_override = mt.duplicate()
		if mt is ShaderMaterial and mt.get_shader_parameter("dent_n") != null:
			c.material_override.set_shader_parameter("dent_n", 0)
		c.position = -mid
		n.add_child(c))
	get_tree().create_timer(6.0).timeout.connect(func():
		if is_instance_valid(car):
			car.behind_cut = false
			for q in car.torn.get_connections():
				car.torn.disconnect(q.callable))
	_fly(n, v)

func _fly(n: Node3D, v: Vector3) -> void:
	loose.append({"n": n, "v": v, "w": Vector3(randf_range(-4, 4), randf_range(-3, 3), randf_range(2, 6)), "t": 0.0})
	if loose.size() > 3:
		loose.pop_front().n.queue_free()

func kick(front: float, side: float, into: float) -> void:
	jolt = 1.0
	hop = clampf(into * 0.011, 0.02, 0.24)
	tip = Vector2(front, side * 0.5) * clampf(into * 0.011, 0.02, 0.2)

func step(dt: float, world: World) -> void:
	shake = maxf(0.0, shake - dt * 1.5)
	jolt = maxf(0.0, jolt - dt * 1.9)
	for q in loose:
		q.t += dt
		if q.t > 40 and q.t - dt <= 40:
			q.n.visible = false
		if q.v == Vector3.ZERO:
			continue
		var n: Node3D = q.n
		q.v.y -= G * dt
		n.global_position += q.v * dt
		if q.w.length() > 0.01:
			n.global_basis = Basis(q.w.normalized(), q.w.length() * dt) * n.global_basis
		var floor_: float = world.ground(n.global_position) + 0.12
		if n.global_position.y < floor_:
			n.global_position.y = floor_
			q.v = Vector3(q.v.x * 0.62, -q.v.y * 0.32, q.v.z * 0.62)
			q.w *= 0.45
			if q.v.length() < 0.7:
				q.v = Vector3.ZERO

## Arabanın zıplaması: önden vurunca arkası havalanır, sonra yere oturur.
func pose(car: Node3D) -> void:
	if jolt <= 0:
		return
	var k := sin((1.0 - jolt) * PI) * jolt * 1.5
	car.position.y += hop * k
	car.basis = car.basis * Basis(Vector3.BACK, -tip.x * k) * Basis(Vector3.RIGHT, tip.y * k)

func rattle() -> Vector2:
	var k := shake * shake
	var t := Time.get_ticks_msec() * 0.001
	return Vector2(sin(t * 61.0) + sin(t * 97.0), sin(t * 73.0) + sin(t * 113.0)) * 0.11 * k
