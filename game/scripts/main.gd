extends Node3D
## Ekranlar, kamera ve dokunma. Kuralların tamamı game.gd içindedir.

const INK := Color("17262b")
const PETROL := Color("12343b")
const CREAM := Color("fff6e5")
const YELLOW := Color("f5b81c")
const RED := Color("c4402c")
const GREEN := Color("2f7d4f")
const MUTED := Color("6b6a60")

var font: FontVariation
var bold: FontVariation
var cam: Camera3D
var world: World
var world_kind := ""
var car_node: Car
var car_id := -1
var yaw := 0.65
var pitch := 0.27
var dist := 9.0
var auto_turn := true

var ui: Control
var hud: PanelContainer
var cash_l: Label
var info_l: Label
var bar: ProgressBar
var sheet: PanelContainer
var body: VBoxContainer
var scroll: ScrollContainer
var foot: HBoxContainer
var pins: Control
var foam: Foam
var toast_l: Label
var modal: Control
var screen := "garage"
var cur := {}
var offer_val := 0
var game_mode := ""
var progress := 0.0
var thumbs := {}
var thumb_vp: SubViewport
var thumb_busy := false
var sounds := {}
var top_pad := 24.0
var catalog := 3

func _ready() -> void:
	get_tree().quit_on_go_back = false
	font = _font(500)
	bold = _font(750)
	_scene()
	_layout()
	for n in ["click", "good", "bad", "cash", "scrub", "engine"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://audio/%s.wav" % n)
		add_child(p)
		sounds[n] = p
	Game.changed.connect(_hud)
	_hud()
	go("garage")
	tip("welcome", "Necati Usta", "Hoş geldin çırak! Bu dükkân artık senin.\n\nUcuza araba al, kusurunu bul, pazarlık et, topla ve kârla sat. Önce İlanlar'a bak.")

func _font(w: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = preload("res://fonts/Baloo2.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
	return f

func play(n: String) -> void:
	if Game.s.sound:
		sounds[n].play()

# --- 3D sahne ---
func _scene() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("6fa9c4")
	sm.sky_horizon_color = Color("f3dfbd")
	sm.ground_bottom_color = Color("8a8272")
	sm.ground_horizon_color = Color("e3d2b2")
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, 0.6, 0)
	sun.light_color = Color("fff0d2")
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 26
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 48
	add_child(cam)
	thumb_vp = SubViewport.new()
	thumb_vp.size = Vector2i(360, 230)
	thumb_vp.own_world_3d = true
	thumb_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	thumb_vp.msaa_3d = Viewport.MSAA_4X
	var tc := Camera3D.new()
	tc.fov = 24
	var te := env.duplicate()
	te.background_mode = Environment.BG_COLOR
	te.background_color = Color("bcd0cd")
	tc.environment = te
	thumb_vp.add_child(tc)
	var tl := DirectionalLight3D.new()
	tl.rotation = Vector3(-0.8, 0.5, 0)
	tl.light_energy = 0.7
	thumb_vp.add_child(tl)
	add_child(thumb_vp)
	tc.look_at_from_position(Vector3(7, 3.0, 8.2), Vector3(0, 0.68, 0))

func set_world(kind: String) -> void:
	if kind == world_kind:
		return
	world_kind = kind
	if world:
		world.queue_free()
	world = World.new()
	add_child(world)
	if kind == "garage":
		world.garage()
	else:
		world.street()

func show_car(c: Dictionary) -> void:
	if c.is_empty():
		if car_node:
			car_node.queue_free()
		car_node = null
		car_id = -1
		return
	if car_id == int(c.id) and car_node:
		car_node.refresh(c)
		if screen != "inspect":
			car_node.smoke.emitting = false
			car_node.open_hood(false)
		return
	if car_node:
		car_node.queue_free()
	car_node = Car.new().build(c)
	add_child(car_node)
	car_id = c.id

func _process(dt: float) -> void:
	if auto_turn and game_mode == "":
		yaw += dt * 0.16
	var vs := ui.size
	_place(vs)
	var cover := clampf((sheet.size.y if sheet.visible else 0.0) / maxf(vs.y, 1), 0, 0.75)
	var need := 2.45 / tan(atan(tan(deg_to_rad(cam.fov / 2)) * vs.x / maxf(vs.y, 1)))
	dist = clampf(need + 0.9, 7.0, 13.5)
	var p := Vector3(cos(yaw) * cos(pitch), sin(pitch), sin(yaw) * cos(pitch)) * dist
	cam.position = p + Vector3(0, 0.6, 0)
	cam.look_at(Vector3(0, 0.6, 0))
	cam.v_offset = -tan(deg_to_rad(cam.fov / 2)) * dist * cover * 0.86
	world.cull(cam.position)
	for b in pins.get_children():
		var w: Vector3 = b.get_meta("pos")
		b.position = cam.unproject_position(w) * vs / Vector2(get_viewport().get_visible_rect().size) - b.size / 2
		b.position.x = clampf(b.position.x, 8, vs.x - b.size.x - 8)
	# Üst üste binen etiketleri dikey olarak ayır.
	var ps := pins.get_children()
	ps.sort_custom(func(a, b): return a.position.y < b.position.y)
	for i in ps.size():
		for j in i:
			if ps[i].get_rect().grow(5).intersects(ps[j].get_rect()):
				ps[i].position.y = ps[j].position.y + ps[j].size.y + 8

## Alt panel ve bildirim, metin satırları kesinleşince her karede yerine oturur.
func _place(vs: Vector2) -> void:
	var limit: float = vs.y * {"market": 0.7, "inspect": 0.4, "garage": 0.4}.get(screen, 0.46)
	scroll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, limit)
	sheet.size = Vector2(vs.x, 0)
	sheet.position = Vector2(0, vs.y - sheet.size.y)
	toast_l.size = Vector2(vs.x - 100, 0)
	toast_l.position = Vector2(50, hud.size.y + 24)

func _unhandled_input(e: InputEvent) -> void:
	if modal.visible:
		return
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if game_mode != "":
			_rub(e)
		else:
			auto_turn = false
			yaw += e.relative.x * 0.006
			pitch = clampf(pitch + e.relative.y * 0.004, 0.08, 0.95)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and not Game.s.is_empty() and Game.autosave:
		Game.save_game()

func back() -> void:
	if modal.visible:
		return
	if game_mode != "":
		end_game(false)
	elif screen in ["inspect"]:
		go("market")
	elif screen in ["sell", "buyers", "market", "catalog"]:
		go("garage")
	else:
		ask("Oyundan çık", "Kaydın hazır, kaldığın yerden devam edersin.", [["Çık", func(): get_tree().quit()], ["Kal", Callable()]])

# --- Arayüz parçaları ---
func style(c: Color, r := 26, pad := 24) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(pad)
	return s

func label(t: String, size := 34, c := INK, heavy := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", bold if heavy else font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_constant_override("line_spacing", -8)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func button(t: String, cb: Callable, c := PETROL, on := true) -> Button:
	var b := Button.new()
	b.text = t
	b.disabled = not on
	b.custom_minimum_size = Vector2(0, 108)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_font_override("font", bold)
	b.add_theme_font_size_override("font_size", 36)
	var fg := INK if c.get_luminance() > 0.45 else CREAM
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.45))
	b.add_theme_stylebox_override("normal", style(c, 22, 18))
	b.add_theme_stylebox_override("hover", style(c, 22, 18))
	b.add_theme_stylebox_override("pressed", style(c.darkened(0.2), 22, 18))
	b.add_theme_stylebox_override("disabled", style(Color("d8cfba"), 22, 18))
	b.pressed.connect(func():
		play("click")
		# Ertele: çağrı bu düğmeyi ekrandan silebilir.
		cb.call_deferred())
	return b

