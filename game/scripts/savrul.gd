class_name Savrul
extends RefCounted
## Araba çarpan insan: hareket kaydı bırakılır, gövde on beş noktalı bir fizik cismi olur. Eklemler sabit boydadır;
## yerçekimi, kaporta, yer ve duvar iter. Durunca ya kalkar ya da yerde kalır. Kan yoktur.

enum {FLY, LIE, RISE, WAIT, BACK, GONE}
const BONES := ["Pelvis", "Neck", "Head", "L UpperArm", "L Forearm", "L Hand", "R UpperArm", "R Forearm", "R Hand", "L Thigh", "L Calf", "L Foot", "R Thigh", "R Calf", "R Foot"]
const THICK := [0.13, 0.13, 0.12, 0.09, 0.05, 0.05, 0.09, 0.05, 0.05, 0.12, 0.07, 0.06, 0.12, 0.07, 0.06]
const BODY := [0, 1, 3, 6, 9, 12]
const LIMBS := [[1, 2], [3, 4], [4, 5], [6, 7], [7, 8], [9, 10], [10, 11], [12, 13], [13, 14]]
## Katlanma sınırı: iki uç bundan yakına gelemez (toplam boyun oranı).
const LEAST := [[3, 5, 0.4], [6, 8, 0.4], [9, 11, 0.45], [12, 14, 0.45], [2, 3, 0.9], [2, 6, 0.9], [10, 13, 0.35], [5, 1, 0.3], [8, 1, 0.3], [10, 1, 0.55], [13, 1, 0.55]]
const H := 1.0 / 120

var man: Human
var world: World
var q: Dictionary # şehirdeki kaydı (folk, walkers ya da stands)
var state := FLY
var t := 0.0
var calm := 0.0
var top_y := 0.0 # en çok yükseldiği yer
var way := 0.0 # ne kadar uçtu
var stays := false # yaralı: kendi kalkmaz
var home := Vector3.ZERO
var from := Vector3.ZERO
var p := PackedVector3Array()
var o := PackedVector3Array() # bir önceki adım
var rest := []
var least := []
var acc := 0.0
var ids := []
var first := [] # çarpma anında kemiklerin duruşu
var tors0: Basis
var hips0: Basis
var spine := []
var shot := [] # kalkarken yerdeki duruş
var shot_hip := Vector3.ZERO
var said := false

## v: arabanın hızı (dünya, m/sn).
func start(m: Human, w: World, entry: Dictionary, v: Vector3, spot: Vector3) -> Savrul:
	man = m
	world = w
	q = entry
	home = m.global_position
	from = home
	man.limp = true
	man.sk.position.y = 0
	var g := man.sk.global_transform
	for i in BONES.size():
		var b := man.sk.find_bone("Bip01 " + BONES[i])
		ids.append(b)
		var x := g * man.sk.get_bone_global_pose(b)
		first.append(x.basis.orthonormalized())
		p.append(x.origin + (Vector3(0, 0.13, 0) if i == 2 else Vector3.ZERO))
	for b in ["Spine", "Spine1", "Spine2", "L Clavicle", "R Clavicle"]:
		var k := man.sk.find_bone("Bip01 " + b)
		if k >= 0:
			spine.append([k, (g.basis * man.sk.get_bone_global_pose(k).basis).orthonormalized()])
	_p0 = p.duplicate()
	tors0 = _torso()
	hips0 = _hips()
	for i in BODY.size():
		for j in range(i + 1, BODY.size()):
			rest.append([BODY[i], BODY[j], p[BODY[i]].distance_to(p[BODY[j]])])
	for l in LIMBS:
		rest.append([l[0], l[1], p[l[0]].distance_to(p[l[1]])])
	for l in LEAST:
		var far := p[l[0]].distance_to(p[l[1]])
		if l[2] == 0.4 or l[2] == 0.45:
			far = p[l[0]].distance_to(p[l[0] + 1]) + p[l[0] + 1].distance_to(p[l[1]])
		elif l[0] == 5 or l[0] == 8:
			far = 0.6
		elif l[0] == 10 and l[1] == 13:
			far = 0.3
		elif l[1] == 1:
			far = 0.95
		least.append([l[0], l[1], far * l[2]])
	# Tampon bacağa vurur: alt taraf hızı alır, üst gövde geride kalır; insan kaputa yatar, oradan havalanır.
	var s := v.length()
	var side := (home - spot)
	side.y = 0
	var out := side.normalized() * minf(1.4, s * 0.1) if side.length() > 0.05 else Vector3.ZERO
	o = p.duplicate()
	var spin := randf_range(-1.0, 1.0) * minf(s, 12.0) * 0.12
	for i in p.size():
		var high := clampf((p[i].y - home.y) / 1.6, 0.0, 1.0)
		var u := v * lerpf(1.02, 0.62, high) + out + Vector3(0, minf(6.4, 0.7 + s * 0.27), 0)
		var r := p[i] - home
		u += Vector3(-r.z, 0, r.x) * spin
		o[i] = p[i] - u * H
	return self

