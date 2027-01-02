class_name City
extends Node3D
## Mahallenin canlı kısmı: satıcılar ve arabaları, senin dışarıda bıraktığın arabalar, trafik, yayalar.
## Uzaktakiler kurulmaz, yaklaşınca belirir.

const NEAR := 54.0
const LOOP := 28.0 # trafik lambasının bir turu (sn)
## Sokaktaki insanlar: y2, y3 ve y9 hikâyedeki kişilerdir (Züleyha Sare, Elif, Nazar), kalabalıkta görünmez.
static func extra(n: int) -> String:
	return "y%d" % [1, 4, 5, 6, 7, 8, 10][n % 7]

const LOOKS := ["riza", "cengiz", "mert", "nurten", "haydar", "bekir"]
var world: World
var stands := {} # araba no -> {c, pos, angle, mine, car, man}
var traffic := []
var walkers := []
var skip := -1
var summit := "" # Doruk'taki sahnenin son hâli (Zirve.scene)
var hill := "" # dağdaki köyün son hâli (Yayla.scene)
var rng := RandomNumberGenerator.new()

func setup(w: World) -> City:
	world = w
	rng.seed = 5
	var ms := ["fistik", "karayel", "yayla", "ruzgar", "bozkir", "poyraz", "lodos", "cekirge", "yoruk", "kervan", "kafile", "atmaca", "doruk", "keci", "minibus", "sahin", "toros"]
	for i in 16:
		var a := _agent([[17, 19], [23, 19], [18, 22], [16, 23], [23, 25], [19, 16], [20, 20], [24, 22], [18, 25], [21, 27], [22, 16], [30, 21], [36, 21], [9, 19], [30, 14], [27, 27]][i], 1.75)
		a["slowpoke"] = i % 3 == 1
		a["c"] = _car(-100 - i, ms[i % ms.size()], i)
		traffic.append(a)
	durak = Durak.new().setup(self)
	add_child(durak)
	for i in 14:
		var a := _agent([[19, 19], [21, 19], [16, 16], [21, 22], [23, 23], [17, 25], [20, 20], [18, 16], [24, 20], [19, 22], [22, 25], [16, 20], [20, 27], [20, 23]][i], 6.6)
		a["look"] = extra(i)
		a["pace"] = rng.randf_range(1.05, 1.45)
		walkers.append(a)
	_parked(ms)
	_people()
	for i in 2:
		var a := _agent([[20, 19], [18, 27]][i], 1.75)
		a["bus"] = true
		a["c"] = {"id": -700 - i, "model": "minibus", "color": "Beyaz", "defects": [], "plate": ["34 HO 017", "34 HO 024"][i], "hat": ["17", "24"][i], "yon": ["ÇARŞI - SAHİL", "SANAYİ - ÇARŞI"][i]}
		_next(a)
		traffic.append(a)
	_signals()
	return self

## Yoldaki arabaların rengi: gerçek sokaktaki gibi çoğu beyaz, gri, siyah.
const SOKAK := ["Beyaz", "Füme", "Gümüş", "Siyah", "Beyaz", "Gece mavisi", "Gümüş", "Bordo", "Beyaz", "Füme", "Kum", "Gümüş", "Kiremit", "Siyah", "Beyaz", "Çam yeşili"]

func _car(id: int, model: String, i: int) -> Dictionary:
	return {"id": id, "model": model, "color": SOKAK[(i * 5 + 1) % SOKAK.size()], "defects": ["dirt"] if i % 4 == 0 else [], "plate": "34 %s%s %d" % [char(65 + i * 7 % 26), char(65 + i * 11 % 26), 210 + i * 37]}

var daily := "" # sokakta kurulu günlük iş

## Kaldırım kenarına bırakılmış arabalar.
var parked := []
var durak: Durak

func _parked(ms: Array) -> void:
	# Arka arkaya duranlar kısa arabalardır: kamyonla minibüs birbirine girmez.
	var kisa := ms.filter(func(m): return CarMeta.M[m].front - CarMeta.M[m].back < 4.7)
	var i := 0
	for row in World.TOWN.size():
		for col in World.TOWN[row].length():
			if not world.is_road(Vector2i(col, row)):
				continue
			var ew := world.is_road(Vector2i(col - 1, row)) and world.is_road(Vector2i(col + 1, row))
			var ns := world.is_road(Vector2i(col, row - 1)) and world.is_road(Vector2i(col, row + 1))
			if ew == ns:
				continue
			for side in [-1.0, 1.0]:
				# Gerçek sokakta kaldırım kenarı doludur: kimi yerde tek, kimi yerde arka arkaya iki araba.
				var luck := rng.randf()
				if luck > 0.7:
					continue
				var tipler: Array = kisa if luck < 0.34 else ms
				for shift in ([-3.3, 3.3] if luck < 0.34 else [rng.randf_range(-2, 2)]):
					var o := world.town_pos(col, row) + (Vector3(shift, 0, 4.2 * side) if ew else Vector3(4.2 * side, 0, shift))
					# Önü yol ağzı olan yerlere (garaj, benzinlik) ve satıcıların yerine bırakılmaz.
					var out := o + (Vector3(0, 0, side) if ew else Vector3(side, 0, 0)) * 1.8
					if world.ground(out) < 0.1 or world.ground(out + (Vector3(3, 0, 0) if ew else Vector3(0, 0, 3))) < 0.1:
						continue
					# Köprü ve pist yolunun ağzına park edilmez; ızgara bu iki sapağı bilmez.
					var free := true
					for k in World.PARK.size():
						if spot(k).pos.distance_to(o) < 7.5:
							free = false
					# Köprü ve pist yolunun ağzına park edilmez; ızgara bu iki sapağı bilmez.
					if free and (o.x > 880.0 and (absf(o.z - Dogu.ZA) < 17.0 or absf(o.z - Dogu.ZB) < 17.0) or o.x < -244.0 and absf(o.z - Dag.ZA) < 17.0 or o.z < -170.0 and absf(o.x - Dag.AX) < 17.0):
						i += 1
						continue
					if free and durak.yasak(o):
						i += 1
						continue
					if free:
						parked.append({"c": _car(-300 - i, tipler[(i * 5 + 3) % tipler.size()], i + 3), "pos": o, "angle": (0.0 if side > 0 else PI) if ew else (PI / 2 if side > 0 else -PI / 2), "car": null, "man": null, "ek": luck > 0.42 or (luck < 0.34 and shift > 0)})
						i += 1

	# Tayfun Motors'un camekânındaki pahalı arabalar
	for k in 4:
		var c := _car(-800 - k, ["kasirga", "lodos", "firtina", "akbaba"][k], k * 3)
		c.defects = []
		parked.append({"c": c, "pos": World.new_pos(69, 20.5) + Vector3(-13.5 + k * 9.0, 0, 1.0), "angle": PI / 2 + 0.4, "car": null, "man": null})

## Duran insanlar: bankta oturan, çay içen, sohbet eden, telefona bakan.
var folk := []

func _people() -> void:
	var n := 0
	var seats: Array = TownData.PLACES.bank
	for i in seats.size():
		if i % 4 == 1:
			var b: Array = seats[i]
			_sit(Vector3(b[0], b[1], b[2]) + Vector3(0.45 if i % 8 == 1 else -0.45, 0, 0).rotated(Vector3.UP, b[3]), b[3], n)
			n += 1
	for i in TownData.PLACES.masa.size():
		if i % 7 == 2:
			var b: Array = TownData.PLACES.masa[i]
			if YuvaSokak.clears(b[0], b[2]):
				continue
			for a in ([0.2, PI + 0.1] if i % 2 else [PI + 0.1]):
				var d := Vector3(0, 0, -1).rotated(Vector3.UP, b[3] + a)
				_sit(Vector3(b[0], b[1], b[2]) + d * 0.72, atan2(-d.x, -d.z), n)
				n += 1
	for q in [[62, 17, 3.0, 2.0], [66, 16, -3.0, 3.0], [64, 18, 4.0, 2.5], [57, 24, 0.0, 2.0], [60, 28, 2.0, -3.0], [63, 28, -2.0, -3.0], [58, 13, -3.0, -11.0], [75, 11, 3.0, 5.6], [17, 21, 5.0, 0.0], [22, 21, -4.5, 2.0], [18, 24, 3.0, -4.6], [22, 24, 4.6, 2.0], [18, 18, -4.0, 5.2], [23, 26, 2.0, -5.5], [16, 28, 3.0, -3.5], [20, 28, -2.0, -4.0]]:
		var o := world.town_pos(q[0], q[1]) + Vector3(q[2], 0, q[3])
		if world.blocked(o, 0.6) or world.ground(o) < 0.1:
			continue
		var a := rng.randf() * TAU
		var pair: bool = n % 3 != 0
		for k in (2 if pair else 1):
			var p := o + Vector3(sin(a), 0, cos(a)) * (0.5 if k else -0.5)
			folk.append({"pos": p, "turn": a + (PI if k else 0.0), "look": extra(n * 3 + k * 4), "pose": "" if pair else ["mesaj", "ara", "bekle"][n % 3], "chat": n + k if pair else -1, "car": null, "man": null})
		n += 1

	folk.append_array(Kilise.neighbours())
	var y := world.town_pos(World.WASH.x, World.WASH.y)
	folk.append({"pos": y + Vector3(4.6, 0, -3.9), "turn": PI + 0.3, "look": "yikamaci", "pose": "bekle", "chat": -1, "car": null, "man": null})

## Atölyede iş varken ustalar başında: liftin altında ya da açık kaputun önünde.
const TAK := [preload("res://audio/ratchet.wav"), preload("res://audio/clunk.wav"), preload("res://audio/tak.wav")]
var crew := ""

func _ustalar() -> void:
	var on: bool = Game.open("mechanic")
	var list := Tamir.busy().filter(func(c): return on and int(c.tamir.bay) < 3)
	var key := str(list.map(func(c): return [int(c.id), int(c.tamir.bay)]))
	if key == crew:
		return
	crew = key
	for q in folk.filter(func(x): return x.has("usta")):
		_drop(q)
		folk.erase(q)
	for c in list:
		var b: int = c.tamir.bay
		var p: Vector3 = Vector3(c.out[0], Tamir.inside().y, c.out[1]) + [Vector3(0.1, 0, 0.55), Vector3(-0.35, 0, 2.62), Vector3(0.2, 0, 2.5)][b]
		if b == 2:
			p.y = world.ground(p)
		folk.append({"pos": p, "turn": [0.35, PI - 0.1, PI][b], "look": "yikamaci" if c.tamir.cheap or b == 1 else "bekir", "pose": "tavan" if b == 0 else "calis", "chat": -1, "car": null, "man": null, "usta": true, "flat": b < 2})

## Yarış akşamı sahil yolunda toplanan arabalar ve seyirciler.
var meeting := false

