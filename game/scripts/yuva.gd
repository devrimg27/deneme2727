class_name Yuva
extends Node
## Düğün, gelin arabası, konvoy, evin içi, çocuk: insanlar, kamera ve ekranlar. Kurallar Aile içindedir.

const SIT := {"z": 0.5, "p": Vector3(0, 0.57, 0), "b": 0.05, "s": 0.05, "h": 0.12, "y": 0.0, "f": 0.0, "w": Vector3(0.13, 0.7, 0.34), "r": Vector3(-0.13, 0.7, 0.34), "d": Vector3(-0.3, -0.15, 1), "u": Vector3(-1, 0.1, 0)}
const DINE := {"z": 0.42, "p": Vector3(0, 0.56, 0), "b": 0.08, "s": 0.05, "h": 0.14, "y": 0.0, "f": 0.0, "w": Vector3(0.14, 0.84, 0.38), "r": Vector3(-0.12, 0.84, 0.4), "d": Vector3(-0.35, -0.1, 1), "u": Vector3(-1, 0.1, 0)}
const SOFA := {"z": 0.55, "p": Vector3(0, 0.5, 0), "b": -0.14, "s": 0.05, "h": 0.2, "y": 0.0, "f": -0.05, "w": Vector3(0.11, 0.64, 0.3), "r": Vector3(-0.11, 0.64, 0.3), "d": Vector3(-0.3, -0.2, 1), "u": Vector3(-1, 0.1, 0)}
const LOOK := {"necati": "y10", "zuleyha": "y2", "nazar": "y9"}
const GUESTS := ["y10", "y2", "y9", "riza", "haydar", "nurten", "kemal", "ece", "cengiz", "sultan", "y1", "tolga", "y7", "mert", "y5", "y8", "y4", "y6", "y3"]
const WED := ["giris", "nikah", "imza", "taki", "foto", "dans"]
## Masalar: tools/make_mekan.py ile aynı.
const TABLES := [Vector2(-3.3, -1.5), Vector2(3.3, -1.5), Vector2(-6.3, 0.2), Vector2(6.3, 0.2), Vector2(-3.5, 2.3), Vector2(3.5, 2.3)]
const PHOTO := "user://dugun.jpg"

var m: Node
var folk := []
var you: Human
var love: Human
var kid: Human
var phase := ""
var line := ""
var who: Human
var speak := 0.0
var t := 0.0
var acts := [] # [kaç saniye sonra, ne olur]
var got := 0
var turn := 0
var quiz := -1
var reply := ""
var set_on: Node3D # kahvaltı sofrası
var flash: ColorRect
var music: AudioStreamPlayer
var child_t := 0.0
var shooting := false # fotoğraf çekilirken panel yok, kadraj ortalanır

# --- Görünüşler ---
static func mine() -> String:
	return {"": "damat", "kadin": "gelin_kadin", "ortulu": "gelin_ortulu"}[Game.s.me.get("kim", "")]

static func dear() -> String:
	return "damat_emre" if Soz.her() else "gelin_elif"

func say(h: Human, s: String) -> void:
	who = h
	line = s
	speak = maxf(1.4, Konus.say(s, h.get_meta("ses", h.who) if is_instance_valid(h) else Social.dear(), m.screen))

func _clear() -> void:
	for h in folk + [you, love, kid]:
		if is_instance_valid(h):
			h.queue_free()
	folk = []
	you = null
	love = null
	kid = null
	who = null
	if is_instance_valid(set_on):
		set_on.queue_free()
	set_on = null
	acts = []
	_hush()

func _put(look: String, at: Vector3, turn_: float, pose := "") -> Human:
	var h := Human.new().build(look)
	m.world.add_child(h)
	h.position = at
	h.rotation.y = turn_
	h.pose = pose
	return h

func _later(s: float, c: Callable) -> void:
	acts.append([s, c])

func _play(n: String, db := -7.0) -> void:
	_hush()
	if not Game.s.get("sound", true):
		return
	if music == null:
		music = AudioStreamPlayer.new()
		add_child(music)
	var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % n)
	s.loop = true
	music.stream = s
	music.volume_db = db
	music.play()

func _hush() -> void:
	if music:
		music.stop()