func _torso() -> Basis: # göğüs: boyun ve omuzlar
	var y := (p[1] - p[0]).normalized()
	var x := p[6] - p[3]
	x = (x - y * x.dot(y)).normalized()
	return Basis(x, y, x.cross(y))

func _hips() -> Basis:
	var y := (p[1] - p[0]).normalized()
	var x := p[12] - p[9]
	x = (x - y * x.dot(y)).normalized()
	return Basis(x, y, x.cross(y))

## car: {at, angle, half, side, hood, top, cab, v} ya da boş.
func step(dt: float, car: Dictionary) -> void:
	if man == null or not is_instance_valid(man) or state == GONE:
		state = GONE
		return
	t += dt
	match state:
		FLY:
			acc = minf(acc + dt, 0.1)
			var moved := 0.0
			while acc >= H:
				acc -= H
				moved = maxf(moved, _tick(car))
			top_y = maxf(top_y, p[0].y - from.y)
			way = maxf(way, Vector2(p[0].x - from.x, p[0].z - from.z).length())
			_pose()
			calm = calm + dt if moved < 0.35 * H else 0.0
			if t > 1.2 and calm > 0.35 or t > 9.0:
				state = LIE
				t = 0.0
		LIE:
			if not stays and t > 1.1:
				_rise()
		RISE:
			var k := smoothstep(0.0, 1.0, minf(1.0, t / 1.5))
			man.pose = "comel" if t < 1.5 else ""
			man.limp = false
			man.step(dt)
			man.limp = true
			for i in shot.size():
				man.sk.set_bone_pose_rotation(i, shot[i].slerp(man.sk.get_bone_pose_rotation(i), k))
			var hip: int = ids[0]
			man.sk.set_bone_pose_position(hip, shot_hip.lerp(man.sk.get_bone_pose_position(hip), k))
			if t > 1.6:
				state = WAIT
				t = 0.0
				man.limp = false
		WAIT: # üstünü silkeler, söylenir
			man.pose = "sinir"
			man.talking = 1.0 if t < 3.0 else 0.0
			man.step(dt)
			if t > 3.6:
				man.pose = q.get("pose", "")
				state = BACK
				t = 0.0
		BACK: # kaldığı yere yürüyerek döner
			var d := home - man.global_position
			d.y = 0
			if d.length() < 0.25 or t > 14.0:
				man.speed = 0.0
				state = GONE
				return
			man.speed = 1.3
			man.global_position += d.normalized() * minf(d.length(), 1.3 * dt)
			man.global_position.y = world.ground(man.global_position)
			man.rotation.y = lerp_angle(man.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 5.0))
			man.step(dt)