func _meet() -> void:
	var on: bool = Game.unlocked("race") and Game.weekday() in Data.RACE_DAYS and Game.s.time > 1140
	if on == meeting:
		return
	meeting = on
	for list in [parked, folk]:
		for q in list.filter(func(x): return x.get("racer", false)):
			_drop(q)
			list.erase(q)
	if not on:
		return
	var o := world.town_pos(World.RACE.x, World.RACE.y)
	for i in 4:
		var c := _car(-900 - i, ["firtina", "lodos", "atmaca", "karayel"][i], i)
		c.merge({"skin": ["alev", "serit", "yok", "yok"][i], "color": ["Siyah", "Sedef beyaz", "Lacivert", "Turuncu"][i], "skin1": ["Turuncu", "Elektrik mavisi", "Beyaz", "Siyah"][i], "skin2": ["Limon", "Siyah", "Gümüş", "Beyaz"][i], "iki": ["yok", "yok", "alt", "tavankaput"][i], "iki_renk": ["Siyah", "Siyah", "Gümüş", "Siyah"][i], "dov": ["yok", "yok", "kurt", "ejder"][i], "dov_renk": ["Siyah", "Siyah", "Gümüş", "Siyah"][i], "dov_yer": ["kapi", "kapi", "kaput", "kapi"][i], "dov_boy": "buyuk", "num": 11 + i * 16, "ride": ["yer", "basik", "basik", "yer"][i], "tread": "genis", "rim": "turbin", "exhaust": "titan", "plate_style": ["siyah", "mor", "pembe", "sari"][i], "defects": []}, true)
		parked.append({"c": c, "pos": o + Vector3(-7.5 + i * 5.2, 0, -4.4 if i % 2 else 4.4), "angle": 0.0 if i % 2 else PI, "car": null, "man": null, "racer": true})
	for i in 7:
		folk.append({"pos": o + Vector3(-7.0 + i * 2.4, 0, -6.3 if i % 2 else 6.3), "turn": (0.0 if i % 2 else PI) + (i % 3 - 1) * 0.5, "look": extra(i), "pose": ["bekle", "", "mesaj"][i % 3], "chat": -1, "car": null, "man": null, "racer": true})

## Tamir sesi atölyeden gelir, uzaklaştıkça kısılır.
func _clank(man: Human) -> void:
	var a := AudioStreamPlayer3D.new()
	a.bus = "Dis"
	a.unit_size = 3.0
	a.max_distance = 34.0
	a.position = Vector3(0, 1.6, 0.4)
	man.add_child(a)
	var t := Timer.new()
	man.add_child(t)
	t.timeout.connect(func():
		a.stream = TAK[randi() % TAK.size()]
		a.pitch_scale = randf_range(0.9, 1.12)
		a.play()
		t.start(randf_range(2.5, 7.0)))
	t.start(randf_range(0.5, 3.0))

func _sit(p: Vector3, turn: float, n: int) -> void:
	folk.append({"pos": p, "turn": turn, "look": extra(n * 5), "pose": "otur", "chat": -1, "car": null, "man": null})

## İlanın yeri: sütun, satır, yön ve yolun hangi tarafı.
static func spot(i: int) -> Dictionary:
	if i == Yayla.SPOT:
		return Yayla.spot()
	var a: Array = World.PARK[posmod(i, World.PARK.size())]
	var side: float = a[3]
	var p := World.new_pos(a[0], a[1]) + (Vector3(2.5, 0, 4.15 * side) if a[2] == 0 else Vector3(4.15 * side, 0, 2.5))
	return {"pos": p, "angle": (0.0 if side > 0 else PI) if a[2] == 0 else (PI / 2 if side > 0 else -PI / 2), "name": a[4]}

func sync() -> void:
	var want := {}
	for c in Game.s.market:
		if not c.gone and int(c.id) != skip and c.get("huy", "") != "kapora":
			var q := spot(c.spot)
			want[int(c.id)] = {"c": c, "pos": q.pos, "angle": q.angle, "mine": false}
	for c in Game.s.garage:
		if c.has("out") and int(c.id) != skip:
			want[int(c.id)] = {"c": c, "pos": Vector3(c.out[0], 0, c.out[1]), "angle": float(c.out[2]), "mine": true}
			if Dag.near(want[int(c.id)].pos):
				want[int(c.id)].pos.y = Dag.height(want[int(c.id)].pos)
			if Tamir.working(c) and int(c.tamir.bay) < 2:
				want[int(c.id)].merge({"bay": int(c.tamir.bay), "pos": Vector3(c.out[0], Tamir.inside().y, c.out[1])}, true)
	_ustalar()
	Yayla.scene(self)
	Zirve.scene(self)
	Gunluk.scene(self)
	var deal: Dictionary = Game.s.get("cafe", {}).get("deal", {})
	if not deal.is_empty():
		var at := Venue.car_spot()
		want[int(deal.c.id)] = {"c": deal.c, "pos": Vector3(at[0], 0, at[1]), "angle": at[2], "mine": false, "alone": true}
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
	q.erase("down")
	if q.has("speaker"):
		q.erase("speaker") # arabanın çocuğudur, onunla gider
	for k in ["car", "man"]:
		if q.get(k) != null and is_instance_valid(q[k]):
			q[k].queue_free()
		q[k] = null

func sleep() -> void:
	if not rescue.is_empty():
		rescue.t = PICKUP
		_rescue(0.1)
	for q in stands.values() + traffic + walkers + parked + folk:
		_drop(q)
	durak.sleep()
	_clear()

func man_spot(q: Dictionary) -> Vector3:
	var p := Vector3.ZERO
	# Direğe, ağaca denk gelirse arabanın yanında biraz kayar.
	for x in [0.5, -0.1, 1.1, -0.7, 1.7, -1.3]:
		p = q.pos + Vector3(x, 0, 2.05).rotated(Vector3.UP, q.angle)
		if not world.blocked(p, 0.3):
			return p
	return p

## Ayrıntılı araba yalnız bu kadar yakındayken durur; uzaktan hafif hâli görünür.
const CLOSE := 17.0

func _body(q: Dictionary, far: bool) -> void:
	if q.car:
		q.car.queue_free()
	q.car = Car.new().build(q.c, far)
	if far:
		q.car.refresh(q.c)
	add_child(q.car)
	q.car.position = q.pos
	q.car.rotation.y = q.angle
	if q.has("bay"): # atölyenin içinde zemin düzdür; lifttekinin altına girilir
		q.car.position.y = q.pos.y + (Tamir.LIFT if q.bay == 0 else 0.0)
		if q.bay == 1 and not far:
			q.car.split()
			q.car.open_hood(true)
		return
	settle(q.car, q.angle)

func _build(q: Dictionary, far := false) -> void:
	_body(q, far)
	if not q.mine and not q.has("alone") and Game.awake_ok():
		_man(q)

func _man(q: Dictionary) -> void:
	q.man = Human.new().build(Satici.look(q.c))
	add_child(q.man)
	q.man.floor_at = world.ground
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
	car.set_meta("feet", h)
	car.position.y = now.x
	car.basis = Basis(Vector3.UP, angle) * Basis(Vector3.BACK, now.y) * Basis(Vector3.RIGHT, now.z)
	return Vector2((h[0] + h[1]) / 2, (h[2] + h[3]) / 2)

## Kamera bu insanı görüyor mu?
func _seen(h: Human) -> bool:
	return eye == null or not eye.is_position_behind(h.position + eye.global_basis.z * -2.0)

var eye: Camera3D
## Karede en çok bir araba ya da insan kurulur; takılma olmasın.
var busy := false
var turn := 0
var frame := 0.0 # bu karenin süresi
var serve := 0.0
## Şu an görünen, duran insanlar.
var live := []

func step(dt: float, me: Vector3, cars_only := false) -> void:
	busy = false
	if world.yard:
		world.yard.step(me)
	if world.park:
		world.park.step(dt, me)
	eye = get_viewport().get_camera_3d() if is_inside_tree() else null
	for q in stands.values():
		var d: float = q.pos.distance_to(me)
		if d < NEAR and q.car == null and not busy:
			busy = true
			_build(q, d > CLOSE)
		elif d > NEAR + 15 and q.car != null:
			_drop(q)
		elif q.car and not busy and q.car.lite and d < CLOSE:
			busy = true
			_body(q, false)
		elif q.car and not busy and not q.car.lite and d > CLOSE + 10:
			busy = true
			_body(q, true)
		# Gece satıcı evine gider.
		if q.man and not Game.awake_ok():
			q.man.queue_free()
			q.man = null
		elif q.man == null and q.car and not q.mine and not q.has("alone") and not busy and Game.awake_ok():
			busy = true
			_man(q)
		if q.man and not q.has("down"):
			q.man.tick(dt, d, _seen(q.man))
	_meet()
	_ustalar()
	var late := Game.night() > 0.5
	for a in traffic:
		if a.car and a.car.get_meta("far", false) != late:
			a.car.set_meta("far", late)
			a.car.night_lights(late)
	turn += 1
	frame = dt
	# Duran yüzlerce araba ve insanın uzaklığına altı karede bir sırayla bakılır.
	for i in range(turn % 6, parked.size(), 6):
		var q: Dictionary = parked[i]
		var d: float = q.pos.distance_to(me)
		if q.car and (d > NEAR + 10 or (World.lite and q.get("ek", false) and d > 25)):
			_drop(q)
		elif d < NEAR and q.car == null and not busy and not (World.lite and q.get("ek", false)):
			busy = true
			q.car = Car.new().build(q.c, not q.has("kaput"))
			q.car.refresh(q.c)
			add_child(q.car)
			q.car.position = q.pos
			settle(q.car, q.angle)
			if q.get("kaput", false): # yolda kalan: kaputu açık
				q.car.open_hood(true)
			if q.has("cop"):
				_bar(q.car, "polis")
	for i in range(turn % 6, folk.size(), 6):
		var q: Dictionary = folk[i]
		var d: float = q.pos.distance_to(me)
		var gone: bool = late and not q.get("racer", false) or int(q.get("off", 0)) > int(Game.s.day)
		if (d > 45 or gone and not q.has("down")) and q.man:
			_drop(q)
		elif d < 38 and not gone and q.man == null and not busy:
			busy = true
			q.man = Human.new().build(q.look)
			add_child(q.man)
			if q.pose != "otur" and not q.get("flat", false):
				q.man.floor_at = world.ground
			q.man.position = q.pos
			q.man.position.y = q.pos.y if q.get("flat", false) else world.ground(q.pos)
			q.man.rotation.y = q.turn
			if q.has("usta"):
				_clank(q.man)
				if q.pose == "tavan": # liftin altı karanlık kalmasın: seyyar lamba
					var o := OmniLight3D.new()
					q.man.add_child(o)
					o.position = Vector3(0.9, 0.9, 1.3)
					o.omni_range = 3.2
					o.light_energy = 1.3
					o.light_color = Color("fff0d2")
			q.man.pose = q.pose
			if q.has("giysi"):
				Kilise.robe(q.man) if q.giysi == "papaz" else Kilise.imam(q.man)
			live.append(q)
	for i in range(live.size() - 1, -1, -1):
		var q: Dictionary = live[i]
		if q.man == null:
			live.remove_at(i)
		elif not q.has("down"):
			var d: float = q.pos.distance_to(me)
			if q.chat >= 0:
				q.man.talking = 1.0 if int(clock / 3.7) % 2 == q.chat % 2 else 0.0
				if q.man.talking == 0 and q.pose != "otur":
					q.man.pose = "dinle"
			q.man.tick(dt, d, _seen(q.man))
	clock += dt
	durak.step(dt, me)
	_lamps()
	_blocks(dt)
	slow = Hava.pace()
	crossers.clear()
	for list in [walkers, live]:
		for w in list:
			if w.man and (w.get("cross", false) or w.has("down")):
				crossers.append(w)
	# Yol kararları saniyede 30 kere verilir (uzaktakiler 20); aradaki karelerde araba aynı hızla kaymaya devam eder.
	for i in traffic.size():
		var a: Dictionary = traffic[i]
		var due: float = a.get("due", (i % 3) * -0.016) + dt
		if due >= (0.048 if a.car == null else 0.03):
			a["due"] = 0.0
			_drive(a, i, due, me)
		else:
			a["due"] = due
			if a.car and a.crash <= 0 and a.has("vel"):
				a.car.position += a.vel * dt
				a.car.rotation.y += a.bend * dt
	for i in walkers.size():
		var w: Dictionary = walkers[i]
		if w.has("down"):
			continue
		var due: float = w.get("due", (i % 3) * -0.016) + dt
		if due >= (0.048 if w.man == null else 0.03):
			w["due"] = 0.0
			_walk(w, due, me)
		else:
			w["due"] = due
			if w.man:
				w.man.position += w.get("vel", Vector3.ZERO) * dt
				w.man.tick(dt, w.get("far", 0.0), _seen(w.man))
	_accident(dt, me)
	_shoves(dt)
	_fallen(dt, me)
	_rescue(dt)
	serve += dt
	if turn % 6 == 0:
		_service(serve, me)
		serve = 0.0
	for q in parked if turn % 6 == 0 else []:
		if q.has("cop") and q.car:
			_flash(q.car, q.get("flash", 0.0) > 0)

