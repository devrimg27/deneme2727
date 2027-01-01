class_name Fragman
extends Control
## Açılış fragmanı: "Yadigâr" hikâyesini bir buçuk dakikada anlatır. Sahneler oyunun kendi şehrinde, o anda oynar.
## Sonu ele vermez; Necati Usta anlatır, müzik tools/make_fragman_ses.py ile üretilir.

## süre, ne: sahneyi kuran işlev, söz: Necati Usta'nın sesi ve altyazı, başlık: ortada iri yazı
const SHOTS := [
	{"t": 5.0, "what": "black", "say": "Bak evlat, sana bir hikâye anlatayım.", "big": "1974"},
	{"t": 7.5, "what": "old_car", "say": "Deden Osman Usta bu arabayı kendi elleriyle topladı. Adını Yadigâr koydu."},
	{"t": 5.0, "what": "thief", "say": "Sonra ortağı kasayı alıp kayboldu."},
	{"t": 7.5, "what": "alone", "say": "Deden kimseye borçlu kalmadı. Canı gibi sevdiği Yadigâr'ı parça parça sattı."},
	{"t": 7.5, "what": "today", "say": "Yıllar geçti. O dükkân artık senin. Yarım kalan hikâye de.", "big": "BUGÜN"},
	{"t": 2.5, "what": "kule", "say": "Direksiyonu saatçide, motoru okulda, kaportası limanda. Hepsi bu şehirde seni bekliyor."},
	{"t": 2.5, "what": "okul", "say": ""},
	{"t": 2.5, "what": "liman", "say": ""},
	{"t": 2.5, "what": "fener", "say": ""},
	{"t": 7.5, "what": "rival", "say": "Ama karşında Tayfun var. Dükkânını istiyor. Ve bilmediği bir sır var."},
	{"t": 2.5, "what": "road", "say": "Al, topla, sat. Dürüst ol ya da hileye sap. Her seçimin bir bedeli var."},
	{"t": 2.5, "what": "deal", "say": ""},
	{"t": 2.5, "what": "police", "say": ""},
	{"t": 2.5, "what": "race", "say": ""},
	{"t": 7.5, "what": "night", "say": "Bir gece, koca bir mahalle ve sıkılacak son bir cıvata."},
	{"t": 7.5, "what": "start", "say": "Yadigâr yeniden çalışacak mı? Cevabını sen yazacaksın."},
	{"t": 15.0, "what": "logo", "say": ""}]
