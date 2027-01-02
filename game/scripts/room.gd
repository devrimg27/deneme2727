class_name Room
extends Node
## Garajın içi: yürünür, arabaların yanına gidilir, yatakta gün biter.

static func bed() -> Vector3:
	return Vector3(Decor.WIDE[Game.stage()] - 1.1, 0, 4.6)

static func door() -> Vector3:
	return Vector3(Decor.DOOR, 0, 6.3)

static func tools() -> Vector3:
	return Vector3(Decor.WIDE[Game.stage()] - 1.2, 0, 2.4)

var m: Node
var pos := Vector3(-1.6, 0, 3.8)
var face := -2.5
var cyaw := -2.5
var cpitch := 0.2
var walk_v := 0.0
var step_t := 0.0
var cars := {}
var came := {} # sokaktan yürüyerek girildiyse: yer, yön, kepenklerin hâli
var sig := ""
var kid: Human

func at(c: Dictionary) -> Vector3:
	return m.world.bays[int(c.bay)]

## Her arabaya boş bir yer verilir, yeri değişmez.
func _seat() -> void:
	var used := {}
	var list: Array = Game.s.garage.filter(func(c): return not c.has("out"))
	for c in list:
		var b: int = c.get("bay", -1)
		if b < 0 or b >= 7 or used.has(b):
			b = -1
			for i in [3, 2, 4, 1, 5, 0, 6]:
				# Ortadaki yerler önce dolar ama yalnız açık olanlar.
				if i < maxi(Game.slots(), list.size()) and not used.has(i) and not list.any(func(x): return x != c and x.get("bay", -1) == i):
					b = i
					break
			if b < 0:
				for i in 7:
					if not used.has(i):
						b = i
						break
			c["bay"] = b
		used[b] = true

func enter(near := {}) -> void:
	m.show_car({})
	if m.world_kind != "room" or m.world.get_meta("stage", -1) != Game.stage() or m.world.get_meta("sign", []) != [Game.place_name(), Game.shut(), Game.s.sign.yazi] or m.world.get_meta("tools", 0) != Game.s.tools.size():
		m.world_kind = ""
		m.set_world("room")
		m.world.set_meta("stage", Game.stage())
		m.world.set_meta("sign", [Game.place_name(), Game.shut(), Game.s.sign.yazi])
		m.world.set_meta("tools", Game.s.tools.size())
	cars = m.world.salon.cars
	if m.town and m.town.gate:
		m.world.salon.take(m.town.gate)
	_seat()
	var o: Outside = m.outside
	if o.me == null:
		o.me = Dress.me()
		m.add_child(o.me)
	o.me.floor_at = Callable()
	if not near.is_empty() and near.has("bay"):
		pos = at(near) + Vector3(0.4, 0, 4.6)
		face = PI
		cyaw = PI
	if not came.is_empty():
		pos = came.pos
		face = came.face
		cyaw = came.cyaw
		cpitch = came.cpitch
		m.cam.global_position -= Salon.AT
		came = {}
	_kid_in()
	sig = ""
	m.world.board.text = "BUGÜN: %s\nYarış: %s\nMezat: %s\nKredi: %s\nKira: %s" % [Game.caps(Data.DAYS[Game.weekday()]),
		"bu akşam 20:00" if Game.weekday() in Data.RACE_DAYS and Game.unlocked("race") else ("yok" if Game.unlocked("race") else "seviye 6"),
		("bugün" if Game.auction_in() == 0 else "%d gün sonra" % Game.auction_in()) if Game.unlocked("depot") else "seviye 10",
		"yok" if Game.s.loan.is_empty() else "günde " + Data.money(Game.s.loan.daily), "günde " + Data.money(Game.rent())]