# --- Polis ve ambulans ---
## Sokaktaki devriye arabası ve ambulans: arada bir çıkar gelir, işi bitince kaybolur.
var next_patrol := 22.0
var next_ambulance := 60.0
var siren := {} # sireni açık ambulans
var leaving := []

static func service_car(kind: String, n := 0) -> Dictionary:
	var q := {"id": -900 - n, "model": "karayel" if kind == "polis" else "minibus", "color": "Beyaz", "defects": [], "skin": kind, "skin1": "0f3f94" if kind == "polis" else "b00f18", "skin2": "Beyaz" if kind == "polis" else "b00f18", "plate": ["34 A 1155", "34 ACL 112"][int(kind != "polis")]}
	if kind == "polis":
		q["plate_style"] = "mavi"
	else:
		q["body"] = "ambulans"
		q["cam"] = "duman"
	return q

## goal'e bütün yol karelerinden kaç adım var.
func steps_to(goal: Vector2i) -> Dictionary:
	var d := {goal: 0}
	var q: Array[Vector2i] = [goal]
	var i := 0
	while i < q.size():
		for k in DIRS:
			var n: Vector2i = q[i] + k
			if not d.has(n) and world.is_road(n):
				d[n] = d[q[i]] + 1
				q.append(n)
		i += 1
	return d

func road_cell(p: Vector3) -> Vector2i:
	var c := Vector2i(roundi(p.x / World.T) + World.ORIGIN.x, roundi(p.z / World.T) + World.ORIGIN.y)
	for r in 4:
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if world.is_road(c + Vector2i(x, y)):
					return c + Vector2i(x, y)
	return c

func call_out(kind: String, me: Vector3, loud := true, near := 100.0, far := 175.0) -> Dictionary:
	var a := _agent([20, 19], 1.75)
	a["kind"] = kind
	a["c"] = service_car(kind)
	a.cell = Vector2i(-9, -9)
	for n in 300:
		_recycle(a, me, near, far)
		if a.cell.x >= 0:
			break
	if a.cell.x < 0:
		return {}
	if kind == "ambulans" and loud:
		a["siren"] = true
		a["age"] = 0.0
		a["map"] = steps_to(road_cell(me))
		a["leg"] = 0
		# Ters yöne bakıyorsa döner: ilk karede kısa yolu seçsin.
		for d in 4:
			if world.is_road(a.cell - DIRS[d]) and a.map.get(a.cell + DIRS[d], 9999) < a.map.get(a.cell, 9999):
				a.dir = d
		_next(a)
		a.pos = _at(a, a.t)
		siren = a
	traffic.append(a)
	return a

func _service(dt: float, me: Vector3) -> void:
	for a in leaving:
		_drop(a)
		for c in claims.values():
			c.erase(a)
		traffic.erase(a)
		if is_same(a, siren):
			siren = {}
	leaving.clear()
	for q in traffic + parked:
		if q.get("flash", 0.0) > 0:
			q.flash -= dt
	var on := func(k): return traffic.any(func(a): return a.get("kind", "") == k)
	if not on.call("polis"):
		next_patrol -= dt
		if next_patrol <= 0:
			next_patrol = rng.randf_range(45, 120)
			call_out("polis", me)
	if not on.call("ambulans"):
		next_ambulance -= dt
		if next_ambulance <= 0:
			next_ambulance = rng.randf_range(130, 260)
			call_out("ambulans", me, rng.randf() < 0.75)
	if siren.is_empty() or not rescue.is_empty():
		return
	var a := siren
	var hurt := victim(a.pos, 400.0)
	if hurt:
		me = hurt.spot()
	a.age += dt
	if a.leg == 0 and not a.has("pull") and a.car and a.pos.distance_to(me) < 25:
		a["pull"] = 0.0 # hastanın yanına geldi: sağa yanaşıyor
	if a.has("pull") and a.pull < 99.0:
		if a.crash <= 0: # çarpılınca toparlanması bekleme süresinden yenmez
			a.pull += dt
		if a.car and (a.side > 0.6 or a.pull > 4.0 and _gap(a)) and a.t > 0.3 and absf(angle_difference(a.angle, atan2(-_way(a).z, _way(a).x))) < 0.07 and a.dir == a.out and not a.curve and _arms(a.cell) < 3 and a.crash <= 0:
			a.pull = 99.0
			_pick_up(a)
			return
		if a.pull > 20.0 or a.pos.distance_to(me) > 60:
			a.pull = 99.0
	if a.leg == 0 and a.get("pull", 99.0) >= 99.0 and (a.has("pull") or a.age > (75.0 if a.map.get(a.cell, 9999) < 12 else 45.0)): # trafikte gecikti ama yakınsa vazgeçmez
		# Yanından geçti: hastaneye döner. Hastane yanındaysa eski mahalleye çağrılmıştır.
		a.leg = 1
		var h := Vector2i(55, 11)
		a.map = steps_to(h if me.distance_to(world.town_pos(h.x, h.y)) > 120 else Vector2i(24, 19))
	if a.leg == 1 and int(a.map.get(a.cell, 9999)) < 2 or a.age > 130:
		a.siren = false
		a.erase("map")
		a["done"] = true
		if a.get("speaker"):
			a.speaker.stop()
		siren = {}
		return
	if a.car and not a.has("speaker"):
		var s := AudioStreamPlayer3D.new()
		s.bus = "Dis"
		var w: AudioStreamWAV = preload("res://audio/loop_siren.wav")
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = w.data.size() / 2
		s.stream = w
		s.unit_size = 14
		s.max_distance = 120
		s.volume_db = -4
		s.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_IDLE_STEP
		a.car.add_child(s)
		a["speaker"] = s
		if Game.s.get("sound", true):
			s.play()

## Ambulans kenara çekince: görevli iner, hastayı kaldırımdan alıp arkadan bindirir, sonra hastaneye yola çıkar.
var rescue := {}
const PICKUP := 15.0

## Kaldırım kenarı doluysa ambulans yolda durur; hasta park etmiş arabaların arasından gelir: arkasında boşluk olmalı.
func _gap(a: Dictionary) -> bool:
	var f := Vector3(cos(a.angle), 0, -sin(a.angle))
	var side := Vector3(-f.z, 0, f.x)
	var p: Vector3 = a.pos - f * (a.car.half + 1.0)
	for q in parked + stands.values():
		if q.pos.distance_to(p) < 8.0:
			for k in [1.2, 2.4, 3.6]:
				if in_box(p + side * k, q.pos, q.angle, 2.6, 1.1):
					return false
	return true

func _pick_up(a: Dictionary) -> void:
	a.v = 0.0
	a.crash = 1.0 # duran engel sayılır: arkadakiler yanından geçer
	for c in claims.values():
		c.erase(a)
	rescue = {"a": a, "t": 0.0, "men": [], "done": [], "hurt": victim(a.pos, 30.0)}
	if a.get("speaker"):
		a.speaker.stream_paused = true

func _rescue(dt: float) -> void:
	if rescue.is_empty():
		return
	var a: Dictionary = rescue.a
	rescue.t += dt
	if a.car == null or rescue.t > PICKUP and (rescue.t > PICKUP + 12.0 or not traffic.any(func(o): return not is_same(o, a) and o.pos.distance_to(a.pos) < 13 and (o.pass or o.side < -0.4))): # yanından geçen varken önüne kırmaz
		for h in rescue.men:
			h.queue_free()
		if rescue.has("bed"):
			rescue.bed.queue_free()
		if rescue.hurt:
			_carry_off(rescue.hurt)
		rescue = {}
		a.crash = 0.0
		if a.get("speaker"):
			a.speaker.stream_paused = false
		return
	a.crash = 1.0
	_flash(a.car, true)
	var f := Vector3(cos(a.angle), 0, -sin(a.angle))
	var side := Vector3(-f.z, 0, f.x) # kaldırım yanı
	var back: Vector3 = a.pos - f * (a.car.half + 0.7)
	var bed: Vector3 = back + side * maxf(2.6, 3.9 - maxf(a.side, 0.0)) - f * 0.6
	if rescue.hurt and rescue.hurt.state != Savrul.GONE:
		_stretcher(dt, a, back, side, f)
		return
	if rescue.men.is_empty():
		for k in 2:
			var h := Human.new().build(["y6", "y3"][k])
			add_child(h)
			h.position = bed if k else a.pos + side * (a.car.extent.z + 0.5) + f * 1.2
			rescue.men.append(h)
			rescue.done.append(false)
	for k in 2:
		var h: Human = rescue.men[k]
		if not h.visible:
			continue
		# Görevli önce hastaya gider, sonra birlikte arka kapıya yürürler.
		var to: Vector3 = back + side * (0.5 if k else 0.0) if rescue.t > 8.0 else (bed if k else bed + f * 0.8 - side * 0.3)
		var d: Vector3 = to - h.position
		d.y = 0
		if d.length() > 0.12:
			h.speed = 0.8 if k else 1.4
			h.position += d.normalized() * minf(d.length(), h.speed * dt)
			h.rotation.y = lerp_angle(h.rotation.y, atan2(d.x, d.z), minf(1, dt * 7))
		else:
			h.speed = 0.0
			var look: Vector3 = rescue.men[1 - k].position - h.position
			h.rotation.y = lerp_angle(h.rotation.y, atan2(look.x, look.z), minf(1, dt * 6))
			h.talking = 0.0 if k else 1.0
			if rescue.t > 9.0 and k == 1 or rescue.t > 12.5:
				h.visible = false
		h.position.y = world.ground(h.position)
		h.step(dt)

# --- Arabanın çarptığı insanlar ---
var downs: Array[Savrul] = []
## Oyuncunun arabasının kabuğu: savrulan insan buna çarpar. Boşsa araba yok.
var hull := {}

func knock(q: Dictionary, v: Vector3, spot: Vector3, stays: bool) -> Savrul:
	var s := Savrul.new().start(q.man, world, q, v, spot)
	s.stays = stays
	q["down"] = s
	q.man.talking = 0.0
	downs.append(s)
	return s

func _fallen(dt: float, me: Vector3) -> void:
	for s: Savrul in downs.duplicate():
		if not s.q.has("down") or s.man == null or not is_instance_valid(s.man):
			s.state = Savrul.GONE
			downs.erase(s)
			continue
		s.step(dt, hull)
		if s.state == Savrul.GONE:
			s.q.erase("down")
			downs.erase(s)
		elif s.stays and s.state == Savrul.LIE and (s.spot().distance_to(me) > 55 or s.t > 100.0):
			_carry_off(s)
	hull = {} # süren her karede yeniden yazar

## Yerde ambulans bekleyen en yakın yaralı.
func victim(p: Vector3, reach: float) -> Savrul:
	var best: Savrul = null
	for s in downs:
		if s.stays and s.state != Savrul.GONE and s.spot().distance_to(p) < reach:
			reach = s.spot().distance_to(p)
			best = s
	return best

