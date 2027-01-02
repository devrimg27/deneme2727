class_name Work
extends Node
## Elle yapılan işler: köpük, tazyikli su, boya tabancası, far cilası, somun sökme ve parça takma.
## Para ve kusur kuralları game.gd'dedir, burası yalnızca dokunmayı ve görüntüyü yönetir.

var m: Node
var kind := ""
var part := ""
var node: Node3D
var out := Vector3.ZERO
var home := Vector3.ZERO
var nuts := []
var phase := ""
var c := {}
var prog := 0.0
var wait := 0.0
var turn := 0.0
var rub := 0.0
var last := Vector2.ZERO
var bar: ProgressBar
var engine_block: Node3D
var jack: Node3D
var rest: Node3D
var loop: AudioStreamPlayer
var hiss := 0.0

const TITLES := {"foam": ["Köpükle", "Köpüğü bütün arabaya sık. Döndürüp her yanını kapla."], "water": ["Tazyikli su", "Şimdi suyu tut, köpükle birlikte kir de aksın."],
	"spray": ["Boya tabancası", "Tabancayı gezdir, boş yer kalmasın."], "polish": ["Far cilası", "Parmağınla farın üstünü ov, sarılık gitsin."],
	"rims": ["Jant parlatma", "Parmağınla jantın üstünü ov, fren tozu çıksın."]}

func _ready() -> void:
	loop = AudioStreamPlayer.new()
	loop.volume_db = -10
	add_child(loop)

func active() -> bool:
	return kind != ""

# --- Neresi elle yapılabilir ---
static func can(car: Car, job: String) -> bool:
	match job:
		"wheel":
			return not car.wheels.is_empty()
		"lamp":
			return car.parts.has("lampl")
		"bumper":
			return car.parts.has("bumperf")
		"engine":
			return car.can_open(car.bay)
	return false

func surface(k: String, car: Dictionary) -> void:
	c = car
	kind = k
	prog = 0.0
	var n: Car = m.car_node
	n.close_all()
	n.solid()
	n.clear_mask()
	m.auto_turn = false
	turn = 0.12 if k == "polish" else 0.75
	m.pitch = 0.12 if k in ["polish", "rims"] else 0.3
	if k == "rims":
		done = [0.0, 0.0]
		lamp = 0
		_look_rim()
	if k == "polish":
		done = [0.0, 0.0]
		lamp = 0
		# Kırık far cilayla açılmaz, onu atla.
		if "lamp" in c.defects:
			lamp = 0 if Car.lamp_side(c) == "lampr" else 1
			done[1 - lamp] = 1.0
		_look_lamp()
	_tint()
	m.go("job")

var done := [0.0, 0.0]
var lamp := 0

## Kamera ovulacak farın dibine girer.
func _look_lamp() -> void:
	var n: Car = m.car_node
	m.focus = n.lamp_spots()[lamp] + n.chassis.position
	m.focus_dist = 1.35
	turn = 0.3 if lamp == 1 else -0.3

func _look_rim() -> void:
	var n: Car = m.car_node
	node = n.wheels.filter(func(w): return w.position.z > 0 and (w.position.x > 0) == (lamp == 0))[0]
	m.focus = node.position
	m.focus_dist = 1.7
	turn = PI / 2 + (-0.2 if lamp == 0 else 0.2)

func _tint() -> void:
	m.foam.tint = {"foam": Color(1, 1, 1, 0.85), "water": Color(0.75, 0.88, 1.0, 0.6), "polish": Color(1.0, 0.93, 0.6, 0.6), "rims": Color(0.85, 0.9, 1.0, 0.6)}.get(kind, Color(1, 1, 1, 0.5))
	if kind == "spray":
		m.foam.tint = Color(Data.rgb(c.color), 0.55)
	var s := "loop_water" if kind in ["foam", "water"] else "loop_spray"
	var w: AudioStreamWAV = load("res://audio/%s.wav" % s)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = w.data.size() / 2
	loop.stream = w

## Boya parası ödenmiştir; eski renk gövdede kalır, tabanca yeni rengi üstüne atar.
func spray(car: Dictionary, old: Dictionary) -> void:
	m.car_node.refresh(old)
	surface("spray", car)
	for p in m.car_node.paints.values():
		p.set_shader_parameter("coat", Data.rgb(car.color))

