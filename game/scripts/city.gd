class_name City
extends Node3D
## Mahallenin canlı kısmı: satıcılar ve arabaları, senin dışarıda bıraktığın arabalar, trafik, yayalar.
## Uzaktakiler kurulmaz, yaklaşınca belirir.

const NEAR := 62.0
const LOOKS := ["riza", "cengiz", "mert", "nurten", "haydar", "bekir"]
var world: World
var stands := {} # araba no -> {c, pos, angle, mine, car, man}
var traffic := []
var walkers := []
var skip := -1
var rng := RandomNumberGenerator.new()

func setup(w: World) -> City:
	world = w
	rng.seed = 5
	for i in 5:
		var c := {"id": -100 - i, "model": ["fistik", "karayel", "yayla", "ruzgar", "bozkir"][i], "color": Data.COLORS.keys()[(i * 3 + 1) % Data.COLORS.size()],
			"defects": [], "plate": "34 TR %d" % (210 + i * 37)}
		traffic.append(_agent([[3, 5], [9, 5], [4, 8], [1, 9], [9, 11]][i], 2.3))
		traffic[-1]["c"] = c
	for i in 6:
		walkers.append(_agent([[5, 5], [7, 5], [2, 2], [7, 8], [9, 9], [3, 11]][i], 6.5))
		walkers[-1]["look"] = ["genc", "mert", "bekir", "nurten", "riza", "haydar"][i]
		walkers[-1]["v"] = rng.randf_range(1.1, 1.5)
	return self

## İlanın yeri: sütun, satır, yön ve yolun hangi tarafı.
static func spot(i: int) -> Dictionary:
	var a: Array = World.PARK[posmod(i, World.PARK.size())]
	var side: float = a[3]
	var p := Vector3(a[0] - 6, 0, a[1] - 7) * World.T + (Vector3(2.5, 0, 4.15 * side) if a[2] == 0 else Vector3(4.15 * side, 0, 2.5))
	return {"pos": p, "angle": (0.0 if side > 0 else PI) if a[2] == 0 else (PI / 2 if side > 0 else -PI / 2), "name": a[4]}

func sync() -> void:
	var want := {}
	for c in Game.s.market:
		if not c.gone and int(c.id) != skip:
			var q := spot(c.spot)
			want[int(c.id)] = {"c": c, "pos": q.pos, "angle": q.angle, "mine": false}
	for c in Game.s.garage:
		if c.has("out") and int(c.id) != skip:
			want[int(c.id)] = {"c": c, "pos": Vector3(c.out[0], 0, c.out[1]), "angle": float(c.out[2]), "mine": true}
	for id in stands.keys():
		if want.has(id) and want[id].mine and not stands[id].mine:
			# Yeni aldığın araba yerinde kalır, eski sahibi gider.
			var car = stands[id].car
			stands[id].car = null
			_drop(stands[id])
			stands[id].car = car
			stands[id].mine = true
		if not want.has(id) or want[id].mine != stands[id].mine or want[id].pos.distance_to(stands[id].pos) > 0.1:
			_drop(stands[id])
			stands.erase(id)
	for id in want:
		if not stands.has(id):
			stands[id] = want[id]
			stands[id]["car"] = null
			stands[id]["man"] = null

func _drop(q: Dictionary) -> void:
	for k in ["car", "man"]:
		if q.get(k) != null and is_instance_valid(q[k]):
			q[k].queue_free()
		q[k] = null

func sleep() -> void:
	for q in stands.values() + traffic + walkers:
		_drop(q)

func man_spot(q: Dictionary) -> Vector3:
	return q.pos + Vector3(0.5, 0, 2.05).rotated(Vector3.UP, q.angle)

func _build(q: Dictionary) -> void:
	q.car = Car.new().build(q.c)
	add_child(q.car)
	q.car.position = q.pos
	q.car.rotation.y = q.angle
	settle(q.car, q.angle)
	if not q.mine:
		_man(q)

func _man(q: Dictionary) -> void:
	q.man = Human.new().build(LOOKS[int(q.c.seller) % LOOKS.size()])
	add_child(q.man)
	q.man.position = man_spot(q)
	q.man.position.y = world.ground(q.man.position)
	q.man.rotation.y = q.angle

