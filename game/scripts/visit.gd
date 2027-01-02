class_name Visit
extends Node
## Alıcı arabanın yanına gelir, etrafında dolaşıp bakar, gördüğünü söyler, yüz yüze pazarlık eder, alırsa binip gider.

const SAY := {
	"dirt": "Bir yıkasaydın bari, çamur içinde.", "fog": "Farları sararmış bunun.", "dent": "Burası göçük. Nereye vurdun?", "lamp": "Far kırık, gece nasıl gideceğim?",
	"bumper": "Tampon sallanıyor yahu!", "bumper_off": "Ön tamponu yok bunun! Nereye vurdun böyle?", "cam": "Ön cam çatlak, bununla muayeneden geçmez.", "radiator": "Altına su akıtıyor, radyatör delik.", "olu": "Motoru çalışmıyor ki bunun!", "renk": "Tamponun rengi başka, çıkma takmışsın.", "rust": "Marşpiyeller çürümüş.", "oil": "Egzozdan mavi duman çıkıyor, yağ yakıyor bu.", "gasket": "Yağ kapağında köpük var. Conta gitmiş.",
	"brakes": "Balatalar bitmiş, demir demire sürtüyor.", "tires": "Lastikler kabak, dişi kalmamış.", "gearbox": "Vites ikiye geçerken vuruyor.", "electric": "Gösterge ışığı yanıyor, beyinde arıza var.",
	"km": "Direksiyon aşınmış ama kilometre az. Tuhaf.", "hood": "Kaput boyalı, tonu farklı.", "door": "Kapı değişmiş, cıvatalar oynamış.", "chassis": "Şasede kaynak izi görüyorum!",
	"heavy": "Sorguladım, ağır hasar kaydı çıktı.", "taxi": "Bu eskiden taksiymiş, plakadan baktım.", "lien": "Üstünde haciz görünüyor.",
}
const FINE := ["Motor bölmesi düzenli, güzel.", "Bu yanı temiz.", "Arkası da düzgün.", "İçi bakımlıymış."]
const STOPS := [["hood", "engine", "fog", "lamp", "bumper", "bumper_off", "cam", "renk"], ["brakes", "tires", "rust", "dent", "door", "chassis"], ["oil", "radiator", "olu", "dirt"], ["gearbox", "electric", "km", "heavy", "taxi", "lien"]]
const POSES := ["dusun", "comel", "bekle", "bak"]

var m: Node
var c := {}
var b := {}
var man: Human
var car: Car
var at := Vector3.ZERO
var ang := 0.0
var phase := ""
var line := ""
var todo := [] # [nokta, durak no ya da -1]
var says := []
var t := 0.0
var me := Vector3.ZERO
var away := Vector3.ZERO
var side := 1.0
var home := false
var left_scene := false
var came := {} # alıcıyı karşılamadan önce oyuncunun olduğu yer: iş bitince oraya döner
var v := 0.0
var gone_m := 0.0

func busy() -> bool:
	return phase != ""

static func look_of(who: String) -> String:
	for q in Data.BUYERS:
		if q.name == who:
			return q.look
	return "y4"

static func bye_of(who: String) -> String:
	for q in Data.BUYERS:
		if q.name == who:
			return q.bye
	return "Anlaşamadık, kolay gelsin."

func _dir(a: float) -> Vector3:
	return Vector3(cos(a), 0, -sin(a))

## Arabanın çevresindeki sekiz nokta: önden başlar, sağından döner.
func _ring(i: int) -> Vector3:
	var h := car.half
	var w: float = car.extent.z
	var p: Vector3 = [Vector3(h + 0.85, 0, 0), Vector3(h + 0.6, 0, w + 0.8), Vector3(h * 0.5, 0, w + 0.75), Vector3(-h - 0.6, 0, w + 0.8),
		Vector3(-h - 0.85, 0, 0), Vector3(-h - 0.6, 0, -w - 0.8), Vector3(-0.1, 0, -w - 0.75), Vector3(h + 0.6, 0, -w - 0.8)][posmod(i, 8)]
	return at + p.rotated(Vector3.UP, ang)

