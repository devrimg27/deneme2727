class_name Outside
extends Node
## Açık dünya: yaya gezme, arabanın etrafında dolaşıp inceleme, satıcıyla yüz yüze pazarlık.

var m: Node
var me: Human
var pos := Vector3.ZERO
var face := 0.0
var cyaw := 0.0
var cpitch := 0.22
var near := {}
var talk := {}
var goal = null
var goal_name := ""
var route := []
var route_t := 0.0
var peek := {}
var step_t := 0.0
var stick: Stick
var map: MiniMap
var panel: PanelContainer
var list: VBoxContainer
var act: Button
var tel: Button
var act_do := Callable()
var sig := ""
var line := ""
var walk_v := 0.0
var otobus := {} # içinde olduğun halk otobüsü (City.traffic)

func build(ui: Control) -> void:
	stick = Stick.new()
	stick.set_anchors_preset(Control.PRESET_FULL_RECT)
	stick.edge = m.edge
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(stick)
	stick.tapped.connect(func(p): m.tap_part(p))
	map = MiniMap.new()
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.size = Vector2(240, 240)
	map.tapped.connect(func(): m.harita.open())
	ui.add_child(map)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", m.style(Color(m.INK, 0.86), 22, 20))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(list)
	ui.add_child(panel)
	act = m.button("", func(): act_do.call(), m.YELLOW)
	stick.add_child(act)
	tel = m.button("Telefon", func(): m.go("apps"), m.PETROL)
	stick.add_child(tel)
	stick.map = map
	stick.blockers = [act, tel, m.pins, m.hud, panel]
	hide()

func city() -> City:
	return m.world.city if m.world else null

## Yürümeye başlar. at boşsa garajın önüne çıkar.
func enter(at = null, yaw := 0.0) -> void:
	m.set_world("town")
	otobus = {}
	if at != null:
		pos = at
		face = yaw
		cyaw = yaw
	elif pos == Vector3.ZERO:
		door()
	# Duvarın ya da bir arabanın içinde başlanmaz.
	city().sync()
	if not free_at(pos) or not m.world.inside(pos):
		pos = landing(pos)
	m.where = "out"
	m._shadow(70)
	_body()
	me.brolly = 0
	m.show_car({})
	city().skip = -1
	city().sync()
	m.go("walk")
	m.tip("walk", "Necati Usta", "Sol alttaki yuvarlakla yürü, ekranı kaydırıp etrafına bak.\n\nTelefonunu aç, ilanlara bak, satıcıya mesaj atıp konumunu iste. Haritadaki mavi yol seni oraya götürür.")

func _body() -> void:
	if me == null:
		me = Dress.me()
		m.add_child(me)
	me.floor_at = m.world.ground

func door() -> void:
	pos = m.world.town_pos(World.GARAGE.x, World.GARAGE.y) + Vector3(0, 0, 7.3)
	face = 0.0
	cyaw = 0.0

## Halk otobüsüne binersin: cam kenarında oturur, hangi durakta istersen inersin.
func bin_(a: Dictionary) -> void:
	if int(Game.s.cash) < Durak.BILET:
		m.toast("Otobüse paran yetmiyor.")
		return
	Game.s.cash -= Durak.BILET
	Game._log("yol")
	Game.commit()
	m.play("cash")
	otobus = a
	a.car.otur(Otobus.BENIM, false)
	cyaw = 0.0
	cpitch = 0.2
	m.toast("%s numaralı otobüstesin. Durakta düğmeye basıp inersin." % a.c.hat, 4)

func in_() -> void:
	var z: Dictionary = otobus.get("durakta", {})
	if z.is_empty():
		return
	otobus = {}
	pos = landing(z.pos + z.sag * 2.6)
	face = atan2(z.sag.x, z.sag.z)
	cyaw = face
	cpitch = 0.22
	m.toast("%s durağında indin." % z.ad, 2.5)

func _yolda() -> void:
	if not otobus in city().traffic or otobus.car == null and otobus.pos.distance_to(pos) > 30.0:
		otobus = {}
		pos = landing(pos)
		return
	pos = Vector3(otobus.pos.x, pos.y, otobus.pos.z)
	face = otobus.get("angle", 0.0) + PI / 2

## İşyerlerinin kapı önü.
func place_at(id: String) -> Vector3:
	if id in ["kafe", "kuafor"]:
		return Venue.door(id)
	if id in ["dugun", "ev"]:
		return YuvaSokak.door(id)
	var q: Array = {"parts": [World.PARTS, 5.7], "bank": [World.BANK, 5.7], "mechanic": [World.MECHANIC, 4.6], "expert": [World.EXPERT, 4.6], "scrap": [World.SCRAP, 5.2], "depot": [World.DEPOT + Vector2(-0.5, 0), 0.0], "race": [World.RACE, 0.0], "gallery": [World.GALLERY + Vector2(1, 0), -7.6], "cami": [Vector2(28, 14), 8.0], "kilise": [Vector2(28, 17), -6.9]}[id]
	return World.new_pos(q[0].x, q[0].y) + Vector3(0, 0, q[1])

## Kapıdaki düğme: kapalıysa saatini, kilitliyse seviyesini söyler.
func _visit_place(id: String) -> void:
	if not Game.unlocked(id):
		m.toast("%s sana seviye %d olunca kapısını açar." % [Data.PLACES[id], Data.PLACE_LEVEL[id]], 3)
	elif id != "race" and not Game.open(id):
		m.toast("Kapalı! %s." % Game.hours(id), 3)
	else:
		match id:
			"mechanic":
				m.go("atolye")
			"expert":
				m.ask("Oto Ekspertiz", "Arabanı buraya sür, içeri sok: 2.500 TL'ye her şeyini söyleriz.\n\nBaşkasından alacaksan satıcıyla konuş, ekspertize birlikte gelin.", [["Anladım", Callable()]])
			"race":
				m.ask("Sahil yolu", "Burada Çarşamba, Cuma ve Pazar akşamı yarış olur, saat 20:00'den sonra. Arabanla gel!", [["Tamam", Callable()]])
			_:
				m.places.back_to = Callable()
				m.go(id)