func _carry_off(s: Savrul) -> void:
	downs.erase(s)
	if s.state == Savrul.GONE:
		return
	s.state = Savrul.GONE
	if s.q.has("t"): # yürüyen: başka biri başka sokaktan gelir
		_drop(s.q)
		s.q.shift = Vector3.ZERO
		_recycle(s.q, s.from, 60, 140)
	else:
		s.q["off"] = int(Game.s.day) + 3
		_drop(s.q)

## Görevli sedyeyle gelir, yaralıyı bindirir, arka kapıya götürür.
func _stretcher(dt: float, a: Dictionary, back: Vector3, side: Vector3, f: Vector3) -> void:
	var s: Savrul = rescue.hurt
	if rescue.men.is_empty():
		var h := Human.new().build("y6")
		add_child(h)
		h.position = back + side * 0.6
		rescue.men.append(h)
		var b := Node3D.new()
		add_child(b)
		Car.box(b, Vector3(0.62, 0.1, 1.95), Vector3(0, 0.62, 0), Car.mat(Color("d9632b"), 0.8))
		Car.box(b, Vector3(0.56, 0.05, 0.5), Vector3(0, 0.69, 0.68), Car.mat(Color("e8e8e4"), 0.9))
		for x in [-0.26, 0.26]:
			for z in [-0.75, 0.75]:
				Car.box(b, Vector3(0.04, 0.6, 0.04), Vector3(x, 0.3, z), Car.mat(Color("9aa0a4"), 0.4, 0.8))
		b.position = h.position
		rescue["bed"] = b
	var h: Human = rescue.men[0]
	var b: Node3D = rescue.bed
	if not h.visible:
		return
	var load: bool = rescue.get("load", false)
	var to: Vector3 = back - f * 0.4 if load else s.spot() + (h.position - s.spot()).normalized() * 0.5
	var d := to - h.position
	d.y = 0
	if d.length() > 0.3:
		rescue.t = minf(rescue.t, PICKUP - 3.0) # işi bitmeden ambulans kalkmaz
		h.speed = 1.6 if load else 2.4
		h.position += d.normalized() * minf(d.length(), h.speed * dt)
		h.rotation.y = lerp_angle(h.rotation.y, atan2(d.x, d.z), minf(1, dt * 7))
	elif load:
		h.visible = false
		b.visible = false
		s.man.visible = false
		rescue.t = maxf(rescue.t, PICKUP - 1.5)
	else:
		h.speed = 0.0
		h.pose = "comel"
		rescue["kneel"] = rescue.get("kneel", 0.0) + dt
		if rescue.kneel > 2.6:
			rescue["load"] = true
			h.pose = ""
	h.position.y = world.ground(h.position)
	h.step(dt)
	b.rotation.y = h.rotation.y
	b.position = h.position + Vector3(sin(h.rotation.y), 0, cos(h.rotation.y)) * 1.35
	if load:
		s.lay(b.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.72, 0)))

## Sirenle gelen ambulans var mı? Hastayı alırken yol normal akar.
func rushing() -> bool:
	return not siren.is_empty() and rescue.is_empty()

## Tepe lambası: iki yanı sırayla yanan çubuk.
static var _bar_mats := []
func _bar(car: Car, kind: String) -> void:
	if _bar_mats.is_empty():
		for h in ["1a3cff"]:
			for on in 2:
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(h) if on else Color(h) * 0.35
				m.roughness = 0.25
				m.emission_enabled = on == 1
				m.emission = Color(h)
				m.emission_energy_multiplier = 3.5
				_bar_mats.append(m)
		_bar_mats.append(Car.mat(Color("22272a"), 0.5))
	var d: Dictionary = CarMeta.M[car.get_meta("model")]
	var x: float = (d.axle_f + d.axle_r) / 2 + (-0.15 if kind == "polis" else 0.1)
	var n := Node3D.new()
	n.position = Vector3(x, car.top + 0.02, 0)
	car.chassis.add_child(n)
	Car.box(n, Vector3(0.24, 0.05, 1.08), Vector3.ZERO, _bar_mats[2])
	for s in 2:
		var b := Car.box(n, Vector3(0.2, 0.1, 0.44), Vector3(0, 0.07, -0.28 + s * 0.56), _bar_mats[0])
		b.set_meta("hue", 0)
	if kind != "polis":
		# Yan üst köşelerdeki küçük lambalar ve tavandaki klima
		for x2 in [-2.3, -1.2, -0.1]:
			for z in [-1, 1]:
				Car.box(n, Vector3(0.2, 0.07, 0.12), Vector3(x2 - x, -0.33, z * (float(d.side) - 0.1)), _bar_mats[0])
		Car.box(n, Vector3(0.9, 0.14, 0.8), Vector3(-1.5 - x, -0.05, 0), Car.mat(Color("e4e6e4"), 0.5))
	for q in n.get_children():
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.set_meta("bar", n)
	car.set_meta("flash", -1)

func _flash(car: Car, on: bool) -> void:
	if not car.has_meta("bar"):
		return
	var k := (1 + int(clock * 5) % 4) if on else 0
	if car.get_meta("flash") == k:
		return
	car.set_meta("flash", k)
	var n: Node3D = car.get_meta("bar")
	for s in 2:
		var b: MeshInstance3D = n.get_child(1 + s)
		b.material_override = _bar_mats[int(b.get_meta("hue")) + int(on and (k <= 2) == (s == 0) and k % 2 == 1)]

## Yakında, aranızda bina olmadan duran polis; yoksa boş.
func police_near(p: Vector3, reach := 52.0) -> Dictionary:
	for q in traffic + parked:
		if not (q.get("kind", "") == "polis" or q.has("cop")) or q.car == null or q.pos.distance_to(p) > reach:
			continue
		var n := int(q.pos.distance_to(p) / 1.5)
		var clear := true
		for i in range(1, n):
			var at: Vector3 = p.lerp(q.pos, float(i) / n)
			if world.wall_at(at):
				clear = false
				break
		if clear:
			return q
	return {}

# --- Trafik lambaları ---
var clock := 0.0
var lit := {}
var bulbs: MultiMesh
var lamp_tick := -1

static var _lit := {}
static func has_light(c: Vector2i) -> bool:
	if _lit.is_empty():
		for q in TownData.SIGNALS:
			_lit[Vector2i(q[0], q[1])] = true
	return _lit.has(c)

## Kavşağa bu yönde giren için ışık: 0 kırmızı, 1 sarı, 2 yeşil. left: yeşilin bitmesine kalan süre.
func light(c: Vector2i, dir: int) -> int:
	var t := fposmod(clock + (c.x * 5 + c.y * 3) % 28 + (LOOP / 2 if dir % 2 else 0.0), LOOP)
	return 2 if t < 10.5 else (1 if t < 12.5 else 0)

func left(c: Vector2i, dir: int) -> float:
	return 10.5 - fposmod(clock + (c.x * 5 + c.y * 3) % 28 + (LOOP / 2 if dir % 2 else 0.0), LOOP)

func _signals() -> void:
	var dark := Car.mat(Color("2b2f31"), 0.6, 0.3)
	var tiles := {} # direkler 224 metrelik parçalarda; görünmeyen parça çizilmez
	bulbs = MultiMesh.new()
	bulbs.transform_format = MultiMesh.TRANSFORM_3D
	bulbs.use_colors = true
	var ball := SphereMesh.new()
	ball.radius = 0.095
	ball.height = 0.1
	ball.radial_segments = 6
	ball.rings = 1
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	ball.material = glow
	bulbs.mesh = ball
	bulbs.instance_count = TownData.SIGNALS.size() * 6
	var pole := CylinderMesh.new()
	pole.top_radius = 0.05
	pole.bottom_radius = 0.07
	pole.height = 3.5
	pole.radial_segments = 8
	var head := BoxMesh.new()
	head.size = Vector3(0.3, 0.86, 0.22)
	var hood := BoxMesh.new()
	hood.size = Vector3(0.24, 0.02, 0.16)
	for i in TownData.SIGNALS.size():
		var q: Array = TownData.SIGNALS[i]
		var b := Basis(Vector3.UP, atan2(q[4], q[5])) # +z gelen arabaya bakar
		var o := Vector3(q[2], World.KERB, q[3])
		var tile := Vector2i(floori(o.x / 224), floori(o.z / 224))
		if not tiles.has(tile):
			tiles[tile] = SurfaceTool.new()
			tiles[tile].begin(Mesh.PRIMITIVE_TRIANGLES)
		var st: SurfaceTool = tiles[tile]
		st.append_from(pole, 0, Transform3D(b, o + Vector3(0, 1.75, 0)))
		# İki kafa: yüksekte sürücüye, alçakta duran ilk arabaya
		for h in 2:
			var k := 0.62 if h else 1.0
			var hy := 1.75 if h else 3.35
			st.append_from(head, 0, Transform3D(b.scaled(Vector3.ONE * k), o + Vector3(0, hy, 0) + b.z * 0.1))
			for j in 3:
				var p := o + Vector3(0, hy + (0.27 - j * 0.27) * k, 0) + b.z * (0.1 + 0.12 * k)
				bulbs.set_instance_transform(i * 6 + h * 3 + j, Transform3D(b.scaled(Vector3.ONE * k), p))
				bulbs.set_instance_color(i * 6 + h * 3 + j, Color.BLACK)
				st.append_from(hood, 0, Transform3D(b.scaled(Vector3.ONE * k), p + Vector3(0, 0.11 * k, 0) + b.z * 0.07))
	for t in tiles.values():
		var m := MeshInstance3D.new()
		m.mesh = t.commit()
		m.material_override = dark
		m.visibility_range_end = 330
		add_child(m)
	var n := MultiMeshInstance3D.new()
	n.multimesh = bulbs
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func _lamps() -> void:
	# Işıklar saniyede sekiz kere bakılır, yeter.
	var tick := int(clock * 8)
	if tick == lamp_tick:
		return
	lamp_tick = tick
	for i in TownData.SIGNALS.size():
		var q: Array = TownData.SIGNALS[i]
		var s := light(Vector2i(q[0], q[1]), 0 if q[4] != 0 else 1)
		if lit.get(i, -1) == s:
			continue
		lit[i] = s
		for j in 3:
			var on := j == s
			for h in 2:
				bulbs.set_instance_color(i * 6 + h * 3 + j, [Color(1.0, 0.09, 0.05), Color(1.0, 0.62, 0.05), Color(0.1, 1.0, 0.42)][j] if on else [Color(0.13, 0.02, 0.02), Color(0.13, 0.08, 0.02), Color(0.02, 0.1, 0.05)][j])

# --- Yol izleyen araç ve yayalar ---
const DIRS := World.DIRS

func _agent(at: Array, lane: float) -> Dictionary:
	var a := {"cell": Vector2i(at[0], at[1]), "dir": 0, "lane": lane, "t": rng.randf() * 0.4, "v": 0.0, "car": null, "man": null, "wait": 0.0, "crash": 0.0, "go": 0, "pos": Vector3.ZERO, "stop": 0.0, "side": 0.0, "blind": false, "pass": false}
	for d in 4:
		if world.is_road(a.cell - DIRS[d]):
			a.dir = d
	_next(a)
	a.pos = _at(a, a.t)
	return a

## Trafik oyuncunun çevresinde kalır: çok uzaklaşan, görülmeyen bir sokaktan yeniden girer.
const SEEN := 92.0
var roads: Array[Vector2i] = []