## Arabayı bulunduğu yerin eğimine oturtur; dt verilirse yumuşak.
func settle(car: Car, angle: float, dt := 0.0) -> Vector2:
	var f := Vector3(cos(angle), 0, -sin(angle))
	var r := Vector3(-f.z, 0, f.x)
	var h := []
	for q in [[1, -1], [1, 1], [-1, -1], [-1, 1]]:
		h.append(world.ground(car.position + f * car.base * 0.5 * q[0] + r * 0.72 * q[1]))
	var y: float = (h[0] + h[1] + h[2] + h[3]) / 4
	var pitch: float = atan((h[0] + h[1] - h[2] - h[3]) / 2 / car.base)
	var roll: float = atan((h[0] + h[2] - h[1] - h[3]) / 2 / 1.44)
	var k := 1.0 if dt <= 0 else minf(1, dt * 14)
	var old: Vector3 = car.get_meta("tilt", Vector3(y, pitch, roll))
	var now := old.lerp(Vector3(y, pitch, roll), k)
	car.set_meta("tilt", now)
	car.position.y = now.x
	car.basis = Basis(Vector3.UP, angle) * Basis(Vector3.BACK, now.y) * Basis(Vector3.RIGHT, now.z)
	return Vector2((h[0] + h[1]) / 2, (h[2] + h[3]) / 2)

func step(dt: float, me: Vector3, cars_only := false) -> void:
	for q in stands.values():
		var d: float = q.pos.distance_to(me)
		if d < NEAR and q.car == null:
			_build(q)
			break # karede en çok bir araba kurulur, takılma olmasın
		elif d > NEAR + 15 and q.car != null:
			_drop(q)
		if q.man and d < 35:
			q.man.step(dt)
	for i in traffic.size():
		_drive(traffic[i], i, dt, me)
	for w in walkers:
		_walk(w, dt, me)

# --- Yol izleyen araç ve yayalar ---
const DIRS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]

func _agent(at: Array, lane: float) -> Dictionary:
	var a := {"cell": Vector2i(at[0], at[1]), "dir": 0, "lane": lane, "t": 0.0, "v": 0.0, "car": null, "man": null, "wait": 0.0, "pos": Vector3.ZERO, "stop": 0.0}
	for d in 4:
		if world.is_road(a.cell - DIRS[d]):
			a.dir = d
	_next(a)
	a.pos = _at(a, 0)
	return a

func _next(a: Dictionary) -> void:
	var out := []
	for d in 4:
		if d != (a.dir + 2) % 4 and world.is_road(a.cell + DIRS[d]):
			out.append(d)
	a["out"] = out[rng.randi() % out.size()] if not out.is_empty() else (a.dir + 2) % 4
	var p := world.town_pos(a.cell.x, a.cell.y)
	var i := Vector3(DIRS[a.dir].x, 0, DIRS[a.dir].y)
	var o := Vector3(DIRS[a.out].x, 0, DIRS[a.out].y)
	var ri: Vector3 = Vector3(-i.z, 0, i.x) * a.lane
	var ro: Vector3 = Vector3(-o.z, 0, o.x) * a.lane
	a["a"] = p - i * 7 + ri
	a["b"] = p + ri + ro if a.dir != a.out else p + ri
	if (a.dir + 2) % 4 == a.out:
		a.b = p + i * 2
	a["c1"] = p + o * 7 + ro
	a["len"] = a.a.distance_to(a.b) * 0.86 + a.b.distance_to(a.c1) * 0.86 if a.dir != a.out else 14.0

func _at(a: Dictionary, t: float) -> Vector3:
	return a.a.lerp(a.b, t).lerp(a.b.lerp(a.c1, t), t)

func _advance(a: Dictionary, m: float) -> Vector3:
	a.t += m / a.len
	if a.t >= 1:
		a.t -= 1
		a.cell += DIRS[a.out]
		a.dir = a.out
		_next(a)
	var old: Vector3 = a.pos
	a.pos = _at(a, a.t)
	return a.pos - old

## Yolda duran engeller: oyuncu, arabası ve diğer trafik.
var hazards := []