# --- Gelin arabası ---
## Kaputun üstüne çiçek, köşelerinden cama kurdele, plakaya yazı.
static func adorn(car: Car) -> void:
	if car.has_node("sus"):
		return
	var n := Node3D.new()
	n.name = "sus"
	car.chassis.add_child(n)
	var nets := []
	for x: MeshInstance3D in car.chassis.find_children("*", "MeshInstance3D", true, false):
		if x.mesh == null or not x.visible or x.mesh.get_faces().size() < 90:
			continue
		var xf := Transform3D.IDENTITY
		var up: Node = x
		while up != car.chassis and up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var b := xf * x.mesh.get_aabb()
		if b.end.x > car.half * 0.45 and b.end.y > car.top * 0.4 and b.size.z > 0.5:
			nets.append([x.mesh.generate_triangle_mesh(), xf])
	var hit := func(x: float, z: float) -> Vector3:
		var best := Vector3(x, 0.0, z)
		for q in nets:
			var inv: Transform3D = q[1].affine_inverse()
			var r: Dictionary = q[0].intersect_ray(inv * Vector3(x, car.top + 0.4, z), inv.basis * Vector3.DOWN)
			if not r.is_empty():
				var p: Vector3 = q[1] * r.position
				if p.y > best.y:
					best = p
		return best
	# Kaputun bittiği yer: yükseklik birden artmaya başlayınca cam gelmiştir.
	var x0: float = car.half - 0.22
	var x1 := x0
	var y0: float = hit.call(x0 - 0.15, 0.0).y
	while x1 > car.half * 0.3:
		var y: float = hit.call(x1 - 0.06, 0.0).y
		if y > y0 + 0.035 and x0 - x1 > 0.35 or y > car.top * 0.86:
			break
		y0 = y
		x1 -= 0.06
	x1 += 0.05
	var satin := Car.mat(Color("f7eef0"), 0.35)
	satin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		var was := []
		for i in 15:
			var k := i / 14.0
			var at := Vector2(lerpf(x0, x1, k), s * lerpf(car.extent.z * 0.74, 0.07, k))
			var e := Vector2(s * (car.extent.z * 0.74 - 0.07), x0 - x1).normalized() * 0.045
			var a: Vector3 = hit.call(at.x + e.x * s, at.y + e.y) + Vector3(0, 0.012, 0)
			var b: Vector3 = hit.call(at.x - e.x * s, at.y - e.y) + Vector3(0, 0.012, 0)
			if not was.is_empty():
				for p in [was[0], was[1], b, was[0], b, a, b, was[1], was[0], a, b, was[0]]: # iki yüzü de görünür
					st.set_normal(Vector3.UP)
					st.add_vertex(p)
			was = [a, b]
	var ribbon := MeshInstance3D.new()
	st.index()
	ribbon.mesh = st.commit()
	ribbon.material_override = satin
	n.add_child(ribbon)
	# Buket: kurdelelerin birleştiği yerin önünde.
	var mid := lerpf(x0, x1, 0.62)
	var net := Venue._flower()
	var tone := [Color("fbf3ee"), Color("f0b9c4"), Color("d9486e"), Color("fbf3ee"), Color("e9899f")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 46:
		var a := i * 2.39996
		var r := sqrt(i / 46.0) * 0.3
		var p: Vector3 = hit.call(mid + cos(a) * r * 0.8, sin(a) * r * 1.25)
		p.y += 0.03 + 0.13 * (1.0 - r / 0.3)
		var o := MeshInstance3D.new()
		o.mesh = net
		o.set_surface_override_material(0, Car.mat(tone[i % 5] if i % 6 else Color("4f7a45"), 0.85))
		o.set_surface_override_material(1, Car.mat(Color("e2b53a"), 0.9))
		n.add_child(o)
		o.position = p
		o.rotation = Vector3(sin(a) * r * 2.6, rng.randf() * TAU, -cos(a) * r * 2.6)
		o.scale = Vector3.ONE * rng.randf_range(1.25, 1.8)
	# Fiyonk: iki ilmek, iki uç.
	var bow: Vector3 = hit.call(mid + 0.27, 0.0) + Vector3(0, 0.07, 0)
	for s in [-1.0, 1.0]:
		var loop := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.06
		ring.outer_radius = 0.1
		ring.rings = 16
		ring.ring_segments = 6
		loop.mesh = ring
		loop.material_override = satin
		loop.position = bow + Vector3(0, 0, s * 0.1)
		loop.scale = Vector3(0.55, 1.5, 1.15)
		loop.rotation = Vector3(0, 0, 0.5)
		n.add_child(loop)
		Car.box(n, Vector3(0.24, 0.006, 0.05), bow + Vector3(0.11, -0.05, s * 0.07), satin).rotation = Vector3(0, s * 0.35, -0.28)
	Venue._pack(n)
	# Plakaların üstünde yazı.
	for q in car.plates:
		var on: Node3D = q[0].get_parent()
		var side: float = signf(q[1].position.x)
		var l := Label3D.new()
		l.text = "EVLENİYORUZ"
		l.font = preload("res://fonts/Baloo2.ttf")
		l.font_size = 64
		l.pixel_size = 0.0011
		l.outline_size = 0
		l.modulate = Color("b01030")
		l.position = Vector3(0.019 * side, 0, 0)
		l.rotation.y = PI / 2 * side
		Car.box(on, Vector3(0.006, 0.12, 0.49), Vector3(0.013 * side, 0, 0), Car.mat(Color("fdfaf5"), 0.5))
		on.add_child(l)

## Arabanın yanındayken: düğün günü süsleme düğmesi çıkar mı?
static func can_adorn(c: Dictionary) -> bool:
	return Aile.today() and not Aile.data().asked and not Tamir.working(c)

func ask_adorn(q: Dictionary) -> void:
	m.ask("Gelin arabası", "Arabanı gelin arabası yapalım mı? Kaputa çiçek, kurdele ve “Evleniyoruz” yazısı: %s.\n\nYola çıkınca konvoy da arkana takılır." % Data.money(Aile.DECOR), [["Süsle", func():
		if Aile.decorate(q.c):
			m.play("cash")
			if is_instance_valid(q.car):
				adorn(q.car)
			m.toast("Gelin arabası hazır! Mahalle konvoy için seni bekliyor.", 3.5)
		else:
			m.toast("Paran yetmiyor.")], ["Sade kalsın", func():
		Aile.data().asked = true
		Game.commit()]])

# --- Konvoy ---
const CONVOY := ["toros", "sahin", "karayel", "serce", "yoruk"]
var tail := [] # {car, v}
var path := []
var honk := 2.0

func convoy_on() -> bool:
	return Aile.dressed() and m.cur.has("id") and m.trip == "free"

func convoy_end() -> void:
	for q in tail:
		if is_instance_valid(q.car):
			q.car.queue_free()
	tail = []
	path = []

## Her karede, arabada. Konvoy senin geçtiğin yolu izler; durunca arkanda sıralanır.
func drive(dt: float) -> void:
	if not convoy_on() or not is_instance_valid(m.car_node):
		if not tail.is_empty() and not Aile.dressed():
			convoy_end()
		return
	var at: Vector3 = m.car_node.position
	if not path.is_empty() and at.distance_to(path[-1]) > 40.0:
		convoy_end() # çekici, ışınlanma
	if path.is_empty():
		var f := Vector3(cos(m.drive.angle), 0, -sin(m.drive.angle))
		path = [at - f * 0.5, at]
		return
	if path.size() > 1 and at.distance_to(path[-2]) < path[-1].distance_to(path[-2]):
		path.pop_back()
	elif at.distance_to(path[-1]) > 0.6:
		path.append(at)
	var long := 0.0
	for i in path.size() - 1:
		long += path[i].distance_to(path[i + 1])
	while long > 52.0 and path.size() > 3:
		long -= path[0].distance_to(path[1])
		path.pop_front()
	var n := 2 if World.lite else 3
	if tail.size() < n and long > 9.0 * (tail.size() + 1) + 4.0:
		# Konvoy senin çıktığın yoldan birer birer katılır.
		var c: Dictionary = m.town.city._car(-940 - tail.size(), CONVOY.filter(func(k): return k != m.cur.model and Data.MODELS.has(k))[tail.size()], tail.size() * 3 + 2)
		c.defects = []
		var car := Car.new().build(c, true)
		m.town.add_child(car)
		tail.append({"car": car, "d": long - 0.5})
	for i in tail.size():
		var q: Dictionary = tail[i]
		if not is_instance_valid(q.car):
			continue
		q.d = move_toward(q.d, 8.2 * (i + 1) + clampf(absf(m.drive.vx) * 0.16, 0.0, 3.0) * (i + 1), dt * (3.0 + absf(m.drive.vx) * 0.25))
		var a := _along(q.d - 1.3)
		var b := _along(q.d + 1.3)
		var was: Vector3 = q.car.position
		var mid := (a + b) / 2
		q.car.position = Vector3(mid.x, q.car.position.y, mid.z)
		if a.distance_to(b) > 0.2:
			m.town.city.settle(q.car, atan2(-(a.z - b.z), a.x - b.x), dt)
		q.car.roll(Vector2(was.x - mid.x, was.z - mid.z).length())
		q.car.visible = true
	honk -= dt
	if honk <= 0 and not tail.is_empty():
		honk = randf_range(1.4, 4.2)
		answer(1 + randi() % 3)

func _along(d: float) -> Vector3:
	var i := path.size() - 1
	while i > 0:
		var s: float = path[i].distance_to(path[i - 1])
		if d <= s:
			return path[i].lerp(path[i - 1], maxf(d, 0.0) / maxf(s, 0.001)) if d >= 0 else path[i] + (path[i] - path[i - 1]).normalized() * -d
		d -= s
		i -= 1
	return path[0]

## Konvoyun kornaları: "dat dat daat".
func answer(n: int) -> void:
	for i in n:
		if tail.is_empty():
			return
		var q: Dictionary = tail[randi() % tail.size()]
		get_tree().create_timer(i * 0.34 + randf() * 0.06).timeout.connect(func():
			if is_instance_valid(q.car) and m.screen == "drive":
				m.ortam.shot(Voice.horn_of(String(q.car.get_meta("model", ""))), q.car.global_position, -1.0, randf_range(0.97, 1.03)))

func bodies() -> Array:
	return tail.filter(func(q): return is_instance_valid(q.car)).map(func(q): return q.car.position)

# --- Düğün salonu ---
func hall_door() -> void:
	if not Aile.today():
		m.ask("Sahil Düğün Salonu", "Mahallenin bütün düğünleri burada olur." + (" Senin düğünün %d gün sonra." % (Aile.data().wed - Game.s.day) if Aile.planned() else ""), [["Tamam", Callable()]])
	elif not Aile.dressed():
		m.toast("Önce Nazar'ın dükkânına git, hazırlık orada.", 3.5)
	elif not Aile.hall_open():
		m.toast("Salon 13:00'te açılıyor.", 3)
	else:
		m.curtain("Davetliler yerini alıyor", begin)

func begin() -> void:
	_clear()
	convoy_end()
	m.outside.hide()
	m.show_car({})
	m.social.hide()
	Human.party()
	m.set_world("dugun")
	got = 0
	var tier: int = Aile.data().tier
	var n: int = [10, 15, 21][tier]
	if World.lite:
		n = ceili(n * 0.6)
	you = _put(mine(), Vector3(0.36, 0, 7.0), PI)
	love = _put(dear(), Vector3(-0.36, 0, 7.0), PI)
	if Soz.her():
		you.position.x = -0.36
		love.position.x = 0.36
	var desk := _put("bekir", Vector3(1.5, 0.2, -6.25), -PI / 2 + 0.5)
	Kilise.robe(desk, Color("4a0d1c"), true) # nikâh memurunun cübbesi
	folk = [desk]
	for i in n:
		var look: String = GUESTS[i % GUESTS.size()] if i < GUESTS.size() else ["kiz", "oglan"][i % 2]
		if tier > 0 and i in [9, 12]:
			look = ["kiz", "oglan"][int(i == 12)]
		if i < ceili(n * 0.45):
			# Yolluğun iki yanında ayakta.
			var s := -1.0 if i % 2 else 1.0
			var h := _put(look, Vector3(s * (1.3 + 0.12 * (i % 3)), 0, -2.5 + (i / 2) * 1.7 + 0.3 * (i % 2)), -s * PI / 2, "alkis" if i % 3 else "alkis2")
			h.look_at_me = love
			folk.append(h)
		else:
			var k := i - ceili(n * 0.45)
			var tb: Vector2 = TABLES[k % TABLES.size()]
			# Sahneye sırtı dönük olmayan sandalyeler.
			var best := [0, 1, 2, 3, 4, 5]
			best.sort_custom(func(a, b): return sin(_chair(k, a)) > sin(_chair(k, b)))
			var a := _chair(k, best[k / TABLES.size()])
			var h := _put(look, Vector3(tb.x + cos(a) * 1.04, 0, tb.y + sin(a) * 1.04), atan2(-cos(a), -sin(a)))
			h.set_meta("pose", SIT)
			folk.append(h)
	line = "Davetliler ayakta, herkes sizi bekliyor."
	phase = "giris"
	t = 0.0
	_play("dugun_giris")
	m.go("dugun")

static func _chair(k: int, i: int) -> float:
	return i * TAU / 6 + (k % TABLES.size()) * 0.7

func _nikah() -> void:
	phase = "nikah"
	t = 0.0
	_hush()
	var s := -1.0 if Soz.her() else 1.0
	for q in [[you, 0.36 * s], [love, -0.36 * s]]:
		q[0].position = Vector3(q[1], 0.2, -6.85)
		q[0].rotation.y = 0.0
		q[0].speed = 0.0
	for h in folk.slice(1):
		if not h.has_meta("pose"):
			h.pose = ""
			h.rotation.y = lerp_angle(h.rotation.y, PI, 0.6)
	say(folk[0], Aile.NIKAH[0][1])
	m.draw_screen()
	_later(speak + 0.5, func():
		say(folk[0], Aile.NIKAH[1][1])
		m.draw_screen()
		_later(speak + 0.4, func():
			say(love, Aile.EVET)
			love.gesture("evet")
			m.draw_screen()
			_later(speak + 0.3, func():
				phase = "imza"
				line = "Bütün salon sustu, sıra sende..."
				m.draw_screen())))

func _yes() -> void:
	phase = "nikah"
	say(you, Aile.EVET)
	you.gesture("evet")
	m.draw_screen()
	_later(speak + 0.3, func():
		say(folk[0], Aile.KARAR)
		folk[0].gesture("evet")
		m.draw_screen()
		_later(speak, func():
			got = 0
			Aile.marry()
			m.play("good")
			_play("dugun_halay", -11.0)
			_confetti()
			for h in folk.slice(1):
				if not h.has_meta("pose"):
					h.pose = ["sevin", "sevin2", "alkis", "alkis2"][randi() % 4]
			line = "Evlendiniz! Salon alkıştan inliyor."
			m.draw_screen()
			_later(4.5, _taki)))

func _confetti() -> void:
	var p := CPUParticles3D.new()
	p.amount = 90 if World.lite else 220
	p.lifetime = 5.0
	p.one_shot = true
	p.explosiveness = 0.55
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(3.2, 0.2, 2.2)
	p.direction = Vector3.DOWN
	p.gravity = Vector3(0, -0.9, 0)
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.8
	p.angular_velocity_min = -260
	p.angular_velocity_max = 260
	p.particle_flag_rotate_y = true
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.07)
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = mt
	p.mesh = q
	var g := Gradient.new()
	g.colors = PackedColorArray([Color("e8b84a"), Color("f6dfe4"), Color("d9486e"), Color("fdf8ee"), Color("e8b84a")])
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	p.color_initial_ramp = g
	p.position = Vector3(0, 4.2, -4.6)
	m.world.add_child(p)
	p.emitting = true