var indoors := false # sokaktaki garajın içinde
## Garajın kepenginden yürüyerek çıkış: yer, yön ve kamera aynen sürer.
func walk_out(p: Vector3, f: float, yaw: float, pitch: float) -> void:
	var at: Transform3D = m.cam.global_transform
	var hall: Salon = m.world.salon
	m.set_world("town")
	indoors = true
	m.world.gate.put([0.0, 0.0])
	m.world.gate.take(hall)
	m.world.gate.busy = true
	enter(p + Salon.AT, f)
	cyaw = yaw
	cpitch = pitch
	m.cam.global_transform = at.translated(Salon.AT)

func at_door() -> void:
	m.set_world("town")
	door()
	enter()

func reset() -> void:
	pos = Vector3.ZERO
	goal = null
	talk = {}
	near = {}

## Ekran değişince yaya arayüzünü kapatır; gereken her karede yeniden açılır.
func hide() -> void:
	stick.visible = false
	map.visible = false
	panel.visible = false
	set_meta("ps", "")
	sig = ""
	if me:
		me.visible = false
	if m.social:
		m.social.hide()

## Alınan araba olduğu yerde kalır, sahibi gider.
func bought(c: Dictionary) -> void:
	var q: Dictionary = talk
	c["out"] = [q.pos.x, q.pos.z, q.angle]
	c["mastered"] = false
	Game.commit()
	city().sync()

func end_test() -> void:
	var c: Dictionary = m.cur
	var q := City.spot(c.spot)
	city().give(c, m.car_node, q.pos, q.angle, false)
	m.car_node = null
	var side: Vector3 = q.pos + Vector3(1.9, 0, 2.7).rotated(Vector3.UP, q.angle)
	enter(side, q.angle + PI)
	m.toast("Arabayı satıcıya geri getirdin.")

func at_garage() -> Vector3:
	return m.world.town_pos(World.GARAGE.x, World.GARAGE.y) + Vector3(0, 0, 6.8)

func set_goal(p, name_ := "") -> void:
	goal = p
	goal_name = name_
	route = []
	route_t = 0
	sig = ""

func free_at(p: Vector3) -> bool:
	return not m.world.blocked(p, 0.3) and city().thing_at(p, 0.28).is_empty()

func step(dt: float) -> void:
	dt = minf(dt, 0.05)
	if me == null: # telefondan karakter değişti
		_body()
	me.visible = true
	stick.visible = m.screen == "walk"
	var walking: bool = m.screen == "walk" and not m.modal.visible and peek.is_empty()
	var v := stick.vec if walking and otobus.is_empty() else Vector2.ZERO
	if walking:
		cyaw -= stick.look.x * 0.0055
		cpitch = clampf(cpitch + stick.look.y * 0.004, -0.15, 0.9)
	stick.look = Vector2.ZERO
	walk_v = move_toward(walk_v, 0.0 if v == Vector2.ZERO else lerpf(1.2, 4.6, smoothstep(0.45, 1.0, v.length())), dt * 12)
	if v != Vector2.ZERO:
		var d := Vector3(v.x, 0, v.y).normalized().rotated(Vector3.UP, cyaw + PI)
		face = lerp_angle(face, atan2(d.x, d.z), minf(1, dt * 10))
		var go := d * walk_v * dt
		# Arabayla insan arasında sıkışan çıkabilsin, ama duvardan geçemesin.
		var stuck := not free_at(pos)
		if stuck and m.world.blocked(pos, 0.3):
			pos = landing(pos)
			stuck = false
		for q in [Vector3(go.x, 0, 0), Vector3(0, 0, go.z)]:
			if stuck and not m.world.blocked(pos + q, 0.3) or free_at(pos + q):
				pos += q
		if not m.world.inside(pos):
			pos -= go
	if not otobus.is_empty():
		_yolda()
	pos.y = lerpf(pos.y, m.world.ground(pos), minf(1, dt * 15))
	m.world.loose.nudge(pos, Vector3(sin(face), 0, cos(face)) * walk_v)
	m.world.loose.step(pos, city().around(pos, 12.0) if not m.world.loose.free_.is_empty() else [])
	# Garajın kepengi: yaklaşınca açılır, altından yürüyünce içeride olursun.
	var gate: Salon = m.world.gate
	if gate:
		var q := pos - Salon.AT
		indoors = q.z < Salon.FRONT and q.z > (-8.0 if indoors else 4.0) and absf(pos.x) < 7
		gate.busy = indoors
		gate.watch(q, 2.4 if indoors else 6.5)
		gate.step(dt)
		gate.tone(m.env)
		if q.length() < 24:
			gate.fill()
		# İçeri girip kepenk arkandan kapanınca garajdasın.
		if walking and indoors and q.z < 4.8 and (gate.lift == [0.0, 0.0] or q.z < -0.7):
			m.room.came = {"pos": Vector3(q.x, 0, q.z), "face": face, "cyaw": cyaw, "cpitch": cpitch}
			gate.put([0.0, 0.0])
			m.prev = ""
			m.go("room")
			return
	me.position = pos
	me.rotation.y = face
	me.speed = walk_v
	me.phone = m.screen in ["market", "ad", "chat", "vin"]
	if not me.foot.is_valid():
		me.foot = func(_i): m.steps.hit(m.world.surface(me.global_position) if m.world_kind == "town" else "ic", me.speed)
	me.step(dt)
	m.world.park.hold(me, dt)
	m.social.follow(dt, pos)
	city().hazards = [pos] if otobus.is_empty() else []
	city().hazard_car = false
	for q in city().stands.values():
		if q.mine:
			city().hazards.append(q.pos)
	city().step(dt, pos)
	_context()
	if m.screen == "walk":
		_hud(dt)
	elif m.screen == "haggle":
		draw_panel()
	_camera(dt)