# --- Parça sökme ---
func unbolt(job: String, car: Dictionary, which := "") -> void:
	c = car
	kind = "bolt"
	phase = "loosen"
	var n: Car = m.car_node
	n.close_all()
	n.solid()
	n.set_meta("busy", true)
	m.auto_turn = false
	var spots := []
	var size := 0.02
	match job:
		"wheel":
			part = which if which.begins_with("wheel") else "wheel0"
			node = n.wheels[int(part.right(1))]
			var s := signf(node.position.z)
			out = Vector3(0, 0, s)
			var b: AABB = node.mesh.get_aabb()
			for i in 5:
				spots.append(Vector3(cos(TAU * i / 5 + 0.3) * b.size.y * 0.055 * node.scale.x, sin(TAU * i / 5 + 0.3) * b.size.y * 0.055 * node.scale.x, s * 0.34 * node.scale.z))
			turn = s * PI / 2 - 0.25
			m.pitch = 0.12
			_lift(n)
		"lamp", "bumper":
			part = Car.lamp_side(car) if job == "lamp" else "bumperf"
			node = n.parts[part]
			var b: AABB = node.get_meta("box")
			out = Vector3(1, 0, 0)
			var k := 0.42 if job == "lamp" else 0.3
			for z in [-1, 1]:
				for y in [-1, 1]:
					spots.append(Vector3(b.end.x, b.size.y * k * y, b.size.z * k * z))
			turn = 0.35 * signf(node.position.z) if job == "lamp" else 0.3
			m.pitch = 0.15
		"engine":
			part = "engine"
			n.open_hood(true)
			_engine(n)
			node = engine_block
			out = Vector3(0, 1, 0)
			for x in [-1, 1]:
				for z in [-1, 1]:
					spots.append(Vector3(0.118 * x, -0.02, 0.27 * z))
			size = 0.018
			turn = 0.35 if n.bay == "hood" else PI - 0.35
			m.pitch = 0.85
	home = node.position
	m.focus = node.position + (n.chassis.position if node.get_parent() != n else Vector3.ZERO) + (Vector3(0, n.position.y, 0))
	m.focus_dist = {"wheel": 2.6, "lamp": 2.2, "bumper": 4.6, "engine": 2.7}[job]
	nuts = []
	for p in spots:
		var g := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = size
		cm.bottom_radius = size
		cm.height = size * 1.3
		cm.radial_segments = 6
		cm.rings = 1
		g.mesh = cm
		g.material_override = Car.mat(Color("d8b04a"), 0.25, 0.8)
		node.get_parent().add_child(g)
		g.position = home + p
		g.quaternion = Quaternion(Vector3.UP, out)
		nuts.append({"n": g, "at": home + p, "in": true})
	set_meta("job", job)
	if job == "bumper" and "bumper_off" in car.defects:
		# Tampon zaten kopmuş: sökecek bir şey yok, yenisi takılır.
		for q in nuts:
			q.in = false
			q.n.visible = false
		node.visible = false
		phase = "choose"
	m.go("job")

func _lift(n: Car) -> void:
	jack = Node3D.new()
	n.add_child(jack)
	var at := Vector3(node.position.x - signf(node.position.x) * 0.5, 0, node.position.z * 0.72)
	Car.box(jack, Vector3(0.34, 0.05, 0.2), at + Vector3(0, -0.1, 0), Car.mat(Color("b5402e"), 0.4, 0.3))
	Car.cyl(jack, 0.035, 0.3, at + Vector3(0, 0.05, 0), Car.mat(Color("aeb4b6"), 0.25, 0.9))
	n.create_tween().tween_property(n, "position:y", 0.13, 0.5)