func _ok(p: Vector3) -> bool:
	return m.world.inside(p) and not m.world.blocked(p, 0.3)

func begin(car_: Dictionary, buyer: Dictionary) -> void:
	c = car_
	b = buyer
	# İlandan sonra çıkan kusuru da yüzüne söylersin: teklifi ona göre olur.
	for d in Game.heard(c, b):
		b.max -= Game.clean_value(c) * Game.loss(c, d) * 0.7
		b.offer = mini(b.offer, maxi(1000, Game._round(b.max * 0.93, 1000)))
	home = not c.has("out")
	came = {"w": m.where, "pos": m.outside.pos, "face": m.outside.face}
	m.set_world("town")
	if home:
		# Araba dükkânın önüne çekilir.
		var g: Vector3 = m.world.town_pos(World.GARAGE.x, World.GARAGE.y) + Vector3(0.6, 0, 6.3)
		c["out"] = [g.x, g.z, PI]
		c["show"] = true
	at = Vector3(c.out[0], 0, c.out[1])
	ang = c.out[2]
	m.outside.enter(at + _dir(ang) * 4.5, 0.0)
	var q: Dictionary = m.world.city.stands[int(c.id)]
	if q.car == null:
		m.world.city._build(q)
	car = q.car
	car.refresh(c)
	# Yola bakan yan: kamera oradan görür.
	side = 1.0 if m.world.ground(at + Vector3(0, 0, 4).rotated(Vector3.UP, ang)) < 0.1 and not m.world.blocked(at + Vector3(0, 0, 5).rotated(Vector3.UP, ang), 0.5) else -1.0
	me = at
	for p in [Vector3(car.half + 1.9, 0, 1.2 * side), Vector3(-car.half - 1.9, 0, 1.2 * side), Vector3(0.4, 0, 2.7 * side), Vector3(0.4, 0, -2.7 * side)]:
		var w: Vector3 = at + p.rotated(Vector3.UP, ang)
		if _ok(w):
			me = w
			break
	away = _far_spot()
	man = Human.new().build(look_of(b.name))
	m.world.add_child(man)
	man.floor_at = m.world.ground
	man.position = away
	_plan()
	phase = "look"
	v = 0.0
	line = "Selam! İlandaki araba bu mu?" if not b.get("came", false) else "Yine geldim. Bir daha konuşalım mı?"
	via_to = Vector3.INF
	if b.get("came", false):
		# Arabayı gördü, doğrudan yanına gelir.
		todo = []
		man.position = at + (away - at) * 0.6
	man.foot = func(_i): m.steps.hit(m.world.surface(man.position), man.speed, maxf(0.0, man.position.distance_to(me) - 1.0))
	m.go("visit", c)
	if home and Gunluk.charm():
		m.toast("%s dükkânda Yadigâr'ı gördü, yüzü güldü." % b.name, 3)
	Konus.say(line, look_of(b.name), "visit")
	m.tip("visit", "Necati Usta", "Alıcı geldi! Arabanın etrafını dolaşıp bakacak, gördüğü kusuru yüzüne söyleyecek.\n\nSonra pazarlık başlar. Her lafına cevap verebilirsin; itibarın yüksekse sana inanır, teklifini artırır.")

## Yürüyerek geleceği yer: kaldırımda, arabaya düz yolu açık bir nokta.
func _far_spot() -> Vector3:
	var best := at + _dir(ang) * -9
	var score := -1.0
	for i in 32:
		var d := Vector3(sin(i * TAU / 32), 0, cos(i * TAU / 32))
		for r in [13.0, 10.0]:
			var p: Vector3 = at + d * r
			if not _ok(p) or m.world.ground(p) < 0.1:
				continue
			var clear := 0.0
			for k in 12:
				var q: Vector3 = at + d * lerpf(3.2, r, k / 11.0)
				if _ok(q) and m.world.city.thing_at(q, 0.4, false).is_empty():
					clear += 1
			if clear + r * 0.1 > score:
				score = clear + r * 0.1
				best = p
	return best