func _camera(dt: float) -> void:
	var cam: Camera3D = m.cam
	m.frame(0)
	cam.near = 0.2 if pos.x > 880 and pos.z > Dag.RIM or Dag.here(pos) and m.screen == "walk" else 0.05
	var to: Transform3D
	if not peek.is_empty():
		peek.t -= dt
		var a: Vector3 = peek.at
		var from: Vector3 = a + (pos + Vector3(0, 1.45, 0) - a).normalized() * minf(1.5, a.distance_to(pos))
		from.y = maxf(from.y, m.world.ground(from) + 0.35)
		to = Transform3D(Basis.IDENTITY, from).looking_at(a)
		me.visible = false
		if peek.t <= 0:
			peek = {}
	elif m.screen == "haggle" and not talk.is_empty() and talk.man:
		var h: Vector3 = talk.man.position + Vector3(0, 1.55, 0)
		var d: Vector3 = (pos - talk.man.position)
		d.y = 0
		d = d.normalized()
		var side := d.cross(Vector3.UP)
		to = Transform3D(Basis.IDENTITY, h + d * 2.1 + side * 0.25 + Vector3(0, 0.05, 0)).looking_at(h + side * 0.21 + Vector3(0, -0.5, 0))
		me.visible = false
		m.frame(2.1)
	elif m.screen == "hurda" and not m.world.yard.focus.is_empty():
		# Hurdanın başında: parmakla çevresinde dönülür, yandaki arabaların üstünden bakılır.
		var q: Dictionary = m.world.yard.focus
		var a: Vector3 = q.pos + Vector3(0, 0.65, 0)
		var e: float = clampf(m.pitch, 0.4, 0.95)
		var far2: float = clampf(5.4 * m.pinch, 3.6, 6.5)
		to = Transform3D(Basis.IDENTITY, a + Vector3(cos(m.yaw) * cos(e), sin(e), sin(m.yaw) * cos(e)) * far2).looking_at(a)
		me.visible = false
		m.frame(far2)
	elif m.screen == "zincir" and is_instance_valid(work) and is_instance_valid(work.car):
		# Tekerin başına çömelirsin.
		var w: Vector3 = work.car.to_global(work.car.wheels[work.wheel].position)
		var o: Vector3 = work.car.global_basis * Vector3(0.25, 0, signf(work.car.wheels[work.wheel].position.z))
		to = Transform3D(Basis.IDENTITY, w + o * 1.15 + Vector3(0, 0.42, 0)).looking_at(w + Vector3(0, -0.06, 0))
		me.visible = false
		m.frame(1.2)
	elif m.screen == "lunapark" and m.world.park.ride != "":
		# Lunaparkta bindiğin alet neredeyse kamera da oradadır.
		me.visible = false
		cam.near = 0.05
		cam.global_transform = m.world.park.eye()
		cam.fov = m.world.park.fov()
		return
	elif not otobus.is_empty() and otobus.car:
		var o: Otobus = otobus.car
		var d := Vector3(cos(cyaw) * cos(cpitch - 0.2), -sin(cpitch - 0.2), -sin(cyaw) * cos(cpitch - 0.2))
		me.visible = false
		cam.near = 0.05
		cam.fov = 66.0
		var goz: Vector3 = Otobus.KOLTUK[Otobus.BENIM] + Vector3(0.12, 1.18, 0)
		cam.global_transform = o.chassis.global_transform * Transform3D(Basis.IDENTITY, goz).looking_at(goz + d)
		return
	elif m.screen == "atolye":
		# Atölyenin içi: lift, arabalar ve çalışan ustalar karşıda.
		var a := Tamir.inside()
		to = Transform3D(Basis.IDENTITY, a + Vector3(0.9, 1.75, 7.2)).looking_at(a + Vector3(0.6, 1.5, -1.0))
		me.visible = false
		m.frame(7.6)
	else:
		var h := pos + Vector3(0, 1.6, 0)
		var back := Vector3(-sin(cyaw) * cos(cpitch), sin(cpitch), -cos(cyaw) * cos(cpitch))
		var far := 0.6
		var off := back.cross(Vector3.UP).normalized() * -0.6
		if m.world.blocked(h + off + back * 0.6, 0.45):
			off = Vector3.ZERO
		while far < 4.7:
			# Kamera omuzun yanında durur: o yan da duvara girmesin.
			var p := h + back * (far + 0.2)
			if ((m.world.blocked(p, 0.15) or m.world.blocked(p + off + back * 0.3, 0.45)) and p.y < 7) or p.y < m.world.ground(p) + 0.2:
				break
			far += 0.2
		to = Transform3D(Basis.IDENTITY, h + back * far + off).looking_at(h + Vector3(0, 0.05, 0) - back * 2)
		if m.sheet.visible:
			m.frame(3.4)
	var k := minf(1, dt * (14 if peek.is_empty() and m.screen == "walk" and not has_meta("ease") else 6))
	if has_meta("ease"):
		set_meta("ease", get_meta("ease") - dt)
		if get_meta("ease") <= 0:
			remove_meta("ease")
	cam.global_transform = cam.global_transform.interpolate_with(to, k) if cam.global_position.distance_to(to.origin) < 25 else to
	cam.fov = lerpf(cam.fov, 54.0 if m.screen != "haggle" else 48.0, minf(1, dt * 5))

