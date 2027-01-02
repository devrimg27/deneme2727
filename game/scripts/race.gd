class_name Race
extends Node
## Gece yarışı: 402 metre, elle vites. Gazı tut, yeşilde fırla, ibre yeşile gelince vitese bas.

const GO := 3.0
const SWEET := [5450.0, 6250.0]

var m: Node
var c := {}
var kind := "fun"
var bet := 0
var rival := {}
var phase := "pick" # pick, offer, run, end
var t := 0.0
var acc := 0.0
var me: CarPhysics
var foe: CarPhysics
var foe_car: Car
var foe_voice: Voice
var foe_gas := 0.0
var gas := false
var fingers := {}
var revs := 900.0
var spin := 0.0
var my_time := 0.0
var foe_time := 0.0
var said := ""
var said_t := 0.0
var panel: Panel_
var crowd := []
var won := false
var got := 0
var lit := 0
var after := 0.0
## Yarışın kaydı: her Net.STEP saniyede kaç metre. Arkadaşa giden kod bundan yapılır.
var trace := []
var x0 := 0.0
var foe_x0 := 0.0

func lobby(car: Dictionary) -> void:
	c = car
	phase = "pick"
	rival = {}
	c.erase("out")
	m.go("race", c)

## Arkadaşının koduyla yarış: her gün, her saat, parasız. Rakip onun gerçek yarışının kaydı.
func friend(car: Dictionary, r: Dictionary) -> void:
	c = car
	kind = "dost"
	bet = 0
	rival = r
	phase = "offer"
	m.cur = c
	_stage()
	_line_up()
	_foe()
	m.go("race", c)

func _stage() -> void:
	if m.world_kind == "strip" and is_instance_valid(m.car_node) and m.car_node.has_meta("strip"):
		return
	m.set_world("strip")
	m.show_car(c)
	m.car_node.set_meta("strip", true)
	m.car_node.close_all()
	m.car_node.refresh(c)
	m._shadow(60)
	if panel == null:
		panel = Panel_.new()
		panel.r = self
		panel.set_anchors_preset(Control.PRESET_FULL_RECT)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.ui.add_child(panel)
		m.ui.move_child(panel, m.modal.get_index())
		foe_voice = Voice.new("Rakip")
		add_child(foe_voice)
	crowd = []
	for i in 8:
		var h := Human.new().build("y%d" % (i + 1))
		m.world.add_child(h)
		h.position = Vector3(-3.5 + (i / 2) * 3.4, 0.15, -7.6 if i % 2 else 7.6)
		h.rotation.y = (0.0 if i % 2 else PI) + (i % 3 - 1) * 0.4
		h.pose = ["bekle", ""][i % 3 % 2]
		crowd.append(h)
	_line_up()

func _line_up() -> void:
	me = CarPhysics.new().setup(c, m.car_node.base)
	me.manual = true
	x0 = -m.car_node.half
	me.pos = Vector2(x0, 2.1)
	revs = 900
	t = 0
	acc = 0
	spin = 0
	my_time = 0
	foe_time = 0
	after = 0
	lit = 0
	trace = []
	gas = false
	fingers = {}
	_put(m.car_node, me, 0.0)
	m.car_node.night_lights(true)

func _put(n: Car, p: CarPhysics, dt: float) -> void:
	n.position = Vector3(p.pos.x, 0, p.pos.y)
	n.rotation.y = p.angle
	n.pose(p, dt)

func _foe() -> void:
	if is_instance_valid(foe_car):
		foe_car.queue_free()
	foe_car = Car.new().build(rival.car)
	m.world.add_child(foe_car)
	foe_car.refresh(rival.car)
	Sofor.seat(foe_car, rival.car)
	foe = CarPhysics.new().setup(rival.car, foe_car.base)
	foe_x0 = -foe_car.half
	foe.pos = Vector2(foe_x0, -2.1)
	_put(foe_car, foe, 0)
	foe_car.night_lights(true)
	foe_voice.setup(rival.car)
	foe_voice.volume = -6

func draw() -> void:
	_stage()
	m.sheet.visible = phase != "run"
	panel.visible = phase == "run"
	match phase:
		"pick":
			_pick()
		"offer":
			_offer()
		"end":
			_result()