func _recycle(a: Dictionary, me: Vector3, near: float, far: float) -> void:
	if roads.is_empty():
		for row in World.ROWS:
			for col in World.COLS:
				if world.is_road(Vector2i(col, row)):
					roads.append(Vector2i(col, row))
	var c: Vector2i = roads[rng.randi() % roads.size()]
	var d := world.road_mid(c).distance_to(me)
	if d < near or d > far or ((a.lane > 5 or a.has("bus")) and not _pavement(c)) or a.crash > 0:
		return
	for o in traffic:
		if o != a and (o.cell == c or o.pos.distance_squared_to(world.road_mid(c)) < 225): # komşu karenin ucundaki de üst üste bindirir
			return
	a["jam"] = 0.0
	a.wait = 0.0
	a.erase("son")
	a.erase("rota")
	a.erase("durakta")
	a.cell = c
	a.t = 0.1
	a.stop = 0.0
	a.pass = false
	a.side = 0.0
	for k in 4:
		if world.is_road(c - DIRS[k]) and rng.randf() < 0.7:
			a.dir = k
	if not world.is_road(c - DIRS[a.dir]):
		a.dir = (a.dir + 2) % 4
	if not world.is_road(c - DIRS[a.dir]):
		a.dir = (a.dir + 1) % 4
	_next(a)
	a.pos = _at(a, a.t)
	a.erase("angle")

func _arms(c: Vector2i) -> int:
	var n := 0
	for d in DIRS:
		n += int(world.is_road(c + d))
	return n

func _next(a: Dictionary) -> void:
	var out := []
	for d in 4:
		if d != (a.dir + 2) % 4 and world.is_road(a.cell + DIRS[d]) and (a.lane < 5 or _pavement(a.cell + DIRS[d])):
			out.append(d)
	# Yaya kaldırımdan ayrılmaz: ya düz gider ya sağa döner.
	if a.lane > 5 and out.size() > 1:
		out.erase((a.dir + 3) % 4)
	if a.has("bus"):
		# Otobüs sıradaki durağa giden yolu izler, çarşı yollarından ayrılmaz.
		var ic := out.filter(func(d): return not world.chain(a.cell + DIRS[d]) and _pavement(a.cell + DIRS[d]))
		var d := durak.yon(a)
		if d in out:
			out = [d]
		elif not ic.is_empty():
			out = [a.dir] if a.dir in ic else ic
	a["out"] = out[rng.randi() % out.size()] if not out.is_empty() else (a.dir + 2) % 4
	if a.has("map"):
		for d in out:
			if a.map.get(a.cell + DIRS[d], 9999) < a.map.get(a.cell + DIRS[a.out], 9999):
				a.out = d
	a["curve"] = world.chain(a.cell) and a.out != (a.dir + 2) % 4
	if a.curve:
		# Çevre yolu: kare kenarından kenarına yumuşak eğri. Ağır giden sağ şeritte kalır.
		var back: int = (a.dir + 2) % 4
		var t0 := -world.tangent(a.cell, back)
		var t1 := world.tangent(a.cell, a.out)
		var slow: float = 4.5 if a.get("slowpoke", false) else 1.75
		# Kavşağa üç kare kala iki şerit teke iner; çıkışta ilk karede açılır.
		var run := _run(a.cell, a.out)
		var l0: float = slow if run[0] >= 3 and world.chain(a.cell - DIRS[a.dir]) else 1.75
		var l1: float = slow if run[0] >= 4 else 1.75
		a["a"] = world.edge_mid(a.cell, back) + Vector3(-t0.z, 0, t0.x) * l0
		a["c1"] = world.edge_mid(a.cell, a.out) + Vector3(-t1.z, 0, t1.x) * l1
		a["run"] = run[0]
		a["end"] = run[1]
		var far: float = a.a.distance_to(a.c1)
		a["b"] = a.a + t0 * far / 3
		a["b2"] = a.c1 - t1 * far / 3
		a["len"] = far * 1.015
		return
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

## Çevre yolunda (c) karesinden (out) yönüne giderken kavşağa kaç kare kaldı (kendisi dahil) ve o kavşak.
var _runs := {}
func _run(c: Vector2i, out: int) -> Array:
	var key := Vector3i(c.x, c.y, out)
	if not _runs.has(key):
		var n := 1
		var d := out
		var e: Vector2i = c + DIRS[d]
		while world.chain(e) and n < 60:
			n += 1
			for k in 4:
				if k != (d + 2) % 4 and world.is_road(e + DIRS[k]):
					d = k
					break
			e += DIRS[d]
		_runs[key] = [n, Vector3i(e.x, e.y, d)]
	return _runs[key]

## Yayaların yürüdüğü kaldırımlı sokak mı?
func _pavement(c: Vector2i) -> bool:
	return world.is_road(c) and World.TOWN[c.y][c.x] == "#"

func _at(a: Dictionary, t: float) -> Vector3:
	if a.curve:
		return a.a.bezier_interpolate(a.b, a.b2, a.c1, t)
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

func _way(a: Dictionary) -> Vector3:
	return (_at(a, minf(1, a.t + 0.05)) - _at(a, a.t - 0.01)).normalized()

## Yolda duran engeller: oyuncu, arabası ve diğer trafik.
var hazards := []
var slow := 1.0 # havanın trafiği ağırlaştırması

## Kavşak -> içinden geçmeye hakkı olan arabalar.
var claims := {}

## Kavşağa girebilir mi? Işığa ve içerideki arabalara bakar.
func _may_enter(a: Dictionary, c: Vector2i) -> bool:
	# Kavşakta olmayan ve oraya gitmeyen (uzağa taşınmış, yön değiştirmiş) arabanın hakkı düşer; her araba bir kere yazılır.
	var l: Array = claims.get_or_add(c, [])
	for n in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[n]
		var here: bool = o.cell == c or o.cell + DIRS[o.out] == c
		if not here:
			l.remove_at(n)
			continue
		for k in n:
			if is_same(l[k], o):
				l.remove_at(n)
				break
	if a in claims.get(c, []) and (a.pass or not has_light(c)):
		return true
	if a.get("siren", false):
		if not a in claims.get_or_add(c, []):
			claims[c].append(a)
		a["go"] = a.out
		return true
	# Sirenli ambulans yaklaşırken kimse kavşağa dalmaz.
	if rushing() and siren.get("jam", 0.0) < 1.5 and siren.wait < 1.5 and siren.get("pull", 99.0) >= 99.0 and siren.pos.distance_to(world.town_pos(c.x, c.y)) < 42 and (siren.pos.distance_to(a.pos) > 9 or siren.side < -0.7):
		return false
	if has_light(c) and (light(c, a.out) != 2 or (a.v < 2 and left(c, a.out) < 2)):
		return false
	# Yan yana iki kavşakta karşılıklı bekleyenler kilitlenmesin.
	# İki kavşaktan hep aynı yöndeki önce geçer: ikisi birden atılmaz, ikisi birden beklemez.
	if a.jam > 8 and _arms(a.cell) >= 3 and (a.cell.y * 200 + a.cell.x < c.y * 200 + c.x or a.jam > 25) and claims.get(c, []).all(func(o): return is_same(o, a) or o.cell != c and _arms(o.cell) < 3 or o.wait > 5):
		claims.get_or_add(c, []).append(a)
		a["go"] = a.out
		return true
	# Aynı yönden gelenler peş peşe girer, diğerleri kavşağın boşalmasını bekler.
	for o in claims.get(c, []):
		if o == a:
			return true
		if o.go != a.out and o.crash <= 0:
			return false
	claims.get_or_add(c, []).append(a)
	a["go"] = a.out
	return true

## O anda karşıya geçenler; her araba bütün mahalleyi taramasın.
var crossers := []