func _drive(a: Dictionary, i: int, dt: float, me: Vector3) -> void:
	var f: Vector3 = (_at(a, minf(1, a.t + 0.05)) - a.pos).normalized()
	var free := 99.0
	var list := hazards.duplicate()
	for j in traffic.size():
		if j != i:
			list.append(traffic[j].pos)
	for p in list:
		var d: Vector3 = p - a.pos
		var ahead := d.dot(f)
		if ahead > 0 and ahead < 14 and (d - f * ahead).length() < 2.1:
			free = minf(free, ahead - 5.6)
	a.stop = maxf(0, a.stop - dt)
	var want := 0.0 if a.stop > 0 else clampf(free * 1.2, 0, 8.5 if a.dir == a.out else 5.0)
	a.v = move_toward(a.v, want, dt * (9 if want < a.v else 2.5))
	a.wait = a.wait + dt if a.v < 0.3 else 0.0
	var mv := _advance(a, a.v * dt)
	var far: bool = a.pos.distance_to(me) > NEAR + 20
	if far:
		if a.car:
			_drop(a)
		return
	if a.car == null:
		a.car = Car.new().build(a.c)
		add_child(a.car)
	if mv.length() > 0.0005:
		a["angle"] = lerp_angle(a.get("angle", atan2(-mv.z, mv.x)), atan2(-mv.z, mv.x), minf(1, dt * 10))
	a.car.position = a.pos
	a.car.rotation.y = a.get("angle", 0.0)
	for w in a.car.wheels:
		var s: float = wrapf(w.get_meta("spin", 0.0) - a.v * dt / 0.3, -PI, PI)
		w.set_meta("spin", s)
		w.basis = Basis(Vector3.BACK, s) * Basis.from_scale(Vector3.ONE * w.scale.x)

func _walk(a: Dictionary, dt: float, me: Vector3) -> void:
	var mv := _advance(a, a.v * dt)
	var far: bool = a.pos.distance_to(me) > 45
	if far:
		if a.man:
			_drop(a)
		return
	if a.man == null:
		a.man = Human.new().build(a.look)
		add_child(a.man)
	# Üstüne gelen arabadan kenara kaçar.
	var side: Vector3 = a.get("side", Vector3.ZERO)
	var push := Vector3.ZERO
	for p in hazards:
		var d: Vector3 = a.pos + side - p
		if d.length() < 3.2:
			push += d.normalized() * (3.2 - d.length())
	side = side.lerp(push, minf(1, dt * 6))
	a["side"] = side
	a.man.position = a.pos + side
	a.man.position.y = world.ground(a.man.position)
	if mv.length() > 0.0005:
		a.man.rotation.y = lerp_angle(a.man.rotation.y, atan2(mv.x, mv.z), minf(1, dt * 6))
	a.man.speed = a.v
	a.man.step(dt)

# --- Çarpışma ---
static func in_box(p: Vector3, at: Vector3, angle: float, hx: float, hz: float) -> bool:
	var d := (p - at).rotated(Vector3.UP, -angle)
	return absf(d.x) < hx and absf(d.z) < hz

## Noktadaki araba ya da insan. Boşsa {}.
func thing_at(p: Vector3, r: float, people := true) -> Dictionary:
	for q in stands.values():
		if q.car and in_box(p, q.pos, q.angle, q.car.half + r, q.car.extent.z + r):
			return q
		if people and q.man and Vector2(p.x - q.man.position.x, p.z - q.man.position.z).length() < 0.3 + r:
			return q
	for a in traffic:
		if a.car and in_box(p, a.pos, a.get("angle", 0.0), a.car.half + r, a.car.extent.z + r):
			return a
	return {}

## En yakın araba: {q, d} ya da boş. d: gövdeye uzaklık.
func nearest(p: Vector3, reach: float) -> Dictionary:
	var best := {}
	for q in stands.values():
		if q.car == null:
			continue
		var l: Vector3 = (p - q.pos).rotated(Vector3.UP, -q.angle)
		var d := Vector2(maxf(0, absf(l.x) - q.car.half), maxf(0, absf(l.z) - q.car.extent.z)).length()
		if d < reach:
			reach = d
			best = q
	return best

## Arabayı sahneden alıp oyuncunun kullanımına verir.
func take(id: int) -> Car:
	var q: Dictionary = stands.get(id, {})
	if q.is_empty():
		return null
	var n: Car = q.car
	q.car = null
	skip = id
	_drop(q)
	stands.erase(id)
	if n:
		remove_child(n)
	return n

## Sürülen arabayı olduğu yerde sokağa bırakır.
func give(c: Dictionary, n: Car, at: Vector3, angle: float, mine: bool) -> void:
	skip = -1
	n.get_parent().remove_child(n)
	add_child(n)
	n.close_all()
	n.lights(false, false)
	n.cockpit(false)
	n.cabin_light(false)
	n.smoke.emitting = false
	n.chassis.rotation = Vector3.ZERO
	n.refresh(c)
	n.position = Vector3(at.x, 0, at.z)
	n.remove_meta("tilt")
	settle(n, angle)
	stands[int(c.id)] = {"c": c, "pos": Vector3(at.x, 0, at.z), "angle": angle, "mine": mine, "car": n, "man": null}
	if not mine:
		_man(stands[int(c.id)])