func row(items: Array, gap := 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	for i in items:
		h.add_child(i)
	return h

func card(items: Array, c := Color("fffdf7")) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(c, 24, 22))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	for i in items:
		v.add_child(i)
	return p

func _layout() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(ui)
	if OS.has_feature("mobile"):
		var scale_y := 1920.0 / maxf(DisplayServer.window_get_size().y, 1)
		top_pad = maxf(24.0, DisplayServer.get_display_safe_area().position.y * scale_y + 12)
	pins = Control.new()
	pins.set_anchors_preset(Control.PRESET_FULL_RECT)
	pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(pins)
	foam = Foam.new()
	foam.set_anchors_preset(Control.PRESET_FULL_RECT)
	foam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(foam)

	hud = PanelContainer.new()
	hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
	var hs := style(PETROL, 0, 26)
	hs.content_margin_top = top_pad
	hs.corner_radius_bottom_left = 30
	hs.corner_radius_bottom_right = 30
	hud.add_theme_stylebox_override("panel", hs)
	ui.add_child(hud)
	cash_l = label("", 54, YELLOW, true)
	info_l = label("", 30, CREAM)
	info_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar = _bar(YELLOW, 12)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	var gear := button("Ayar", settings, Color("1f5a63"))
	gear.size_flags_horizontal = Control.SIZE_FILL
	gear.custom_minimum_size = Vector2(130, 84)
	gear.autowrap_mode = TextServer.AUTOWRAP_OFF
	gear.add_theme_font_size_override("font_size", 30)
	hv.add_child(row([cash_l, info_l, gear]))
	hv.add_child(bar)
	hud.add_child(hv)

	sheet = PanelContainer.new()
	var ss := style(CREAM, 0, 28)
	ss.corner_radius_top_left = 40
	ss.corner_radius_top_right = 40
	ss.content_margin_bottom = 40
	sheet.add_theme_stylebox_override("panel", ss)
	ui.add_child(sheet)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 18)
	sheet.add_child(sv)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 14
	sv.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	scroll.add_child(body)
	foot = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 16)
	sv.add_child(foot)

	toast_l = label("", 36, CREAM, true)
	toast_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_l.add_theme_stylebox_override("normal", style(Color(INK, 0.93), 24, 22))
	toast_l.modulate.a = 0
	ui.add_child(toast_l)

	modal = ColorRect.new()
	modal.color = Color(INK, 0.6)
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.visible = false
	ui.add_child(modal)