## Yakındaki şeye göre düğme.
func _context() -> void:
	if m.screen != "walk":
		return
	near = city().nearest(pos, 3.0)
	act_do = Callable()
	var t := ""
	var hat := city().durak.binilir(pos) if otobus.is_empty() else {}
	if not otobus.is_empty():
		near = {}
		act.text = "İn: %s" % otobus.durakta.ad if otobus.has("durakta") else "Sonraki durak: %s" % otobus.sonraki.ad if not otobus.get("sonraki", {}).is_empty() else "Otobüs yolda"
		act.visible = true
		if otobus.has("durakta"):
			act_do = in_
		return
	if not near.is_empty() and near.man and near.man.position.distance_to(pos) < 2.4:
		t = "Satıcıyla konuş"
		act_do = func(): start_talk(near)
	elif not near.is_empty() and near.mine and not near.has("bay") and not Zincir.job(near.car, near.c, pos).is_empty():
		var q: Dictionary = near
		var j := Zincir.job(q.car, q.c, pos)
		t = ("Zincir tak: %s" if j[1] else "Zinciri sök: %s") % Zincir.side_name(q.c, j[0])
		act_do = func():
			work = Zincir.new()
			m.go("zincir")
			work.open(m, q, j[0], j[1])
	elif not near.is_empty() and near.mine and Yuva.can_adorn(near.c) and city().nearest(pos, 2.2) == near:
		t = "Gelin arabası yap"
		act_do = m.yuva.ask_adorn.bind(near)
	elif not near.is_empty() and near.mine and city().nearest(pos, 1.6) == near:
		t = "Arabaya bin" if not Tamir.working(near.c) else "Tamirde: %s" % Tamir.when(near.c.tamir.ready)
		var c: Dictionary = near.c
		act_do = func(): ride_from(c)
	elif not Zirve.near(pos).is_empty():
		var h := Zirve.near(pos)
		t = Zirve.label(h)
		act_do = func(): Zirve.talk(m, h)
	elif not hat.is_empty():
		t = "Otobüse bin: %s" % Data.money(Durak.BILET)
		act_do = bin_.bind(hat)
	elif pos.distance_to(at_garage()) < 3.5:
		t = "Garaja gir"
		act_do = func(): m.go("room")
	elif pos.distance_to(YuvaSokak.door("dugun")) < 3.6 and (Aile.planned() or Bonds.love().engaged):
		t = "Düğününe gir" if Aile.dressed() else "Düğün salonu"
		act_do = m.yuva.hall_door
	elif pos.distance_to(YuvaSokak.door("ev")) < 3.0 and Bonds.love().engaged:
		t = "Eve gir" if Aile.married() else "Sahildeki ev"
		act_do = m.yuva.home_door
	elif Aile.married() and Aile.data().bread == "istedi" and pos.distance_to(SHOP) < 4.0:
		t = "2 ekmek al: %s" % Data.money(Aile.BREAD)
		act_do = func():
			if Aile.buy_bread():
				m.play("cash")
				m.toast("Sıcacık iki ekmek aldın. Akşama eve götür.", 3)
			else:
				m.toast("Paran yetmiyor.")
	elif _place_near() != "":
		var id := _place_near()
		t = Game.name_of(id) + ("" if id == "race" or Game.open(id) and Game.unlocked(id) else ": kapalı")
		act_do = _visit_place.bind(id)
	elif not m.world.yard.near(pos).is_empty():
		var q: Dictionary = m.world.yard.near(pos)
		t = ("%s: satılık" if q.whole else "%s: bak") % Data.MODELS[q.w.model].name
		act_do = func(): m.places.look_wreck(q)
	elif m.world.park.near(pos) != "":
		var id: String = m.world.park.near(pos)
		t = "%s: %s" % [Lunapark.NAME[id], Data.money(Lunapark.PRICE[id])] if Lunapark.open() else "Lunapark 12:00'de açılır"
		act_do = func(): m.world.park.talk(m, id)
	elif Dag.here(pos) and _hill() != "":
		t = _hill()
		act_do = _hill_do
	elif Cami.tap_near(pos):
		t = "Abdestin var" if Game.washed() else "Abdest al"
		act_do = Callable(m, "toast").bind("Abdestin var, cami kapısı karşıda.") if Game.washed() else m.cami.wash
	elif m.social.near(pos) != "":
		t = "%s sohbet et" % Soz.ek(Social.title(), "le")
		act_do = m.social.date.bind(m.social.near(pos))
	elif not Game.s.lots.is_empty() and Game.open("depot") and pos.distance_to(m.world.town_pos(World.DEPOT.x, World.DEPOT.y)) < 15:
		t = "Mezata gir"
		act_do = func():
			m.lot_i = 0
			m.go("depot")
	elif Bonds.with_me():
		t = "%s konuş" % Soz.ek(Social.title(), "le")
		act_do = m.social.menu
	for q in city().stands.values():
		if q.man:
			q.man.look_at_me = me if q.pos.distance_to(pos) < 9 else null
	act.text = t
	act.visible = t != ""

## Benzinliğin yanındaki marketin kapısı.
const SHOP := Vector3(-28, 0, 30.2)
var work: Zincir # tekerin başındaki iş