func _engine(n: Car) -> void:
	engine_block = Node3D.new()
	# Külbütör kapağı: motorun üstünde, dört somunla tutar.
	var red := Car.mat(Color("8c2f22"), 0.45, 0.3)
	Car.box(engine_block, Vector3(0.2, 0.07, 0.56), Vector3.ZERO, red)
	Car.box(engine_block, Vector3(0.28, 0.025, 0.62), Vector3(0, -0.045, 0), Car.mat(Color("3a3d3f"), 0.5, 0.6))
	for i in 5:
		Car.box(engine_block, Vector3(0.15, 0.014, 0.03), Vector3(0, 0.042, -0.2 + i * 0.1), Car.mat(Color("b9bdbf"), 0.3, 0.8))
	Car.cyl(engine_block, 0.035, 0.05, Vector3(0.0, 0.06, 0.25), Car.mat(Color("1b1c1e"), 0.6))
	n.chassis.add_child(engine_block)
	var h: Vector3 = n.parts[n.bay].get_meta("home")
	engine_block.position = Vector3((h.x + n.half) / 2 - 0.05, h.y - 0.14, 0)
	if n.bay == "trunk":
		var b: AABB = n.parts.trunk.get_meta("box")
		engine_block.position = Vector3(h.x + b.get_center().x, h.y - 0.17, 0)
		rest = Car.box(n.chassis, Vector3(0.3, 0.3, 0.6), engine_block.position - Vector3(0, 0.21, 0), Car.mat(Color("2c2f31"), 0.6, 0.5))

func _tap_nut(p: Vector2) -> void:
	var best := {}
	var bd := 95.0
	for q in nuts:
		if q.in != (phase == "loosen"):
			continue
		var d: float = m.screen_at(q.n.global_position if q.in else node.get_parent().to_global(q.at)).distance_to(p)
		if d < bd:
			bd = d
			best = q
	if best.is_empty():
		return
	m.play("ratchet")
	var g: Node3D = best.n
	var loosen := phase == "loosen"
	best.in = not loosen
	g.visible = true
	var t := g.create_tween().set_parallel()
	var spin := Quaternion(Vector3.UP, out)
	t.tween_method(func(a: float): g.quaternion = Quaternion(out, a) * spin, 0.0 if loosen else 9.0, 9.0 if loosen else 0.0, 0.35)
	t.tween_property(g, "position", best.at + (out * 0.16 if loosen else Vector3.ZERO), 0.35)
	if loosen:
		t.chain().tween_callback(func(): g.visible = false)
	if nuts.all(func(q): return q.in != loosen):
		if loosen:
			phase = "pull"
		else:
			_done()
			return
	_text()

func _pull() -> void:
	phase = "choose"
	m.play("clunk")
	var t := node.create_tween()
	t.tween_property(node, "position", home + out * (0.8 if get_meta("job") == "engine" else 0.7), 0.45).set_trans(Tween.TRANS_CUBIC)
	t.tween_callback(func(): node.visible = false)
	m.draw_screen()

func _push() -> void:
	phase = "busy"
	node.visible = true
	m.car_node.refresh(c)
	var t := node.create_tween()
	t.tween_property(node, "position", home, 0.45).set_trans(Tween.TRANS_CUBIC)
	t.tween_callback(func():
		m.play("clunk")
		phase = "tighten"
		for q in nuts:
			q.n.visible = true
			q.n.position = q.at + out * 0.05
		m.draw_screen())

func _done() -> void:
	var job: String = get_meta("job")
	m.play("good")
	stop()
	m.go("garage", c)
	m.toast({"wheel": "Teker takıldı, diğer üçünü çırak halletti.", "lamp": "Far yerinde, pırıl pırıl.", "bumper": "Tampon sapasağlam oturdu.", "engine": "Motor toplandı."}[job], 2.6)

## Her işin sonunda sahneyi eski hâline getirir.
func stop() -> void:
	var n: Car = m.car_node
	if kind == "bolt" and is_instance_valid(node):
		node.visible = true
		node.position = home
		for q in nuts:
			q.n.queue_free()
		if part == "engine":
			engine_block.queue_free()
			if is_instance_valid(rest):
				rest.queue_free()
		if is_instance_valid(jack):
			jack.queue_free()
		n.create_tween().tween_property(n, "position:y", 0.0, 0.3)
		n.remove_meta("busy")
	nuts = []
	n.close_all()
	n.clear_mask()
	n.refresh(c)
	m.thumbs.erase(c.id)
	m.focus = null
	m.yaw = 0.75
	m.pitch = 0.2
	kind = ""
	loop.stop()
	m.foam.jet = Vector2.INF