func _bar(c: Color, h: int) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.001
	b.custom_minimum_size.y = h
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", style(Color(0.5, 0.5, 0.5, 0.3), h / 2, 0))
	b.add_theme_stylebox_override("fill", style(c, h / 2, 0))
	return b

func _hud() -> void:
	cash_l.text = Data.money(Game.s.cash)
	info_l.text = "%d. gün   Seviye %d\nİtibar %d" % [Game.s.day, Game.level(), Game.s.rep]
	bar.value = Game.level_progress()

func toast(t: String, secs := 2.2) -> void:
	toast_l.text = t
	var tw := create_tween()
	toast_l.modulate.a = 1
	tw.tween_interval(secs)
	tw.tween_property(toast_l, "modulate:a", 0.0, 0.3)
	if has_meta("tw") and get_meta("tw").is_valid():
		get_meta("tw").kill()
	set_meta("tw", tw)

func ask(title: String, text: String, buttons: Array) -> void:
	for c in modal.get_children():
		c.queue_free()
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(cc)
	var items := [label(title, 48, RED, true), label(text, 38)]
	for b in buttons:
		items.append(button(b[0], func():
			modal.visible = false
			if b[1].is_valid():
				b[1].call(), YELLOW if b == buttons[0] else PETROL))
	var p := card(items, CREAM)
	p.custom_minimum_size.x = minf(ui.size.x - 100, 900)
	p.get_child(0).add_theme_constant_override("separation", 22)
	cc.add_child(p)
	modal.visible = true

func tip(id: String, title: String, text: String) -> void:
	if id in Game.s.tips or modal.visible:
		return
	Game.s.tips.append(id)
	Game.commit()
	ask(title, text, [["Tamam usta", Callable()]])

# --- Ekranlar ---
func go(name: String, c := {}) -> void:
	screen = name
	if not c.is_empty():
		cur = c
	game_mode = ""
	foam.dots.clear()
	foam.queue_redraw()
	toast_l.modulate.a = 0
	draw_screen()
	scroll.scroll_vertical = 0

func draw_screen() -> void:
	for n in body.get_children() + foot.get_children() + pins.get_children():
		n.get_parent().remove_child(n)
		n.queue_free()
	sheet.visible = true
	call("_s_" + screen)

func model_name(c: Dictionary) -> String:
	return "%d %s" % [c.year, Data.MODELS[c.model].name]

func km(c: Dictionary) -> String:
	return Data.money(c.km).replace(" TL", " km")