func _drive(a: Dictionary, i: int, dt: float, me: Vector3) -> void:
	if a.get("crash", 0.0) > 0:
		return
	a["crash"] = 0.0
	var f := _way(a)
	var free := 99.0
	var uz := _uzun(a) # otobüsün burnu daha ileridedir
	a["kay"] = false
	var ahead_car := {}
	var hot: bool = a.get("siren", false)
	var yields := false
	# Sıkışan araba birkaç saniye boyunca yol hakkını kullanır; yoksa biraz kıpırdayınca bekleme sayacı sıfırlanır, yine takılır.
	a["jam"] = maxf(0.0, a.get("jam", 0.0) + (dt if a.v < 1.0 else -dt * 1.5))
	a["slip"] = 4.0 if a.wait > 2.5 else maxf(0.0, a.get("slip", 0.0) - dt)
	if not hot and rushing():
		var s: Vector3 = siren.pos - a.pos
		yields = s.length() < 48 and absf(s.dot(Vector3(-f.z, 0, f.x))) < 7 and _way(siren).dot(s) < 4
	var next: Vector2i = a.cell + DIRS[a.out]
	var rest: float = (1.0 - a.t) * a.len
	var close := blocks.filter(func(q): return absf(q.x - a.pos.x) < 24 and absf(q.z - a.pos.z) < 24)
	var mid := _arms(a.cell) >= 3
	if hot:
		a["hold"] = false
		a["tight"] = false
	for j in traffic.size():
		if j == i:
			continue
		var o: Dictionary = traffic[j]
		if o.crash > 0:
			continue
		var d: Vector3 = o.pos - a.pos
		var ahead := d.dot(f)
		if hot and ahead > -4 and ahead < 22 and _way(o).dot(f) < -0.7 and o.side < 0.45 and (d - f * ahead).length() < 5.0 or hot and ahead > 1.5 and ahead < 12 and _way(o).dot(f) > 0.7 and o.side < 0.45 and (d - f * ahead).length() < 2.6:
			a.tight = true
		if hot and ahead > -5.4 and ahead < 10 and _way(o).dot(f) > 0.5 and d.dot(Vector3(-f.z, 0, f.x)) > 0 and (d - f * ahead).length() < 4.0:
			a.hold = true # sağında araba varken sağa kırmaz
		if hot and ahead > -5.4 and ahead < 12 and o.side < -1.0 and _way(o).dot(f) > 0.7 and d.dot(Vector3(-f.z, 0, f.x)) < 0 and (d - f * ahead).length() < 5.0:
			a.tight = true # solundan geçmekte olan varken ortaya çıkmaz
		if a.curve and o.curve and a.run < 6 and o.run < 6 and o.end == a.end and not hot:
			# Şeritler birleşirken fermuar gibi sıraya girilir: önde olan geçer, arkadaki bekler.
			var gap2: float = (a.run - o.run) * 14.0 + rest - (1.0 - o.t) * o.len
			if (gap2 > 0 or gap2 == 0 and j < i) and gap2 - 5.4 < free:
				free = gap2 - 5.4
				ahead_car = o
			continue
		if o.has("bus") and o.side > 1.2 and ahead > -6.5 and ahead < 13.0 and _way(o).dot(f) > 0.9:
			a["kay"] = true
		if ahead > 0 and ahead < 19 and (d - f * ahead).length() < (1.7 if hot or o.get("siren", false) else 1.9) and ahead - 5.4 - uz - _uzun(o) < free:
			# Yan yoldan çıkanla burun buruna gelip kilitlenmesinler: biri yol verir.
			if _way(o).dot(f) < 0.3 and (j > i or hot or o.get("siren", false) and o.wait > 2.0) and a.slip > 0 or hot and a.jam > 7:
				continue
			# Kavşağın içinde birbirini bekleyip kilitlenenler: aynı yöne giden dışında kimseyi beklemez, kavşak açılır.
			if a.jam > 12 and mid and _way(o).dot(f) < 0.8:
				continue
			free = ahead - 5.4 - uz - _uzun(o)
			ahead_car = o
	for w in crossers:
		if is_instance_valid(w.man):
			var d: Vector3 = w.man.position - a.pos
			var ahead := d.dot(f)
			if ahead > 0 and ahead < 12 and (d - f * ahead).length() < 2.2:
				free = minf(free, ahead - 4.2 - uz)
	if uz > 0.0:
		a["yanas"] = a.has("durakta")
		var on := durak.onunde(a, f) if not a.has("durakta") and not a.pass else []
		if not on.is_empty():
			a.yanas = on[0] < 15.0
			free = minf(free, maxf(on[0], 0.0))
			if on[0] < 0.7 and a.v < 0.8:
				durak.geldi(a, on[1])
		if a.has("durakta"):
			free = 0.0
			a.jam = 0.0
	# Dur çizgisi: ışık ya da dolu kavşak.
	var red := false
	if _arms(next) >= 3 and rest > 4.0 + uz:
		if hot:
			# Işık dinlemez ama kavşağa kör dalmaz: ağırlaşıp geçer.
			if rest < 9:
				_may_enter(a, next)
		elif rest < 15 and not (rest < 9 and _may_enter(a, next)):
			free = minf(free, rest - 5.0 - uz)
			red = has_light(next) and light(next, a.out) != 2
	elif not hot and rest > 0.12 and a.v < 3.5 and not a.pass and _arms(a.cell) < 3 and has_light(next) and light(next, a.out) == 0:
		# Çizgiyi geçmiş ama kavşağa girmemiş yavaş araba: kırmızı yandıysa girmez, bekler.
		free = minf(free, rest - 0.12)
		red = true
		if claims.has(next):
			claims[next].erase(a)
	elif _arms(a.cell) < 3 or a.t > 0.8:
		if claims.has(a.cell):
			claims[a.cell].erase(a)
	a.stop = maxf(0, a.stop - dt)
	# Yolu kapatan araba: arkasında bekler, uzun sürerse karşı şerit boşken yanından geçer.
	if a.pass:
		if not _clear_side(a, i, f, 16.0) and _reach(a, close, 0.0, 7.0) >= 3.2:
			a.pass = false
			if claims.has(next):
				claims[next].erase(a)
		elif _reach(a, close, 0.0, 16.0) >= 16.0 and (siren.is_empty() or a.pos.distance_to(siren.pos) > 7.0): # ambulansı tam geçmeden şeridine dönmez
			a.pass = false
	if a.slip > 0:
		# Yanına ya da arkasına yaslanmış araba yolunu kapatmaz: çarpışmadan sonra sıkışıp kalmaz, çeker gider.
		close = close.filter(func(q): return (q - a.pos).dot(f) > 1.9 or q.distance_to(a.pos) > 3.6)
	var back := false
	if not close.is_empty():
		# Yolun ortasında duran arabanın solundan sığmayan ambulans sağından geçer; önü açılınca ortaya döner.
		if hot and not a.pass:
			if a.get("right", false):
				a["right"] = _reach(a, close, MID, 16.0) < 16.0 and _kerb(a, false)
			elif a.wait > 1.5 and _reach(a, close, MID, 16.0) < 16.0:
				a["right"] = _reach(a, close, RIGHT, 16.0) >= 16.0 and _kerb(a, false)
		var gap := _reach(a, close, _lane(a, hot, yields), 16.0)
		if gap < 16:
			free = minf(free, gap - (0.8 if a.pass else 4.4 + uz))
			# Dibine girmişse önce biraz geri alır.
			back = not a.pass and gap < 3.9 and a.wait > 2.0 and a.t > 0.12 and _free_back(a, i, f)
			if not a.pass and a.wait > 3.0 and not red:
				# Kavşağa sığmayacaksa sabreder; ışık bekleyenin önüne kırmaz.
				var room: bool = _arms(next) < 3 or rest > gap + 15
				if still_t > 3.0 and _clear_side(a, i, f) and _reach(a, close, -PASS, 16.0) >= 16.0 and (room or a.wait > 14 and (not has_light(next) or left(next, a.out) > 8.2 and left(next, a.out) < 9.6) and _may_enter(a, next)):
					a.pass = true
					free = 4.0
				elif a.wait > a.get("honk", 4.0):
					a["honk"] = a.wait + rng.randf_range(5, 9)
					honked.emit(a.pos, a.c.model)
	var top := (8.8 if uz == 0.0 else 7.6) if a.dir == a.out else (4.6 if uz == 0.0 else 3.4)
	if a.curve:
		top = (11.0 if a.get("slowpoke", false) else 15.0) if a.dir == a.out else 11.0
		if a.run <= 2:
			top = 9.5 # kavşağa yaklaşırken yavaşlar
	if a.pass or absf(a.side) > 0.36:
		top = 4.5
	if not hot and a.pos.distance_squared_to(me) < 8100.0:
		var kasis := Bozuk.ahead(a.pos, f)
		if kasis < 9.0:
			top = minf(top, 3.6 + maxf(kasis, 0.0) * 0.45)
	if hot:
		top = (13.0 if a.dir == a.out else 6.5) if not a.curve else 20.0
		if _arms(next) >= 3 and rest < 16:
			top = minf(top, 7.5)
		if a.pass:
			top = 5.0
		if a.get("pull", 99.0) < 99.0:
			top = minf(top, 5.0)
	elif yields and a.slip <= 0 and siren.wait < 1.5 and siren.get("jam", 0.0) < 3.0 and siren.pos.distance_to(a.pos) < 30 and _arms(a.cell) < 3: # kavşağın içindeki durmaz, çıkar gider
		# Kenara çekilip düzelince durur; yan dönük kalırsa kuyruğu ambulansın yolunda kalıyordu.
		top = 0.0 if a.side > 0.4 and absf(angle_difference(a.get("angle", 0.0), atan2(-f.z, f.x))) < 0.08 else 3.0
	if not a.blind:
		top *= slow if not hot else lerpf(1.0, slow, 0.4)
		free -= (1.0 - slow) * minf(a.v, 9.0) * 0.8 # kaygan yolda mesafe açılır
	var want := 0.0 if a.stop > 0 else clampf(free * 1.1, 0, top)
	if a.blind and not ahead_car.is_empty():
		want = 8.5
	a.v = move_toward(a.v, want, dt * (9.0 if want < a.v else 2.6))
	var was_wait: float = a.wait
	a.wait = a.wait + dt if a.v < 0.3 else 0.0
	if a.v > 1:
		a.erase("honk")
	# Yana ancak ilerlerken kayar: direksiyon kırar gibi.
	if not hot and a.get("geri", 0.0) > 0:
		# Kavşakta ambulansla burun buruna kalan araba biraz geri çekilir, yolu açar.
		a.geri -= dt
		back = not siren.is_empty() and a.t > 0.06 and _free_back(a, i, f)
		a.geri = a.geri if back else 0.0
	var go: float = -0.9 * dt if back else a.v * dt
	if hot:
		# Birine yanaşmış, sıyrılıp geçemiyor: biraz geri alır, öyle dener.
		a["bumped"] = a.get("bumped", 9.0) + dt
		if a.jam > 3.0 and a.bumped < 0.5 and a.get("rev", 0.0) <= 0 and a.get("tries", 0) < 4 and a.t > (0.06 if mid else 0.3) and _free_back(a, i, f):
			a["rev"] = 3.0
			a["tries"] = a.get("tries", 0) + 1
			a.jam = 0.0
		if a.get("rev", 0.0) > 0:
			a.rev -= dt
			a.v = 0.0
			go = -1.3 * dt
			if a.t <= 0.01 or not _free_back(a, i, f):
				go = 0.0
				a.rev = 0.0
			back = true
		elif a.v > 5.0:
			a["tries"] = 0
		elif a.jam > 8.0 and mid and a.t < 0.4 and a.has("map") and a.get("turned") != a.cell:
			# Döneceği yönün önü kapalı ve açılmıyor: kavşaktan başka yöne çıkar.
			a.map[a.cell + DIRS[a.out]] = 9999
			_next(a)
			a["turned"] = a.cell
			a.jam = 5.0
	var side0: float = a.side
	# Ambulans yolun ortasından gider, önündekiler sağa yanaşıp yol verir.
	# Geri alan araba düz çekilir; yanındakinin üstüne kaymaz.
	if hot or not back:
		a.side = _shift(a.side, _lane(a, hot, yields), absf(go) * (0.5 if hot else 1.0) if not yields else maxf(absf(go) * 0.5, dt * 0.7))
	var old: Vector3 = a.pos
	var was: Vector2i = a.cell
	var t0: float = a.t
	var h0: float = a.get("angle", atan2(-f.z, f.x))
	_advance(a, go)
	if a.cell != was:
		if claims.has(was):
			claims[was].erase(a)
	a.pos += Vector3(-f.z, 0, f.x) * a.side
	var mv: Vector3 = a.pos - old
	if a.blind and not ahead_car.is_empty() and a.pos.distance_to(ahead_car.pos) < 4.5:
		_bang(a, ahead_car)
	if mv.length() > 0.004 and go > 0.02 and not back:
		a["angle"] = lerp_angle(a.get("angle", atan2(-mv.z, mv.x)), atan2(-mv.z, mv.x), minf(1, dt * 7))
	elif yields and a.has("angle"):
		a.angle = rotate_toward(a.angle, atan2(-f.z, f.x), dt * 0.25) # yan dönük kalmaz, düzelir
	# Adımı atınca ambulansla iç içe girecekse (iki taraf için de) adımı geri alır, durup bekler.
	if (rushing() or not rescue.is_empty() and not siren.is_empty() and not hot and a.jam < 12) and a.cell == was and (hot and a.jam < 12 or not hot and a.pos.distance_squared_to(siren.pos) < 49 and ((old - siren.pos).dot(_way(siren)) < 1.0 or a.dir != a.out or f.dot(_way(siren)) < 0.9)) and _bumps(a, i, old, h0, 0.1 if hot and a.jam > 9 else 0.0): # çok sıkışınca sürtünecek kadar yaklaşabilir
		a.pos = old
		a.t = t0
		a.side = side0
		a["angle"] = h0
		a.v = 0.0
		a["bumped"] = 0.0
		a.wait = maxf(a.wait, was_wait + dt)
		if not hot and a.wait > 2.0:
			a["geri"] = 2.2
		mv = Vector3.ZERO
	elif not siren.is_empty() and not hot and a.cell == was and a.side != side0 and a.pos.distance_squared_to(siren.pos) < 49 and _bumps(a, i, old, h0):
		# Yanından geçerken yol verecek diye ambulansın üstüne kaymaz: şeridini tutar, yalnız ileri gider.
		a.side = side0
		a.pos = old + f * maxf(go, 0.0)
		a["angle"] = h0
		mv = a.pos - old
	a["vel"] = mv / dt
	var far := a.pos.distance_to(me) as float
	if a.has("kind"):
		if far > (260.0 if hot else 205.0) or a.get("done", false) and far > SEEN:
			leaving.append(a)
			return
	elif far > 200:
		_recycle(a, me, 95, 165)
	if far > SEEN:
		if a.car:
			_drop(a)
			a.c.erase("dents")
		return
	if a.car == null:
		if busy:
			return
		busy = true
		a.car = Otobus.new().build(a.c) if a.has("bus") else Car.new().build(a.c, true)
		a.car.refresh(a.c)
		add_child(a.car)
		if not a.has("bus"):
			Sofor.seat(a.car, a.c)
		a["slow"] = false
		if a.has("kind"):
			_bar(a.car, a.kind)
	a.car.position = a.pos
	var ff: Vector3 = Vector3(cos(a.get("angle", 0.0)), 0, -sin(a.get("angle", 0.0))) * a.car.base * 0.5
	var on1 := Bozuk.at(a.pos + ff)
	var on2 := Bozuk.at(a.pos - ff)
	a.car.position.y = lerpf(a.get("lift", 0.0), (on1 + on2) / 2, minf(1, dt * 24))
	a["lift"] = a.car.position.y
	a.car.rotation.z = lerpf(a.car.rotation.z, (on1 - on2) / a.car.base, minf(1, dt * 24))
	a["bend"] = wrapf(a.get("angle", 0.0) - a.get("angle0", a.get("angle", 0.0)), -PI, PI) / dt
	a["angle0"] = a.get("angle", 0.0)
	a.car.rotation.y = a.get("angle", 0.0)
	var slow: bool = a.v < 0.4 or want < a.v - 0.3
	if slow != a.get("slow", false):
		a["slow"] = slow
		a.car.lights(slow, false)
	a.car.roll(go)
	if a.has("kind"):
		_flash(a.car, hot or a.get("flash", 0.0) > 0)