## Dolaşacağı noktalar: en yakın köşeden başlar, önü kapalı yere girmez.
func _plan() -> void:
	todo = []
	var start := 0
	for i in 8:
		if _ring(i).distance_to(away) < _ring(start).distance_to(away):
			start = i
	var ok := []
	for i in 8:
		if not _ok(_ring(start + i)):
			break
		ok.append(posmod(start + i, 8))
	for i in range(1, 8 - ok.size()):
		if ok.size() < 8 and _ok(_ring(start - i)) and i == 1:
			ok = [posmod(start - 1, 8)] + ok
	var rest: Array = b.seen.duplicate()
	for i in ok:
		var stop: int = [0, -1, 1, -1, 2, -1, 3, -1][i]
		var said := []
		if stop >= 0:
			for d in STOPS[stop]:
				if d in rest:
					said.append(d)
					rest.erase(d)
		todo.append([_ring(i), stop, said])
	# Varamadığı yerdekileri son durakta söyler.
	for k in range(todo.size() - 1, -1, -1):
		if todo[k][1] >= 0:
			todo[k][2] += rest
			break

func speak(s: String) -> float:
	line = s
	var secs := Konus.say(s, look_of(b.name), "visit")
	var h := man
	var tw := create_tween()
	tw.tween_property(h, "talking", 1.0, 0.2)
	tw.tween_interval(secs)
	tw.tween_property(h, "talking", 0.0, 0.3)
	if m.screen in ["visit", "deal"]:
		m.draw_screen()
	return secs

func skip() -> void:
	if phase == "take":
		_sold_box()
	if phase == "look":
		for q in todo:
			says = []
		todo = []
		t = 0
		man.position = _ring(_nearest_to_me())
		via_to = Vector3.INF

func _nearest_to_me() -> int:
	var n := 0
	var d := INF
	for i in 8:
		var p := _ring(i)
		if _ok(p) and p.distance_to(me) < d and p.distance_to(me) > 1.0:
			d = p.distance_to(me)
			n = i
	return n

var via := []
var via_to := Vector3.INF

## Arabanın içinden geçmeden yol: gerekiyorsa çevresindeki noktalardan dolanır.
func _route(to: Vector3) -> Array:
	var a := man.position
	var crosses := false
	for k in 25:
		var p: Vector3 = (a.lerp(to, k / 24.0) - at).rotated(Vector3.UP, -ang)
		if absf(p.x) < car.half + 0.25 and absf(p.z) < car.extent.z + 0.25:
			crosses = true
	if not crosses:
		return [to]
	var i := 0
	var j := 0
	for k in 8:
		if _ring(k).distance_to(a) < _ring(i).distance_to(a):
			i = k
		if _ring(k).distance_to(to) < _ring(j).distance_to(to):
			j = k
	var best := [to]
	var cost := INF
	for turn in [1, -1]:
		var path := []
		var bad := 0
		for n in 8:
			var q := _ring(i + n * turn)
			path.append(q)
			bad += int(not _ok(q))
			if posmod(i + n * turn, 8) == j:
				break
		if path.size() + bad * 10 < cost:
			cost = path.size() + bad * 10
			best = path + [to]
	return best

func _go(to: Vector3, dt: float) -> bool:
	if to != via_to:
		via_to = to
		via = _route(to)
	var d: Vector3 = via[0] - man.position
	d.y = 0
	if d.length() < 0.09 and via.size() > 1:
		via.pop_front()
		return false
	if d.length() < 0.09:
		man.speed = 0
		return true
	man.speed = 1.45
	man.position += d.normalized() * minf(d.length(), 1.45 * dt)
	man.rotation.y = lerp_angle(man.rotation.y, atan2(d.x, d.z), minf(1, dt * 8))
	return false

func _face(p: Vector3, dt: float) -> void:
	man.rotation.y = lerp_angle(man.rotation.y, atan2(p.x - man.position.x, p.z - man.position.z), minf(1, dt * 6))

