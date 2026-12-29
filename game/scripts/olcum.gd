class_name Olcum
extends Node
## "Telefonumu ölç": sokakta sabit bir köşeye bakar, yükleri tek tek kapatıp kare süresini ölçer.
## Sonuç yalnız ekranda ve oyuncunun kendi yazacağı mailde görünür; oyun bir yere göndermez.

const WAIT := 0.7 # kapatınca oturması için
const LONG := 2.3 # ölçme süresi
const FIRST := 6.0 # şehre çıkınca telefonun yetişmesi için

var m: Node
static var last := "" # son ölçümün yazısı (scripts/lab.gd okur)
var steps := [] # [ad, kapat, aç]
var got := [] # [ad, ms, ekran kartı ms, işlemci ms, çizim, üçgen]
var i := -1
var t := 0.0
var sum := 0.0
var card := 0.0
var cpu := 0.0
var n := 0
var note: Label
var quick := 1.0 # testlerde kısaltılır
var before := []
var trial := -1 # 0 ve üstü: gerçek telefon denemesi (Lab), bu kademede ince ayarlar tek tek denenir

static func run(main: Node, trial := -1) -> Olcum:
	var o := Olcum.new()
	o.trial = trial
	o.m = main
	main.add_child(o)
	o._start()
	return o

func _start() -> void:
	m.modal.visible = false
	before = [Engine.max_fps, m.level, m.screen]
	m.set_process(false)
	m.where = "out"
	m.set_world("town")
	m.town.city.sync()
	var at: Vector3 = m.town.town_pos(World.GARAGE.x, World.GARAGE.y + 1) + Vector3(-14, 2.3, 1.75)
	for k in 90: # arabalar ve insanlar yerleşsin
		m.town.city.step(0.05, at)
	m.show_car({})
	m.cam.fov = 60
	m.cam.global_transform = Transform3D(Basis.IDENTITY, at).looking_at(at + Vector3(20, -1.5, 0.5))
	m.sheet.visible = false
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp := get_viewport()
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	note = Label.new()
	note.add_theme_font_override("font", m.bold)
	note.add_theme_font_size_override("font_size", 44)
	note.add_theme_constant_override("outline_size", 14)
	note.add_theme_color_override("font_outline_color", Color.BLACK)
	note.position = Vector2(60, 40)
	m.ui.get_parent().add_child(note)
	var kind := func(test: Callable) -> Array:
		var l: Array = m.town.find_children("*", "Node3D", true, false).filter(func(q): return q.visible and test.call(q))
		return [_show.bind(l, false), _show.bind(l, true)]
	var trees: Array = (m.town.trees_near + m.town.trees_mid).map(func(q): return q[0])
	steps = [["Her şey açık", Callable(), Callable()],
		["Yarı çözünürlük", func(): vp.scaling_3d_scale *= 0.5, func(): m.quality(m.level)],
		["Arabalar kapalı"] + kind.call(func(q): return q is Car),
		["İnsanlar kapalı"] + kind.call(func(q): return q is Human),
		["Ağaçlar kapalı"] + kind.call(func(q): return q in trees),
		["Uzak ayrıntı kapalı", func(): m.town.detail(0.2), func(): m.town.detail(m.DETAIL[m.level])],
		["Gölge ters", func(): m.sun.shadow_enabled = not m.sun.shadow_enabled, func(): m.quality(m.level)],
		["Işık ve gökyüzü sade", func(): _plain(true), func(): _plain(false)],
		["Yalnız gökyüzü kapalı", func(): m.env.background_mode = Environment.BG_COLOR, func(): m.env.background_mode = Environment.BG_SKY],
		["Yalnız sis kapalı", func(): _fog(false), func(): _fog(true)],
		["Öteki renk tonu", func(): _other(not World.lite), func(): _other(not World.lite)],
		["Renk tonu sade", func(): _tone(true), func(): _tone(false)],
		["Şehrin yapıları kapalı"] + kind.call(func(q): return q is GeometryInstance3D and q.get_parent() == m.town and not q in trees),
		["Arayüz kapalı", func(): m.ui.visible = false, func(): m.ui.visible = true],
		["3 boyut kapalı", func(): vp.disable_3d = true, func(): vp.disable_3d = false],
		["Şehir hareketli", func(): moving = true, func(): moving = false],
		["Yeniden her şey açık", Callable(), Callable()]] # baştakinden çok farklıysa arada telefon yorulmuştur
	if trial >= 0:
		m.quality(trial)
		steps = _tries(trees)
	_next()

