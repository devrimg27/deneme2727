class_name Social
extends Node
## Kuaför, kafe, sevgiliyle gezme: insanlar, kamera ve ekranlar. Kurallar Bonds içindedir.

const SIT := {"z": 0.42, "p": Vector3(0, 0.5, 0), "b": 0.06, "s": 0.05, "h": 0.12, "y": 0.0, "f": 0.0, "w": Vector3(0.13, 0.82, 0.36), "r": Vector3(-0.13, 0.82, 0.36), "d": Vector3(-0.35, -0.1, 1), "u": Vector3(-1, 0.1, 0)}
const LAP := {"z": 0.5, "p": Vector3(0, 0.42, 0), "b": -0.05, "s": 0.0, "h": 0.12, "y": 0.0, "f": 0.0, "w": Vector3(0.1, 0.62, 0.3), "r": Vector3(-0.1, 0.62, 0.3), "d": Vector3(-0.3, -0.2, 1), "u": Vector3(-1, 0.1, 0)}
const SEAT := {"z": 0.66, "p": Vector3(0, 0.3, 0), "b": -0.22, "s": 0.05, "h": 0.25, "y": 0.0, "f": -0.25, "w": Vector3(0.1, 0.5, 0.34), "r": Vector3(-0.1, 0.5, 0.34), "d": Vector3(-0.3, -0.2, 1), "u": Vector3(-1, 0.1, 0)}
const LOOKS := {"elif": "y3", "zuleyha": "y2", "nazar": "y9"}
## Sevgilinin görünüşü: kadın oyuncunun sevgilisi Emre'dir.
static func dear() -> String:
	if Aile.dressed():
		return Yuva.dear()
	return "emre" if Soz.her() else LOOKS.elif
const ROAD_TALK := ["Bu şarkıyı seviyorum, biraz aç.", "Araba tertemiz olmuş, eline sağlık.", "Bak, şu sokakta büyüdüm ben.", "Hava ne güzel bugün.", "Seninle gezmek bana iyi geliyor.", "Acele etme, yol da güzel."]

var m: Node
var gf: Human
var trail := []
var gait := 0.0
var ride_t := 0.0
var folk := []
var t := 0.0
var line := ""
var speak := 0.0
var spot := ""
var stage := ""
var asked := 0
var pick := -1
var cafe_ask := -1
var soft: OmniLight3D

static func title() -> String:
	return Bonds.love().name

static func spot_at(id: String) -> Vector3:
	match id:
		"sahil":
			return World.new_pos(20, 28) + Vector3(-5.6, 0, 3.6)
		"park":
			return World.new_pos(19, 21) + Vector3(3.9, 0, 1.6)
	return Venue.door("kafe")

func say(s: String) -> void:
	line = s
	speak = maxf(1.2, Konus.say(s, speaker(s), m.screen))

## Sözü kim söylüyor: tırnak ya da ad ile başlayan sevgilinindir.
func speaker(s: String) -> String:
	if m.screen == "bulusma" or s.begins_with("“") or s.begins_with(title() + ":"):
		return dear()
	return LOOKS.nazar if m.screen == "kuafor" else LOOKS.zuleyha

# --- Yanında yürüyen, yan koltukta oturan sevgili ---
func _own(p: Node) -> void:
	if not is_instance_valid(gf) or gf.is_queued_for_deletion():
		gf = Human.new().build(dear())
		p.add_child(gf)
		trail = []
	elif gf.get_parent() != p:
		gf.reparent(p, false)
		trail = []

## Karşındakinin yüzünü yumuşakça aydınlatan ışık, kamerayla birlikte durur.
func _soft() -> void:
	if soft == null:
		soft = OmniLight3D.new()
		soft.omni_range = 4.5
		soft.light_color = Color("ffe4c8")
		soft.light_specular = 0.1
		m.cam.add_child(soft)
		soft.position = Vector3(-0.7, 0.35, 0.2)
	soft.visible = true
	soft.light_energy = 0.9 if spot != "kafe" else 1.3