func _pick() -> void:
	m.places.head("Gece Yarışları", Data.money(Game.s.cash))
	var f := Game.figures(c)
	m.places.note("%s   %d beygir   0-100: %.1f sn" % [m.model_name(c), roundi(Game.power(c)), f[0]], m.MUTED)
	for k in Data.RACES:
		var q: Dictionary = Data.RACES[k]
		var no := Game.race_block(c, k)
		var b: Button = m.button("Yarış", _choose.bind(k), m.GREEN, no == "")
		m.body.add_child(m.card([m.row([m.phone._lines([m.label(q.name, 36, m.INK, true), m.label(q.about if no == "" else no, 28, m.MUTED if no == "" else m.RED)]), m._fit(b)])]))
	m.foot.add_child(m.button("Yoluna devam et", leave, m.PETROL))
	m.tip("race", "Necati Usta", "Gazı basılı tut, ibre yeşildeyken kalk. Giderken ibre yeşile gelince VİTES'e bas.\n\nOrijinal arabayla burada kimseyi geçemezsin evlat. Motor, turbo, egzoz, lastik... Önce arabayı hazırla.")

func _choose(k: String) -> void:
	kind = k
	bet = Game._round(Game.bet_max() * 0.4, 1000) if k == "bet" else 0
	if k == "bet" and Game.bet_max() < 1000:
		m.toast("Ortaya koyacak paran yok.")
		return
	rival = Game.make_rival(c, k)
	_line_up()
	_foe()
	phase = "offer"
	m.draw_screen()