func names(list: Array) -> String:
	return ", ".join(list.map(func(d): return Data.DEFECTS[d].name))

func nav(active: String) -> void:
	foot.add_child(button("İlanlar", func(): go("market"), YELLOW if active == "market" else PETROL))
	foot.add_child(button("Garaj %d/%d" % [Game.s.garage.size(), Game.slots()], func(): go("garage"), YELLOW if active == "garage" else PETROL))
	foot.add_child(button("Günü bitir", end_day, RED))

func _s_market() -> void:
	set_world("street")
	show_car({})
	body.add_child(row([label("Bugünün ilanları", 46, INK, true)]))
	if Game.s.market.is_empty():
		body.add_child(label("Bugünlük ilan kalmadı. Günü bitir, yarın yenileri gelir."))
	for c in Game.s.market:
		var tex := TextureRect.new()
		tex.custom_minimum_size = Vector2(300, 192)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_thumb(c, tex)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", -2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(label(model_name(c), 38, INK, true))
		v.add_child(label("%s, %s" % [km(c), String(c.color).to_lower()], 30, MUTED))
		v.add_child(label(Data.money(c.ask), 44, RED, true))
		v.add_child(label(Data.SELLERS[c.seller].name, 30, MUTED))
		body.add_child(card([row([tex, v], 22), label("“%s”" % Data.SELLERS[c.seller].line, 31, INK),
			button("Satıcı gitti" if c.gone else "Gidip bak", func(): go("inspect", c), PETROL, not c.gone)]))
	nav("market")
	tip("market", "Necati Usta", "Emekli ile memur çoğu zaman doğruyu söyler. Galericinin “kusursuz” dediği arabaya iki kere bak!")

func _thumb(c: Dictionary, tex: TextureRect) -> void:
	if thumbs.has(c.id):
		tex.texture = thumbs[c.id]
		return
	while thumb_busy:
		await get_tree().process_frame
	thumb_busy = true
	var n := Car.new().build(c)
	thumb_vp.add_child(n)
	thumb_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	thumbs[c.id] = ImageTexture.create_from_image(thumb_vp.get_texture().get_image())
	if thumbs.size() > 40:
		thumbs.erase(thumbs.keys()[0])
	thumb_vp.remove_child(n)
	n.queue_free()
	thumb_busy = false
	if is_instance_valid(tex):
		tex.texture = thumbs[c.id]

func _s_inspect() -> void:
	var c := cur
	set_world("street")
	show_car(c)
	body.add_child(row([label(model_name(c), 44, INK, true), _right(label(Data.money(c.counter if c.counter > 0 else c.ask), 44, RED, true))]))
	var hearts := "Satıcının sabrı: %d kontrol hakkın kaldı" % c.patience if c.patience > 0 else "Satıcı sabırsızlandı, artık kontrol yok"
	body.add_child(label("%s   %s" % [km(c), hearts], 31, MUTED))
	var told := names(c.known)
	body.add_child(label("Bilinen kusurlar: " + (told if told != "" else "yok"), 34, INK))
	body.add_child(label("Tahmini değeri: " + Data.money(roundf(Game.known_value(c) / 1000) * 1000), 38, GREEN, true))
	for sp in Data.SPOTS:
		if sp in c.checked or c.patience <= 0:
			continue
		var b := button(Data.SPOTS[sp].name, func(): check_spot(sp), YELLOW)
		b.custom_minimum_size = Vector2(0, 66)
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		b.add_theme_font_size_override("font_size", 28)
		b.add_theme_stylebox_override("normal", _pill())
		b.add_theme_stylebox_override("hover", _pill())
		b.set_meta("pos", car_node.spots[sp])
		pins.add_child(b)
	if not c.get("expert", false):
		body.add_child(button("Ekspertize sok: %s" % Data.money(Game.expert_cost(c)), func():
			if Game.expertise(c):
				play("good")
				toast("Ekspertiz raporu geldi, gizli hiçbir şey kalmadı.")
				draw_screen()
			else:
				toast("Paran yetmiyor."), Color("e6d9b8")))
	foot.add_child(button("Vazgeç", func(): go("market"), PETROL))
	foot.add_child(button("Pazarlık et", func():
		offer_val = 0
		go("haggle"), RED))
	tip("inspect", "Necati Usta", "Sarı etiketlere dokunup arabayı kontrol et. Hakkın sınırlı, satıcı sıkılır!\n\nParmağınla sürükleyip arabanın etrafında dön. Kapıyla kaputun rengi tutuyor mu, iyi bak. Bulduğun her kusur fiyatı düşürür.")