func hide() -> void:
	if soft:
		soft.visible = false
	if is_instance_valid(gf):
		gf.visible = false

## Her karede, yürürken.
func follow(dt: float, me: Vector3) -> void:
	if not Bonds.with_me():
		if is_instance_valid(gf):
			gf.queue_free()
			gf = null
		return
	_own(m)
	gf.visible = true
	if m.town and m.town.park and m.town.park.ride in ["dolap", "gemi", "fincan"]:
		return # lunaparkta karşında oturuyor
	gf.floor_at = m.world.ground
	gf.sk.position = Vector3.ZERO
	if trail.is_empty():
		var p := me
		for a in 12:
			p = me + Vector3(-0.9, 0, 0.8).rotated(Vector3.UP, m.outside.face + a * TAU / 12)
			if m.outside.free_at(p):
				break
		gf.position = p if m.outside.free_at(p) else me
		trail = [me]
	if me.distance_to(trail[-1]) > 0.3:
		trail.append(me)
	while trail.size() > 5:
		trail.pop_front()
	# Yan yana yürür; yol daralınca arkandan gelir.
	var to: Vector3 = trail[0]
	var way: Vector3 = trail[-1] - trail[0]
	way.y = 0
	if way.length() > 0.5:
		var side: Vector3 = trail[-1] - way.normalized() * -0.45 + way.normalized().cross(Vector3.UP) * 0.85
		if m.outside.free_at(side) and m.outside.free_at(gf.position.lerp(side, 0.5)):
			to = side
	var d: Vector3 = to - gf.position
	d.y = 0
	if d.length() > 9:
		trail = []
		return
	var gap := Vector2(me.x - gf.position.x, me.z - gf.position.z).length()
	var want := 0.0 if gap < 1.35 and m.outside.walk_v < 0.2 or d.length() < 0.12 else clampf(d.length() * 2.6, 0.0, 5.0)
	gait = move_toward(gait, want, dt * 9)
	if gait > 0.05 and d.length() > 0.01:
		gf.position += d.normalized() * minf(gait * dt, d.length())
		gf.rotation.y = lerp_angle(gf.rotation.y, atan2(d.x, d.z), minf(1, dt * 8))
	else:
		gf.rotation.y = lerp_angle(gf.rotation.y, atan2(me.x - gf.position.x, me.z - gf.position.z), minf(1, dt * 3))
	gf.position.y = lerpf(gf.position.y, m.world.ground(gf.position), minf(1, dt * 15))
	gf.speed = gait
	gf.look_at_me = m.outside.me
	gf.step(dt)

## Her karede, arabada: yan koltukta oturur.
func ride(dt: float) -> void:
	if not Bonds.with_me() or not is_instance_valid(m.car_node):
		return
	_own(m.car_node.chassis)
	gf.visible = true
	t += dt
	var e: Vector3 = m.car_node.eye()
	gf.position = Vector3(e.x - 0.1, e.y - 1.02, -e.z)
	gf.rotation = Vector3(0, PI / 2, 0)
	_pose(gf, SEAT, dt, 0.25)
	ride_t += dt
	if m.drive.kmh() > 125 and ride_t > 6:
		ride_t = 0
		m.toast("%s: Biraz yavaş, korkuyorum!" % title(), 2.6)
		Konus.say("Biraz yavaş, korkuyorum!", dear(), "drive")
	elif ride_t > 40:
		ride_t = 0
		var s: String = ROAD_TALK[Game.rng.randi() % ROAD_TALK.size()]
		m.toast("%s: %s" % [title(), s], 3.0)
		Konus.say(s, dear(), "drive")