func _taki() -> void:
	phase = "taki"
	t = 0.0
	turn = 0
	var s := -1.0 if Soz.her() else 1.0
	for q in [[you, 0.4 * s], [love, -0.4 * s]]:
		q[0].position = Vector3(q[1], 0, -4.75)
		q[0].rotation.y = 0.0
	# Takı sırası: söyleyecek sözü olanlar önce.
	var order := folk.slice(1)
	for q in Aile.TAKI:
		if not order.any(func(h): return h.who == LOOK.get(q[0], q[0])):
			var h := _put(LOOK.get(q[0], q[0]), Vector3(0.9, 0, 3), PI)
			folk.append(h)
	_next_gift()

func _next_gift() -> void:
	if phase != "taki":
		return
	if turn >= Aile.TAKI.size():
		got = Aile.data().gift
		line = "Takılar bitti. Herkes elinden geleni yaptı, sağ olsunlar."
		m.draw_screen()
		_later(2.5, _foto)
		return
	var q: Array = Aile.TAKI[turn]
	var look: String = LOOK.get(q[0], q[0])
	var h: Human = folk.filter(func(x): return x.who == look)[0]
	h.set_meta("ses", "necati" if q[0] == "necati" else h.who)
	h.remove_meta("pose")
	h.pose = ""
	h.position = Vector3(0.5, 0, -1.3)
	h.rotation.y = PI
	h.set_meta("go", Vector3(0.12 * (1 if turn % 2 else -1), 0, -3.72))
	turn += 1
	_later(2.1, func():
		say(h, q[1])
		h.gesture("evet")
		got = roundi(Aile.data().gift * (0.12 + 0.88 * float(turn) / Aile.TAKI.size()) / 500.0) * 500
		_pin(love if turn % 2 else you, turn)
		m.play("cash")
		m.draw_screen()
		_later(maxf(speak, 1.6) + 0.2, func():
			h.set_meta("go", Vector3(-1.5 - 0.3 * (turn % 2), 0, -4.3 + 0.55 * turn))
			h.set_meta("then", "alkis")
			_next_gift()))