## Sollarken yana ne kadar açılır (m) ve bir metre yolda en çok ne kadar kayar.
const PASS := 3.35
const TURN := 0.55
const RIGHT := 1.0
## Ambulans yolun ortasına yakın gider, yol verenler bu kadar kenara çekilir: arada iki yanda da pay kalır.
const MID := -1.55
const ASIDE := 0.6
## Şeridin neresinden gider?
func _lane(a: Dictionary, hot: bool, yields: bool) -> float:
	if a.pass:
		return -PASS
	if hot:
		if a.dir != a.out:
			# Köşeyi kendi şeridinden döner, karşıdan gelene girmez; sağında bekleyen varsa genişten alır.
			return MID if a.get("hold", false) else 0.0
		if a.get("hold", false):
			return MID
		if a.get("tight", false):
			return -0.2 # karşıdan gelen daha kenara çekilmedi: ortaya çıkmaz
		return 0.8 if a.get("pull", 99.0) < 99.0 and _kerb(a) else (RIGHT if a.get("right", false) else MID)
	if a.get("yanas", false):
		return Durak.YAN
	return ASIDE if yields else -0.35 if a.get("kay", false) else 0.0
## Arabadan ne kadar uzun (yarısı).
static func _uzun(a: Dictionary) -> float:
	return 2.0 if a.has("bus") else 0.0
## Bu adımla ambulansla bir arabanın iç içeliği arttı mı?
func _bumps(a: Dictionary, i: int, old: Vector3, h0: float, slack := 0.0) -> bool:
	var me := _size(a)
	for j in traffic.size():
		var o: Dictionary = traffic[j]
		if j == i or o.pos.distance_squared_to(a.pos) > 49 or not (is_same(a, siren) or is_same(o, siren)):
			continue
		var g: float = o.get("angle", 0.0)
		var it := _size(o)
		if is_same(a, siren) and (o.pos - old).dot(Vector3(cos(h0), 0, -sin(h0))) < -4.4:
			continue # tam arkasındaki: ileri giderken ona girilmez
		var now := _deep(a.pos, a.get("angle", h0), me, o.pos, g, it)
		if now > slack and now > _deep(old, h0, me, o.pos, g, it):
			return true
	return false

## Yarım boy ve yarım en, biraz payla.
static func _size(a: Dictionary) -> Vector2:
	return Vector2(a.car.half, a.car.extent.z) + Vector2(0.1, 0.05) if a.car else Vector2(2.2, 0.9)

## Bir arabanın kutusu ile ötekininki birbirine kaç metre girmiş? (0: değmiyor)
static func _deep(p: Vector3, h: float, ps: Vector2, q: Vector3, g: float, qs: Vector2) -> float:
	var d := Vector2(q.x - p.x, q.z - p.z)
	var ax := [Vector2(cos(h), -sin(h)), Vector2(sin(h), cos(h)), Vector2(cos(g), -sin(g)), Vector2(sin(g), cos(g))]
	var best := 99.0
	for n: Vector2 in ax:
		var ra: float = ps.x * absf(n.dot(ax[0])) + ps.y * absf(n.dot(ax[1]))
		var rb: float = qs.x * absf(n.dot(ax[2])) + qs.y * absf(n.dot(ax[3]))
		best = minf(best, ra + rb - absf(d.dot(n)))
		if best <= 0:
			return 0.0
	return best

## Yanaşacağı kaldırım kenarı boş mu? Park etmiş arabanın üstüne yanaşmaz, boş yere kadar gider.
func _kerb(a: Dictionary, moving := true) -> bool:
	var f := _way(a)
	var r := Vector3(-f.z, 0, f.x)
	for list in ([parked, stands.values(), traffic] if moving else [parked, stands.values()]):
		for q in list:
			var d: Vector3 = q.pos - a.pos
			if absf(d.x) + absf(d.z) < 20 and not is_same(q, a):
				var k := d.dot(f)
				var x: float = d.dot(r) + a.side
				if k > -6.5 and k < 15.0 and x > 0.3 and x < 4.5:
					return false
	return true

## Yolu kapatabilecek duran her şey: oyuncu, arabaları, kaza yapanlar. Arabalar üç noktayla anlatılır.
var blocks := []
var still_t := 0.0
var _last := Vector3.INF
signal honked(at: Vector3, model: String)

static func body_of(p: Vector3, angle: float, reach := 1.6) -> Array:
	var f := Vector3(cos(angle), 0, -sin(angle)) * reach
	return [p, p + f, p - f]

func _blocks(dt: float) -> void:
	blocks = hazards.duplicate()
	for q in stands.values():
		if q.mine:
			blocks.append_array(body_of(q.pos, q.angle))
	if not rescue.is_empty():
		blocks.append_array(body_of(rescue.a.pos, rescue.a.get("angle", 0.0), 2.3)) # ambulans uzundur
	if not wreck.is_empty():
		for q in [wreck.a, wreck.b]:
			blocks.append_array(body_of(q.pos, q.get("angle", 0.0)))
	var p: Vector3 = hazards[0] if not hazards.is_empty() else Vector3.ZERO
	still_t += dt
	if p.distance_to(_last) > 0.5:
		_last = p
		still_t = 0.0

func _shift(side: float, to: float, m: float) -> float:
	return move_toward(side, to, m * TURN * clampf(absf(to - side) / 0.9, 0.25, 1.0))

## Şeridi to kadar yana alarak giderse kaç metre sonra bir şeye değer? Yol boşsa far döner.
func _reach(a: Dictionary, near: Array, to: float, far: float) -> float:
	var side: float = a.side
	var s := 0.0
	var o := Vector3(DIRS[a.out].x, 0, DIRS[a.out].y)
	while s < far:
		var t: float = a.t + s / a.len
		var p: Vector3 = _at(a, minf(1, t)) + o * maxf(0, t - 1) * a.len
		var f := (_at(a, minf(1, t + 0.05)) - _at(a, minf(1, t + 0.05) - 0.06)).normalized()
		var r := Vector3(-f.z, 0, f.x)
		var n: float = _shift(side, to, 0.8)
		var nose := (f + r * (n - side) / 0.8).normalized()
		p += r * side
		for q: Vector3 in near:
			for k in [1.5, 0.0, -1.6]:
				var d: Vector3 = q - p - nose * k
				if d.x * d.x + d.z * d.z < 3.2 and (s > 0.1 or d.dot(nose) > 0.3):
					return s
		side = n
		s += 0.8
	return far

func _free_back(a: Dictionary, i: int, f: Vector3) -> bool:
	# Yeni geçtiği duran arabanın üstüne geri gelmez.
	for q: Vector3 in blocks:
		var b: Vector3 = q - a.pos
		if b.dot(f) < 0.5 and b.dot(f) > -5.0 and (b - f * b.dot(f)).length() < 2.2:
			return false
	for j in traffic.size():
		var d: Vector3 = traffic[j].pos - a.pos
		if j != i and d.dot(f) < 0 and d.dot(f) > -7.0 and (d - f * d.dot(f)).length() < (2.05 if a.get("siren", false) else 2.2):
			return false
	return true

## Karşı şerit boş mu?
func _clear_side(a: Dictionary, i: int, f: Vector3, far := 45.0) -> bool:
	for j in traffic.size():
		var o: Dictionary = traffic[j]
		var d: Vector3 = o.pos - a.pos
		var k := d.dot(f)
		if j != i and o.crash <= 0 and k > 0 and k < far and (d - f * k).length() < 9 and _way(o).dot(f) < 0.3 and (o.v > 0.3 or k < 20):
			return false
	return true

# --- Kazalar ---
var next_crash := 25.0
var wreck := {}
signal banged(at: Vector3)

## Oyuncunun vurduğu araba: savrulur, sacı göçer, dörtlüleri yakıp bir süre bekler, sonra yoluna döner.
var shoved := []
func shove(q: Dictionary, push: Vector3, hit: Vector3, into: float) -> void:
	if q.get("car") == null or not q.has("c") or stands.values().has(q) or shoved.any(func(w): return w.q == q) or not wreck.is_empty() and (wreck.a == q or wreck.b == q):
		return
	var l: Vector3 = q.car.global_transform.affine_inverse() * hit
	l = Vector3(clampf(l.x, -q.car.half, q.car.half), 0.6, clampf(l.z, -q.car.extent.z, q.car.extent.z))
	Game.add_dent(q.c, l, clampf(into * 0.03, 0.1, 0.36))
	q.car.behind = true
	q.car.refresh(q.c)
	q.car.behind = false
	if q.has("bus"):
		push *= 0.15 # on tonluk otobüs yerinden zor oynar
	var moving := traffic.has(q)
	if moving:
		q.v = 0.0
		q.crash = 1.0
		for c in claims.values():
			c.erase(q)
	for k in [1.0, 0.6, 0.3]:
		if _fits(q, q.pos + push * k):
			shoved.append({"q": q, "from": q.pos, "push": push * k, "t": 0.0, "moving": moving})
			return
	shoved.append({"q": q, "from": q.pos, "push": Vector3.ZERO, "t": 0.0, "moving": moving})

## Arabanın gövdesi orada duvara ya da direğe girmeden durur mu? Zaten değdiği yer sayılmaz.
func _fits(q: Dictionary, to: Vector3) -> bool:
	var b: Basis = q.car.global_basis
	for i in 9:
		for s in [-1.0, 0.0, 1.0]:
			var o: Vector3 = b * Vector3(lerpf(-q.car.half, q.car.half, i / 8.0), 0, s * q.car.extent.z)
			if world.blocked(to + o, 0.2) and not world.blocked(q.pos + o, 0.2):
				return false
	return true

func _shoves(dt: float) -> void:
	for w in shoved.duplicate():
		var q: Dictionary = w.q
		w.t += dt
		var k := 1.0 - pow(1.0 - clampf(w.t / 0.7, 0, 1), 3)
		if w.moving:
			k *= 1.0 - smoothstep(6.0, 8.0, w.t)
		q.pos = w.from + w.push * k
		if q.car:
			q.car.position.x = q.pos.x
			q.car.position.z = q.pos.z
			if w.moving:
				var on: bool = int(w.t * 2.6) % 2 == 0 and w.t < 8.0
				q.car.lights(on, false)
				q.car.headlights(on)
		if w.t > (8.0 if w.moving else 0.7) or q.car == null:
			if w.moving:
				q.pos = w.from
				q.crash = 0.0
			shoved.erase(w)