func step(dt: float) -> void:
	dt = minf(dt, 0.05)
	var city: City = m.world.city
	city.hazards = [at, me, at + Vector3(0, 0, 9.2 * side).rotated(Vector3.UP, ang)]
	if phase == "take" and gone_m > 0:
		city.hazards.append(car.position)
	city.hazard_car = false
	city.step(dt, at)
	var h: Human = m.outside.me
	h.visible = m.screen == "visit"
	h.position = me
	h.position.y = m.world.ground(me)
	h.phone = false
	h.speed = 0
	h.look_at_me = man
	h.rotation.y = lerp_angle(h.rotation.y, atan2(man.position.x - me.x, man.position.z - me.z), minf(1, dt * 4))
	h.step(dt)
	match phase:
		"look":
			_look(dt)
		"talk":
			_face(me, dt)
			man.look_at_me = h
		"leave":
			t -= dt
			# Uğurlamayı izletmeden garaja dönülür; alıcı arkasını dönüp giderken sahne kapanır.
			if t < 1.0:
				_go(away, dt)
			if t < 0:
				end()
				return
		"take":
			_take(dt)
	if is_instance_valid(man) and man.visible:
		man.position.y = m.world.ground(man.position)
		man.step(dt)
	_camera(dt)

func _look(dt: float) -> void:
	if t > 0:
		t -= dt
		_face(at, dt)
		if t <= 0 and not says.is_empty():
			t = maxf(2.2, speak(SAY[says.pop_front()]) + 0.3)
		elif t <= 0:
			man.pose = ""
			for p in ["hood", "doorl"]:
				if car.opened.get(p, false):
					car.open_part(p, false)
					m.play("door_close")
		return
	if not todo.is_empty():
		var q: Array = todo[0]
		if not _go(q[0], dt):
			return
		todo.pop_front()
		if q[1] < 0:
			return
		man.pose = POSES[q[1]]
		says = q[2].duplicate()
		t = 1.5
		var p: String = {0: "hood", 3: "doorl"}.get(q[1], "")
		if p != "" and car.can_open(p):
			car.open_part(p, true)
			m.play("door_open")
		if says.is_empty() and (todo.size() + q[1]) % 2 == 0:
			t = maxf(2.0, speak(FINE[q[1]]) + 0.4)
		return
	if _go(_ring(_nearest_to_me()), dt):
		man.pose = ""
		phase = "talk"
		b["came"] = true
		speak("%s Son ne olur? Ben %s veririm." % ["Dürüst yazmışsın, sağ ol." if c.disclosed and not b.seen.is_empty() else b.line, Data.money(b.offer)])
		m.offer_val = 0
		Game.commit()
		m.go("deal", c)

func _camera(dt: float) -> void:
	var cam: Camera3D = m.cam
	cam.near = 0.05
	var to: Transform3D
	var fov := 55.0
	if m.screen == "deal" and phase == "talk":
		var h := man.position + Vector3(0, 1.55, 0)
		var d := me - man.position
		d.y = 0
		d = d.normalized()
		var s := d.cross(Vector3.UP)
		to = Transform3D(Basis.IDENTITY, h + d * 2.0 + s * 0.3 + Vector3(0, 0.05, 0)).looking_at(h + s * 0.2 + Vector3(0, -0.52, 0))
		fov = 48.0
		m.frame(2.0)
	else:
		var mid: Vector3 = at if car == null or phase != "take" or gone_m == 0 else car.position
		var focus: Vector3 = mid + (((man.position - mid) * 0.6).limit_length(1.7) if man.visible else Vector3.ZERO) + Vector3(0, 0.8, 0)
		# Çaprazdan, hafif yukarıdan; alıcı hangi uçtaysa kamera o yana süzülür.
		var lx: float = (man.position - at).rotated(Vector3.UP, -ang).x if man.visible else 2.5
		var from: Vector3 = at + Vector3(clampf(lx * 1.1, -4.0, 4.0), 2.6, 9.2 * side).rotated(Vector3.UP, ang)
		to = Transform3D(Basis.IDENTITY, from).looking_at(focus)
		fov = 50.0
		m.frame(7.0)
	var far := cam.global_position.distance_to(to.origin) > 25
	cam.global_transform = to if far else cam.global_transform.interpolate_with(to, minf(1, dt * (4 if m.screen == "deal" else 1.6)))
	cam.fov = lerpf(cam.fov, fov, minf(1, dt * 4))