## Yakaya iliştirilen kırmızı kurdeleli altın.
func _pin(h: Human, i: int) -> void:
	var b := BoneAttachment3D.new()
	b.bone_name = "Bip01 Spine2"
	h.sk.add_child(b)
	var n := Node3D.new()
	b.add_child(n)
	var g := h.sk.global_transform * h.sk.get_bone_global_pose(h.sk.find_bone("Bip01 Spine2"))
	var hip := h.global_transform
	n.global_transform = Transform3D(hip.basis.orthonormalized(), g.origin + hip.basis * Vector3((-0.09 if i % 4 < 2 else 0.09), 0.02 - 0.05 * (i / 2), 0.0))
	# Göğsün önüne: gövdenin kalınlığı kadar ileri.
	n.position += n.basis.z * (0.135 if h.girl else 0.15)
	Car.box(n, Vector3(0.018, 0.06, 0.004), Vector3(0, 0.03, 0), Car.mat(Color("c01528"), 0.5))
	var coin := Car.cyl(n, 0.02, 0.004, Vector3(0, -0.012, 0.002), Car.mat(Color("e9bd52"), 0.22, 0.9), -1, 18)
	coin.rotation.x = PI / 2

func _foto() -> void:
	phase = "foto"
	t = 0.0
	acts = []
	got = Aile.data().gift
	var s := -1.0 if Soz.her() else 1.0
	you.position = Vector3(0.3 * s, 0, -4.7)
	love.position = Vector3(-0.3 * s, 0, -4.7)
	var at := [Vector3(1.05, 0, -4.9), Vector3(-1.05, 0, -4.9), Vector3(1.7, 0, -4.75), Vector3(-1.7, 0, -4.75), Vector3(1.4, 0.2, -5.68), Vector3(-1.4, 0.2, -5.68), Vector3(2.1, 0.2, -5.68), Vector3(-2.1, 0.2, -5.68), Vector3(2.35, 0, -4.6), Vector3(-2.35, 0, -4.6), Vector3(0.75, 0, -5.3), Vector3(-0.75, 0, -5.3)]
	var k := 0
	for h in folk:
		h.remove_meta("pose")
		h.remove_meta("go")
		h.pose = ""
		h.look_at_me = null
		if k < at.size():
			h.position = at[k]
			h.rotation.y = -h.position.x * 0.14
			k += 1
		else:
			h.visible = false
	for h in [you, love]:
		h.rotation.y = 0.0
		h.look_at_me = null
	line = "Fotoğrafçı: Herkes buraya baksın, gülümseyin!"
	m.draw_screen()