## Eski günlerin rengi: kahverengi tonlar, kenarlarda karartı, hafif tanecik.
const OLD := "shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear;
uniform float seed = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
void fragment() {
	vec3 c = texture(scr, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	g = mix(g, smoothstep(0.0, 1.0, g), 0.5);
	vec3 s = mix(vec3(0.07, 0.045, 0.03), vec3(1.0, 0.9, 0.72), g);
	vec2 d = SCREEN_UV - 0.5;
	s *= 1.0 - dot(d, d) * 1.5;
	s += (h(floor(SCREEN_UV * vec2(640.0, 360.0))) - 0.5) * 0.07;
	COLOR = vec4(mix(s, c, 0.1), 1.0);
}"

var m
var at := -1
var t := 0.0
var clock := 0.0
var cars := {}
var folk := {}
var used := []
var jobs: Array[Callable] = []
var over := false
var bar_t: ColorRect
var bar_b: ColorRect
var dark: ColorRect
var tone: ColorRect
var line: Label
var big: Label
var skip_b: Button
var go_b: Button
var logo: TextureRect
var song: AudioStreamPlayer
var fx := {}
var lamp: OmniLight3D
var done_cb: Callable
var move := Callable()
## Kamera: [nereden, nereye, bakış başı, bakış sonu, görüş açısı]
var view := []

func setup(main, cb: Callable) -> Fragman:
	m = main
	done_cb = cb
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tone = _rect(Color.WHITE)
	var mt := ShaderMaterial.new()
	mt.shader = Shader.new()
	mt.shader.code = OLD
	tone.material = mt
	tone.visible = false
	dark = _rect(Color.BLACK)
	bar_t = _rect(Color.BLACK)
	bar_b = _rect(Color.BLACK)
	line = m.label("", 40, m.CREAM, true)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(line)
	big = m.label("", 150, Color("f5e6c8"), true)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(big)
	logo = TextureRect.new()
	logo.texture = load("res://kapak/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.visible = false
	add_child(logo)
	skip_b = m.button("Geç", finish, Color(m.PETROL, 0.8))
	add_child(skip_b)
	go_b = m.button("Hikâyen başlasın", finish, m.YELLOW)
	go_b.visible = false
	add_child(go_b)
	for k in ["mars", "engine", "loop_siren", "korna"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://audio/%s.wav" % k)
		add_child(p)
		fx[k] = p
	fx.engine.stream = load("res://audio/motor/m_cekirge_0.wav")
	fx.engine.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	fx.engine.stream.loop_end = fx.engine.stream.data.size() / 2
	song = AudioStreamPlayer.new()
	song.stream = load("res://audio/fragman.ogg")
	song.volume_db = -5
	add_child(song)
	lamp = OmniLight3D.new()
	lamp.light_color = Color("ffc37a")
	lamp.omni_range = 11
	lamp.visible = false
	m.add_child(lamp)
	# Oyuncular siyah ekran arkasında birer birer hazırlanır, film takılmaz.
	for q in [["yadigar", {"model": "cekirge", "color": "Yarış kırmızısı", "rim": "klasik", "plate": "34 YDG 74", "year": 1974}], ["lux", {"model": "makam", "color": "Siyah"}], ["ben", {"model": "karayel", "color": "Turuncu"}], ["foe", {"model": "firtina", "color": "Beyaz"}]]:
		jobs.append(func(): _car(q[0], q[1]))
	jobs.append(func(): _car("polis", City.service_car("polis", 5)))
	for w in ["y6", "kemal", Dress.WHO[Game.s.me.kim].model, "cengiz", "bekir", "riza", "haydar", "y1", "mert"]:
		jobs.append(func(): _man(w))
	return self

func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r

func _car(k: String, d: Dictionary) -> void:
	var c := {"id": -950 - cars.size(), "defects": [], "plate": "34 HZ %d" % (100 + cars.size())}
	c.merge(d, true)
	var n: Car = Car.new().build(c)
	n.visible = false
	m.add_child(n)
	cars[k] = n

func _man(k: String) -> void:
	var h := Human.new().build(k)
	h.visible = false
	m.add_child(h)
	folk[k] = h

func street() -> Vector3:
	return World.new_pos(World.GARAGE.x, World.GARAGE.y + 1)

## Sahneye çıkar: angle araba için yol yönü, insan için baktığı yön (0: +z).
func put(n: Node3D, p: Vector3, angle := 0.0) -> Node3D:
	n.visible = true
	n.position = p
	n.rotation = Vector3(0, angle, 0)
	used.append(n)
	if n is Human:
		n.speed = 0.0
		n.talking = 0.0
		n.pose = ""
		n.look_at_me = null
	return n

func walk(h: Human, v: Vector3, dt: float) -> void:
	h.speed = v.length()
	h.rotation.y = atan2(v.x, v.z)
	h.position += v * dt

func drive(c: Car, v: float, dt: float) -> void:
	c.position += Vector3(cos(c.rotation.y), 0, -sin(c.rotation.y)) * v * dt
	c.roll(v * dt)

func light(k: float) -> void:
	World.daylight(m.env, m.sun, k)
	Cami.glow(get_tree(), k)
	for c in cars.values():
		c.night_lights(k > 0.35 and c != cars.get("yadigar"))

func cut() -> void:
	for n in used:
		if is_instance_valid(n):
			n.visible = false
	used.clear()
	move = Callable()
	view = []
	lamp.visible = false
	fx.loop_siren.stop()
	var q: Dictionary = SHOTS[at]
	if at > 0:
		_scene_city(not q.what in ["old_car", "thief", "alone"])
	tone.visible = q.what in ["old_car", "thief", "alone"]
	call("_" + q.what)
	big.text = q.get("big", "")
	if q.say != "":
		line.text = q.say
		Konus.say(q.say, "necati", "tanit")
	elif q.what == "logo":
		line.text = ""

## Geçmişte bugünün trafiği ve insanı görünmez.
func _scene_city(on: bool) -> void:
	m.town.city.visible = on

func step(dt: float) -> void:
	if over:
		return
	var vs := size
	var h := roundf(vs.y * 0.115)
	bar_t.size = Vector2(vs.x, h)
	bar_b.position = Vector2(0, vs.y - h * 1.35)
	bar_b.size = Vector2(vs.x, h * 1.35)
	for r in [dark, tone]:
		r.size = vs
	line.position = Vector2(m.edge + 40, vs.y - h * 1.35)
	line.size = Vector2(vs.x - m.edge * 2 - 80, h * 1.35)
	big.position = Vector2(0, vs.y * 0.3)
	big.size = Vector2(vs.x, vs.y * 0.3)
	skip_b.size = Vector2(150, h - 26)
	skip_b.position = Vector2(vs.x - m.edge - 160, 13)
	if at < 0:
		at = 0
		cut()
		if Game.s.sound:
			song.play()
	# Hazırlık bitmeden siyah ekrandan çıkılmaz.
	if not jobs.is_empty():
		jobs.pop_front().call()
	t += dt
	clock += dt
	if t >= SHOTS[at].t and at < SHOTS.size() - 1 and (at > 0 or jobs.is_empty()):
		t = fmod(t - SHOTS[at].t, 1.0) if at > 0 else 0.0
		at += 1
		cut()
	var q: Dictionary = SHOTS[at]
	var u := clampf(t / float(q.t), 0, 1)
	if move.is_valid():
		move.call(dt)
	for n in used:
		if n is Human:
			n.step(dt)
	if not view.is_empty():
		var k := lerpf(u, smoothstep(0, 1, u), 0.5)
		var cam: Camera3D = m.cam
		cam.fov = view[4]
		cam.near = 0.05
		cam.h_offset = 0
		cam.v_offset = 0
		cam.position = view[0].lerp(view[1], k)
		cam.look_at(view[2].lerp(view[3], k))
		m.world.cull(cam.position)
	if at > 0:
		m.town.city.step(dt, m.cam.position)
	tone.material.set_shader_parameter("seed", float(int(clock * 12) % 97))
	# Uzun sahneler karanlıktan açılır, sonunda kararır; kısa sahneler vuruşla kesilir.
	var soft: bool = q.t > 4
	dark.color.a = 1.0 if at == 0 or q.what == "logo" else (maxf(1 - t / 0.7, clampf((t - q.t + 0.45) / 0.45, 0, 1)) if soft else maxf(0, 0.5 - t * 3))
	line.modulate.a = clampf(t / 0.5, 0, 1) if q.say != "" else 1.0
	if q.say != "" and (at + 1 >= SHOTS.size() or SHOTS[at + 1].say != ""):
		line.modulate.a = minf(line.modulate.a, clampf((q.t - t) / 0.4, 0, 1))
	big.modulate.a = clampf(minf(t / 0.8, (3.6 - t) / 0.8), 0, 1)
	if q.what == "logo":
		logo.modulate.a = clampf(t / 0.25, 0, 1)
		var z := 1.0 + 0.05 * exp(-t * 3) + t * 0.004
		logo.size = Vector2(vs.x * 0.62, vs.y * 0.5) * z
		logo.position = Vector2(vs.x, vs.y * 0.86) / 2 - logo.size / 2
		go_b.visible = t > 1.6
		go_b.modulate.a = clampf((t - 1.6) / 0.5, 0, 1)
		go_b.size = Vector2(560, 116)
		go_b.position = Vector2(vs.x / 2 - 280, vs.y * 0.74)
		skip_b.visible = false

func finish() -> void:
	if over:
		return
	over = true
	Konus.hush()
	for n in cars.values() + folk.values() + [lamp]:
		if is_instance_valid(n):
			n.queue_free()
	_scene_city(true)
	World.daylight(m.env, m.sun, Game.night())
	Cami.glow(get_tree(), Game.night())
	done_cb.call()

# --- Sahneler ---
func _black() -> void:
	light(0.0)

func _old_car() -> void:
	light(0.12)
	var g := street()
	put(cars.yadigar, g + Vector3(0, 0, -1.4), 0.32)
	var a := put(folk.y6, g + Vector3(2.9, 0, -2.4), 0.9)
	var b := put(folk.kemal, g + Vector3(-1.4, 0, -3.6), 0.5)
	a.look_at_me = b
	b.talking = 1.0
	view = [g + Vector3(8.5, 1.0, 4.2), g + Vector3(5.6, 1.35, 4.6), g + Vector3(0.6, 0.9, -1.6), g + Vector3(0.6, 0.95, -1.8), 42.0]

func _thief() -> void:
	light(0.72)
	var g := street()
	var k: Human = put(folk.kemal, g + Vector3(1.5, 0, -1.0))
	if not k.has_node("canta"):
		var bag := Car.box(k, Vector3(0.14, 0.34, 0.5), Vector3(-0.34, 0.78, 0.05), Car.mat(Color("5a3a20"), 0.8))
		bag.name = "canta"
	k.get_node("canta").visible = true
	move = func(dt): walk(k, Vector3(3.1, 0, 0.1), dt)
	view = [g + Vector3(-1.2, 0.75, -0.4), g + Vector3(0.6, 0.9, -0.2), g + Vector3(6, 1.0, -0.9), g + Vector3(16, 1.1, -0.5), 46.0]

func _alone() -> void:
	light(0.3)
	if folk.kemal.has_node("canta"):
		folk.kemal.get_node("canta").visible = false
	var g := street()
	var a := put(folk.y6, g + Vector3(-0.6, 0, -2.6), PI / 2)
	a.pose = "dusun"
	put(cars.yadigar, g + Vector3(6.5, 0, 0.6), 0.0)
	move = func(dt): drive(cars.yadigar, minf(t * 1.1, 4.0), dt)
	view = [g + Vector3(-3.6, 1.55, -1.6), g + Vector3(-2.7, 1.6, -2.0), g + Vector3(6, 1.2, -1.2), g + Vector3(8, 1.3, -1.0), 44.0]

func _today() -> void:
	light(0.0)
	var g := street()
	var h: Human = put(folk.oyuncu, g + Vector3(0.4, 0, 3.4), PI)
	move = func(dt): walk(h, Vector3(-0.05, 0, -1.25), dt) if t < 5.2 else h.set("speed", 0.0)
	view = [g + Vector3(1.6, 1.3, 6.6), g + Vector3(2.6, 3.6, 10.5), g + Vector3(0, 1.8, -5), g + Vector3(0, 3.0, -6), 50.0]

func _spot(from: Vector3, to: Vector3, look: Vector3, fov := 50.0) -> void:
	light(0.0)
	view = [from, to, look, look, fov]

func _kule() -> void:
	var p := Story.place("kule")
	_spot(p + Vector3(9, 1.6, 15), p + Vector3(4, 3.0, 13), p + Vector3(0, 9, -6), 58)

func _okul() -> void:
	var p := Story.place("okul")
	_spot(p + Vector3(-15, 3.2, -9), p + Vector3(-10, 3.6, -8), p + Vector3(2, 4.0, 14), 55)

func _liman() -> void:
	var x := World.new_pos(74.5, 0).x
	_spot(Vector3(x + 58, 9, 178), Vector3(x + 46, 11, 172), Vector3(x - 4, 9, 108), 52)

func _fener() -> void:
	var x := World.new_pos(85, 0).x
	_spot(Vector3(x - 24, 5, 184), Vector3(x - 18, 6, 182), Vector3(x, 8.5, 150), 50)

func _rival() -> void:
	light(0.42)
	var p := Story.place("tayfun")
	put(cars.lux, p + Vector3(-2.6, 0, -1.6), -0.5)
	var h: Human = put(folk.cengiz, p + Vector3(0.4, 0, 0.6), 0.15)
	move = func(_dt): h.talking = 0.0
	view = [p + Vector3(3.4, 0.9, 6.4), p + Vector3(1.0, 1.55, 2.9), p + Vector3(-0.8, 1.3, -1), p + Vector3(0.1, 1.55, 0.2), 42.0]

func _road() -> void:
	light(0.0)
	var g := street() + Vector3(-26, 0, 1.75)
	var c: Car = put(cars.ben, g, 0.0)
	move = func(dt):
		drive(c, 13.0, dt)
		var p := c.position
		view = [p + Vector3(5.6, 0.7, 2.7), p + Vector3(5.6, 0.7, 2.7), p + Vector3(0, 0.75, 0), p + Vector3(0, 0.75, 0), 55.0]
	move.call(0.0)

func _deal() -> void:
	light(0.0)
	var g := street() + Vector3(0, 0, -3.8)
	var a: Human = put(folk.oyuncu, g + Vector3(0, 0, 0), PI / 2)
	var b: Human = put(folk.riza, g + Vector3(1.25, 0, 0.1), -PI / 2)
	put(cars.ben, g + Vector3(-0.4, 0, 2.6 - 4.6), 0.12)
	b.talking = 1.0
	a.look_at_me = b
	view = [g + Vector3(2.7, 1.45, 3.0), g + Vector3(2.2, 1.45, 2.6), g + Vector3(0.6, 1.3, 0), g + Vector3(0.6, 1.3, 0), 42.0]

func _police() -> void:
	light(0.3)
	var g := street() + Vector3(-17, 0, 1.75)
	var c: Car = put(cars.polis, g, 0.0)
	if Game.s.sound:
		fx.loop_siren.volume_db = -10
		fx.loop_siren.play()
	move = func(dt): drive(c, 15.0, dt)
	var s := street()
	view = [s + Vector3(4, 0.6, 5.2), s + Vector3(5, 0.6, 5.2), s + Vector3(-15, 0.8, 1.7), s + Vector3(13, 0.8, 1.7), 40.0]

func _race() -> void:
	light(1.0)
	var g := street() + Vector3(-30, 0, 0)
	var a: Car = put(cars.ben, g + Vector3(0, 0, 1.75), 0.0)
	var b: Car = put(cars.foe, g + Vector3(-1.5, 0, -1.75), 0.0)
	move = func(dt):
		drive(a, 17.0, dt)
		drive(b, 17.6, dt)
		var p := a.position + Vector3(0, 0, -1.75)
		view = [p + Vector3(9.5, 1.0, 1.2), p + Vector3(9.5, 1.0, 1.2), p + Vector3(0, 0.6, 0), p + Vector3(0, 0.6, 0), 52.0]
	move.call(0.0)

func _night() -> void:
	light(1.0)
	var g := Story.place("mechanic") + Vector3(0, 0, 0.4)
	var c: Car = put(cars.yadigar, g + Vector3(0, 0, -1.6), 0.25)
	c.open_hood(true)
	var i := 0
	for q in [["bekir", 3.0, -1.6], [Dress.WHO[Game.s.me.kim].model, 2.4, 0.2], ["riza", 0.6, 0.9], ["haydar", -1.6, 0.5], ["y1", -2.8, -0.6], ["cengiz", 1.6, -3.4], ["mert", -1.0, -3.5]]:
		var h: Human = put(folk[q[0]], g + Vector3(q[1], 0, q[2]))
		var d := c.position + Vector3(1.2, 0, 0) - h.position
		h.rotation.y = atan2(d.x, d.z)
		h.talking = 1.0 if i in [0, 3] else 0.0
		h.pose = "dusun" if i == 2 else ""
		i += 1
	lamp.visible = true
	lamp.light_energy = 3.2
	lamp.position = g + Vector3(1.4, 3.0, -0.6)
	view = [g + Vector3(7.4, 2.7, 5.6), g + Vector3(5.2, 1.8, 4.0), g + Vector3(0.4, 0.9, -1.2), g + Vector3(0.8, 0.95, -1.2), 44.0]

func _start() -> void:
	light(0.62)
	var g := street()
	var c: Car = put(cars.yadigar, g + Vector3(0, 0, 0.4), 0.0)
	c.open_hood(false)
	var said := [false, false]
	move = func(_dt):
		if t > 2.3 and not said[0]:
			said[0] = true
			if Game.s.sound:
				fx.mars.play()
		if t > 4.6 and not said[1]:
			said[1] = true
			c.night_lights(true)
			if Game.s.sound:
				fx.engine.play()
		c.chassis.position.y = 0.006 * sin(t * 60) * float(t > 2.3)
	view = [g + Vector3(6.4, 0.55, 1.9), g + Vector3(4.4, 0.6, 1.0), g + Vector3(0, 0.75, 0.4), g + Vector3(0, 0.7, 0.4), 40.0]

func _logo() -> void:
	light(0.62)
	fx.engine.stop()
	logo.visible = true