# --- Pazarlık ---
func draw_visit() -> void:
	m.body.add_child(m.label(b.name, 40, m.INK, true))
	m.body.add_child(m.card([m.label("“%s”" % line, 34)], Color.WHITE))
	if phase == "look":
		m.foot.add_child(m.button("Beklemeden konuş", skip, m.PETROL))
	elif phase == "leave":
		m.foot.add_child(m.button("Garaja dön" if home and came.w == "in" else "Tamam", end, m.PETROL))
	elif phase == "take" and not get_meta("ask", false):
		m.foot.add_child(m.button("Geç", skip, m.PETROL))

func draw_deal() -> void:
	var mood: String = ["", "Gitmek üzere", "Biraz düşünceli", "Keyfi yerinde"][clampi(b.mood + 1, 0, 3)]
	var k := Game.profit_at(c, b.offer)
	m.body.add_child(m.row([m.label(b.name, 40, m.INK, true), m._right(m.label(mood, 30, m.MUTED))]))
	m.body.add_child(m.card([m.label("“%s”" % line, 34)], Color.WHITE))
	var open: Array = b.seen.filter(func(d): return not d in b.get("answered", []))
	if not open.is_empty():
		var bs := []
		for d in open.slice(0, 2):
			var x: Button = m.button("Cevap ver: " + Data.DEFECTS[d].name.to_lower(), func(): answer(d), Color("e6d9b8"))
			x.add_theme_font_size_override("font_size", 27)
			x.custom_minimum_size.y = 84
			bs.append(x)
		m.body.add_child(m.row(bs, 10))
	m.body.add_child(m.row([m.label("Teklifi", 32, m.MUTED), m._right(m.label(Data.money(b.offer), 48, m.GREEN if k >= 0 else m.RED, true))]))
	m.body.add_child(m.label(("Bu fiyata kârın: " if k >= 0 else "Bu fiyata zararın: ") + Data.money(absi(k)), 30, m.MUTED))
	if c.listed > b.offer:
		if m.offer_val < b.offer or m.offer_val > c.listed:
			m.offer_val = mini(c.listed, int(round(b.offer * 1.06 / 1000.0) * 1000))
		var lab: Label = m.label(Data.money(m.offer_val), 56, m.INK, true)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var sl := HSlider.new()
		sl.min_value = b.offer
		sl.max_value = c.listed
		sl.step = 1000
		sl.value = m.offer_val
		m._slider(sl)
		sl.value_changed.connect(func(x):
			m.offer_val = int(x)
			lab.text = Data.money(x))
		m.body.add_child(lab)
		m.body.add_child(m.row([m._small("-1.000", func(): sl.value -= 1000), sl, m._small("+1.000", func(): sl.value += 1000)]))
		m.foot.add_child(m.button("Bunu iste", func(): ask_for(m.offer_val), m.PETROL))
	m.foot.add_child(m.button("El sıkış, sat", func():
		Game.sell(c, b)
		sold(), m.GREEN))
	m.foot.add_child(m.button("Vazgeç", end, Color("e6d9b8")))

func answer(d: String) -> void:
	var r := Game.reassure(c, b, d)
	m.play("good" if r.up > 0 else "bad")
	man.gesture("evet" if r.up > 0 else "hayir")
	speak(r.text)
	if r.up > 0:
		m.toast("Teklif %s arttı" % Data.money(r.up))