func _snap() -> void:
	m.play("click")
	if flash == null:
		flash = ColorRect.new()
		flash.set_anchors_preset(Control.PRESET_FULL_RECT)
		flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.ui.add_child(flash)
	if DisplayServer.get_name() != "headless" and RenderingServer.render_loop_enabled:
		m.ui.visible = false
		shooting = true
		for i in 3:
			await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		m.ui.visible = true
		shooting = false
		var h := im.get_height()
		var w := mini(im.get_width(), int(h * 1.5))
		im = im.get_region(Rect2i((im.get_width() - w) / 2, 0, w, h))
		im.resize(768, 512)
		im.save_jpg(PHOTO, 0.9)
	flash.color = Color(1, 1, 1, 0.95)
	create_tween().tween_property(flash, "color:a", 0.0, 0.6)
	_dans()
	m.toast("Düğün fotoğrafınız evinizin duvarına asılacak.", 3)

func _dans() -> void:
	phase = "dans"
	t = 0.0
	_play("dugun_halay", -6.0)
	you.position = Vector3(0.62, 0, 0.5)
	you.rotation.y = -PI / 2
	love.position = Vector3(-0.62, 0, 0.5)
	love.rotation.y = PI / 2
	you.pose = "dans"
	love.pose = "dans2"
	var n := 0
	for h in folk:
		h.visible = true
		h.remove_meta("go")
		if n < 9:
			var a := (n + 0.5) * TAU / 9 + PI / 2
			h.position = Vector3(cos(a) * 1.85, 0, 0.3 + sin(a) * 2.0)
			h.rotation.y = atan2(-cos(a), -sin(a))
			h.pose = ["dans", "dans2", "dans3", "alkis", "salla"][n % 5]
		else:
			h.position = Vector3((1.6 if n % 2 else -1.6), 0, -3.2 - 0.7 * ((n - 9) / 2))
			h.rotation.y = -signf(h.position.x) * 0.5
			h.pose = ["alkis", "alkis2", "salla"][n % 3]
		n += 1
	line = "Herkes pistte! Bu gece uzun olacak."
	m.draw_screen()

func draw_hall() -> void:
	m.body.add_child(m.label("Düğününüz", 46, m.INK, true))
	m.body.add_child(m.card([m.label(line, 35, m.INK)], Color("fff8ea")))
	match phase:
		"giris":
			m.body.add_child(m.label("Davetli sayısı: %d" % Aile.TIERS[Aile.data().tier].guests, 32, m.MUTED))
			m.foot.add_child(m.button("Nikâha geç", _nikah, m.PETROL))
		"imza":
			m.body.add_child(m.gold("Evet!", _yes))
		"taki":
			m.body.add_child(m.label("Takılar: %s" % Data.money(got), 42, m.GREEN, true))
			m.body.add_child(m.label("Düğünün masrafı %s tuttu." % Data.money(Aile.TIERS[Aile.data().tier].cost), 30, m.MUTED))
			m.foot.add_child(m.button("Hepsini al", _foto, m.PETROL))
		"foto":
			m.body.add_child(m.label("Takılar: %s" % Data.money(got), 42, m.GREEN, true))
			m.body.add_child(m.gold("Fotoğraf çektir", _snap))
		"dans":
			m.body.add_child(m.label("Takılardan gelen: %s" % Data.money(got), 34, m.GREEN, true))
			m.body.add_child(m.gold("Evinize gidin", go_home))

func go_home() -> void:
	_hush()
	m.play("good")
	m.curtain("Evlendiler, mutlu oldular", func():
		_clear()
		_undress()
		Game.s.time = maxf(Game.s.time, 1290.0)
		enter_home("ilk"))

func _undress() -> void:
	for h in [m.outside.me, m.social.gf]:
		if is_instance_valid(h):
			h.queue_free()
	m.outside.me = null
	m.social.gf = null

## Damatlık ve gelinlik giyildi: sokaktaki insan da değişir.
func dress_up() -> void:
	_undress()

# --- Ev ---
func enter_home(why := "") -> void:
	_clear()
	m.outside.hide()
	m.social.hide()
	m.show_car({})
	m.where = "out"
	m.set_world("ev")
	_window()
	_walls()
	_picture()
	var b := Aile.baby()
	var early: bool = Game.s.time < Aile.MORNING
	love = _put(Social.dear(), Vector3(3.55, 0, -2.75) if early else Vector3(-4.5, 0, 0.45), 0.25 if early else PI / 2)
	if not early:
		love.set_meta("pose", SOFA)
	if b.state == "bebek" or b.state == "yolda" and b.day - Game.s.day <= 2:
		var crib := Venue.thing(m.world, "besik", CRIB, -0.5)
		for x in crib.find_children("bebek*", "", true, false):
			x.visible = b.state == "bebek"
		if b.state == "bebek":
			var eye := Node3D.new()
			eye.transform = Transform3D(Basis(Vector3.UP, PI / 2 - 0.5) * Basis.from_scale(Vector3(1, 1, 0.3)), CRIB + Vector3(-0.56, 0.9, 0.0).rotated(Vector3.UP, -0.5))
			m.world.add_child(eye)
			Venue.bead(eye, Vector3.ZERO, 0.036)
	elif b.state == "cocuk" and not Aile.kid_here():
		Human.party()
		kid = _put(b.kim, Vector3(-1.75, 0, -0.95), 0.5, "")
	phase = ""
	quiz = -1
	Aile.visited()
	m.go("ev")
	_hello(why)
	m.draw_screen()