func quit() -> void:
	var sprayed := kind == "spray"
	stop()
	if m.stage != Vector3.ZERO:
		m.leave_wash()
		return
	m.go("garage", c)
	if sprayed:
		m.toast("Kalanını çırak boyadı.")

# --- Dokunma ---
func press(p: Vector2) -> void:
	last = p
	if kind == "bolt":
		if phase in ["loosen", "tighten"]:
			_tap_nut(p)
		elif phase == "pull":
			_pull()
	else:
		drag(p, Vector2.ZERO)

func drag(p: Vector2, rel: Vector2) -> void:
	if kind == "bolt" or kind == "":
		return
	var hit: Dictionary = m.pick(p)
	m.foam.jet = p if not kind in ["polish", "rims"] else Vector2.INF
	hiss = 0.18
	if kind == "rims":
		var at: Vector2 = m.screen_at(node.global_position)
		if p.distance_to(at) < 330:
			m.foam.add(p)
			done[lamp] = minf(1, done[lamp] + minf(rel.length(), 120) / 3600.0)
			m.car_node.dull(1.0 - (done[0] + done[1]) / 2)
			bar.value = done[lamp]
			if done[lamp] >= 1:
				if done[1 - lamp] >= 1:
					_finish()
				else:
					m.play("good")
					lamp = 1 - lamp
					_look_rim()
					m.toast("Ayna gibi! Şimdi öbür jant. Diğer yanı çırak hallediyor.")
					bar.value = done[lamp]
		return
	if hit.is_empty():
		return
	m.foam.add(p)
	if kind == "polish":
		if hit.pos.distance_to(m.car_node.lamp_spots()[lamp]) < 0.42:
			done[lamp] = minf(1, done[lamp] + minf(rel.length(), 120) / 3600.0)
			m.car_node.refresh(c, -1, -1, [1 - done[0], 1 - done[1]])
			bar.value = done[lamp]
			if done[lamp] >= 1:
				if done[1 - lamp] >= 1:
					_finish()
				else:
					m.play("good")
					lamp = 1 - lamp
					_look_lamp()
					m.toast("Bu far cam gibi oldu, sıra ötekinde.")
					bar.value = done[lamp]
		return
	# Hızlı harekette aradaki yerler atlanmasın.
	var steps := clampi(int(p.distance_to(last) / 70), 1, 4)
	for i in steps:
		var h: Dictionary = hit if i == steps - 1 else m.pick(last.lerp(p, float(i + 1) / steps))
		if h.is_empty():
			continue
		match kind:
			"foam":
				m.car_node.dab(h.pos, h.normal, 0.42, 1, 0.6)
			"water":
				m.car_node.dab(h.pos, h.normal, 0.4, 0, 0.7)
				m.car_node.dab(h.pos, h.normal, 0.4, 1, -0.9)
			"spray":
				m.car_node.dab(h.pos, h.normal, 0.32, 2, 0.45)
	last = p

func release() -> void:
	m.foam.jet = Vector2.INF

func step(dt: float) -> void:
	m.yaw = lerp_angle(m.yaw, turn, minf(1, dt * 5))
	hiss -= dt
	var want: bool = hiss > 0 and Game.s.sound
	if want != loop.playing:
		if want:
			loop.play()
		else:
			loop.stop()
	if not kind in ["foam", "water", "spray"]:
		return
	wait -= dt
	if wait > 0 or hiss <= 0:
		return
	wait = 0.2
	prog = m.car_node.covered({"foam": 1, "water": 0, "spray": 2}[kind]) / 0.8
	bar.value = prog
	if prog >= 1:
		_finish()