func _pill() -> StyleBoxFlat:
	var s := style(YELLOW, 33, 10)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.set_border_width_all(3)
	s.border_color = INK
	return s

func _right(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l

func check_spot(sp: String) -> void:
	var c := cur
	var r := Game.inspect(c, sp)
	if r.is_empty():
		return
	if sp in ["engine", "hood"]:
		car_node.open_hood(sp == "engine")
	if sp == "exhaust":
		play("engine")
		if not r.found.is_empty():
			car_node.smoke.emitting = true
	play("bad" if not r.found.is_empty() else "good")
	toast(r.text + ("\n" + names(r.found) if not r.found.is_empty() else ""), 3.0)
	draw_screen()

func _s_haggle() -> void:
	var c := cur
	show_car(c)
	var target: int = c.counter if c.counter > 0 else c.ask
	if offer_val == 0:
		offer_val = int(round(target * 0.88 / 1000.0) * 1000)
	offer_val = mini(offer_val, target)
	var mood: String = ["", "Son sözü yakın, dikkat et", "Biraz gerildi", "Keyfi yerinde"][clampi(c.mood, 0, 3)]
	body.add_child(label(Data.SELLERS[c.seller].name, 44, INK, true))
	body.add_child(label("“%s olsun, hayırlı olsun.”" % Data.money(target), 38, RED, true))
	body.add_child(label(mood, 32, MUTED))
	var v := label(Data.money(offer_val), 68, INK, true)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sl := HSlider.new()
	sl.min_value = roundf(target * 0.5 / 1000) * 1000
	sl.max_value = target
	sl.step = 1000
	sl.value = offer_val
	_slider(sl)
	sl.value_changed.connect(func(x):
		offer_val = int(x)
		v.text = Data.money(x))
	var step := func(d: int): sl.value += d
	body.add_child(v)
	body.add_child(row([_small("-5.000", step.bind(-5000)), sl, _small("+5.000", step.bind(5000))]))
	body.add_child(label("Tahmini değeri: %s" % Data.money(roundf(Game.known_value(c) / 1000) * 1000), 34, GREEN, true))
	foot.add_child(button("Geri", func(): go("inspect"), PETROL))
	foot.add_child(button("Teklif ver", make_offer, RED))
	tip("haggle", "Necati Usta", "Çok düşük teklif verirsen satıcı küser, arabayı da kaçırırsın. Tahmini değerin altında almaya bak, kâr alırken kazanılır.")

func _small(t: String, cb: Callable) -> Button:
	var b := button(t, cb, Color("e6d9b8"))
	b.size_flags_horizontal = Control.SIZE_FILL
	b.custom_minimum_size = Vector2(190, 96)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	return b

func _slider(s: HSlider) -> void:
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size.y = 96
	s.focus_mode = Control.FOCUS_NONE
	var t := style(Color("d8cfba"), 12, 0)
	t.content_margin_top = 12
	t.content_margin_bottom = 12
	var f := t.duplicate()
	f.bg_color = YELLOW
	s.add_theme_stylebox_override("slider", t)
	s.add_theme_stylebox_override("grabber_area", f)
	s.add_theme_stylebox_override("grabber_area_highlight", f)
	var im := Image.create(76, 76, false, Image.FORMAT_RGBA8)
	for y in 76:
		for x in 76:
			var d := Vector2(x - 37.5, y - 37.5).length()
			var col := RED if d < 24 else CREAM
			im.set_pixel(x, y, Color(col, clampf(37.5 - d, 0, 1)))
	var tex := ImageTexture.create_from_image(im)
	for k in ["grabber", "grabber_highlight"]:
		s.add_theme_icon_override(k, tex)

func make_offer() -> void:
	var c := cur
	match Game.offer(c, offer_val):
		"ok":
			play("cash")
			var fresh := Game.master_check(c)
			go("garage", c)
			ask("Hayırlı olsun!", "%s artık senin: %s\n\nUsta lifte aldı: %s" % [model_name(c), Data.money(c.paid),
				"gizli bir kusur çıkmadı, iyi bakmışsın." if fresh.is_empty() else "gözünden kaçanlar var! " + names(fresh)], [["Garaja geç", Callable()]])
		"counter":
			play("bad")
			offer_val = mini(offer_val + 5000, c.counter)
			toast("“O paraya olmaz. %s, son!”" % Data.money(c.counter), 3)
			draw_screen()
		"left":
			play("bad")
			go("market")
			toast("Satıcı küstü ve gitti. Bu araba kaçtı.", 3)
		"cash":
			toast("O kadar paran yok.")
		"full":
			toast("Garaj dolu. Önce bir araba sat.")

func _s_garage() -> void:
	set_world("garage")
	var g: Array = Game.s.garage
	if g.is_empty():
		show_car({})
		body.add_child(label("Garaj boş", 46, INK, true))
		body.add_child(label("İlanlardan bir araba bul, getir, toplayalım.", 36))
		if Game.s.sold > 0:
			body.add_child(label("Şimdiye kadar %d araç, toplam kâr %s" % [Game.s.sold, Data.money(Game.s.profit)], 32, MUTED))
		nav("garage")
		return
	if not cur in g:
		cur = g[0]
	var c := cur
	show_car(c)
	if g.size() > 1:
		var tabs := []
		for x in g:
			var b := button(Data.MODELS[x.model].name, func(): go("garage", x), YELLOW if x == c else Color("e6d9b8"))
			b.custom_minimum_size.y = 84
			b.add_theme_font_size_override("font_size", 30)
			tabs.append(b)
		body.add_child(row(tabs, 10))
	body.add_child(row([label(model_name(c), 44, INK, true), _right(label(Data.money(roundf(Game.known_value(c) / 1000) * 1000), 42, GREEN, true))]))
	body.add_child(label("%s   Maliyetin: %s" % [km(c), Data.money(c.paid + c.spent)], 31, MUTED))
	if c.listed > 0:
		body.add_child(button("Alıcılar (%d)   İlan: %s" % [c.buyers.size(), Data.money(c.listed)], func(): go("buyers"), GREEN))
	else:
		body.add_child(button("Satışa çıkar", func():
			offer_val = 0
			go("sell"), GREEN))
	if c.defects.is_empty():
		body.add_child(label("Araba tertemiz, eksiği yok.", 36))
	for d in c.defects:
		var q: Dictionary = Data.DEFECTS[d]
		var b: Button
		if q.has("game"):
			b = button("Yıka" if q.game == "wash" else "Parlat", func(): start_game(q.game), YELLOW)
		elif q.fix < 0:
			b = button("Tamiri yok", Callable(), PETROL, false)
		else:
			b = button(Data.money(Game.fix_cost(c, d)), func():
				if Game.repair(c, d):
					play("good")
					toast(q.name + ": halledildi.")
					draw_screen()
				else:
					toast("Paran yetmiyor."), PETROL)
		b.size_flags_horizontal = Control.SIZE_FILL
		b.custom_minimum_size = Vector2(290, 92)
		var t := VBoxContainer.new()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_theme_constant_override("separation", -4)
		t.add_child(label(q.name, 36, INK, true))
		t.add_child(label("Değere etkisi: -" + Data.money(roundf(Game.clean_value(c) * q.loss / 1000) * 1000), 29, MUTED))
		body.add_child(card([row([t, b])]))
	nav("garage")
	tip("garage", "Necati Usta", "Yıkamak ve far parlatmak bedava, elinle yaparsın. Tamirin fiyatını değere etkisiyle karşılaştır, her masraf kâr getirmez.")

# --- Mini oyunlar ---
func start_game(kind: String) -> void:
	game_mode = kind
	progress = 0
	sheet.visible = false
	auto_turn = false
	yaw = 0.75 if kind == "wash" else 0.12
	pitch = 0.3 if kind == "wash" else 0.12
	for n in pins.get_children():
		n.queue_free()
	foam.tint = Color(0.94, 0.98, 1.0, 0.85) if kind == "wash" else Color(1.0, 0.93, 0.6, 0.6)
	toast("Parmağınla arabayı ov!" if kind == "wash" else "Farların üstünü ov!", 2.5)

func _rub(e: InputEventMouseMotion) -> void:
	var hit := false
	var pts := [Vector3(0, 0.7, 0), Vector3(1.4, 0.7, 0), Vector3(-1.4, 0.7, 0)]
	if game_mode == "polish":
		pts = [Vector3(2.1, 0.66, 0.55), Vector3(2.1, 0.66, -0.55)]
	for p in pts:
		if cam.unproject_position(p).distance_to(e.position) < (210 if game_mode == "wash" else 130):
			hit = true
	if not hit:
		return
	foam.add(e.position)
	if not sounds.scrub.playing:
		play("scrub")
	progress += minf(e.relative.length(), 120) / (6500.0 if game_mode == "wash" else 4200.0)
	var left := clampf(1 - progress, 0, 1)
	if game_mode == "wash":
		car_node.refresh(cur, left)
	else:
		car_node.refresh(cur, -1, left)
	if progress >= 1:
		end_game(true)

func end_game(done: bool) -> void:
	var d := "dirt" if game_mode == "wash" else "fog"
	game_mode = ""
	foam.dots.clear()
	foam.queue_redraw()
	yaw = 0.65
	pitch = 0.27
	if done:
		Game.repair(cur, d)
		play("good")
		toast("Pırıl pırıl oldu!")
	draw_screen()

# --- Satış ---
func _s_sell() -> void:
	var c := cur
	show_car(c)
	var worth: float = roundf(Game.known_value(c) / 1000) * 1000
	if offer_val == 0:
		offer_val = int(roundf(worth * 1.05 / 1000) * 1000)
	body.add_child(label("İlan fiyatı", 44, INK, true))
	var v := label("", 68, INK, true)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var p := label("", 36, GREEN, true)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var upd := func(x):
		offer_val = int(x)
		v.text = Data.money(x)
		var k := Game.profit_at(c, int(x))
		p.text = ("Bu fiyata kâr: " if k >= 0 else "Bu fiyata zarar: ") + Data.money(absi(k))
		p.add_theme_color_override("font_color", GREEN if k >= 0 else RED)
	var sl := HSlider.new()
	sl.min_value = roundf(worth * 0.7 / 1000) * 1000
	sl.max_value = roundf(worth * 1.5 / 1000) * 1000
	sl.step = 1000
	_slider(sl)
	sl.value = offer_val
	sl.value_changed.connect(upd)
	upd.call(sl.value)
	body.add_child(v)
	body.add_child(p)
	body.add_child(row([_small("-5.000", func(): sl.value -= 5000), sl, _small("+5.000", func(): sl.value += 5000)]))
	body.add_child(label("Tahmini değeri: " + Data.money(worth), 34, MUTED))
	var hidden: Array = c.defects.filter(func(d): return Data.DEFECTS[d].spot != "")
	if hidden.is_empty():
		foot.add_child(button("Geri", func(): go("garage"), PETROL))
		foot.add_child(button("İlanı yayınla", func(): publish(true), GREEN))
	else:
		body.add_child(label("Gizli kusurlar: " + names(hidden), 34, RED))
		foot.add_child(button("Geri", func(): go("garage"), PETROL))
		foot.add_child(button("Kusuru sakla", func(): publish(false), RED))
		foot.add_child(button("Dürüstçe yaz", func(): publish(true), GREEN))
		tip("hide", "Necati Usta", "Kusuru saklarsan daha çok para verirler. Ama sonradan fark ederlerse tazminat öder, itibarını kaybedersin. Karar senin.")

func publish(honest: bool) -> void:
	Game.list_car(cur, offer_val, honest)
	play("good")
	go("buyers")

func _s_buyers() -> void:
	var c := cur
	show_car(c)
	body.add_child(label("%s: %s" % [model_name(c), Data.money(c.listed)], 42, INK, true))
	if c.buyers.is_empty():
		body.add_child(label("Şu an alıcı yok. Günü bitir, yarın arayan çıkar.", 36))
	for b in c.buyers:
		var k := Game.profit_at(c, b.offer)
		var items := [row([label(b.name, 38, INK, true), _right(label(Data.money(b.offer), 42, GREEN if k >= 0 else RED, true))]),
			label("“%s”" % b.line, 31)]
		var caught: Array = b.seen.filter(func(d): return not c.disclosed and Data.DEFECTS[d].spot != "")
		if not caught.is_empty():
			items.append(label("Fark etti: " + names(caught), 31, RED))
		items.append(label(("Kârın: " if k >= 0 else "Zararın: ") + Data.money(absi(k)), 31, MUTED))
		var up: int = mini(int(round(b.offer * 1.05 / 1000.0) * 1000), c.listed)
		var bs := [button("Sat", func(): do_sell(b), GREEN)]
		if up > b.offer:
			bs.append(button("%s iste" % Data.money(up), func(): ask_more(b, up), PETROL))
		items.append(row(bs))
		body.add_child(card(items))
	foot.add_child(button("Geri", func(): go("garage"), PETROL))
	foot.add_child(button("İlanı kaldır", func():
		Game.unlist(c)
		go("garage"), Color("e6d9b8")))
	foot.add_child(button("Günü bitir", end_day, RED))

func ask_more(b: Dictionary, up: int) -> void:
	match Game.counter_buyer(cur, b, up):
		"ok":
			_sold(cur, b)
		"left":
			play("bad")
			draw_screen()
			toast(b.name + " vazgeçip gitti.")
		"counter":
			draw_screen()
			toast("“%s veririm, daha çıkmam.”" % Data.money(b.offer))

func do_sell(b: Dictionary) -> void:
	Game.sell(cur, b)
	_sold(cur, b)

func _sold(c: Dictionary, b: Dictionary) -> void:
	play("cash")
	var k := Game.profit_at(c, b.offer)
	cur = {}
	go("garage")
	ask("Satıldı!", "%s, %s karşılığında %s aldı.\n\n%s" % [model_name(c), Data.money(b.offer), b.name,
		("Kârın: " if k >= 0 else "Zararın: ") + Data.money(absi(k))], [["Bereket versin", Callable()]])

func settings() -> void:
	if modal.visible or game_mode != "":
		return
	ask("Ayarlar", "Al Sat Usta, sürüm " + str(ProjectSettings.get_setting("application/config/version")), [
		["Kapat", Callable()],
		["Araba kataloğu", func(): go("catalog")],
		["Emeği geçenler", func(): ask("Emeği geçenler", Data.CREDITS, [["Kapat", Callable()]])],
		["Sesi kapat" if Game.s.sound else "Sesi aç", func():
			Game.s.sound = not Game.s.sound
			Game.commit()],
		["Baştan başla", func(): ask("Emin misin?", "Paran, arabaların ve seviyen silinir. Geri alınamaz.", [
			["Hayır, kalsın", Callable()],
			["Evet, sil", func():
				Game.new_game()
				thumbs.clear()
				cur = {}
				show_car({})
				go("garage")]])]])

## Bütün modelleri, açılmamış olanları da, garajda gösterir.
func _s_catalog() -> void:
	set_world("garage")
	var keys: Array = Data.MODELS.keys()
	var k: String = keys[posmod(catalog, keys.size())]
	var q: Dictionary = Data.MODELS[k]
	show_car({"id": -10 - posmod(catalog, keys.size()), "model": k, "color": Data.COLORS.keys()[posmod(catalog * 3, 8)],
		"defects": [], "plate": "34 USTA 34"})
	auto_turn = true
	body.add_child(label(q.name, 48, INK, true))
	body.add_child(label("Temiz fiyatı en çok " + Data.money(q.base * 1.08), 36))
	body.add_child(label("Artık ilanlarda çıkıyor." if q.level <= Game.level() else "Seviye %d olunca ilanlarda çıkar." % q.level, 34, GREEN if q.level <= Game.level() else RED, true))
	foot.add_child(button("Önceki", func():
		catalog -= 1
		go("catalog"), PETROL))
	foot.add_child(button("Garaj", func(): go("garage"), YELLOW))
	foot.add_child(button("Sonraki", func():
		catalog += 1
		go("catalog"), PETROL))

func end_day() -> void:
	var lv := Game.level()
	var news := Game.next_day()
	go("garage")
	ask("%d. gün" % Game.s.day, "\n".join(news) + ("\nSeviye atladın!" if Game.level() > lv else ""), [["Güne başla", Callable()]])