## Sedyeye yatırır: gövde sedyenin boyunca uzanır.
func lay(at: Transform3D) -> void:
	if not _flat:
		_flat = true
		p = _p0.duplicate()
		_pose()
		man.limp = true
	man.global_basis = at.basis.orthonormalized() * Basis(Vector3.RIGHT, -PI / 2)
	man.global_position = at.origin + at.basis.z.normalized() * 0.9 + Vector3(0, 0.12, 0)

var _flat := false

func spot() -> Vector3:
	return man.global_position if man and is_instance_valid(man) else from

func _tick(car: Dictionary) -> float:
	var most := 0.0
	for i in p.size():
		var v := (p[i] - o[i]) * 0.9995
		o[i] = p[i]
		p[i] += v + Vector3(0, -9.81 * H * H, 0)
	for k in 7:
		for r in rest:
			var d := p[r[1]] - p[r[0]]
			var l := maxf(d.length(), 0.001)
			d *= 0.5 * (l - r[2]) / l
			p[r[0]] += d
			p[r[1]] -= d
		for r in least:
			var d := p[r[1]] - p[r[0]]
			var l := maxf(d.length(), 0.001)
			if l < r[2]:
				d *= 0.35 * (l - r[2]) / l
				p[r[0]] += d
				p[r[1]] -= d
		if k % 3 == 0:
			for i in p.size():
				_touch(i, car)
	for i in p.size():
		most = maxf(most, p[i].distance_to(o[i]))
	return most

func _touch(i: int, car: Dictionary) -> void:
	var r: float = THICK[i]
	if not car.is_empty():
		var a: Vector3 = p[i] - car.at
		var x: float = a.dot(car.f)
		var z: float = a.dot(car.r)
		if absf(x) < car.half + r and absf(z) < car.side + r and a.y > 0.18:
			var roof := _roof(x, car)
			var up: float = (roof + r - a.y) * 0.9
			if up > 0.0:
				var ends: float = car.half + r - absf(x)
				var flank: float = car.side + r - absf(z)
				var n := Vector3.UP
				var deep := up
				if ends < deep:
					n = car.f * signf(x)
					deep = ends
				if flank < deep:
					n = car.r * signf(z)
					deep = flank
				p[i] += n * deep
				# Kaporta kendi hızıyla iter, sacın üstünde biraz sürtünür.
				var v: Vector3 = p[i] - o[i] - car.v * H
				var into := v.dot(n)
				var slide := v - n * into
				o[i] = p[i] - car.v * H - n * maxf(into, 0.0) - slide * 0.93
	if i == 0 or i == 1 or i == 2 or i == 11 or i == 14:
		if world._val(p[i]) == 2 and p[i].y < 4.0 or p[i].y < 3.0 and world.blocked(p[i], 0.0):
			var b := p[i] - o[i]
			p[i] = Vector3(o[i].x, p[i].y, o[i].z)
			o[i] = p[i] + Vector3(b.x * 0.2, -b.y, b.z * 0.2)
	var g := _floor(p[i]) + r
	if p[i].y < g:
		var deep := g - p[i].y
		var v := p[i] - o[i]
		p[i].y = g
		var s := Vector3(v.x, 0, v.z)
		var stop := minf(s.length(), deep * 0.75 + 0.0006)
		if s.length() > 0.00001:
			p[i] -= s.normalized() * stop
		o[i].y = g + minf(v.y, 0.0) * 0.18 # az seker

var _fy := {}
func _floor(a: Vector3) -> float:
	var k := Vector2i(floori(a.x * 5.0), floori(a.z * 5.0))
	if not _fy.has(k):
		_fy[k] = world.ground(a)
	return _fy[k]

## Arabanın bu noktasındaki yüksekliği: kaput, eğik ön cam, tavan, arka.
static func _roof(x: float, car: Dictionary) -> float:
	if x > car.cab:
		return lerpf(car.hood, car.hood * 0.82, clampf((x - car.cab) / maxf(0.2, car.half - car.cab), 0.0, 1.0))
	return minf(car.top, car.hood + (car.cab - x) * 0.72)