func _finish() -> void:
	if kind == "foam":
		m.play("good")
		kind = "water"
		prog = 0
		_tint()
		for y in m.car_node.mask.get_height():
			for x in m.car_node.mask.get_width():
				m.car_node.mask.set_pixel(x, y, Color(0, 1, 0))
		m.car_node.mask_tex.update(m.car_node.mask)
		m.draw_screen()
		return
	var was := kind
	if was == "water":
		Game.clean(c, "dirt")
	elif was == "polish":
		Game.use_kit("far_kit")
		Game.clean(c, "fog")
	elif was == "rims":
		Game.use_kit("jant_kit")
		Game.clean(c, "rims")
	stop()
	m.play("good")
	if m.stage != Vector3.ZERO:
		m.leave_wash()
	else:
		m.go("garage", c)
	m.toast({"water": "Pırıl pırıl oldu!", "polish": "Farlar cam gibi!", "rims": "Jantlar ayna gibi!", "spray": "Tertemiz %s oldu!" % String(c.color).to_lower()}[was])

# --- Alt panel ---
var info: Label

func _text() -> void:
	if not is_instance_valid(info):
		return
	var left := nuts.filter(func(q): return q.in == (phase == "loosen")).size()
	info.text = {"loosen": "Somunlara dokunup sök. Kalan: %d" % left, "pull": "Şimdi parçaya dokunup çek.", "tighten": "Somunları sık. Kalan: %d" % left}.get(phase, "")

func draw() -> void:
	if kind == "bolt":
		var job: String = get_meta("job")
		m.body.add_child(m.label({"wheel": "Teker sökme", "lamp": "Far değişimi", "bumper": "Tampon değişimi", "engine": "Motor tamiri"}[job], 44, m.INK, true))
		if phase == "choose":
			_shop(job)
			return
		info = m.label("", 34)
		m.body.add_child(info)
		_text()
		if phase == "loosen":
			m.foot.add_child(m.button("Vazgeç", quit, m.PETROL))
		return
	m.body.add_child(m.label(TITLES[kind][0], 44, m.INK, true))
	m.body.add_child(m.label(TITLES[kind][1], 32))
	bar = m._bar(m.GREEN, 26)
	bar.value = done[lamp] if kind in ["polish", "rims"] else prog
	m.body.add_child(bar)
	if kind == "rims":
		pass
	elif kind == "polish":
		m.foot.add_child(m.button("Öteki far", func():
			lamp = 1 - lamp
			_look_lamp()
			bar.value = done[lamp], m.PETROL))
	else:
		m.foot.add_child(m.button("Sola dön", func(): turn += PI / 3, m.PETROL))
		m.foot.add_child(m.button("Sağa dön", func(): turn -= PI / 3, m.PETROL))
	m.foot.add_child(m.button("Bırak", quit, Color("e6d9b8")))

func _shop(job: String) -> void:
	var any := false
	for d in Data.DEFECTS:
		if d in c.defects and Data.DEFECTS[d].get("job", "") == job:
			any = true
			var got: String = c.get("parts", {}).get(d, "")
			m.body.add_child(m.card([m.label(Data.DEFECTS[d].name, 36, m.INK, true),
				m.button("Bagajdaki %s parçayı kullan" % ("çıkma" if got == "used" else "sıfır"), _use.bind(d), m.GREEN) if got != "" else m.label("Parçası yok. Oto yedek parçacıdan ya da hurdacıdan al.", 30, m.RED)]))
	if job == "wheel":
		m.body.add_child(m.label("Jantlar", 36, m.INK, true))
		for id in Data.RIMS:
			if id == c.get("rim", "stok") or Data.RIMS[id].has("pack"):
				continue
			m.body.add_child(m.button("%s: %s" % [Data.RIMS[id].name, Data.money(Game.rim_cost(c, id)) if id != "stok" else "bedava"], func():
				if Game.set_rim(c, id):
					m.play("cash")
					_push()
				else:
					m.toast("Paran yetmiyor."), Color("e6d9b8")))
	if "bumper_off" in c.defects and job == "bumper":
		m.foot.add_child(m.button("Vazgeç", quit, m.PETROL))
	else:
		m.foot.add_child(m.button("Parçayı yerine tak", _push, m.YELLOW))

func _use(d: String) -> void:
	match Game.hand_fix(c, d):
		"bad":
			m.play("bad")
			m.toast("Çıkma parça bozuk çıktı! Yenisini almak lazım.", 3)
		"ok":
			m.play("clunk")
			m.toast(Data.DEFECTS[d].name + ": yeni parça hazır, şimdi yerine tak.")
	m.draw_screen()