func ask_for(price: int) -> void:
	match Game.counter_buyer(c, b, price):
		"ok":
			sold()
		"left":
			m.play("bad")
			man.gesture("hayir")
			phase = "leave"
			m.screen = "visit"
			speak(bye_of(b.name))
			# Sen beklemezsin: sahne kapanır, vedası arkadan duyulur.
			Konus.place = ""
			t = 2.0
		"counter":
			man.gesture("omuz")
			speak("%s olsun, daha çıkmam." % Data.money(b.offer))

# --- Satış: el sıkışır, biner, gider ---
func sold() -> void:
	m.play("cash")
	phase = "take"
	gone_m = 0
	v = 0
	man.gesture("evet")
	var tf := car.global_transform
	m.world.city.take(int(c.id))
	m.world.city.skip = -1
	m.world.city.add_child(car)
	car.global_transform = tf
	m.screen = "visit"
	t = maxf(1.8, speak("Anlaştık, hayırlı olsun!"))
	todo = [_ring(6)]
	set_meta("ask", false)

func _take(dt: float) -> void:
	t -= dt
	if t > 0:
		_face(me, dt)
		return
	if man.visible:
		var door := _ring(6)
		if (_ok(door) and not _go(door, dt)) and t > -6:
			return
		man.visible = false
		t = 0
		m.play("door_close")
		m.play("engine")
		car.lights(false, false)
		return
	if t > -1.0:
		return
	v = minf(9, v + dt * 2.6)
	gone_m += v * dt
	var f := _dir(ang)
	var p: Vector3
	if home:
		# Dükkânın önünden sağ şeride süzülür.
		var k := clampf(gone_m / 14.0, 0, 1)
		var lane: float = m.world.town_pos(World.GARAGE.x, World.GARAGE.y + 1).z - 1.75
		p = at + f * gone_m
		p.z = lerpf(at.z, lane, smoothstep(0, 1, k))
	else:
		p = at + f * minf(gone_m, 1000)
		if m.world.blocked(p + f * 3.0, 0.8):
			gone_m = 60
	var d := p - Vector3(car.position.x, 0, car.position.z)
	car.position.x = p.x
	car.position.z = p.z
	if d.length() > 0.002:
		m.world.city.settle(car, atan2(-d.z, d.x), dt)
	car.roll(v * dt)
	if gone_m > 5 and not get_meta("ask", false):
		_sold_box()
	if gone_m > 45:
		car.visible = false

func _sold_box() -> void:
	set_meta("ask", true)
	var k := Game.profit_at(c, b.offer)
	m.ask("Satıldı!", "%s, %s karşılığında %s aldı.\n\n%s" % [m.model_name(c), Data.money(b.offer), b.name, ("Kârın: " if k >= 0 else "Zararın: ") + Data.money(absi(k)) + ("\n\n%s bahşiş bıraktı: “%s”" % [Data.money(b.tip), b.thanks] if b.has("tip") else "")], [["Bereket versin", func():
		end()
		Store.rest(Callable())]] + m.gift("tip", "alıcı %s bahşiş versin" % Data.money(Game.tip_of(b.offer)), func():
		Game.take_tip(b.offer)
		m.play("cash")
		end(), end))

## Sahneyi toplar; satılmadıysa araba dükkâna geri girer.
func end() -> void:
	if phase == "":
		return
	var was_home := home
	if phase == "take" and is_instance_valid(car):
		car.queue_free()
	elif is_instance_valid(car):
		car.close_all()
	phase = ""
	car = null
	if is_instance_valid(man):
		man.queue_free()
	man = null
	m.outside.me.look_at_me = null
	if c.get("show", false):
		c.erase("show")
		c.erase("out")
		Game.commit()
	var mine: bool = c in Game.s.garage
	if not mine:
		m.cur = {}
	m.outside.pos = me
	Game._over(b)
	if mine:
		c.buyers.erase(b)
	Game.tick(12)
	m.world.city.sync()
	if was_home and came.w == "mech":
		m.where = "mech"
		m.home()
	elif was_home and came.w == "out" and came.pos != Vector3.ZERO:
		m.outside.enter(came.pos, came.face)
	elif was_home:
		if mine:
			m.go("garage", c)
		else:
			m.go("room")
	else:
		m.outside.enter(me)