const CRIB := Vector3(1.2, 0, 2.6)

func _pick(k: String) -> String:
	var l: Array = Aile.SAY[k]
	return l[Game.rng.randi() % l.size()]

func _hello(why: String) -> void:
	var a := Aile.data()
	var b := Aile.baby()
	if why == "ilk":
		say(love, _pick("ilk"))
	elif a.sulk != "":
		say(love, _pick("kus"))
	elif b.state == "yolda" and not b.get("told", false):
		b["told"] = true
		Game.commit()
		love.gesture("evet")
		say(love, _pick("mujde"))
	elif b.state == "bebek" and b.name == "":
		say(love, _pick("isim"))
	elif a.bread == "var":
		say(love, _pick("hosgeldin"))
	elif Aile.breakfast_on():
		say(love, _pick("gunaydin"))
	elif b.state == "bebek" and Game.s.time > 1140:
		say(love, _pick("uyuyor"))
	elif a.bread == "istedi":
		say(love, _pick("ekmek_var"))
	else:
		say(love, _pick("hosgeldin"))

## Sol duvardaki pencere denize bakar; gece lacivert olur.
func _window() -> void:
	var n := Node3D.new()
	n.position = Vector3(-5.27, 0, 0.75)
	n.rotation.y = PI / 2
	m.world.add_child(n)
	Venue._window(n, "deniz", 0, 2.1, 0.875, 1.45, 0.0, 1.0, Car.mat(Color("f4efe4"), 0.5))
	(n.get_child(0).material_override as StandardMaterial3D).albedo_color = Color(1.5, 1.5, 1.5).lerp(Color(0.12, 0.15, 0.27), Game.night())

## Çerçevelerin resmi ve aynanın camı.
func _walls() -> void:
	for q in [["res://env/deniz.jpg", Vector3(-1.2, 1.76, -3.95), 0.0, Vector2(0.56, 0.56)], ["res://env/pencere_ev.jpg", Vector3(-5.23, 1.8, -2.6), PI / 2, Vector2(0.64, 0.82)], ["res://env/vitrin_kafe.jpg", Vector3(-5.23, 1.8, -1.75), PI / 2, Vector2(0.64, 0.82)]]:
		var wood := Car.box(m.world, Vector3(q[3].x + 0.07, q[3].y + 0.07, 0.03), q[1], Car.mat(Color("5b3a22"), 0.45))
		wood.rotation.y = q[2]
		var p := MeshInstance3D.new()
		p.mesh = QuadMesh.new()
		p.mesh.size = q[3]
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.albedo_texture = load(q[0])
		mt.albedo_color = Color(0.8, 0.78, 0.74)
		p.material_override = mt
		p.position = q[1] + Basis(Vector3.UP, q[2]) * Vector3(0, 0, 0.018)
		var im: Vector2 = mt.albedo_texture.get_size()
		var ask: float = q[3].x / q[3].y * im.y / im.x # resim ezilmesin, ortası kesilir
		mt.uv1_scale = Vector3(minf(1, ask), minf(1, 1 / ask), 1)
		mt.uv1_offset = Vector3((1 - mt.uv1_scale.x) / 2, (1 - mt.uv1_scale.y) / 2, 0)
		p.rotation.y = q[2]
		m.world.add_child(p)

## Düğün fotoğrafı çerçevede: televizyonun solundaki duvarda.
func _picture() -> void:
	if not FileAccess.file_exists(PHOTO):
		return
	var im := Image.load_from_file(PHOTO)
	if im == null:
		return
	var at := Vector3(-0.35, 1.72, -3.97)
	Car.box(m.world, Vector3(0.98, 0.68, 0.03), at, Car.mat(Color("b98d3e"), 0.35, 0.7))
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	q.mesh.size = Vector2(0.9, 0.6)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_texture = ImageTexture.create_from_image(im)
	mt.albedo_color = Color(0.9, 0.88, 0.84)
	q.material_override = mt
	q.position = at + Vector3(0, 0, 0.018)
	m.world.add_child(q)

func leave() -> void:
	_clear()
	m.outside.enter(YuvaSokak.door("ev"), 0.0)

func home_door() -> void:
	if Aile.married():
		m.curtain("Evine geldin", enter_home)
	else:
		m.ask("Sahilde iki katlı ev", "Deniz gören, bahçeli bir ev. Evlenince burada oturacaksınız.", [["İnşallah", Callable()]])