func _offer() -> void:
	m.places.head(rival.who.name, "Arkadaş yarışı" if kind == "dost" else Data.RACES[kind].name, m.RED)
	m.places.note("“%s”" % rival.who.line)
	var a := Game.figures(c)
	var b := Game.figures(rival.car)
	m.body.add_child(m._gain("Sen", m._quick(a[0]), m._quick(a[0]), "%d beygir" % roundi(Game.power(c))))
	m.body.add_child(m._gain("Rakip", m._quick(b[0]), m._quick(b[0]), "%d beygir" % rival.hp))
	if kind == "bet":
		var l: Label = m.label("", 50, m.INK, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var sl := HSlider.new()
		sl.min_value = 1000
		sl.max_value = Game.bet_max()
		sl.step = 1000
		m._slider(sl)
		sl.value = bet
		l.text = "Bahis: " + Data.money(bet)
		sl.value_changed.connect(func(x):
			bet = int(x)
			l.text = "Bahis: " + Data.money(x))
		m.body.add_child(l)
		m.body.add_child(sl)
	elif kind == "pink":
		m.places.note("Kazanırsan %s senin olur. Kaybedersen %s gider!" % [Data.MODELS[rival.car.model].name, Data.MODELS[c.model].name], m.RED)
	m.foot.add_child(m.button("Vazgeç", func():
		foe_car.queue_free()
		foe_voice.stop()
		if kind == "dost":
			leave()
			return
		phase = "pick"
		m.draw_screen(), m.PETROL))
	m.foot.add_child(m.button("Çizgiye geç", _start, m.GREEN))

func _start() -> void:
	phase = "run"
	_line_up()
	m.voice.setup(c)
	_say("Gazı basılı tut", 2.0)
	m.draw_screen()

func _say(x: String, secs := 1.1) -> void:
	said = x
	said_t = secs

## Sol taraf gaz, sağ taraf vites. İki parmak aynı anda çalışır.
func _input(e: InputEvent) -> void:
	if m == null or m.screen != "race" or phase != "run" or m.modal.visible:
		return
	if e is InputEventScreenTouch:
		var left: bool = e.position.x < m.ui.size.x * 0.5
		if e.pressed and e.position.y > m.ui.size.y * 0.3:
			fingers[e.index] = left
			if not left:
				shift()
		elif not e.pressed:
			fingers.erase(e.index)
		gas = true in fingers.values()

func shift() -> void:
	if t < GO or my_time > 0 or me.shift > 0 or me.gear >= 4:
		return
	if me.gear >= me.cap:
		me.no_gear()
		m.play("disli")
		_say("GEÇMİYOR!")
		return
	var r := me.rpm
	me.gear += 1
	m.play("clunk")
	if r >= SWEET[0] and r <= SWEET[1]:
		me.shift = 0.22
		_say("MÜKEMMEL!")
		m.voice.pop()
	elif r < SWEET[0]:
		me.shift = 0.36
		_say("Erken attın")
	else:
		me.shift = 0.34
		_say("Geç kaldın")

func _launch() -> void:
	if not gas:
		_say("Gaza bas!")
	elif revs > 5000:
		spin = 0.9
		_say("Patinaj!")
	elif revs > 3400:
		me.vx = 0.8
		_say("SÜPER KALKIŞ!")
	else:
		spin = 0.35
		_say("Ağır kalkış")

## Yarışın hesabı; ekrana ve sese dokunmaz, testler de bunu çalıştırır.
func sim(dt: float) -> void:
	var was := t
	t += dt
	if t < GO:
		# Çizgide devir gazla yükselir, sınıra dayanınca seker.
		revs = move_toward(revs, 5900.0 if gas else 900.0, dt * (2900.0 if gas else 4200.0))
		me.rpm = revs
		return
	if was < GO:
		_launch()
	spin = maxf(0, spin - dt)
	acc += dt
	while acc > 1.0 / 60:
		acc -= 1.0 / 60
		var done := my_time > 0
		me.manual = not done
		me.step(1.0 / 60, 0.0 if done or not gas else (0.45 if spin > 0 else 1.0), 0.75 if done else 0.0, 0)
		if me.pos.x > Game.RACE_M and not done:
			my_time = t - GO
		if not done and t - GO >= (trace.size() + 1) * Net.STEP:
			trace.append(me.pos.x - x0)
		var foe_done := foe_time > 0
		if rival.has("trace") and not foe_done:
			_ghost()
			continue
		foe_gas = float(t - GO > rival.react and not foe_done)
		foe.step(1.0 / 60, foe_gas, 0.75 if foe_done else 0.0, 0)
		if foe.pos.x > Game.RACE_M and not foe_done:
			foe_time = t - GO

## Arkadaşın kaydı aynen oynar.
func _ghost() -> void:
	var p: Array = rival.trace
	var k := (t - GO) / Net.STEP
	var i := mini(int(k), p.size() - 2)
	var x: float = lerpf(p[i], p[i + 1], minf(k - i, 1.0)) + foe_x0
	foe.vx = (p[i + 1] - p[i]) / Net.STEP
	foe.pos.x = x
	foe.rpm = 2200.0 + fposmod(foe.vx * 95.0, 3900.0)
	foe_gas = 1.0
	if t - GO >= rival.time:
		foe_time = rival.time

func step(dt: float) -> void:
	for h in crowd:
		h.tick(dt, 6.0 if phase != "run" or me.pos.x < 25 else 60.0, me.pos.x < 25)
	var n: Car = m.car_node
	if not is_instance_valid(n) or me == null:
		return
	if phase == "run" and not m.modal.visible:
		var was := t
		sim(dt)
		for i in 3:
			if was < 0.6 + i * 0.8 and t >= 0.6 + i * 0.8:
				lit = i + 1
				m.play("click")
		if was < GO and t >= GO:
			lit = 4
			m.play("korna")
		_put(n, me, dt)
		_put(foe_car, foe, dt)
		n.lights(my_time > 0, false)
		foe_car.lights(foe_time > 0, false)
		m.voice.update(me.rpm, float(gas and my_time <= 0), true, false, dt)
		foe_voice.volume = -5.0 - clampf(absf(foe.pos.x - me.pos.x) / 3.0, 0, 26)
		foe_voice.update(foe.rpm if t >= GO else 2600.0 + sin(t * 5) * 1300, foe_gas if t >= GO else 0.5, true, false, dt)
		m._level(m.screech, 0.7 if spin > 0.05 and t > GO and gas else 0.0)
		said_t -= dt
		if my_time > 0 and foe_time <= 0 or foe_time > 0 and my_time <= 0 or my_time > 0:
			after += dt
		if after > (2.6 if my_time > 0 and foe_time > 0 else 7.0):
			_finish()
		panel.queue_redraw()
	var x := me.pos.x
	m.world.get_node("follow").position = Vector3(x - 2, 5.0, 0)
	var cam: Camera3D = m.cam
	cam.near = 0.05
	if phase == "run":
		m.frame(0)
		cam.fov = lerpf(48, 62, clampf(me.kmh() / 220.0, 0, 1))
		cam.position = Vector3(x - 10.2, 3.3, 0.3)
		cam.look_at(Vector3(x + 7, -0.6, 0.2))
	else:
		var wide := is_instance_valid(foe_car) and foe_car.is_inside_tree()
		cam.fov = 48
		cam.position = Vector3(x + (10.2 if wide else 6.4), 2.3, 0.0 if wide else 5.4)
		cam.look_at(Vector3(x - 0.5, -2.0 if wide else -1.0, 0.0 if wide else 2.4))
		m.frame(9.0 if wide else 6.0)
		m.voice.update(950, 0, phase != "end", false, dt)

func _finish() -> void:
	m.voice.stop()
	foe_voice.stop()
	m.screech.stop()
	won = my_time > 0 and (foe_time <= 0 or my_time < foe_time)
	got = Game.finish_race(c, rival, kind, bet, won)
	Game.tick(20)
	phase = "end"
	m.play("cash" if won else "bad")
	m.draw_screen()

func _result() -> void:
	m.places.head("KAZANDIN!" if won else "Kaybettin", "", m.GREEN)
	m.places._pair("Senin zamanın", "%.2f sn" % my_time if my_time > 0 else "bitiremedin")
	m.places._pair(rival.who.name, "%.2f sn" % foe_time if foe_time > 0 else "bitiremedi")
	if kind == "pink":
		m.places.note("%s artık senin, garajında!" % m.model_name(rival.car) if won else "%s gitti. Ruhsatı %s aldı." % [m.model_name(c), rival.who.name], m.GREEN if won else m.RED, 36)
	elif got != 0:
		m.places._pair("Kazancın" if got > 0 else "Kaybın", Data.money(absi(got)), m.GREEN if got > 0 else m.RED)
	if not won:
		m.places.note("Arabayı güçlendir, vitesi tam yeşilde at. Bir dahakine!")
	if my_time > 0:
		m.body.add_child(m.button("Arkadaşına meydan oku", _dare, m.YELLOW))
	if kind == "dost":
		m.foot.add_child(m.button("Telefona dön", leave, m.PETROL))
		m.foot.add_child(m.button("Bir daha", func():
			foe_car.queue_free()
			friend(c, rival), m.GREEN))
		return
	m.foot.add_child(m.button("Eve dön" if not c in Game.s.garage else "Yola dön", leave, m.PETROL))
	if c in Game.s.garage:
		m.foot.add_child(m.button("Bir yarış daha", func():
			foe_car.queue_free()
			phase = "pick"
			_line_up()
			m.draw_screen(), m.GREEN))

## Yarışın kaydını kod olarak panoya koyar.
func _dare() -> void:
	Net.link.send(Net.challenge(c, my_time, trace), "Hurdadan Zirveye oyununda 402 metreyi %s saniyede geçtim! Geçebilir misin? Bu mesajın tamamını kopyala, oyunda telefondan Yarışlar > Arkadaş yarışı'na gir." % ("%.2f" % my_time).replace(".", ","))
	m.ask("Kod hazır", "Mesaj kopyalandı. WhatsApp'ı aç, arkadaşına yapıştırıp gönder.\n\nO da aynı oyunda senin arabana, senin sürüşüne karşı yarışacak.", [["Tamam", Callable()]])

func leave() -> void:
	_close()
	if kind == "dost":
		m.go("friends")
		return
	var p: Vector3 = m.outside.place_at("race")
	if c in Game.s.garage:
		m.start_drive(c, [p.x + 8, p.z + 1.75, 0.0])
	else:
		m.cur = {}
		m.outside.pos = p + Vector3(0, 0, 5.4)
		m.outside.enter()

func _close() -> void:
	m.voice.stop()
	foe_voice.stop()
	panel.visible = false
	phase = "pick"

func quit() -> void:
	if phase == "run":
		m.ask("Yarışı bırak", "Bırakırsan kaybetmiş sayılırsın.", [["Devam", Callable()], ["Bırak", func():
			my_time = 0
			_finish()]])
	elif phase == "offer" and kind != "dost":
		pass
	else:
		leave()

## Devir saati, ışıklar, yol çubuğu ve iki büyük düğme.
class Panel_ extends Control:
	var r: Race
	func _draw() -> void:
		var f: Font = r.m.bold
		var w := size.x
		var h := size.y
		var ink := Color("17262b")
		var cream := Color("fff6e5")
		# Yol çubuğu
		var y0 := 50.0
		var x0: float = r.m.edge + 700
		var wide: float = w - x0 - r.m.edge - 30
		draw_rect(Rect2(x0, y0 - 7, wide, 14), Color(1, 1, 1, 0.35))
		for q in [[r.foe.pos.x, Color("e2553d")], [r.me.pos.x, Color("f5b81c")]]:
			draw_circle(Vector2(x0 + wide * clampf(q[0] / Game.RACE_M, 0, 1), y0), 22, ink)
			draw_circle(Vector2(x0 + wide * clampf(q[0] / Game.RACE_M, 0, 1), y0), 17, q[1])
		# Işıklar
		if r.t < Race.GO + 1.2:
			var b := StyleBoxFlat.new()
			b.bg_color = ink
			b.set_corner_radius_all(40)
			draw_style_box(b, Rect2(w / 2 - 230, y0 + 100, 460, 130))
			for i in 4:
				var on: bool = r.lit == 4 and i == 3 or r.lit < 4 and i < r.lit
				var col := Color("4be36b") if i == 3 else Color("ffc02e")
				draw_circle(Vector2(w / 2 - 165 + i * 110, y0 + 165), 44, col if on else Color("3a4448"))
		if r.said_t > 0:
			draw_string_outline(f, Vector2(0, h * 0.42), Dil.c(r.said), HORIZONTAL_ALIGNMENT_CENTER, w, 84, 22, ink)
			draw_string(f, Vector2(0, h * 0.42), Dil.c(r.said), HORIZONTAL_ALIGNMENT_CENTER, w, 84, Color("f5b81c"))
		# Devir saati
		var c := Vector2(w / 2, h - 212)
		var rad := 170.0
		draw_circle(c, rad + 26, Color(0.06, 0.1, 0.12, 0.88))
		var ang := func(v: float) -> float: return deg_to_rad(140.0 + 260.0 * clampf(v / 7000.0, 0, 1))
		draw_arc(c, rad - 8, ang.call(0), ang.call(7000), 60, Color("3a4448"), 20)
		var zone := Race.SWEET if r.t >= Race.GO else [3400.0, 5000.0]
		draw_arc(c, rad - 8, ang.call(zone[0]), ang.call(zone[1]), 24, Color("4be36b"), 24)
		draw_arc(c, rad - 8, ang.call(6400), ang.call(7000), 12, Color("e2352b"), 24)
		for i in 8:
			var d := Vector2.from_angle(ang.call(i * 1000.0))
			draw_line(c + d * (rad - 34), c + d * (rad - 16), cream, 5)
			draw_string(f, c + d * (rad - 60) + Vector2(-20, 12), str(i), HORIZONTAL_ALIGNMENT_CENTER, 40, 34, cream)
		var nd := Vector2.from_angle(ang.call(r.me.rpm))
		draw_line(c, c + nd * (rad - 28), Color("ff5a36"), 11)
		draw_circle(c, 22, cream)
		draw_string(f, c + Vector2(-100, 98), "%d" % r.me.kmh(), HORIZONTAL_ALIGNMENT_CENTER, 200, 66, cream)
		draw_string(f, c + Vector2(-100, 134), Dil.c("km/s   %d. vites" % (r.me.gear + 1)), HORIZONTAL_ALIGNMENT_CENTER, 200, 25, cream)
		# Düğmeler
		var ready: bool = r.t >= Race.GO and r.me.rpm >= Race.SWEET[0] and r.me.gear < 4
		Pad.press(self, Pad.PEDALS[1], Rect2(r.m.edge + 80, h - 400, 236, 360), float(r.gas))
		var o := Vector2(w - r.m.edge - 190, h - 190)
		var hue := Color("4be36b") if ready else Color("f5b81c")
		draw_circle(o, 150, Color(hue, 0.32 if ready else 0.12))
		draw_texture_rect(Tus.BASE, Rect2(o - Vector2(142, 142), Vector2(284, 284)), false)
		draw_arc(o, 118, 0, TAU, 60, hue, 9, true)
		draw_colored_polygon(PackedVector2Array([o + Vector2(0, -88), o + Vector2(-38, -44), o + Vector2(38, -44)]), hue)
		draw_string(f, o + Vector2(-130, 24), Dil.c("VİTES"), HORIZONTAL_ALIGNMENT_CENTER, 260, 56, cream)