## Büyüyen çocuk bazı günler okuldan sonra gelir, kirli arabayı yıkar.
func _kid_in() -> void:
	if is_instance_valid(kid):
		kid.queue_free()
	kid = null
	if not Aile.kid_here():
		return
	Human.party()
	kid = Human.new().build(Aile.baby().kim)
	var spot := tools() + Vector3(-0.9, 0, 1.0)
	for q in [Vector3(0, 0, 0), Vector3(0.6, 0, 0.8), Vector3(-0.6, 0, 1.2), Vector3(-1.4, 0, 2.0)]:
		if clear(spot + q):
			spot += q
			break
	kid.position = spot
	m.world.add_child(kid)
	kid.look_at_me = m.outside.me
	if Aile.data().help == Game.s.day:
		return
	var c := Aile.kid_help()
	var s: String = Aile.KID_HI[0] if c.is_empty() else Aile.KID_GARAGE[0]
	Konus.say(s, kid.who, m.screen)
	m.toast("%s: %s" % [Aile.baby().name, Soz.k(s)], 4)
	if not c.is_empty() and cars.has(int(c.id)):
		cars[int(c.id)].queue_free() # temizlenmiş hâliyle yeniden kurulur
		cars.erase(int(c.id))

func _kid_talk() -> void:
	var s: String = Aile.KID[randi() % Aile.KID.size()]
	Konus.say(s, kid.who, m.screen)
	var bs := []
	if Aile.can_play():
		bs.append(["Gel, sana bir şey öğreteyim", func():
			Aile.play()
			m.play("good")
			if is_instance_valid(kid):
				kid.pose = "sevin2"
				get_tree().create_timer(5).timeout.connect(func():
					if is_instance_valid(kid):
						kid.pose = "")
			Konus.say(Aile.KID_PLAY[0], kid.who, m.screen)
			m.toast(Aile.KID_PLAY[0])])
	if Aile.data().cash != Game.s.day:
		bs.append(["Harçlık ver: " + Data.money(Aile.POCKET), func():
			if Aile.pocket():
				m.play("cash")
				Konus.say(Aile.KID_THANKS[0], kid.who, m.screen)
				m.toast(Aile.KID_THANKS[0])
			else:
				m.toast("Paran yetmiyor.")])
	bs.append(["Görüşürüz", Callable()])
	m.ask(Aile.baby().name, Soz.k(s), bs)

func _box(c: Dictionary) -> Array:
	var p := at(c)
	var n: Car = cars[int(c.id)]
	return [p.x - n.extent.z - 0.05, p.z - n.half - 0.05, p.x + n.extent.z + 0.05, p.z + n.half + 0.05]

func clear(p: Vector3) -> bool:
	if m.world.hits(p, 0.28):
		return false
	for c in Game.s.garage:
		if cars.has(int(c.id)):
			var b := _box(c)
			if p.x > b[0] - 0.28 and p.x < b[2] + 0.28 and p.z > b[1] - 0.28 and p.z < b[3] + 0.28:
				return false
	return true