## Dağda yanında durduğun: Dede, zincirci ya da yolda kalan.
func _hill_at() -> Array:
	if pos.distance_to(Zincir.shop()) < 4.2:
		return ["zincirci", {}]
	if Yayla.car().is_empty() and pos.distance_to(Yayla.spot().pos) < 3.6:
		return ["dede", {}]
	for q in Yayla.stuck():
		if pos.distance_to(q.pos) < 4.2:
			return ["kalan", q]
	return []

func _hill() -> String:
	var h := _hill_at()
	return "" if h.is_empty() else {"zincirci": "Zincirciyle konuş", "dede": "%s'yle konuş" % Yayla.DEDE, "kalan": "Yardım et"}[h[0]]

func _hill_do() -> void:
	var h := _hill_at()
	if h.is_empty():
		return
	match h[0]:
		"dede":
			var l: Array = Yayla.LINES["satti" if int(Yayla.data().day) == int(Game.s.day) and Yayla.snowy() else "yok"]
			var t: String = l[int(Game.s.day) % l.size()]
			Konus.say(t, "y6", m.screen)
			m.ask(Yayla.DEDE, t, ([["Örtülü arabayı sor", func():
				Konus.say(Yayla.LINES.ortu[0], "y6", m.screen)
				m.ask(Yayla.DEDE, Yayla.LINES.ortu[0] + "\n\n" + Yayla.trust_note(), [["Anladım dede", Callable()]])]] if not Yayla.owns("yaban") else []) + [["Zincir işini sor", func():
				Konus.say(Yayla.LINES.usta[0], "y6", m.screen)
				m.ask(Yayla.DEDE, Yayla.LINES.usta[0], [["Sağ ol dede", Callable()]])], ["Kolay gelsin", Callable()]])
		"zincirci":
			Konus.say(Zincir.SAY[0], "y10", m.screen)
			var own := Yayla.data().zincir as Array
			var b := []
			for i in 2:
				b.append(["%s teker: %s" % [["Küçük", "Büyük"][i], Data.money(Zincir.PRICE[i])], _chain.bind(i)])
			m.ask("Zincirci", Zincir.SAY[0] + "\n\n" + "\n".join(_sizes()) + ("" if own.is_empty() else "\n\nBagajında %d takım zincir var." % own.size()), b + [["Kalsın", Callable()]])
		"kalan":
			var q: Dictionary = h[1]
			var no := Yayla.tow_block(q.pos)
			var t: String = Yayla.STUCK[int(q.i) % 2]
			Konus.say(t, q.look, m.screen)
			m.ask("Yolda kalmış", t + ("\n\n" + no if no != "" else ""), ([["Halatı bağla, çek", func():
				Yayla.rescue(q.i)
				m.play("cash")
				Konus.say(Yayla.THANKS, q.look, m.screen)
				m.toast("“%s” Sana %s verdi." % [Yayla.THANKS, Data.money(Yayla.pay())] + ("" if Yayla.owns("yaban") or int(Yayla.data().helped) > Yayla.TRUST else "\nHasan Dede bunu duyar: %d / %d" % [Yayla.data().helped, Yayla.TRUST]), 5)
				city().sync()]] if no == "" else []) + [["Şimdi olmaz" if no == "" else "Tamam", Callable()]])

## Arabaların hangi boy zincir ister?
func _sizes() -> Array:
	var out := []
	for c in Game.s.garage:
		if c.has("out") and out.size() < 3:
			out.append("%s: %s teker, %s" % [Data.MODELS[c.model].name, ["küçük", "büyük"][Zincir.big(c)], Zincir.side_name(c, Zincir.driven(c)[0]).get_slice(" ", 0) + " tekerlere takılır"])
	return out

func _chain(i: int) -> void:
	if not Zincir.buy(i):
		m.toast("Paran yetmiyor.")
		return
	m.play("cash")
	Konus.say(Zincir.SAY[1], "y10", m.screen)
	m.toast("Zincir bagajda. Arabanın çekişli tekerinin yanına git, elinle tak.", 4)

func _place_near() -> String:
	for id in ["parts", "bank", "mechanic", "expert", "scrap", "race", "gallery", "cami", "kilise", "kafe", "kuafor"]:
		if pos.distance_to(place_at(id) if id != "scrap" else Hurda.door()) < {"race": 6.0, "gallery": 5.0}.get(id, 3.4):
			return id
	return ""

func _hud(dt: float) -> void:
	var vs: Vector2 = m.ui.size
	act.size = Vector2(420, 110)
	act.position = Vector2(vs.x - m.edge - 440, vs.y - 290)
	tel.size = Vector2(260, 110)
	tel.position = Vector2(vs.x - m.edge - 280, vs.y - 150)
	draw_map(pos, face, dt)
	draw_panel()
	# Etiketler yalnızca uzanabileceğin kadar yakındakiler için çıkar: arabanın etrafında dolaşman gerekir.
	var yard: Array = m.world.yard.things.filter(func(q): return q.car and q.pos.distance_to(pos) < 9.5) if Hurda.inside(pos) else []
	var key := "%d %s %s" % [near.c.id if not near.is_empty() and near.car else -1, goal_name, str(yard.map(func(q): return q.w.id))]
	if key != sig:
		sig = key
		m.pin_clear()
		if not near.is_empty() and near.car and not near.mine:
			for sp in near.car.spots:
				if sp in Data.SPOTS and not sp in near.c.checked:
					m._pin(Data.SPOTS[sp].name + ("\n1 kutu" if sp != "vin" else "\nbedava"), near.car.to_global(near.car.spots[sp]), m.YELLOW, func(): look(sp))
					m.pins.get_child(-1).set_meta("reach", 3.0)
		for q in yard:
			m._pin(("%s\nkomple satılık" if q.whole else "%s") % Data.MODELS[q.w.model].name, q.car.position + Vector3(0, q.car.top + 0.35, 0), m.YELLOW if q.whole else Color("e6d9b8"), func(): m.places.look_wreck(q))
			m.pins.get_child(-1).set_meta("reach", 9.5)
		if goal != null:
			m._pin(goal_name, goal + Vector3(0, 3.2, 0), Color("2f6fd0"), Callable())
			m.pins.get_child(-1).set_meta("edge", true)
	if goal != null and pos.distance_to(goal) < 7:
		m.toast("Geldin: " + goal_name)
		set_goal(null)
	m.story_stop(pos)
	m.job_stop(pos)