## Oturan insan: duruş, nefes, konuşurken baş ve ağız.
func _pose(h: Human, p: Dictionary, dt: float, look := 0.0) -> void:
	var q := p.duplicate()
	var k: float = h.get_meta("p", h.position.x)
	h.set_meta("p", k)
	q.h += sin(t * 1.3 + k) * 0.02 + h.talking * sin(t * 6.1) * 0.035
	q.y += look * (0.5 + 0.5 * sin(t * 0.35 + k)) + h.talking * sin(t * 2.3) * 0.05
	q.s += sin(t * 1.6 + k) * 0.008
	Cami.apply(h, q)
	if h.jaw >= 0:
		var o: float = h.talking * (0.035 + 0.04 * sin(t * 13) + 0.03 * sin(t * 7.3))
		h.sk.set_bone_pose_rotation(h.jaw, h.sk.get_bone_rest(h.jaw).basis.get_rotation_quaternion() * Quaternion(Human.AX, maxf(0, o)))

## Yürürken "konuş" düğmesi.
func menu() -> void:
	if Aile.dressed():
		m.ask(title(), "Salona gidelim, herkes bizi bekliyor! Salon sahil yolunda.", [["Yolu göster", func(): m.outside.set_goal(YuvaSokak.door("dugun"), "Düğün salonu")], ["Tamam", Callable()]])
		return
	var bs := []
	for id in Bonds.SPOTS:
		if not id in Bonds.love().done:
			bs.append(["Gidelim: " + Bonds.SPOTS[id], func():
				m.outside.set_goal(spot_at(id), Bonds.SPOTS[id])
				m.toast("%s: Harika, gidelim!" % title())])
	if Lunapark.open() and not "lunapark" in Bonds.love().done:
		bs.append(["Gidelim: Lunapark", func():
			m.outside.set_goal(Lunapark.gate(), "Lunapark")
			m.toast("%s: Aaa, lunapark! Hadi!" % title())])
	bs.append(["Eve bırak" if Aile.married() else "Evine bırak", home])
	bs.append(["Gezmeye devam", Callable()])
	m.ask(title(), "Nereye gidelim? İstersen arabayla da gideriz, yanına otururum." if bs.size() > 2 else "Bugün çok güzeldi. Artık eve geçeyim mi?", bs)

func home() -> void:
	Bonds.take_home()
	if is_instance_valid(gf):
		gf.queue_free()
	gf = null
	Game.tick(20)
	m.toast("%s: Teşekkür ederim, çok güzel bir gündü. Görüşürüz!" % title(), 3.2)

func near(p: Vector3) -> String:
	if Bonds.with_me():
		for id in ["sahil", "park"]:
			if not id in Bonds.love().done and p.distance_to(spot_at(id)) < 5.5:
				return id
	return ""

# --- İçeriler ---
func _clear() -> void:
	for h in folk:
		if is_instance_valid(h):
			h.queue_free()
	folk = []

func _add(look: String, pos: Vector3, turn: float, pose = null) -> Human:
	var h := Human.new().build(look)
	m.world.add_child(h)
	h.position = pos
	h.rotation.y = turn
	h.idle = "dur2"
	if pose != null:
		h.set_meta("pose", pose)
	folk.append(h)
	return h

func _enter(kind: String) -> void:
	folk = []
	m.show_car({})
	m.set_world(kind)
	hide()
	if kind == "kafe":
		_add(LOOKS.zuleyha, Vector3(1.1, 0, -2.35), 0.0)
		_add("haydar", Vector3(3.3 + 0.78, 0, 1.0), -PI / 2, SIT)
		if spot == "kafe":
			_add(dear(), Venue.TABLE + Vector3(-0.78, 0, 0), PI / 2, SIT)
		else:
			_add("sultan", Venue.TABLE + Vector3(-0.78, 0, 0), PI / 2, SIT)
	else:
		_add(LOOKS.nazar, Venue.CHAIR + Vector3(-0.95, 0, -0.15), 0.35)
		if Aile.today() and Aile.data().step == 0:
			_add(Yuva.dear(), Venue.CHAIR + Vector3(0.85, 0, 0.35), -0.15)
			return
		if _girl_here():
			if Soz.her():
				_add(dear(), Venue.CHAIR + Vector3(0.75, 0, -0.1), -0.25)
				return
			_add(dear(), Venue.CHAIR + Vector3(0, 0.2, -0.02).rotated(Vector3.UP, Venue.TURN), Venue.TURN, LAP)