func draw_home() -> void:
	var a := Aile.data()
	var b := Aile.baby()
	var name_: String = Bonds.love().name
	m.body.add_child(m.label("Eviniz", 46, m.INK, true))
	m.body.add_child(Social.meter(m, name_ + ("" if a.sulk == "" else ": küs"), Bonds.love().pts))
	m.body.add_child(m.card([m.label(line, 35, m.INK)], Color("fff8ea")))
	if phase == "kahve":
		m.foot.add_child(m.button("Afiyet olsun, kalkalım", func():
			say(love, _pick("afiyet"))
			_stand()
			m.draw_screen(), m.GREEN))
		return
	if phase == "soru":
		for i in Aile.HOME_TALKS[quiz][1].size():
			var q: Array = Aile.HOME_TALKS[quiz][1][i]
			m.body.add_child(m.button(q[0], func():
				Aile.talked(q[1])
				m.play("good" if q[1] > 1 else "click")
				phase = ""
				say(love, q[2])
				m.draw_screen(), Color("cfe3da")))
		return
	if b.state in ["bebek"] and b.name == "":
		var e := LineEdit.new()
		e.placeholder_text = {"kiz": "Kızınızın adı", "oglan": "Oğlunuzun adı"}[b.kim]
		e.max_length = 14
		m.field(e)
		m.body.add_child(e)
		m.body.add_child(m.gold("Adını koy", func():
			if Aile.child_name(e.text):
				m.play("good")
				m.toast("Hoş geldin %s! Ömrü uzun olsun." % b.name, 3.5)
				m.draw_screen()
			else:
				m.toast("Bir ad yaz.")))
	if a.sulk != "":
		m.body.add_child(m.label("Evlilik yıl dönümünüzü unuttun. Gönlünü almadan konuşmuyor.", 32, m.RED))
		m.body.add_child(m.gold("Çiçek ve çikolatayla gönlünü al: %s" % Data.money(Aile.PEACE), func():
			_do(Aile.make_up(), "barisma")))
	if Aile.anniversary():
		m.body.add_child(m.gold("Evlilik yıl dönümünüzü kutla: %s" % Data.money(Aile.YEAR), func():
			_do(Aile.celebrate(), "yil")))
	if a.bread == "var":
		m.body.add_child(m.gold("Ekmekleri ver", func():
			_do(Aile.give_bread(), "ekmek")))
	if Aile.breakfast_on():
		m.body.add_child(m.gold("Birlikte kahvaltı et", _eat))
	var two := []
	if Aile.can_talk():
		two.append(m.button("Sohbet et", func():
			quiz = Aile.talk()
			phase = "soru"
			say(love, Aile.HOME_TALKS[quiz][0])
			m.draw_screen(), Color("f3cfd2")))
	if a.sulk == "" and a.flower != Game.s.day:
		two.append(m.button("Çiçek ver: %s" % Data.money(Aile.BOUQUET), func():
			_do(Aile.flowers(), "cicek"), Color("f3cfd2")))
	if not two.is_empty():
		m.body.add_child(m.row(two, 10))
	if Aile.can_play():
		m.body.add_child(m.button("Bebeği sev" if b.state == "bebek" else "%s oyna" % Soz.ek(b.name, "le"), _play_kid, Color("cfe3da")))
	if is_instance_valid(kid) and a.cash != Game.s.day:
		m.body.add_child(m.button("Harçlık ver: %s" % Data.money(Aile.POCKET), func():
			if Aile.pocket():
				m.play("cash")
				kid.gesture("evet")
				say(kid, Aile.KID_THANKS[0])
				m.draw_screen()
			else:
				m.toast("Paran yetmiyor."), Color("cfe3da")))
	if a.sulk == "" and Aile.can_go_out():
		m.body.add_child(m.button("Birlikte gezmeye çık", func():
			Aile.go_out()
			leave()
			m.social.menu(), Color("e6d9b8")))
	if Aile.can_child():
		m.body.add_child(m.button("“Çocuğumuz olsun mu?”", func():
			m.ask("Çocuğunuz olsun mu?", "Bir çocuk istersen birkaç güne haber gelir. Beşik ve hastane masrafı %s tutar." % Data.money(Aile.BIRTH), [["Evet, çok isterim", func():
				_do(Aile.want_child(), "cocuk_evet")], ["Biraz bekleyelim", Callable()]]), Color("e6d9b8")))
	if b.state == "yolda":
		m.body.add_child(m.label("Bebeğinizin gelmesine %d gün var." % maxi(1, b.day - Game.s.day), 32, m.MUTED))
	if not a.own:
		m.body.add_child(m.button("Evi satın al: %s" % Data.money(Aile.PRICE), func():
			m.ask("Evi satın al", "Kirası ayda %s. Satın alırsan bir daha kira ödemezsin." % Data.money(Aile.RENT), [["Satın al", func():
				if Aile.buy_home():
					m.play("cash")
					say(love, _pick("ilk"))
					m.draw_screen()
				else:
					m.toast("Paran yetmiyor.")], ["Kirada kalalım", Callable()]]), Color("e6d9b8")))
	m.foot.add_child(m.button("Uyu, günü bitir", _sleep, m.PETROL))
	m.foot.add_child(m.button("Çık", leave, m.YELLOW))

func _do(ok: bool, k: String) -> void:
	if not ok:
		m.toast("Paran yetmiyor.")
		return
	m.play("good")
	love.gesture("evet")
	say(love, _pick(k))
	m.draw_screen()

func _sleep() -> void:
	if Game.s.time < 1200:
		m.ask("Yatak", "Saat daha %s. Şimdi yatarsan gün biter." % Game.clock(Game.s.time), [["Yat, günü bitir", m.end_day.bind(true)], ["Vazgeç", Callable()]])
	else:
		m.end_day(true)

func _eat() -> void:
	Aile.breakfast()
	m.play("good")
	phase = "kahve"
	love.position = Vector3(2.05, 0, -1.93)
	love.rotation.y = 0.0
	love.set_meta("pose", DINE)
	set_on = Node3D.new()
	m.world.add_child(set_on)
	set_on.position = Vector3(2.5, 0.757, -1.35)
	Venue.thing(set_on, "cay_takimi", Vector3(0.52, 0, 0.05), 0.6, 0.8)
	Venue.thing(set_on, "kruvasan", Vector3(-0.42, 0.018, 0.02), 0.4)
	var dish: StandardMaterial3D = Car.mat(Color("fbf9f4"), 0.3).duplicate()
	dish.emission_enabled = true
	dish.emission = Color(0.34, 0.33, 0.31)
	for q in [Vector3(-0.42, 0, 0.02), Vector3(-0.45, 0, -0.27), Vector3(-0.2, 0, 0.27)]:
		Car.cyl(set_on, 0.12, 0.016, q + Vector3(0, 0.008, 0), dish, 0.085, 28)
		Car.cyl(set_on, 0.092, 0.002, q + Vector3(0, 0.0165, 0), Car.mat(Color("d9d3c6"), 0.3), 0.092, 28)
	for i in 5: # zeytin, peynir
		Car.cyl(set_on, 0.012, 0.018, Vector3(-0.49 + 0.02 * i, 0.019, -0.3 + 0.015 * (i % 2)), Car.mat(Color("2c2a1f"), 0.25), 0.008, 10)
		Car.box(set_on, Vector3(0.03, 0.025, 0.03), Vector3(-0.47 + 0.035 * (i % 3), 0.022, -0.24 + 0.03 * (i / 3)), Car.mat(Color("fbf7ea"), 0.5))
	for q in [Vector3(-0.62, 0, -0.16), Vector3(-0.06, 0, 0.2)]: # ince belli çay
		Car.cyl(set_on, 0.05, 0.006, q + Vector3(0, 0.004, 0), dish, 0.045, 20)
		Car.cyl(set_on, 0.024, 0.075, q + Vector3(0, 0.045, 0), Car.mat(Color("a5390f"), 0.06), 0.03, 16)
	if is_instance_valid(kid):
		kid.position = Vector3(2.95, 0, -1.97)
		kid.rotation.y = 0.0
		kid.set_meta("pose", DINE.merged({"p": Vector3(0, 0.56, 0.05), "w": Vector3(0.12, 0.84, 0.3), "r": Vector3(-0.1, 0.84, 0.32)}, true))
	say(love, "Çayın tam istediğin gibi, tavşan kanı.")
	m.draw_screen()