## Kemikleri noktalara oturtur.
func _pose() -> void:
	var low := world.ground(p[0])
	man.global_position = Vector3(p[0].x, maxf(low, p[0].y - 0.75), p[0].z)
	var g := man.sk.global_transform
	var inv := g.basis.orthonormalized().inverse()
	var hip := _hips() * hips0.inverse()
	var chest := _torso() * tors0.inverse()
	var par := man.sk.get_bone_parent(ids[0])
	var up := man.sk.get_bone_global_pose(par) if par >= 0 else Transform3D.IDENTITY
	man.sk.set_bone_pose_position(ids[0], up.affine_inverse() * (g.affine_inverse() * p[0]))
	_turn(ids[0], inv * hip * first[0])
	var mid := Basis(hip.get_rotation_quaternion().slerp(chest.get_rotation_quaternion(), 0.5))
	for i in spine.size():
		_turn(spine[i][0], inv * (mid if i == 0 else chest) * spine[i][1])
	_turn(ids[1], inv * chest * first[1])
	var bases := {}
	for l in [[2, 1, 2], [3, 3, 4], [4, 4, 5], [6, 6, 7], [7, 7, 8], [9, 9, 10], [10, 10, 11], [12, 12, 13], [13, 13, 14]]:
		var root: Basis = hip if l[0] >= 9 else chest
		var a: Vector3 = root * dirs(l[0], l[1], l[2])
		var b: Vector3 = (p[l[2]] - p[l[1]]).normalized()
		var sw := Basis(_arc(a, b))
		bases[l[0]] = sw * root
		_turn(ids[l[0]], inv * sw * root * first[l[0]])
	for l in [[5, 4], [8, 7], [11, 10], [14, 13]]:
		_turn(ids[l[0]], inv * bases[l[1]] * first[l[0]])

var _d0 := {}
func dirs(k: int, a: int, b: int) -> Vector3:
	if not _d0.has(k):
		_d0[k] = (_p0[b] - _p0[a]).normalized()
	return _d0[k]

var _p0 := PackedVector3Array()

static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	if a.dot(b) < -0.9995:
		return Quaternion(a.cross(Vector3(0.3, 0.8, 0.5)).normalized(), PI)
	return Quaternion(a, b)

## Kemiğin dünyadaki (iskelet uzayındaki) yönünü verir.
func _turn(b: int, want: Basis) -> void:
	var par := man.sk.get_bone_parent(b)
	var up := man.sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis.IDENTITY
	man.sk.set_bone_pose_rotation(b, (up.inverse() * want).orthonormalized().get_rotation_quaternion())

func _rise() -> void:
	state = RISE
	t = 0.0
	# Ayağa kalkarken yüzü, yerde başının baktığı yöne döner.
	var hip_at := p[0]
	var d := p[1] - p[0]
	man.global_position = Vector3(hip_at.x, world.ground(hip_at), hip_at.z)
	man.rotation.y = atan2(d.x, d.z)
	man.heading = man.global_rotation.y
	_pose_at()
	shot.clear()
	for i in man.sk.get_bone_count():
		shot.append(man.sk.get_bone_pose_rotation(i))
	shot_hip = man.sk.get_bone_pose_position(ids[0])
	man.talking = 0.0
	man.phone = false

func _pose_at() -> void:
	var was := man.global_position
	_pose()
	# _pose gövdeyi kendi yerine koyar; ayağa kalkış yerden başlar.
	var g := man.sk.global_transform
	man.global_position = was
	var par := man.sk.get_bone_parent(ids[0])
	var up := man.sk.get_bone_global_pose(par) if par >= 0 else Transform3D.IDENTITY
	man.sk.set_bone_pose_position(ids[0], up.affine_inverse() * (man.sk.global_transform.affine_inverse() * (g * (up * man.sk.get_bone_pose_position(ids[0])))))