func step(dt: float) -> void:
	dt = minf(dt, 0.05)
	var o: Outside = m.outside
	m.world.salon.fill()
	o.me.visible = true
	o.stick.visible = true
	var on: bool = not m.modal.visible
	var v: Vector2 = o.stick.vec if on else Vector2.ZERO
	if on:
		cyaw -= o.stick.look.x * 0.0055
		cpitch = clampf(cpitch + o.stick.look.y * 0.004, -0.05, 0.7)
	o.stick.look = Vector2.ZERO
	walk_v = move_toward(walk_v, 0.0 if v == Vector2.ZERO else lerpf(1.2, 3.6, smoothstep(0.45, 1.0, v.length())), dt * 12)
	if v != Vector2.ZERO:
		var d := Vector3(v.x, 0, v.y).normalized().rotated(Vector3.UP, cyaw + PI)
		face = lerp_angle(face, atan2(d.x, d.z), minf(1, dt * 10))
		var go := d * walk_v * dt
		var stuck := not clear(pos)
		for q in [Vector3(go.x, 0, 0), Vector3(0, 0, go.z)]:
			if (stuck and not m.world.hits(pos + q, 0.1)) or clear(pos + q):
				pos += q
	# Kepengin önüne gelince sokağa geçilir (aynı yer, aynı bakış); kepenk orada, gerçek sokağa açılır.
	if pos.z > 5.0 and Salon.near(pos) >= 0 and on:
		o.walk_out(pos, face, cyaw, cpitch)
		return
	o.me.position = pos
	o.me.rotation.y = face
	o.me.speed = walk_v
	o.me.phone = false
	o.me.look_at_me = null
	o.me.step(dt)
	if is_instance_valid(kid):
		var to := pos - kid.position
		if kid.pose == "" and to.length() < 6.0:
			kid.rotation.y = lerp_angle(kid.rotation.y, atan2(to.x, to.z), minf(1, dt * 3))
		kid.tick(dt, kid.global_position.distance_to(m.cam.global_position))
	_near()
	var h := pos + Vector3(0, 1.6, 0)
	var back := Vector3(-sin(cyaw) * cos(cpitch), sin(cpitch), -cos(cyaw) * cos(cpitch))
	var far := 4.2
	var a: Vector3 = m.world.lo + Vector3(0.35, 0, 0.35)
	var z: Vector3 = m.world.hi - Vector3(0.35, 0.75, 0.35)
	while far > 0.8 and (h.x + back.x * far < a.x or h.x + back.x * far > z.x or h.z + back.z * far < a.z or h.z + back.z * far > z.z or h.y + back.y * far > z.y):
		far -= 0.1
	var to := Transform3D(Basis.IDENTITY, h + back * far + back.cross(Vector3.UP).normalized() * -0.5).looking_at(h + Vector3(0, 0.05, 0) - back * 2)
	var cam: Camera3D = m.cam
	m.frame(0)
	cam.near = 0.05
	cam.fov = 56
	cam.global_transform = cam.global_transform.interpolate_with(to, minf(1, dt * 14)) if cam.global_position.distance_to(to.origin) < 8 else to

func nearest() -> Dictionary:
	var best := {}
	var bd := 1.7
	for c in Game.s.garage:
		if cars.has(int(c.id)):
			var b := _box(c)
			var d := Vector2(maxf(0, maxf(b[0] - pos.x, pos.x - b[2])), maxf(0, maxf(b[1] - pos.z, pos.z - b[3]))).length()
			if d < bd:
				bd = d
				best = c
	return best

func _near() -> void:
	var o: Outside = m.outside
	var t := ""
	var cb := Callable()
	var c := nearest()
	if is_instance_valid(kid) and pos.distance_to(kid.position) < 1.5:
		t = "%s konuş" % Soz.ek(Aile.baby().name, "le")
		cb = _kid_talk
	elif pos.distance_to(bed()) < 1.35:
		t = "Yat, günü bitir"
		cb = m.sleep
	elif pos.distance_to(door()) < 1.3:
		t = "Dışarı çık"
		cb = o.at_door
	elif pos.distance_to(tools()) < 1.9:
		t = "Alet dolabı"
		cb = func(): m.go("tools")
	elif not c.is_empty():
		t = "%s: işlem yap" % Data.MODELS[c.model].name
		cb = func(): m.go("garage", c)
	o.act_do = cb
	o.act.text = t
	o.act.visible = t != ""
	var vs: Vector2 = m.ui.size
	o.act.size = Vector2(420, 110)
	o.act.position = Vector2(vs.x - m.edge - 440, vs.y - 290)
	o.tel.size = Vector2(260, 110)
	o.tel.position = Vector2(vs.x - m.edge - 280, vs.y - 150)
	if sig == "":
		sig = "x"
		m.pin_clear()
		for q in [["Yatak", bed() + Vector3(0, 1.3, 1.1)], ["Aletler", tools() + Vector3(0.6, 2.0, 0)], ["Çıkış", door() + Vector3(0, 2.2, 0.5)]]:
			m._pin(q[0], q[1], Color("e6d9b8"), Callable())
		for x in Game.s.garage:
			if not x.has("out"):
				m._pin(Data.MODELS[x.model].name, at(x) + Vector3(0, 2.1, 1.0), m.YELLOW, func(): m.go("garage", x))
		for b in m.pins.get_children():
			if b.get_theme_stylebox("normal").bg_color != m.YELLOW:
				b.mouse_filter = Control.MOUSE_FILTER_IGNORE