func draw_map(at: Vector3, f: float, dt: float) -> void:
	map.visible = true
	map.world = m.world
	map.position = Vector2(m.ui.size.x - m.edge - 240, 18)
	map.me = at
	map.face = f
	route_t -= dt
	if goal != null and route_t <= 0:
		route_t = 1.0
		route = m.world.route(at, goal)
	map.route = route if goal != null else []
	# Harita saniyede 20 kere tazelenir; göz fark etmez.
	map_t -= dt
	if map_t <= 0:
		map_t = 0.05
		map.marks = [[at_garage(), Color("e8694f"), "garaj"]]
		for id in ["parts", "bank", "mechanic", "expert", "scrap", "gallery", "cami", "kilise", "kafe", "kuafor"]:
			if Game.unlocked(id):
				map.marks.append([place_at(id), Color("5fa9dc") if Game.open(id) else Color("8b8f8c"), Harita.ICONS[id]])
		if Aile.planned():
			map.marks.append([YuvaSokak.door("dugun"), Color("d23a7a"), "dugun"])
		if Aile.married():
			map.marks.append([YuvaSokak.door("ev"), Color("e8694f"), "yuva"])
		if Aile.data().bread == "istedi":
			map.marks.append([SHOP, Color("d23a7a"), "market"])
		for q in city().stands.values():
			if q.mine or q.c.get("loc", false):
				map.marks.append([q.pos, Color("3f8f5c") if q.mine else Color("f5b81c"), "araba" if q.mine else "ilan"])
		map.marks.append([World.new_pos(World.STATION.x, World.STATION.y - 0.5), Color("5fa9dc"), "istasyon"])
		var job := Gorev.now()
		if job.has("pos"):
			map.marks.append([job.pos, Color("d23a7a"), job.icon])
		var day := Gunluk.stop()
		if not day.is_empty():
			map.marks.append([day.pos, Color("d23a7a"), "gorev"])
		map.queue_redraw()

var map_t := 0.0

## Soldaki bulgular listesi. Pazarlıkta dokunulan bulgu satıcının yüzüne söylenir.
func draw_panel() -> void:
	var q: Dictionary = talk if m.screen == "haggle" else near
	var on: bool = m.screen in ["walk", "haggle"] and not q.is_empty() and not q.mine and q.car != null and peek.is_empty()
	panel.visible = on
	if not on:
		set_meta("ps", "")
		return
	var c: Dictionary = q.c
	var key := "%s %d %s %s %d" % [m.screen, c.id, str(c.known), str(c.argued), c.patience * 10 + c.get("gonul", []).size()]
	panel.position = Vector2(m.edge, m.hud.size.y + 34 + (m.guide.tall() if m.screen == "haggle" else 0.0))
	panel.size = Vector2(430, 0)
	if get_meta("ps", "") == key:
		return
	set_meta("ps", key)
	for n in list.get_children():
		list.remove_child(n)
		n.queue_free()
	list.add_child(m.label("BULGULAR", 34, m.YELLOW, true))
	if q.has("alone"):
		list.add_child(m.label("Züleyha Sare'nin müşterisinin arabası. Fiyatı kafede konuşulur.", 26, Color("c9d2d0")))
	elif m.screen == "walk":
		_patience(c)
	else:
		list.add_child(m.label("Dokun, yüzüne söyle", 26, Color("c9d2d0")))
	if c.known.is_empty():
		list.add_child(m.label("Henüz bir şey bulmadın", 28, m.CREAM))
	for d in c.known:
		var t: String = Data.DEFECTS[d].name
		if m.screen == "haggle":
			var b: Button = m.button(("✓ " if d in c.argued else "") + t, func(): say(d), Color("8a867a") if d in c.argued else m.RED, not d in c.argued)
			b.custom_minimum_size.y = 68
			b.add_theme_font_size_override("font_size", 27)
			for st in ["normal", "hover", "pressed", "disabled"]:
				b.add_theme_stylebox_override(st, m.style(Color("6b6a60") if d in c.argued else m.RED, 16, 8))
			if d in c.argued:
				b.add_theme_color_override("font_disabled_color", Color(m.CREAM, 0.7))
			list.add_child(b)
		else:
			list.add_child(m.label("• " + t, 29, Color("ff9d8a")))

## Satıcının yüzü ve sabır kutuları: her bakış bir kutu yer. Çay ve güzel söz birer kutu geri verir.
func _patience(c: Dictionary) -> void:
	var y := Satici.Yuz.new()
	y.left = c.patience
	y.full = maxi(c.patience, int(c.get("sabir", Game.patience_max())))
	var boxes := HBoxContainer.new()
	boxes.add_theme_constant_override("separation", 6)
	for i in y.full:
		var b := Panel.new()
		b.custom_minimum_size = Vector2(36, 24)
		b.add_theme_stylebox_override("panel", m.style(Color("6fbf73") if i < c.patience else Color("4a5557"), 6, 0))
		boxes.add_child(b)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(m.label(Satici.face(c), 27, m.CREAM, true))
	v.add_child(boxes)
	y.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	list.add_child(m.row([y, v], 14))
	list.add_child(m.label("Her bakış 1 kutu, test sürüşü 2 kutu yer.", 23, Color("c9d2d0")))
	var used: Array = c.get("gonul", [])
	var bs := []
	for q in [["cay", "Çay ısmarla\n%s" % Data.money(Satici.TEA)], ["soz", "Güzel söz\nsöyle"]]:
		if not q[0] in used:
			var b: Button = m.button(q[1], _sweeten.bind(c, q[0]), m.PETROL)
			b.add_theme_font_size_override("font_size", 25)
			b.custom_minimum_size.y = 76
			bs.append(b)
	if not bs.is_empty():
		list.add_child(m.row(bs, 8))