## Deneme satırları: her biri tek bir ayarı değiştirir, sonra kademe baştan kurulur.
func _tries(trees: Array) -> Array:
	var vp := get_viewport()
	var back := func(): m.quality(m.level)
	var lines := func(k: float): vp.scaling_3d_scale = clampf(k / minf(DisplayServer.window_get_size().x, DisplayServer.window_get_size().y), 0.35, 1.0)
	var nodes: Array = m.town.find_children("*", "GeometryInstance3D", true, false)
	var full: Array = nodes.filter(func(q): return String(q.name).begins_with("paint"))
	var plain: Array = nodes.filter(func(q): return q.name == &"golge")
	var cast := func(l: Array, how: int):
		for q in l:
			if is_instance_valid(q):
				q.cast_shadow = how
	var casting: Array = nodes.filter(func(q): return q.cast_shadow != 0)
	var kept: Array = casting.map(func(q): return q.cast_shadow)
	var ground: Array = nodes.filter(func(q): return q.get_parent() != null and String(q.name).get_slice("_", 1).begins_with("z"))
	var base := ["Hepsi yeni", Callable(), Callable()]
	return [base,
		["Gölge haritası 2048", func(): RenderingServer.directional_shadow_atlas_set_size(2048, true), back],
		["Araba gölgesi ayrıntılı", func(): cast.call(plain, 0); cast.call(full, 1), func(): cast.call(plain, 3); cast.call(full, 0)],
		["Gölge 70 m", func(): m.sun.directional_shadow_max_distance = 70.0, back],
		["Gölge 40 m", func(): m.sun.directional_shadow_max_distance = 40.0, back],
		["Gölge açık, düşüren yok", func(): cast.call(casting, 0), func():
			for k in casting.size():
				if is_instance_valid(casting[k]):
					casting[k].cast_shadow = kept[k]],
		["Gölge kapalı", func(): m.sun.shadow_enabled = false, back],
		base,
		["İnce iş kapalı", func(): RenderingServer.global_shader_parameter_set("ince", 0.0), back],
		["760 satır", lines.bind(760.0), back],
		["Yaprak ayrıntılı boya", func():
			for q in m.town.leaves:
				q.shader = load("res://scripts/yaprak.gdshader"), back],
		["680 satır", lines.bind(680.0), back],
		["640 satır", lines.bind(640.0), back],
		["Yarı çözünürlük", func(): vp.scaling_3d_scale *= 0.5, back],
		["Yer kapalı", _show.bind(ground, false), _show.bind(ground, true)],
		["Ağaçlar kapalı", _show.bind(trees, false), _show.bind(trees, true)],
		["Sis kapalı", func(): _fog(false), func(): _fog(true)],
		["Uzak ayrıntı 0.55", func(): m.town.detail(0.55), back],
		["Arayüz kapalı", func(): m.ui.visible = false, func(): m.ui.visible = true],
		base]

static func _show(l: Array, on: bool) -> void:
	for q in l:
		if is_instance_valid(q):
			q.visible = on

static func _send(main: Node, say: String) -> void:
	Bildir.kind = 0
	Bildir.draft = say
	Bildir.open(main)

var sky := []
func _plain(on: bool) -> void:
	var e: Environment = m.env
	if on:
		sky = [e.background_mode, e.ambient_light_source, e.fog_enabled]
		e.background_mode = Environment.BG_COLOR
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.fog_enabled = false
	else:
		e.background_mode = sky[0]
		e.ambient_light_source = sky[1]
		e.fog_enabled = sky[2]

func _fog(on: bool) -> void:
	m.env.fog_enabled = on
	World._haze(m.env, m.sun)

## Hızlı ton ile sinema tonu arasında gider gelir.
func _other(on: bool) -> void:
	World.lite = on
	World.daylight(m.env, m.sun, m.night_at)

var tone := 0
func _tone(on: bool) -> void:
	if on:
		tone = m.env.tonemap_mode
	m.env.tonemap_mode = Environment.TONE_MAPPER_LINEAR if on else tone

var moving := false

func _next() -> void:
	if i >= 0:
		got.append([steps[i][0], sum * 1000.0 / maxi(1, n), card / maxi(1, n), cpu / maxi(1, n), load_of(Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), load_of(Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000])
		if steps[i][2].is_valid():
			steps[i][2].call()
	i += 1
	if i >= steps.size():
		_finish()
		return
	note.text = "Telefonun ölçülüyor, dokunma: %d / %d" % [i + 1, steps.size()]
	if steps[i][1].is_valid():
		steps[i][1].call()
	t = 0.0
	sum = 0.0
	card = 0.0
	cpu = 0.0
	n = 0

func _process(dt: float) -> void:
	if i < 0 or i >= steps.size():
		return
	if moving:
		m.town.city.step(minf(dt, 0.05), m.cam.global_position)
	t += dt
	var wait := (FIRST if i == 0 else WAIT) * quick
	if t > wait:
		sum += dt
		n += 1
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()
		card += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if t > wait + LONG * quick and n >= 3:
		_next()

func load_of(what: int) -> int:
	return get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, what)

func text() -> String:
	var l := ["Ölçüm (kademe %d):" % ((trial if trial >= 0 else m.level) + 1)]
	for q in got:
		l.append("%s: %.1f ms (işlemci %.1f, %d çizim, %d bin üçgen%s)" % [q[0], q[1], q[3], q[4], q[5], ", kart %.1f" % q[2] if q[2] > 0 else ""])
	return "\n".join(l)

func _finish() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	Engine.max_fps = before[0]
	note.queue_free()
	m.quality(before[1])
	m.set_process(true)
	m.where = "in"
	m.go("room")
	var say := text()
	last = say
	var base: float = got[0][1]
	m.ask("Ölçüm bitti", "Telefonun bu köşeyi saniyede %d kare çiziyor. Sonucu bize gönderirsen oyunu senin telefonunda da hızlandırırız." % roundi(1000.0 / maxf(base, 0.1)),
		[["Bize gönder", Olcum._send.bind(m, say)], ["Kapat", Callable()]])
	queue_free()