## Arada bir dalgın bir sürücü öndekine çarpar; inip tartışırlar, sonra yol açılır.
func _accident(dt: float, me: Vector3) -> void:
	if not wreck.is_empty():
		_scene_of(dt, me)
		return
	next_crash -= dt
	if next_crash > 0:
		return
	for a in traffic:
		a.blind = false
		if a.car == null or a.has("kind") or a.has("bus") or a.v < 4.5 or a.pos.distance_to(me) > 55 or a.pos.distance_to(me) < 9:
			continue
		var f := _way(a)
		for o in traffic:
			if o == a or o.car == null:
				continue
			var d: Vector3 = o.pos - a.pos
			if d.dot(f) > 7 and d.dot(f) < 17 and (d - f * d.dot(f)).length() < 1.2 and _way(o).dot(f) > 0.95 and o.v < 2:
				a.blind = true
				return

func _bang(a: Dictionary, o: Dictionary) -> void:
	a.blind = false
	for q in [a, o]:
		q.v = 0.0
		q.crash = 1.0
		for c in claims.values():
			c.erase(q)
	wreck = {"a": a, "b": o, "t": 0.0, "men": [], "bits": null}
	next_crash = rng.randf_range(60, 110)
	banged.emit(a.pos)
	if a.car == null or o.car == null:
		return
	for z in [-0.5, 0.0, 0.5]:
		Game.add_dent(a.c, Vector3(a.car.half, 0.6, z), 0.24)
		Game.add_dent(o.c, Vector3(-o.car.half, 0.62, z * 0.9), 0.16)
	a.car.refresh(a.c)
	o.car.refresh(o.c)
	var f := _way(a)
	var p := CPUParticles3D.new()
	p.position = a.pos + f * a.car.half + Vector3(0, 0.6, 0)
	p.one_shot = true
	p.explosiveness = 1
	p.amount = 40
	p.lifetime = 1.4
	p.spread = 80
	p.direction = Vector3.UP
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.5
	p.gravity = Vector3(0, -9.8, 0)
	p.mesh = BoxMesh.new()
	p.mesh.size = Vector3(0.05, 0.012, 0.035)
	p.mesh.material = Car.mat(Color("c9d2d6"), 0.2, 0.5)
	add_child(p)
	# Radyatörden buhar
	var s := CPUParticles3D.new()
	s.position = p.position + Vector3(0, 0.25, 0) - f * 0.4
	s.amount = 22
	s.lifetime = 2.4
	s.direction = Vector3.UP
	s.spread = 12
	s.gravity = Vector3(0.25, 0.4, 0)
	s.initial_velocity_min = 0.5
	s.initial_velocity_max = 0.9
	s.scale_amount_min = 0.7
	s.scale_amount_max = 2.2
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.55)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.34), Color(1, 1, 1, 0)])
	m.albedo_texture = g
	q.material = m
	s.mesh = q
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.9, 0.93, 0.95, 0.9), Color(0.85, 0.88, 0.9, 0)])
	s.color_ramp = fade
	add_child(s)
	wreck.bits = [p, s]

## Kaza yeri: dörtlüler yanar, sürücüler iner, bağrışır, sonra biner giderler.
func _scene_of(dt: float, me: Vector3) -> void:
	var w := wreck
	w.t += dt
	var gone: bool = w.a.pos.distance_to(me) > NEAR + 10
	if w.t > 42 or gone:
		_clear()
		return
	for q in [w.a, w.b]:
		if q.car:
			var on := int(w.t * 2.6) % 2 == 0
			q.car.lights(on, false)
			q.car.headlights(on)
	if w.a.car == null or w.b.car == null:
		return
	var f := Vector3(cos(w.a.angle), 0, -sin(w.a.angle))
	var side := Vector3(f.z, 0, -f.x) # sürücü tarafı (sol)
	var meet: Vector3 = w.a.pos + f * (w.a.car.half + 0.2) + side * 1.75
	if w.t > 1.6 and w.men.is_empty():
		for k in 2:
			var h := Human.new().build(["y6", "y4", "y7", "y8", "y5", "y10"][rng.randi() % 3 * 2 + k])
			add_child(h)
			var car: Dictionary = [w.a, w.b][k]
			h.position = car.pos + side * 1.35 + f * 0.2
			h.rotation.y = atan2(f.x, f.z)
			w.men.append(h)
	for k in w.men.size():
		var h: Human = w.men[k]
		var to: Vector3 = meet + f * (0.55 if k else -0.55)
		var back: bool = w.t > 37
		if back:
			to = [w.a, w.b][k].pos + side * 1.35 + f * 0.2
		var d: Vector3 = to - h.position
		d.y = 0
		if d.length() > 0.12:
			h.speed = 1.6
			h.talking = 0.0
			h.position += d.normalized() * minf(d.length(), 1.6 * dt)
			h.rotation.y = lerp_angle(h.rotation.y, atan2(d.x, d.z), minf(1, dt * 7))
		else:
			h.speed = 0.0
			var look: Vector3 = f * (-1.0 if k else 1.0)
			h.rotation.y = lerp_angle(h.rotation.y, atan2(look.x, look.z), minf(1, dt * 6))
			h.pose = "sinir"
			h.talking = 1.0 if int(w.t / 2.3) % 2 == k and not back else 0.0
			if back and w.t > 39:
				h.visible = false
		h.position.y = world.ground(h.position)
		h.step(dt)

func _clear() -> void:
	if wreck.is_empty():
		return
	for h in wreck.men + (wreck.bits if wreck.bits else []):
		h.queue_free()
	for q in [wreck.a, wreck.b]:
		q.crash = 0.0
		q.v = 0.0
		if q.car:
			q.car.lights(false, false)
			q.car.headlights(false)
	# Öndeki önce kalkar, arkadaki biraz bekler.
	wreck.a.stop = 3.5
	wreck = {}

func _walk(a: Dictionary, dt: float, me: Vector3) -> void:
	# Karşıya geçmeden önce ışığa ve gelen arabaya bakar.
	var arm: Vector2i = a.cell + DIRS[(a.dir + 1) % 4]
	var zebra: bool = a.dir == a.out and world.is_road(arm)
	a["cross"] = zebra and a.t > 0.1 and a.t < 0.9
	var go := true
	if zebra and a.t > 0.04 and a.t < 0.12:
		if has_light(a.cell):
			go = left(a.cell, a.dir) > 3.0 and light(a.cell, a.dir) == 2
		var mid := world.town_pos(a.cell.x, a.cell.y) + Vector3(DIRS[(a.dir + 1) % 4].x, 0, DIRS[(a.dir + 1) % 4].y) * 6.6
		for o in traffic:
			if o.pos.distance_to(mid) < 8 and o.v > 1.5:
				go = false
	# Yadigâr geçerken durur, döner, el sallar; birkaç saniye sonra yoluna gider.
	var near_idol: bool = idol != Vector3.INF and a.man != null and not a.cross and a.pos.distance_to(idol) < 12.0
	if near_idol and a.get("star", 0.0) < 4.0:
		a["star"] = a.get("star", 0.0) + dt
		go = false
		if a.v < 0.1:
			var to: Vector3 = idol - a.man.position
			a.man.rotation.y = lerp_angle(a.man.rotation.y, atan2(to.x, to.z), minf(1, dt * 5))
			if not a.get("hi", false):
				a["hi"] = true
				a.man.gesture("salla" if a.man.ap.has_animation("salla") else "evet")
	elif a.has("star") and a.pos.distance_to(idol) > 40.0:
		a.erase("star")
		a.erase("hi")
	a.v = move_toward(a.v, a.pace * (1.45 if Human.rain and a.man and a.man.brolly < 0 else 1.0) if go else 0.0, dt * 3)
	var old: Vector3 = a.pos
	_advance(a, a.v * dt)
	var mv: Vector3 = a.pos - old
	var far := Vector2(a.pos.x - me.x, a.pos.z - me.z).length()
	if far > 48:
		if a.man:
			_drop(a)
		if far > 95:
			_recycle(a, me, 50, 88)
		return
	if Game.night() > 0.5 and int(a.look.trim_prefix("y")) % 3:
		if a.man:
			_drop(a)
		return
	if a.man == null:
		if busy:
			return
		busy = true
		a.man = Human.new().build(a.look)
		a.man.brolly = int(a.pace * 1000) % 11 - 3
		add_child(a.man)
		a.man.floor_at = world.ground
		a.man.rotation.y = atan2(mv.x, mv.z)
	# Direk, ağaç, insan ve üstüne gelen arabadan kenara kaçar.
	var side: Vector3 = a.get("shift", Vector3.ZERO)
	var push := Vector3.ZERO
	for p in hazards:
		var d: Vector3 = a.pos + side - p
		d.y = 0
		var r: float = 1.9 if hazard_car else 0.9
		if d.length() < r:
			push += d.normalized() * (r - d.length())
	for l: Vector3 in world.posts_at(a.pos):
		var d := Vector3(a.pos.x - l.x, 0, a.pos.z - l.y)
		if d.length() < l.z + 0.55:
			push += (d.normalized() if d.length() > 0.05 else Vector3.RIGHT) * (l.z + 0.55 - d.length())
	side = side.lerp(push, minf(1, dt * 5))
	a["shift"] = side
	a.man.position = a.pos + side
	a.man.position.y = world.ground(a.man.position)
	if mv.length() > 0.001:
		a.man.rotation.y = lerp_angle(a.man.rotation.y, atan2(mv.x, mv.z), minf(1, dt * 6))
	a.man.speed = a.v
	a["vel"] = mv / dt
	a["far"] = far
	a.man.tick(frame, far, _seen(a.man))

var hazard_car := false
var idol := Vector3.INF # Yadigâr sokakta dolaşırken nerede

# --- Çarpışma ---
static func in_box(p: Vector3, at: Vector3, angle: float, hx: float, hz: float) -> bool:
	var d := (p - at).rotated(Vector3.UP, -angle)
	return absf(d.x) < hx and absf(d.z) < hz

## Noktadaki araba ya da insan. Boşsa {}.
## Çarpışma için: noktanın çevresinde duran her şey. Sekiz köşe tek tek bütün mahalleye bakmasın.
func around(p: Vector3, far: float) -> Array:
	var out := []
	for list in [stands.values(), traffic, parked, folk, walkers] + ([world.yard.things, world.yard.heaps] if world.yard else []) + ([world.doruk.heaps] if world.doruk else []) + ([world.park.things] if world.park else []):
		for q in list:
			if (q.get("car") or q.get("man")) and absf(q.pos.x - p.x) < far and absf(q.pos.z - p.z) < far:
				out.append(q)
	return out

static func touch(near: Array, p: Vector3, people := true) -> bool:
	for q in near:
		var car = q.get("car")
		if car and in_box(p, q.pos, q.get("angle", 0.0), car.half, car.extent.z):
			return true
		var man = q.get("man")
		if people and man and not q.has("down") and Vector2(p.x - man.position.x, p.z - man.position.z).length() < 0.3:
			return true
	return false

func thing_at(p: Vector3, r: float, people := true) -> Dictionary:
	for q in stands.values():
		if q.car and in_box(p, q.pos, q.angle, q.car.half + r, q.car.extent.z + r):
			return q
		if people and q.man and Vector2(p.x - q.man.position.x, p.z - q.man.position.z).length() < 0.3 + r:
			return q
	for a in traffic + parked + (world.yard.things + world.yard.heaps if world.yard else []) + (world.doruk.heaps if world.doruk else []) + (world.park.things if world.park else []):
		if a.car and in_box(p, a.pos, a.get("angle", 0.0), a.car.half + r, a.car.extent.z + r):
			return a
	if people:
		for a in folk + walkers:
			if a.man and not a.has("down") and Vector2(p.x - a.man.position.x, p.z - a.man.position.z).length() < 0.25 + r:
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
	Sofor.leave(n)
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