func _sweeten(c: Dictionary, how: String) -> void:
	var p: int = c.patience
	var t := Satici.sweeten(c, how)
	if t == "":
		m.toast("Paran yetmiyor.")
		return
	m.play("good" if c.patience > p else "bad")
	m.toast("“%s”" % t, 3)

## Etikete dokunup o noktayı yakından inceler.
func look(sp: String) -> void:
	var q := near
	if q.is_empty() or q.car == null or not peek.is_empty():
		return
	if sp != "vin" and q.c.patience <= 0:
		m.toast("“Yeter gari, alacaksan al!” Satıcı artık baktırmıyor." + ("" if q.c.get("gonul", []).size() > 1 else " Bir çay ısmarlasan belki yumuşar."))
		return
	peek = {"t": 1.7, "at": q.car.to_global(q.car.spots[sp])}
	m.car_node = q.car
	m.cur = q.c
	var was: int = q.c.patience
	m.check_spot(sp)
	sig = ""
	var t := Satici.grumble(q.c) if q.c.patience < was else ""
	if t != "":
		get_tree().create_timer(2.2).timeout.connect(func():
			if m.screen == "walk":
				m.toast("“%s”" % t, 2.6))

# --- Satıcıyla konuşma ---
func start_talk(q: Dictionary) -> void:
	talk = q
	q.man.talking = 0.0
	m.cur = q.c
	m.car_node = q.car
	m.offer_val = 0
	var d: Vector3 = pos - q.man.position
	q.man.rotation.y = atan2(d.x, d.z)
	line = Satici.line(q.c) if q.c.argued.is_empty() and q.c.counter == 0 else "Hee, ne diyorsun?"
	_speak()
	m.go("haggle")

## Satıcı son sözünü sesli söyler; ağzı söz bitene kadar oynar.
func _speak() -> void:
	if talk.is_empty() or talk.man == null:
		return
	var secs := Konus.say(line, Satici.look(talk.c), "haggle")
	var tw := create_tween()
	tw.tween_property(talk.man, "talking", 1.0, 0.25)
	tw.tween_interval(secs)
	tw.tween_property(talk.man, "talking", 0.0, 0.4)

func say(d: String) -> void:
	var r := Game.argue(m.cur, d)
	if r.is_empty():
		return
	line = r.text
	m.offer_val = mini(m.offer_val, m.cur.counter)
	m.play("good" if r.cut > 0 else "bad")
	_speak()
	m.draw_screen()
	if r.cut > 0:
		m.toast("Fiyat %s düştü" % Data.money(r.cut))

func leave_talk() -> void:
	if not talk.is_empty() and talk.man:
		talk.man.talking = 0.0
	talk = {}
	enter()

func draw_talk() -> void:
	var c: Dictionary = m.cur
	var target: int = c.counter if c.counter > 0 else c.ask
	if m.offer_val == 0:
		m.offer_val = int(round(target * 0.88 / 1000.0) * 1000)
	m.offer_val = mini(m.offer_val, target)
	var mood: String = ["", "Son sözü yakın", "Biraz gerildi", "Keyfi yerinde"][clampi(c.mood, 0, 3)]
	m.body.add_child(m.row([m.label(Satici.who(c), 40, m.INK, true), m._right(m.label(mood, 30, m.MUTED))]))
	m.body.add_child(m.card([m.label("“%s”" % line, 34)], Color.WHITE))
	m.body.add_child(m.row([m.label("İstediği", 32, m.MUTED), m._right(m.label(Data.money(target), 44, m.RED, true))]))
	var v: Label = m.label(Data.money(m.offer_val), 62, m.INK, true)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sl := HSlider.new()
	sl.min_value = roundf(target * 0.5 / 1000) * 1000
	sl.max_value = target
	sl.step = 1000
	sl.value = m.offer_val
	m._slider(sl)
	sl.value_changed.connect(func(x):
		m.offer_val = int(x)
		v.text = Data.money(x))
	m.body.add_child(v)
	m.body.add_child(m.row([m._small("-5.000", func(): sl.value -= 5000), sl, m._small("+5.000", func(): sl.value += 5000)]))
	m.body.add_child(m.phone.ask_price(c))
	var more := []
	if Game.can_test(c):
		more.append(m.button("Test sürüşü (2 kutu)", func():
			if Game.start_test(c):
				ride_from(c, "test"), m.PETROL))
	if not c.get("expert", false) and Game.unlocked("expert"):
		more.append(m.button("Ekspertize götür: %s" % Data.money(Game.expert_cost(c)), func():
			if not Game.open("expert"):
				m.toast("Ekspertiz kapalı. %s." % Game.hours("expert"), 3)
				return
			var no := Satici.dodge(c)
			if no != "":
				line = no
				_speak()
				m.play("bad")
				m.draw_screen()
			elif Game.expertise(c):
				m.places.show_report(c, func(): m.go("haggle"))
			else:
				m.toast("Paran yetmiyor."), Color("e6d9b8")))
	if c.get("vin_known", false):
		more.append(m.button("Şasi sorgula", func(): m.phone.open_vin(c), Color("e6d9b8")))
	for b in more:
		b.add_theme_font_size_override("font_size", 28)
		b.custom_minimum_size.y = 92
	if not more.is_empty():
		m.body.add_child(m.row(more, 10))
	m.foot.add_child(m.button("Ayrıl", leave_talk, m.PETROL))
	m.foot.add_child(m.button("Teklif ver", m.make_offer, m.RED))
	m.tip("haggle", "Necati Usta", "Soldaki bulgulara dokun, adamın yüzüne söyle. “Abi bunun balatası bitmiş” dedikçe fiyat iner.\n\nAma çok düşük teklif verirsen küser gider, arabayı kaçırırsın.")