func _stand() -> void:
	phase = ""
	if is_instance_valid(set_on):
		set_on.queue_free()
	love.remove_meta("pose")
	love.position = Vector3(3.55, 0, -2.75)
	love.rotation.y = 0.25
	if is_instance_valid(kid):
		kid.remove_meta("pose")
		kid.position = Vector3(-1.75, 0, -0.95)
		kid.rotation.y = 0.5

func _play_kid() -> void:
	if not Aile.play():
		return
	m.play("good")
	child_t = 7.0
	if is_instance_valid(kid):
		kid.pose = "sevin2"
		say(kid, Aile.KID_PLAY[0])
	else:
		say(love, "Bak, sana gülüyor!")
	m.draw_screen()

# --- Her kare ---
func step(dt: float) -> void:
	dt = minf(dt, 0.05)
	t += dt
	speak = maxf(0, speak - dt)
	if not m.modal.visible:
		var now := acts
		acts = []
		for q in now:
			q[0] -= dt
			if q[0] <= 0:
				q[1].call()
			else:
				acts.append(q)
	for h in folk + [you, love, kid]:
		if not is_instance_valid(h) or not h.visible:
			continue
		h.talking = move_toward(h.talking, 1.0 if h == who and speak > 0 else 0.0, dt * 4)
		if h.has_meta("go"):
			_walk(h, dt)
		if h.has_meta("pose"):
			h.set_meta("busy", true)
			m.social.t = t
			m.social._pose(h, h.get_meta("pose"), dt, 0.1)
		else:
			h.tick(dt, h.global_position.distance_to(m.cam.global_position))
	m.cam.near = 0.05
	if m.screen == "ev":
		_home_cam(dt)
	else:
		_hall_cam(dt)

func _walk(h: Human, dt: float) -> void:
	var to: Vector3 = h.get_meta("go")
	var d := to - h.position
	d.y = 0
	if d.length() < 0.05:
		h.speed = 0
		h.remove_meta("go")
		if h.has_meta("then"):
			h.pose = h.get_meta("then")
			h.remove_meta("then")
			h.rotation.y = -signf(h.position.x) * PI * 0.6
		return
	h.speed = minf(1.25, 0.35 + d.length() * 1.6)
	h.position += d.normalized() * minf(h.speed * dt, d.length())
	h.rotation.y = lerp_angle(h.rotation.y, atan2(d.x, d.z), minf(1, dt * 9))

func _hall_cam(dt: float) -> void:
	var cam: Camera3D = m.cam
	cam.fov = 48
	var far := 3.2
	match phase:
		"giris":
			var z: float = you.position.z
			if z > -4.5:
				for h in [you, love]:
					h.speed = 0.82
					h.position.z -= 0.82 * dt
			else:
				for h in [you, love]:
					h.speed = 0
				if t > 1.0:
					t = -99.0
					_later(0.6, _nikah)
			far = 3.3
			var a := Vector3(0, 1.22, maxf(z, -4.4))
			cam.look_at_from_position(a + Vector3(0.55 + 0.35 * sin(t * 0.25), 0.42, -far), a)
		"nikah", "imza":
			var a := Vector3(0.35, 1.38, -6.6)
			if who == folk[0] and speak > 0:
				a.x = 0.65
			far = 2.9
			cam.look_at_from_position(a + Vector3(-0.75, 0.25, far), a)
		"taki":
			var a := Vector3(0, 1.22, -4.5)
			far = 3.0
			cam.fov = 44
			cam.look_at_from_position(a + Vector3(2.75, 0.32, 1.5), a)
		"foto":
			var a := Vector3(0, 1.12, -4.9)
			far = 4.2
			cam.look_at_from_position(a + Vector3(0, 0.35, far), a)
		"dans":
			var a := Vector3(0, 1.0, 0.2)
			far = 5.0
			cam.fov = 52
			cam.look_at_from_position(a + Vector3(sin(t * 0.16) * 1.5, 1.05, 5.0), a)
	if shooting:
		cam.h_offset = 0
	else:
		m.frame(far)

func _home_cam(dt: float) -> void:
	var cam: Camera3D = m.cam
	cam.fov = 46
	var from := Vector3(1.35, 1.62, 0.55)
	var to := Vector3(3.2, 1.2, -2.7)
	if child_t > 0:
		child_t -= dt
		if child_t <= 0 and is_instance_valid(kid):
			kid.pose = ""
	if phase == "kahve":
		from = Vector3(2.5, 1.5, 0.35)
		to = Vector3(2.25, 0.98, -1.75)
	elif is_instance_valid(kid) and (child_t > 0 or who == kid and speak > 0):
		to = kid.position + Vector3(0, 0.75, 0)
		from = to + Vector3(0.9, 0.35, 2.3)
	elif child_t > 0 or Aile.baby().state == "bebek" and Aile.baby().name == "":
		to = CRIB + Vector3(0, 0.7, 0)
		from = CRIB + Vector3(0.30, 1.62, -0.42).rotated(Vector3.UP, -0.5)
		to = CRIB + Vector3(-0.28, 0.55, 0.0).rotated(Vector3.UP, -0.5)
	elif love.has_meta("pose"):
		to = Vector3(-4.2, 0.98, 0.5)
		from = Vector3(-1.5, 1.42, -0.35)
	cam.look_at_from_position(from, to)
	m.frame(from.distance_to(to))