func _girl_here() -> bool:
	return not Bonds.love().met or Bonds.at_salon()

func leave() -> void:
	hide()
	var from: String = m.world_kind
	spot = ""
	_clear()
	if from in ["kafe", "kuafor"]:
		m.outside.enter(Venue.door(from), 0.0 if from == "kafe" else PI)
	else:
		m.home()

func _bond(name_: String, sub: String, pts: float) -> void:
	m.body.add_child(m.label(name_, 46, m.INK, true))
	m.body.add_child(meter(m, sub, pts))

static func meter(main: Node, sub: String, pts: float) -> Control:
	var b := ProgressBar.new()
	b.max_value = 100
	b.value = pts
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, 22)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("background", main.style(Color("dccfae"), 11, 0))
	b.add_theme_stylebox_override("fill", main.style(Color("d8456b"), 11, 0))
	var l: Label = main.label(sub, 30, main.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_FILL
	return main.row([l, b], 18)

func _quote() -> void:
	m.body.add_child(m.card([m.label(line, 35, m.INK)], Color("fff8ea")))

func _choices(list: Array, cb: Callable) -> void:
	for i in list.size():
		m.body.add_child(m.button(list[i][0], cb.bind(i), Color("cfe3da")))

func draw_salon() -> void:
	if m.world_kind != "kuafor":
		_enter("kuafor")
		var l := Bonds.love()
		if Aile.today():
			say("Maşallah! Şuna bak, ay parçası gibi oldu. Haydi sen de giyin, salon sizi bekliyor.")
		elif Aile.planned():
			say("Düğün telaşı sardı bizi! Sen işine bak, hazırlık bende.")
		elif Aile.married():
			say("Hoş geldin! Evlilik yaramış sana, yüzün gülüyor.")
		elif not l.met:
			say("Hoş geldin! Ben Nazar. Sen şu yeni garajı açan ustasın, değil mi? Bak, %s de demin seni soruyordu." % l.name)
		elif Bonds.at_salon():
			say("Hoş geldin! %s seni bekliyordu, saçı da pek güzel oldu." % l.name if Game.s.time >= Bonds.READY else "Hoş geldin! %s saçı 13:00'te biter. Otur, bir çay iç istersen." % Soz.ek(l.name, "in"))
		elif Bonds.with_me():
			say("Yine mi geldiniz? Maşallah, çok yakışıyorsunuz!")
		else:
			var n: int = l.next - Game.s.day
			say("%s bugün yok. %s randevusu var, sana mesaj atar." % [l.name, "Yarın" if n <= 1 else "%d gün sonra" % n])
	var l := Bonds.love()
	m.body.add_child(m.label("Nazar Bayan Kuaförü", 46, m.INK, true))
	_quote()
	m.foot.add_child(m.button("Çık", leave, m.PETROL))
	if Aile.today() and Aile.data().step == 0:
		m.body.add_child(m.gold("Giyin ve birlikte çıkın", func():
			m.curtain("Hazırlandınız", func():
				Aile.fetch()
				m.yuva.dress_up()
				m.play("good")
				leave()
				m.outside.set_goal(YuvaSokak.door("dugun"), "Düğün salonu")
				m.toast("%s: Çok heyecanlıyım! Arabayı süsleyelim mi?" % title(), 4))))
		return
	if not l.met:
		m.body.add_child(m.label("Aynanın önündeki %s gülümseyerek sana bakıyor." % l.name, 32, m.MUTED))
		m.foot.add_child(m.button("Tanış", func():
			Bonds.meet()
			m.play("good")
			say("“Merhaba! Ben %s. Arabalara bayılırım ama hiç anlamam. Saçım bitince beni biraz gezdirir misin?”" % l.name)
			m.draw_screen(), m.GREEN))
		return
	if not Bonds.at_salon():
		return
	m.body.add_child(meter(m, l.name + ": " + Bonds.love_title(), l.pts))
	if Game.s.time < Bonds.READY:
		m.foot.add_child(m.button("13:00'e kadar bekle", func():
			m.curtain("Çay içip bekledin", func():
				Game.tick(int(Bonds.READY - Game.s.time) + 1)
				say("İşte oldu! Nasıl, beğendin mi?")
				m.draw_screen()), m.GREEN))
		return
	if not l.paid:
		m.body.add_child(m.button("Kuaförü sen öde: %s" % Data.money(Bonds.HAIR), func():
			if Bonds.pay_hair():
				m.play("cash")
				say("%s: Aa, hiç gerek yoktu! Çok naziksin, teşekkür ederim." % l.name)
				m.draw_screen()
			else:
				m.toast("Paran yetmiyor."), Color("f3cfd2")))
	m.foot.add_child(m.button("Hadi gezelim", func():
		Bonds.pick_up()
		m.play("good")
		leave()
		menu(), m.GREEN))

func draw_cafe() -> void:
	if m.world_kind != "kafe":
		_enter("kafe")
		stage = ""
		if not Bonds.cafe().deal.is_empty():
			say("Hoş geldin! Mesajımı aldın mı? %s arabasını satıyor, kapının önünde duruyor." % Bonds.cafe().deal.who)
		elif Bonds.cafe().talk == 0 and Bonds.cafe().ate == 0:
			say("Hoş geldin! Ben Züleyha Sare, burası benim kafem. Ne ikram edeyim sana?")
		else:
			say(["Hoş geldin! Her zamankinden mi?", "Hoş geldin usta! Çay yeni demlendi.", "Ooo, kimler gelmiş! Geç otur şöyle.", "Hoş geldin! Senin masan boş."][Bonds.cafe_step()])
	_bond("Züleyha Sare", Bonds.cafe_title(), Bonds.cafe().pts)
	_quote()
	if stage == "soru":
		_choices(Bonds.CHATS[cafe_ask][1], func(i):
			var a: Array = Bonds.CHATS[cafe_ask][1][i]
			var was := Bonds.cafe_step()
			Bonds.chatted(a[1])
			m.play("good" if a[1] > 1 else "click")
			stage = ""
			say(a[2] + (" Müşterilerden arabasını satan olursa bundan sonra sana haber veririm." if was == 0 and Bonds.cafe_step() > 0 else ""))
			m.draw_screen())
		return
	var d: Dictionary = Bonds.cafe().deal
	if not d.is_empty():
		var c: Dictionary = d.c
		var left: int = d.until - Game.s.day
		m.body.add_child(m.card([m.label("Satılık: " + m.model_name(c), 38, m.INK, true),
			m.label("%s %s." % [d.who, d.why], 30, m.MUTED),
			m.label("%s. %s" % [m.km(c), "Bilinen kusuru yok." if c.known.is_empty() else "Kusuru: " + m.names(c.known) + "."], 32),
			m.label("Fiyat: " + Data.money(c.ask), 36, m.RED, true),
			m.label("Araba kapının önünde, çıkıp bakabilirsin. %s" % ("Bugün son gün." if left <= 0 else "%d gün daha bekler." % left), 28, m.MUTED),
			m.row([m.button("Satın al", _buy, m.GREEN), m.button("İstemem", func():
				Bonds.deal_no()
				say("Canın sağ olsun, başkasına söylerim.")
				m.draw_screen(), m.PETROL)], 12)]))
	if Bonds.can_chat():
		m.body.add_child(m.button("Züleyha Sare'yle sohbet et", func():
			cafe_ask = Bonds.ask(Bonds.cafe(), Bonds.CHATS)
			stage = "soru"
			say(Bonds.CHATS[cafe_ask][0])
			m.draw_screen(), Color("f3cfd2")))
	if Bonds.with_me() and not "kafe" in Bonds.love().done:
		m.body.add_child(m.button("%s masaya otur" % Soz.ek(title(), "le"), date.bind("kafe"), Color("f3cfd2")))
	for i in range(0, Bonds.MENU.size(), 2):
		m.body.add_child(m.row(Bonds.MENU.slice(i, i + 2).map(func(q): return m.button("%s, %s" % [q[0], Data.money(q[1])], func():
			if Bonds.order(Bonds.MENU.find(q)):
				m.play("cash")
				say("%s geldi, afiyet olsun!" % q[0])
				m.draw_screen()
			else:
				m.toast("Paran yetmiyor."), Color("e6d9b8"))), 10))
	m.foot.add_child(m.button("Çık", leave, m.PETROL))

func _buy() -> void:
	var d: Dictionary = Bonds.cafe().deal
	var c: Dictionary = d.c
	match Bonds.deal_buy():
		"full":
			m.toast("Garajda yer yok. Önce yer aç, araba birkaç gün bekler.", 3)
		"cash":
			m.toast("Paran yetmiyor.")
		"ok":
			c["out"] = Venue.car_spot()
			c["mastered"] = false
			Game.commit()
			m.play("cash")
			say("Hayırlı olsun! %s çok sevindi. Anahtar burada, araba kapının önünde." % d.who)
			m.draw_screen()

# --- Buluşma ---
func date(id: String) -> void:
	_clear()
	spot = id
	asked = 0
	stage = "siparis" if id == "kafe" else "soru"
	if id == "kafe":
		m.world_kind = ""
		_enter("kafe")
		say("Ne içelim? Sen seç.")
	else:
		_next()
	m.outside.hide()
	m.go("bulusma")

func _next() -> void:
	pick = Bonds.ask(Bonds.love(), Bonds.TALKS)
	stage = "soru"
	say(Bonds.TALKS[pick][0])

func draw_date() -> void:
	_bond(title(), Bonds.love_title(), Bonds.love().pts)
	_quote()
	match stage:
		"siparis":
			for i in [0, 1, 3]:
				var q: Array = Bonds.MENU[i]
				m.body.add_child(m.button("2 %s: %s" % [q[0], Data.money(q[1] * 2)], func():
					if Bonds.treat(i):
						m.play("cash")
						_next()
						m.draw_screen()
					else:
						m.toast("Paran yetmiyor."), Color("e6d9b8")))
			m.foot.add_child(m.button("Vazgeç", _stop, m.PETROL))
		"soru":
			_choices(Bonds.TALKS[pick][1], func(i):
				var a: Array = Bonds.TALKS[pick][1][i]
				var was := Bonds.love_step()
				Bonds.answer(a[1])
				m.play("good" if a[1] > 1 else "click")
				asked += 1
				say(a[2])
				stage = "cevap"
				m.draw_screen()
				if Bonds.love_step() > was:
					m.toast(Bonds.LOVE_STEPS[Bonds.love_step()][1] + "!", 3))
		"cevap":
			m.foot.add_child(m.button("Devam et", func():
				if asked < 2:
					_next()
				else:
					stage = "son"
					Bonds.date_done(spot)
					say(["Seninle konuşmak güzelmiş. Yine gezelim mi?", "Zaman nasıl geçti anlamadım.", "İyi ki varsın.", "Seninle her yer güzel."][Bonds.love_step()] if not Bonds.love().engaged or Aile.married() else "Düğünü ne zaman yapıyoruz, düşündün mü?")
				m.draw_screen(), m.GREEN))
		"son":
			if not Bonds.love().gift:
				m.body.add_child(m.button("Çiçek ver: %s" % Data.money(Bonds.FLOWER), func():
					if Bonds.flower():
						m.play("good")
						say("Ay, çok güzel! Eve gidince hemen vazoya koyacağım.")
						m.draw_screen()
					else:
						m.toast("Paran yetmiyor."), Color("f3cfd2")))
			if Bonds.love().ring and not Bonds.love().engaged:
				m.body.add_child(m.gold("Benimle evlenir misin?", func():
					Bonds.propose()
					m.play("good")
					say("Evet! Evet, tabii ki evet! Çok mutluyum.")
					stage = "evet"
					m.draw_screen()))
			m.foot.add_child(m.button("Kalkalım", _stop, m.PETROL))
		"evet":
			m.body.add_child(m.label("Nişanlandınız. Hayırlı olsun!", 36, m.RED, true))
			m.foot.add_child(m.button("El ele yürü", _stop, m.GREEN))

func _stop() -> void:
	var id := spot
	spot = ""
	_clear()
	m.outside.enter(Venue.door("kafe") if id == "kafe" else null, 0.0 if id == "kafe" else m.outside.face)
	if Bonds.love().done.size() >= Bonds.SPOTS.size():
		menu()

func step(dt: float) -> void:
	t += dt
	speak = maxf(0, speak - dt)
	var cam: Camera3D = m.cam
	cam.near = 0.05
	cam.fov = 46
	var who := 0
	if m.screen == "bulusma" and spot == "kafe":
		who = 2
	elif m.screen == "kuafor" and line.begins_with("“") or line.begins_with(title() + ":"):
		who = 1
	for i in folk.size():
		var h: Human = folk[i]
		if not is_instance_valid(h):
			continue
		h.talking = move_toward(h.talking, 1.0 if i == who and speak > 0 else 0.0, dt * 4)
		if h.has_meta("pose"):
			_pose(h, h.get_meta("pose"), dt, 0.0 if i == who else 0.12)
		else:
			h.step(dt)
	_soft()
	if m.screen == "bulusma" and spot != "kafe":
		_street(dt)
		return
	match m.screen:
		"kafe":
			cam.look_at_from_position(Vector3(1.75, 1.62, 0.5), Vector3(1.1, 1.36, -2.3))
			m.frame(2.9)
		"kuafor":
			var a := Venue.CHAIR + Vector3(-0.35, 1.2, 0)
			cam.look_at_from_position(a + Vector3(1.0, 0.35, 3.1), a)
			m.frame(3.2)
		"bulusma":
			var a := Venue.TABLE + Vector3(-0.72, 1.13, 0)
			cam.fov = 42
			cam.look_at_from_position(a + Vector3(1.45, 0.3, 1.0), a)
			m.frame(1.7)

## Açık havada karşılıklı.
func _street(dt: float) -> void:
	_own(m)
	gf.visible = true
	gf.floor_at = m.world.ground
	var p := spot_at(spot)
	p.y = m.world.ground(p)
	var d := Vector3(0.25, 0, -1).normalized() if spot == "sahil" else Vector3(1, 0, 0.25).normalized()
	gf.position = p
	gf.rotation.y = atan2(d.x, d.z)
	gf.speed = 0
	gf.look_at_me = null
	gf.talking = move_toward(gf.talking, 1.0 if speak > 0 else 0.0, dt * 4)
	gf.step(dt)
	m.world.city.step(dt, p)
	var side := d.cross(Vector3.UP)
	var a := p + Vector3(0, 1.38, 0)
	m.cam.fov = 44
	m.cam.look_at_from_position(a + d * 1.95 + side * 0.35 + Vector3(0, 0.14, 0), a)
	m.frame(1.95)

# --- Telefon ---
func draw_love() -> void:
	var l := Bonds.love()
	_bond(l.name, Bonds.love_title(), l.pts)
	var text := ""
	if Bonds.with_me():
		text = "Şu an yanında. Haritadan bir yer seç ya da yürürken onunla konuş."
	elif Aile.married():
		text = "Sahildeki evinizde seni bekliyor."
	elif Aile.today():
		text = "BUGÜN DÜĞÜNÜN VAR! Nazar'ın dükkânında hazırlanıyor, gidip al. Sonra birlikte sahildeki salona." if Aile.data().step == 0 else ""
	elif Aile.planned():
		text = "Düğününüze %d gün kaldı. O gün önce Nazar'ın dükkânına git." % (Aile.data().wed - Game.s.day)
	elif l.state == "kuafor":
		text = "Bugün Nazar Bayan Kuaförü'nde. 13:00 ile 20:00 arası gidip alabilirsin."
	else:
		var n: int = l.next - Game.s.day
		text = "%s Nazar'da olacak, sana mesaj atar." % ("Yarın" if n <= 1 else "%d gün sonra" % n)
	m.body.add_child(m.label(text, 34))
	if Aile.can_plan():
		m.body.add_child(m.label("Düğünü planlayın", 40, m.RED, true))
		for i in Aile.TIERS.size():
			var q: Dictionary = Aile.TIERS[i]
			m.body.add_child(m.card([m.label(q.name, 36, m.INK, true), m.label("%s %d davetli. Takılar masrafın çoğunu geri getirir." % [q.about, q.guests], 29, m.MUTED), m.button("Salonu tut: %s" % Data.money(q.cost), func():
				m.ask(q.name, "Düğün %d gün sonra olacak. Masrafı şimdi ödenir: %s." % [Aile.WAIT, Data.money(q.cost)], [["Tutalım", func():
					if Aile.plan(i) == "ok":
						m.play("good")
						m.toast("Hayırlı olsun! Davetiyeler yola çıktı.", 3)
						m.draw_screen()
					else:
						m.toast("Paran yetmiyor.")], ["Biraz düşüneyim", Callable()]]), Color("f3cfd2"))]))
	elif Aile.planned() or Aile.married():
		var id := "ev" if Aile.married() else ("dugun" if Aile.dressed() else "")
		m.body.add_child(m.button("Yolu göster", func():
			m.outside.set_goal(YuvaSokak.door(id) if id != "" else Venue.door("kuafor"), {"ev": "Evin", "dugun": "Düğün salonu", "": "Nazar'ın kuaförü"}[id])
			m.toast("Haritada yolu çizildi."), Color("e6d9b8")))
	m.body.add_child(m.label("Birlikte gezdiğiniz gün ve ertesi gün keyfin yerinde olur, alıcılar biraz daha iyi teklif verir.", 30, m.MUTED))
	if Bonds.love_step() == 3 and not l.engaged:
		if l.ring:
			m.body.add_child(m.label("Yüzük cebinde. Gezerken sohbetin sonunda teklif edebilirsin.", 32, m.RED))
		else:
			m.body.add_child(m.gold("Nişan yüzüğü al: %s" % Data.money(Bonds.RING), func():
				m.toast("Yüzüğü aldın!" if Bonds.buy_ring() else "Paran yetmiyor.")
				m.draw_screen()))
	var e := LineEdit.new()
	e.text = l.name
	e.max_length = 14
	m.field(e)
	m.body.add_child(m.label("Adı", 30, m.MUTED))
	m.body.add_child(e)
	m.body.add_child(m.button("Adını kaydet", func():
		m.toast("Kaydedildi." if Bonds.rename(e.text) else "Bir ad yaz.")
		m.draw_screen(), Color("e6d9b8")))
	if Bonds.with_me():
		m.foot.add_child(m.button("Evine bırak", func():
			home()
			m.home(), m.PETROL))
	m.foot.add_child(m.button("Geri", func(): m.go("apps"), m.PETROL))