# --- Arabaya binme ve inme ---
func ride_from(c: Dictionary, why := "free") -> void:
	if Tamir.working(c):
		m.toast("Araba tamirde. %s hazır olacak." % m.places._cap(Tamir.when(c.tamir.ready)), 3)
		return
	if Tamir.ready(c):
		m._from_usta(c)
	if m.refuse(c, why):
		return
	var q: Dictionary = city().stands.get(int(c.id), {})
	var at := [pos.x, pos.z, 0.0]
	if not q.is_empty():
		at = [q.pos.x, q.pos.z, q.angle]
		var n := city().take(int(c.id))
		m.adopt(n, c)
	talk = {}
	c.erase("out")
	m.enter_car(func(): m.start_drive(c, at, why))

## Arabadan iner, araba olduğu yerde kalır.
func get_out() -> void:
	var c: Dictionary = m.cur
	var d: CarPhysics = m.drive
	# Garajın içinde inince araba yerinde kalır; kapanan kepengin dibinde kilitli kalmasın.
	var g := Vector3(d.pos.x, 0, d.pos.y) - Salon.AT
	if absf(d.pos.x) < 7.5 and g.z < Salon.FRONT + 1.0 and g.z > -15.0 and m.trip != "test":
		m.play("door_close")
		c.erase("gal")
		Game.commit()
		m.go("garage", c)
		return
	c["out"] = [d.pos.x, d.pos.y, d.angle]
	c.erase("gal")
	var n: Car = m.car_node
	var p := Vector3(d.pos.x, 0, d.pos.y)
	var spot := p
	for off in [Vector3(0.2, 0, -1.6), Vector3(0.2, 0, 1.6), Vector3(-3.4, 0, 0), Vector3(3.4, 0, 0)]:
		spot = p + off.rotated(Vector3.UP, d.angle)
		if free_at(spot) and m.world.inside(spot) and clear_way(p, spot):
			break
		spot = Vector3.INF
	if spot == Vector3.INF:
		spot = landing(p, 2.0)
	m.play("door_close")
	city().give(c, n, p, d.angle, true)
	m.car_node = null
	Game.commit()
	enter(spot, d.angle + PI / 2)

## Arabayı galeride boş bir yere koyar. Yer yoksa söyler.
func show_off(c: Dictionary, here := true) -> bool:
	var i := Game.free_stand()
	if i < 0:
		m.toast("Galeride boş yer yok.")
		return false
	var q := World.stand(i)
	c["out"] = [q[0].x, q[0].z, q[1]]
	c["gal"] = i
	c.erase("bay")
	c["ping"] = Game.now() + 30
	if here:
		m.car_node.queue_free()
		m.car_node = null
		m.car_id = -1
		enter(q[0] + Vector3(2.2, 0, -3.4), PI)
	Game.commit()
	m.play("good")
	return true

## Oyuncunun şehirdeki yeri; içerideyse garajın kapısı.
func here() -> Vector3:
	return pos if m.where == "out" and pos != Vector3.ZERO else Harita.home_pos()

func taxi(p: Vector3, name_: String) -> void:
	var way := Game.far_of(here(), p)
	Game.s.cash -= Game.taxi_cost(way)
	Game._log("yol")
	Game.commit()
	m.play("cash")
	Game.tick(Game.ride_min(way))
	set_goal(null)
	m.set_world("town")
	var q := landing(p, 4.5)
	enter(q, atan2(p.x - q.x, p.z - q.z))
	m.toast("Taksi %d dakikada bıraktı: %s" % [Game.ride_min(way), name_])

## Ayak basılacak en yakın boş yer. Kaldırım asfalttan, hedefle arasında duvar olmayan yer de duvarın ardından önce gelir.
func landing(p: Vector3, near := 0.0) -> Vector3:
	var best := p
	var low := INF
	var r := near
	while r < 90.0 and r < low:
		var n := maxi(1, int(r * 4.0))
		for i in n:
			var q := p + Vector3(cos(i * TAU / n), 0, sin(i * TAU / n)) * r
			if not m.world.inside(q) or m.world.blocked(q, 0.4) or m.world.blocked(q, 0.3) or not city().thing_at(q, 0.5).is_empty():
				continue
			var cost := r + (0.0 if m.world._val(q) != 0 else 3.0) + (0.0 if clear_way(p, q) else 20.0)
			if cost < low:
				low = cost
				best = q
		r += 0.7
	return best

## İki nokta arasında bina duvarı yok mu? Başlangıç duvarın içindeyse (dükkân kapısı) çıktığı yerden sayılır.
func clear_way(a: Vector3, b: Vector3) -> bool:
	var n := maxi(1, int(a.distance_to(b) / 0.2))
	var out := false
	for i in n + 1:
		var wall: bool = m.world.wall_at(a.lerp(b, float(i) / n))
		if out and wall:
			return false
		out = out or not wall
	return out
