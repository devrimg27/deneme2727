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
var work: Work
## Kameranın baktığı parça (Vector3) ya da null.
var focus = null
var focus_dist := 3.0
var ride := {}
var zoom := 9.0
var cam_to := Vector3(0, 0.6, 0)
var cabin := false
var cabin_b: Button
var dials: Dials
var trip := "free"
var trip_m := 0.0
var press_at := Vector2.INF
var thumbs := {}
var thumb_vp: SubViewport
var thumb_busy := false
var sounds := {}
var top_pad := 24.0
var catalog := 8
var env: Environment
var photo_sky := PanoramaSkyMaterial.new()
var day_sky := ProceduralSkyMaterial.new()
var sun: DirectionalLight3D
var map_at := Vector3(0, 0, 0)
var pad: Pad
var act: Button
var quit_b: Button
var drive: CarPhysics
var drive_cam := 0.0
var drive_acc := 0.0
var hit_wait := 0.0
var engine: AudioStreamPlayer
var lot_i := 0
var auc := {}
var tab := "al"
var cam_at := Vector3.ZERO

func _ready() -> void:
	get_tree().quit_on_go_back = false
	font = _font(500)
	bold = _font(750)
	_scene()
	_layout()
	for n in ["click", "good", "bad", "cash", "scrub", "engine", "door_open", "door_close", "ratchet", "clunk"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://audio/%s.wav" % n)
		add_child(p)
		sounds[n] = p
	work = Work.new()
	work.m = self
	add_child(work)
	engine = AudioStreamPlayer.new()
	add_child(engine)
	Game.changed.connect(_hud)
	_hud()
	go("garage")
	tip("welcome", "Necati Usta", "Hoş geldin çırak! Bu dükkân artık senin.\n\nUcuza araba al, kusurunu bul, pazarlık et, topla ve kârla sat. Önce telefonundan ilanlara bak.")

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
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	photo_sky.panorama = load("res://env/site.hdr")
	env.sky.sky_material = photo_sky
	day_sky.sky_top_color = Color("4f86b8")
	day_sky.sky_horizon_color = Color("c3d2d8")
	day_sky.ground_horizon_color = Color("a9aa9f")
	day_sky.ground_bottom_color = Color("5f5d55")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, 0.6, 0)
	sun.light_color = Color("fff0d8")
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 210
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
	tl.light_energy = 0.6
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
	elif kind == "town":
		world.town()
	elif kind == "depot":
		world.depot(Game.s.lots)
	else:
		world.street(kind.to_int())
	sun.shadow_enabled = kind == "town"
	sun.light_energy = 1.0 if kind == "town" else (0.35 if kind == "garage" else 0.75)
	if kind == "town":
		env.sky.sky_material = day_sky
	else:
		env.sky.sky_material = photo_sky
		photo_sky.panorama = load("res://env/%s.hdr" % world.photo)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if kind == "town" else Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color("cfd3d6")
	env.ambient_light_energy = 0.62 if kind == "town" else 1.0

func show_car(c: Dictionary) -> void:
	if c.is_empty():
		if car_node:
			car_node.queue_free()
		car_node = null
		car_id = -1
		return
	if car_id == int(c.id) and car_node and car_node.get_parent() == self:
		car_node.refresh(c)
		if screen != "drive":
			car_node.transform = Transform3D.IDENTITY
			car_node.chassis.rotation = Vector3.ZERO
			car_node.lights(false, false)
		if screen != "inspect":
			car_node.smoke.emitting = false
		return
	if car_node:
		car_node.queue_free()
	car_node = Car.new().build(c)
	add_child(car_node)
	car_id = c.id

func _process(dt: float) -> void:
	if not ride.is_empty():
		_ride_step(dt)
		_place(ui.size)
		return
	if screen == "drive":
		_drive_step(dt)
		_place(ui.size)
		_pins()
		return
	if not auc.is_empty():
		_auction_step(dt)
	if screen == "job":
		work.step(dt)
	elif auto_turn:
		yaw += dt * 0.16
	var vs := ui.size
	_place(vs)
	var cover := clampf((sheet.size.y if sheet.visible else 0.0) / maxf(vs.y, 1), 0, 0.75)
	var need := (maxf(car_node.half, 2.2) + 0.3 if car_node else 2.45) / tan(atan(tan(deg_to_rad(cam.fov / 2)) * vs.x / maxf(vs.y, 1)))
	dist = clampf(need + 0.9, 7.0, 13.5)
	if screen == "map":
		dist = 200.0
		cam.position = map_at + Vector3(0, sin(0.95), cos(0.95)) * dist
		cam.look_at(map_at)
	elif screen == "depot":
		var x := lot_i * 5.0
		cam_at = cam_at.lerp(Vector3(x, 0, 0), minf(1, dt * 4)) if cam_at.distance_to(Vector3(x, 0, 0)) < 40 else Vector3(x, 0, 0)
		cam.position = cam_at + Vector3(-1.2, 2.0, 8.6)
		cam.look_at(cam_at + Vector3(0, 1.5, -1))
	else:
		# Parçaya yaklaşma ve geri çekilme yumuşak olsun.
		var to: Vector3 = focus if focus != null else Vector3(0, 0.6, 0)
		zoom = lerpf(zoom, focus_dist if focus != null else dist, minf(1, dt * 5))
		cam_to = cam_to.lerp(to, minf(1, dt * 5))
		dist = zoom
		var p := Vector3(cos(yaw) * cos(pitch), sin(pitch), sin(yaw) * cos(pitch)) * dist
		cam.position = p + cam_to
		cam.position.y = maxf(cam.position.y, 0.25)
		cam.look_at(cam_to)
	cam.v_offset = -tan(deg_to_rad(cam.fov / 2)) * dist * cover * 0.86
	world.cull(cam.position)
	_pins()

func _pins() -> void:
	var vs := ui.size
	for b in pins.get_children():
		var w: Vector3 = b.get_meta("pos")
		b.visible = not cam.is_position_behind(w)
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
	if modal.visible or not ride.is_empty():
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if screen == "job":
			if e.pressed:
				work.press(e.position)
			else:
				work.release()
		elif e.pressed:
			press_at = e.position
		elif press_at.distance_to(e.position) < 22:
			tap_part(e.position)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if screen == "job":
			work.drag(e.position, e.relative)
		elif screen in ["depot", "drive"]:
			pass
		elif screen == "map":
			map_at.x = clampf(map_at.x - e.relative.x * 0.13, -45, 45)
			map_at.z = clampf(map_at.z - e.relative.y * 0.16, -75, 75)
		else:
			auto_turn = false
			yaw += e.relative.x * 0.006
			pitch = clampf(pitch + e.relative.y * 0.004, 0.08, 0.95)

## Dünya noktasının arayüz koordinatı ve tersi.
func screen_at(w: Vector3) -> Vector2:
	return cam.unproject_position(w) * ui.size / Vector2(get_viewport().get_visible_rect().size)

## Ekrandaki noktanın altında arabanın hangi parçası var?
func pick(p: Vector2) -> Dictionary:
	if car_node == null:
		return {}
	var from := cam.project_ray_origin(p)
	var q := PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(p) * 40)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty() or not h.collider.has_meta("part"):
		return {}
	var inv := car_node.chassis.global_transform.affine_inverse()
	return {"part": h.collider.get_meta("part"), "pos": inv * h.position, "normal": (inv.basis * h.normal).normalized()}

## Parçaya dokununca o parça oynar: kapı, kaput, bagaj, far, teker.
func tap_part(p: Vector2) -> void:
	if not screen in ["garage", "inspect", "work", "sell"] or car_node == null:
		return
	car_node.solid()
	await get_tree().physics_frame
	var h := pick(p)
	if h.is_empty() or car_node == null:
		return
	var part: String = h.part
	if car_node.can_open(part):
		var on: bool = not car_node.opened.get(part, false)
		car_node.open_part(part, on)
		play("door_open" if on else "door_close")
		if on and car_node.is_luggage(part) and screen == "garage":
			match Game.trunk_find(cur):
				-2:
					pass
				-1:
					toast("Bagaj boş, bir tek stepne var.")
				var i:
					play("cash")
					toast("Bagajdan çıktı: %s! Sattın, %s." % [Data.LOOT[i][0].to_lower(), Data.money(Data.LOOT[i][1])], 3.2)
	elif part.begins_with("lamp"):
		var on: bool = not car_node.get_meta("beam", false)
		car_node.headlights(on)
		play("click")
		if on and "lamp" in cur.defects:
			toast("Farın biri yanmıyor, kırık.")
	elif part.begins_with("wheel") and screen in ["garage", "work"]:
		ask("Teker", "Krikoya alıp bu tekeri sökelim mi? Lastik, balata ve jant buradan değişir.", [["Sökelim", func(): work.unbolt("wheel", cur, part)], ["Kalsın", Callable()]])

# --- Arabaya binme ---
func enter_car(then: Callable) -> void:
	if not car_node.parts.has("steer"):
		play("engine")
		then.call()
		return
	focus = null
	car_node.close_all()
	car_node.open_part("doorl", true)
	play("door_open")
	sheet.visible = false
	for b in pins.get_children():
		b.visible = false
	ride = {"t": 0.0, "from": cam.global_transform, "then": then, "shut": false}

func _ride_step(dt: float) -> void:
	ride.t += dt
	var s := car_node.eye()
	var door := Transform3D(Basis.IDENTITY, Vector3(s.x - 0.35, s.y + 0.3, -car_node.extent.z - 1.5)).looking_at(s + Vector3(0.3, -0.3, 0))
	var seat := Transform3D(Basis.IDENTITY, s).looking_at(s + Vector3(1, -0.12, 0))
	var g := car_node.chassis.global_transform
	cam.v_offset = lerpf(cam.v_offset, 0, minf(1, dt * 6))
	if ride.t < 0.9:
		cam.global_transform = ride.from.interpolate_with(g * door, smoothstep(0.0, 0.9, ride.t))
	else:
		cam.global_transform = (g * door).interpolate_with(g * seat, smoothstep(0.9, 1.7, ride.t))
		cam.fov = lerpf(cam.fov, 70, minf(1, dt * 4))
		car_node.glass.albedo_color.a = 0.12
		car_node.cabin_light(true)
	if ride.t > 1.6 and not ride.shut:
		ride.shut = true
		car_node.open_part("doorl", false, 0.35)
		play("door_close")
	if ride.t > 2.1 and not ride.has("on"):
		ride["on"] = true
		play("engine")
	if ride.t > 2.7:
		var cb: Callable = ride.then
		ride = {}
		cb.call()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and not Game.s.is_empty() and Game.autosave:
		Game.save_game()

func back() -> void:
	if modal.visible:
		return
	if screen == "drive":
		_drive_quit()
	elif not auc.is_empty():
		toast("Mezat sürüyor, çıkamazsın!")
	elif not ride.is_empty():
		pass
	elif screen == "job":
		work.quit()
	elif screen in ["work", "paint"]:
		go("garage" if screen == "work" else "work")
	elif screen == "depot":
		go("map")
	elif screen in ["inspect"]:
		go("market")
	elif screen in ["sell", "buyers", "market", "catalog", "map"]:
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

	pad = Pad.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.visible = false
	ui.add_child(pad)
	act = button("", func(): _drive_act(), YELLOW)
	pad.add_child(act)
	quit_b = button("Çekici çağır", _drive_quit, PETROL)
	quit_b.add_theme_font_size_override("font_size", 28)
	pad.add_child(quit_b)
	cabin_b = button("İçeriden bak", func():
		cabin = not cabin
		if not cabin:
			car_node.refresh(cur), PETROL)
	cabin_b.add_theme_font_size_override("font_size", 28)
	pad.add_child(cabin_b)
	dials = Dials.new()
	dials.font = bold
	dials.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(dials)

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
	foam.dots.clear()
	focus = focus if name == "job" else null
	foam.queue_redraw()
	toast_l.modulate.a = 0
	pad.visible = name == "drive"
	if name != "drive":
		cam.fov = 48
		engine.stop()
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
	foot.add_child(button("Harita", func(): go("map"), YELLOW if active == "map" else PETROL))
	foot.add_child(button("Telefon", func(): go("market"), YELLOW if active == "market" else PETROL))
	foot.add_child(button("Garaj", func(): go("garage"), YELLOW if active == "garage" else PETROL))
	foot.add_child(button("Günü bitir", end_day, RED))

## Mahalle haritası: garaj ve satıcıların arabaları dokunulabilir.
func _s_map() -> void:
	show_car({})
	world_kind = ""
	set_world("town")
	sun.directional_shadow_max_distance = 420
	_pin("USTA GARAJ", world.town_pos(World.GARAGE.x, World.GARAGE.y) + Vector3(0, 9, 0), Color("e8694f"), func(): go("garage"))
	if Game.auction_in() == 0 and not Game.s.lots.is_empty():
		_pin("MEZAT BUGÜN", world.town_pos(World.DEPOT.x, World.DEPOT.y) + Vector3(0, 8, 0), Color("e8694f"), func():
			lot_i = 0
			go("depot"))
	var i := 0
	for c in Game.s.market:
		if c.gone:
			continue
		var at: Array = World.PARK[i % World.PARK.size()]
		var n := Car.new().build(c)
		n.scale = Vector3.ONE * 1.7
		n.position = world.town_pos(at[0], at[1]) + (Vector3(0, 0, 3.4) if at[2] == 0 else Vector3(3.4, 0, 0))
		n.rotation.y = at[2] * PI / 2
		world.add_child(n)
		_pin("%s\n%s" % [Data.MODELS[c.model].name, Data.money(c.ask)], n.position + Vector3(0, 5, 0), YELLOW, func(): go("inspect", c))
		i += 1
	body.add_child(row([label("Mahalle", 46, INK, true), _right(label("Garajda %d/%d araba" % [Game.s.garage.size(), Game.slots()], 34, MUTED))]))
	var left := Game.auction_in()
	body.add_child(label("Etikete dokun, yanına git. Haritayı parmağınla kaydır.\n%s" % ("Depo mezadı bugün!" if left == 0 else "Depo mezadına %d gün var." % left), 32))
	nav("map")

func _pin(text: String, at: Vector3, c: Color, cb: Callable) -> void:
	var b := button(text, cb, c)
	b.custom_minimum_size = Vector2(0, 66)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.add_theme_font_size_override("font_size", 27)
	b.add_theme_constant_override("line_spacing", -10)
	for st in ["normal", "hover"]:
		var s := _pill()
		s.bg_color = c
		b.add_theme_stylebox_override(st, s)
	b.set_meta("pos", at)
	pins.add_child(b)

func _s_market() -> void:
	set_world("street0")
	show_car({})
	var app := card([row([label("Elden Ele", 44, CREAM, true), _right(label("2. el araç pazarı", 28, CREAM))])], Color("1f5a63"))
	body.add_child(app)
	var tabs := []
	for t in [["al", "Al (%d)" % Game.s.market.size()], ["sat", "Sat (%d)" % Game.s.garage.size()]]:
		var b := button(t[1], func():
			tab = t[0]
			go("market"), YELLOW if tab == t[0] else Color("e6d9b8"))
		b.custom_minimum_size.y = 84
		tabs.append(b)
	body.add_child(row(tabs, 10))
	if tab == "sat":
		_phone_sell()
		nav("market")
		return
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

## Telefonun "Sat" sekmesi: garajdaki arabalar, ilanları ve gelen teklifler.
func _phone_sell() -> void:
	if Game.s.garage.is_empty():
		body.add_child(label("Satacak araban yok. Al sekmesinden bir araba bul.", 36))
	for c in Game.s.garage:
		var tex := TextureRect.new()
		tex.custom_minimum_size = Vector2(300, 192)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_thumb(c, tex)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(label(model_name(c), 38, INK, true))
		v.add_child(label("%d beygir, %s" % [roundi(Game.power(c)), km(c)], 30, MUTED))
		v.add_child(label("İlanda: " + Data.money(c.listed) if c.listed > 0 else "İlanda değil", 34, GREEN if c.listed > 0 else MUTED, true))
		var b: Button
		if c.listed > 0:
			b = button("%d teklif var" % c.buyers.size() if c.buyers.size() > 0 else "Teklif bekleniyor", func(): go("buyers", c), GREEN)
		else:
			b = button("İlan ver", func():
				offer_val = 0
				go("sell", c), PETROL)
		body.add_child(card([row([tex, v], 22), b]))

func _thumb(c: Dictionary, tex: TextureRect) -> void:
	if thumbs.has(c.id):
		tex.texture = thumbs[c.id]
		return
	while thumb_busy:
		await get_tree().process_frame
	thumb_busy = true
	var n := Car.new().build(c)
	if n.top > 2:
		n.scale = Vector3.ONE * 0.72
	thumb_vp.add_child(n)
	thumb_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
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
	set_world("street%d" % (1 + int(c.id) % 40))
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
		_pin(Data.SPOTS[sp].name, car_node.spots[sp], YELLOW, func(): check_spot(sp))
	if not c.get("expert", false):
		body.add_child(button("Ekspertize sok: %s" % Data.money(Game.expert_cost(c)), func():
			if Game.expertise(c):
				play("good")
				toast("Ekspertiz raporu geldi, gizli hiçbir şey kalmadı.")
				draw_screen()
			else:
				toast("Paran yetmiyor."), Color("e6d9b8")))
	if Game.can_test(c):
		body.add_child(button("Test sürüşü (2 hak)", func():
			if Game.start_test(c):
				enter_car(func(): start_drive(c, World.PARK[int(c.id) % World.PARK.size()], "test")), PETROL))
	foot.add_child(button("Vazgeç", func(): go("market"), PETROL))
	foot.add_child(button("Pazarlık et", func():
		offer_val = 0
		go("haggle"), RED))
	tip("inspect", "Necati Usta", "Sarı etiketlere dokunup arabayı kontrol et. Hakkın sınırlı, satıcı sıkılır!\n\nParmağınla sürükleyip arabanın etrafında dön. Kapıyla kaputun rengi tutuyor mu, iyi bak. Bulduğun her kusur fiyatı düşürür.\n\nKapıya, kaputa, bagaja dokunursan açılır. Test sürüşünde de vites ve motor kendini belli eder.")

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
	if sp in ["door", "seat"]:
		car_node.open_part("doorr", true)
		play("door_open")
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
			ask("Hayırlı olsun!", "%s artık senin: %s\n\nDepoda %%%d benzin var. Garaja nasıl götürelim? Kendin sürersen yolda sesini de dinlersin." % [model_name(c), Data.money(c.paid), roundi(c.fuel)],
				[["Kendim süreyim", func(): enter_car(func(): start_drive(c, World.PARK[int(c.id) % World.PARK.size()]))],
				["Çekici çağır: %s" % Data.money(Game.TOW), func():
					Game.tow()
					go("garage", c)]])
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
	if not c.get("mastered", false):
		var fresh := Game.master_check(c)
		ask("Usta lifte aldı", "Gizli bir kusur çıkmadı, iyi bakmışsın." if fresh.is_empty() else "Gözünden kaçanlar var! " + names(fresh), [["Garaja geç", Callable()]])
	if g.size() > 1:
		var tabs := []
		for x in g:
			var b := button(Data.MODELS[x.model].name, func(): go("garage", x), YELLOW if x == c else Color("e6d9b8"))
			b.custom_minimum_size.y = 84
			b.add_theme_font_size_override("font_size", 30)
			tabs.append(b)
		body.add_child(row(tabs, 10))
	body.add_child(row([label(model_name(c), 44, INK, true), _right(label(Data.money(roundf(Game.known_value(c) / 1000) * 1000), 42, GREEN, true))]))
	body.add_child(label("%s   %d beygir   Benzin %%%d   Maliyetin: %s" % [km(c), roundi(Game.power(c)), roundi(c.fuel), Data.money(c.paid + c.spent)], 31, MUTED))
	body.add_child(row([button("Arabaya bin", func(): enter_car(func(): start_drive(c)), PETROL), button("Özelleştir", func(): go("work"), PETROL)]))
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
			b = button("Yıka" if q.game == "wash" else "Parlat", func(): work.surface("foam" if q.game == "wash" else "polish", c), YELLOW)
		elif q.fix < 0:
			b = button("Tamiri yok", Callable(), PETROL, false)
		else:
			b = button("Usta: " + Data.money(Game.fix_cost(c, d)), func():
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
		var rows := [row([t, b])]
		if Work.can(car_node, q.get("job", "")):
			rows.append(button("Kendin yap: %s" % Data.money(Game.part_cost(c, d, false)), func(): work.unbolt(q.job, c), YELLOW))
		body.add_child(card(rows))
	nav("garage")
	tip("garage", "Necati Usta", "Arabaya dokun: kapı, kaput, bagaj açılır, teker sökülür. Bagaja bir bak, bazen içinde bir şey unuturlar.\n\nYıkamak ve far parlatmak bedava. Kendin takarsan işçilik cebinde kalır. Tamirin fiyatını değere etkisiyle karşılaştır, her masraf kâr getirmez.")

# --- Özelleştirme ---
func _s_work() -> void:
	set_world("garage")
	show_car(cur)
	var c := cur
	body.add_child(row([label("Modifiye atölyesi", 44, INK, true), _right(label("%d beygir" % roundi(Game.power(c)), 42, GREEN, true))]))
	body.add_child(button("Boya ve renk", func():
		set_meta("col", c.color)
		set_meta("matte", c.get("matte", false))
		go("paint"), YELLOW))
	if Work.can(car_node, "wheel"):
		body.add_child(button("Jant ve teker: %s" % Data.RIMS[c.get("rim", "stok")].name, func(): work.unbolt("wheel", c), YELLOW))
	for id in Data.TUNES:
		var q: Dictionary = Data.TUNES[id]
		var at := Game.mod(c, id)
		var t := VBoxContainer.new()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_theme_constant_override("separation", -4)
		t.add_child(label("%s  %s" % [q.name, "●".repeat(at) + "○".repeat(q.steps.size() - at)], 36, INK, true))
		var b: Button
		if at >= q.steps.size():
			t.add_child(label("%s takılı" % q.steps[at - 1], 29, MUTED))
			b = button("Son kademe", Callable(), PETROL, false)
		else:
			var gain := ""
			if q.has("power"):
				gain = ", +%d beygir" % roundi(Data.MODELS[c.model].hp * (q.power[at] - (q.power[at - 1] if at > 0 else 0.0)))
			t.add_child(label(q.steps[at] + gain, 29, MUTED))
			var lock := Game.tune_lock(at)
			b = button("Seviye %d" % lock if Game.level() < lock else Data.money(Game.tune_cost(c, id, at)), func(): _tune(id), PETROL, Game.level() >= lock)
		b.size_flags_horizontal = Control.SIZE_FILL
		b.custom_minimum_size = Vector2(290, 92)
		body.add_child(card([row([t, b])]))
	foot.add_child(button("Garaj", func(): go("garage"), PETROL))
	tip("work", "Necati Usta", "Modifiyeyi herkes sevmez. Aile babası verdiğin paranın yarısını bile görmez, ama Meraklı Tolga gibi hastası fazlasını öder. Doğru alıcıyı bekle.")

func _tune(id: String) -> void:
	if Game.tune(cur, id) == "ok":
		play("good")
		toast("%s takıldı: %s" % [Data.TUNES[id].name, Data.TUNES[id].steps[Game.mod(cur, id) - 1]])
		if id == "exhaust":
			play("engine")
		thumbs.erase(cur.id)
		car_node.refresh(cur)
		var at := scroll.scroll_vertical
		draw_screen()
		await get_tree().process_frame
		scroll.scroll_vertical = at
	else:
		toast("Paran yetmiyor.")

## Renk önce arabada denenir, beğenince ödenir.
func _s_paint() -> void:
	var c := cur
	var col: String = get_meta("col")
	var matte: bool = get_meta("matte")
	var look := c.duplicate()
	look.color = col
	look["matte"] = matte
	look["resprayed"] = true
	car_node.refresh(look)
	body.add_child(label("Renk seç, arabada gör", 44, INK, true))
	var items := []
	for k in Data.COLORS:
		var b := button("", func():
			set_meta("col", k)
			draw_screen(), Color(String(Data.COLORS[k])))
		b.custom_minimum_size = Vector2(0, 100)
		if k == col:
			for st in ["normal", "hover"]:
				var sb := style(Color(String(Data.COLORS[k])), 26, 10)
				sb.set_border_width_all(10)
				sb.border_color = YELLOW
				b.add_theme_stylebox_override(st, sb)
		items.append(b)
		if items.size() == 6:
			body.add_child(row(items, 12))
			items = []
	if not items.is_empty():
		body.add_child(row(items, 12))
	body.add_child(row([button("Parlak", func():
		set_meta("matte", false)
		draw_screen(), Color("e6d9b8") if matte else YELLOW), button("Mat", func():
		set_meta("matte", true)
		draw_screen(), YELLOW if matte else Color("e6d9b8"))]))
	foot.add_child(button("Vazgeç", func(): go("work"), PETROL))
	foot.add_child(button("%s boya: %s" % [col, Data.money(Game.repaint_cost(c))], func():
		var old := c.duplicate(true)
		if Game.repaint(c, col, matte):
			play("cash")
			thumbs.erase(c.id)
			work.spray(c, old)
		else:
			toast("Paran yetmiyor."), GREEN))

# --- Sürüş ---
func start_drive(c: Dictionary, from := [], why := "free") -> void:
	trip = why
	trip_m = 0.0
	if why == "test":
		c.fuel = maxf(float(c.fuel), 15)
	if float(c.fuel) <= 1:
		ask("Depo boş", "Bu arabada benzin yok. Çekici benzinliğe götürüp doldursun mu?", [["Olur: %s" % Data.money(Game.TOW), func():
			Game.tow()
			Game.refuel(c)
			play("cash")
			draw_screen()], ["Kalsın", Callable()]])
		return
	cur = c
	world_kind = ""
	set_world("town")
	sun.directional_shadow_max_distance = 70
	show_car({})
	show_car(c)
	drive = CarPhysics.new().setup(c, car_node.base)
	var p := world.town_pos(World.GARAGE.x, World.GARAGE.y + 1) + Vector3(-9, 0, 2.6)
	if not from.is_empty():
		p = world.town_pos(from[0], from[1]) + (Vector3(0, 0, 2.6) if from[2] == 0 else Vector3(2.6, 0, 0))
		drive.angle = from[2] * PI / 2
	drive.pos = Vector2(p.x, p.z)
	drive_cam = drive.angle
	# Motor sesi: egzoz kademesine göre stok ya da sporcu tını.
	var w: AudioStreamWAV = load("res://audio/loop_%s.wav" % ("spor" if Game.mod(c, "exhaust") > 0 else "stok"))
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = w.data.size() / 2
	engine.stream = w
	if Game.s.sound:
		engine.play()
	quit_b.text = "Testi bitir" if why == "test" else "Çekici çağır"
	cabin_b.visible = car_node.parts.has("steer")
	cabin = cabin and cabin_b.visible
	car_node.close_all()
	car_node.refresh(c)
	dials.top = maxf(160, ceilf((drive.hp + 110) / 40.0) * 20)
	go("drive")
	tip("drive", "Necati Usta", "Soldaki direksiyonu parmağınla kaydır, sağda gaz ve fren var. Durunca frene basılı tutarsan geri gider.\n\nBenzini takip et, biterse yolda kalırsın. Kaldırıma hızlı vurursan kaporta ezilir!")

func _s_drive() -> void:
	sheet.visible = false
	_pin("Garaj", world.town_pos(World.GARAGE.x, World.GARAGE.y) + Vector3(0, 9, 0), Color("e8694f"), Callable())
	_pin("Benzinlik", world.town_pos(World.STATION.x, World.STATION.y) + Vector3(0, 8, 0), YELLOW, Callable())
	if not Game.s.lots.is_empty():
		_pin("Mezat", world.town_pos(World.DEPOT.x, World.DEPOT.y) + Vector3(0, 8, 0), YELLOW, Callable())
	for b in pins.get_children():
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _drive_near() -> String:
	if trip == "test":
		return ""
	var p := Vector3(drive.pos.x, 0, drive.pos.y)
	for k in [["garage", World.GARAGE], ["fuel", World.STATION], ["depot", World.DEPOT]]:
		if p.distance_to(world.town_pos(k[1].x, k[1].y)) < 15.5:
			return "" if k[0] == "depot" and Game.s.lots.is_empty() else k[0]
	return ""

func _drive_step(dt: float) -> void:
	var c := cur
	dt = minf(dt, 0.05)
	drive_acc += dt
	var gas := 0.0 if modal.visible or float(c.fuel) <= 0 else pad.gas
	var brake := 0.0 if modal.visible else pad.brake
	while drive_acc > 1.0 / 120:
		drive_acc -= 1.0 / 120
		var old := drive.pos
		drive.step(1.0 / 120, gas, brake, pad.steer)
		_collide(old)
	hit_wait -= dt
	trip_m += absf(drive.vx) * dt
	if trip == "test" and trip_m > 90:
		trip_m = 0.0
		var d := Game.feel(c)
		if d != "":
			play("bad")
			toast({"gearbox": "Vites vuruyor! Şanzımanda iş var.", "oil": "Arkadan mavi duman geliyor, motor yağ yakıyor!", "brakes": "Fren gıcırdıyor, balatalar bitik!"}[d], 3)
		elif not has_meta("felt%d" % int(c.id)):
			set_meta("felt%d" % int(c.id), true)
			toast("Yolda başka bir şey hissedilmiyor.")
	c.fuel = maxf(0, float(c.fuel) - (absf(drive.vx) / 45.0 + gas * 0.12 * drive.hp / 100.0) * dt)
	var v := drive.kmh()
	car_node.position = Vector3(drive.pos.x, 0, drive.pos.y)
	car_node.rotation.y = drive.angle
	car_node.pose(drive, dt)
	car_node.lights(brake > 0.1 and drive.gear >= 0, drive.gear < 0)
	car_node.smoke.emitting = "oil" in c.defects and gas > 0.3
	engine.pitch_scale = clampf(drive.rpm / 3000.0, 0.28, 2.3)
	engine.volume_db = lerpf(-17, -7, gas) + Game.mod(c, "exhaust") * 2.0
	# Kamera gecikmeli döner, hızlandıkça açılır ve hafif uzaklaşır: hız hissi.
	drive_cam = lerp_angle(drive_cam, drive.angle + (PI if drive.gear < 0 and drive.vx < -1.5 else 0.0), 1.0 - exp(-dt * 3.2))
	var f := Vector3(cos(drive_cam), 0, -sin(drive_cam))
	var tall: float = maxf(0, car_node.top - 1.5)
	cam.fov = lerpf(cam.fov, lerpf(60, 78, clampf(v / 110.0, 0, 1)), minf(1, dt * 3))
	cam.v_offset = 0
	cam.position = car_node.position - f * (car_node.half + 4.3 + v * 0.012 + tall * 2) + Vector3(0, 2.7 + tall * 1.4, 0)
	cam.look_at(car_node.position + f * 3.5 + Vector3(0, 0.9 + tall, 0))
	if cabin:
		# Sürücü koltuğu: baş viraja hafifçe döner.
		var s := car_node.eye()
		cam.fov = 72
		cam.global_transform = car_node.chassis.global_transform * Transform3D(Basis.IDENTITY, s).looking_at(s + Vector3(1, -0.14, drive.steer * 0.35))
		car_node.glass.albedo_color.a = 0.1
	car_node.cabin_light(cabin)
	cam.near = 0.12 if cabin else 0.05
	cabin_b.text = "Dışarıdan bak" if cabin else "İçeriden bak"
	dials.kmh = v
	dials.rpm = drive.rpm
	dials.gear = "R" if drive.gear < 0 else str(drive.gear + 1)
	dials.fuel = c.fuel
	dials.position = Vector2(28, hud.size.y + 24)
	dials.queue_redraw()
	cabin_b.size = Vector2(230, 84)
	cabin_b.position = Vector2(ui.size.x - 250, hud.size.y + 152)
	quit_b.size = Vector2(230, 84)
	quit_b.position = Vector2(ui.size.x - 250, hud.size.y + 30)
	var near := _drive_near()
	act.visible = near != "" and v < 25
	act.text = {"garage": "Garaja gir", "fuel": "Benzin doldur: %s" % Data.money((100 - float(c.fuel)) * Game.FULL_TANK / 100.0), "depot": "Mezata gir", "": ""}[near]
	act.size = Vector2(620, 110)
	act.position = Vector2(ui.size.x / 2 - 310, ui.size.y - 560)
	if c.fuel <= 0 and v < 1 and not modal.visible and trip == "test":
		go("inspect", c)
		toast("Benzin bitti, satıcı arabayı geri aldı.")
	elif c.fuel <= 0 and v < 1 and not modal.visible:
		play("bad")
		ask("Benzin bitti!", "Yolda kaldın. Çekici seni garaja götürür.", [["Çekici çağır: %s" % Data.money(Game.TOW), func():
			Game.tow()
			go("garage", c)]])

## Kaldırıma ya da duvara değince o yöndeki hız kesilir, araba yan yüzeyde kayar.
func _collide(old: Vector2) -> void:
	var f := Vector2(cos(drive.angle), -sin(drive.angle))
	var r := Vector2(-f.y, f.x)
	for p in [f * car_node.half + r * 0.75, f * car_node.half - r * 0.75, -f * car_node.half + r * 0.75, -f * car_node.half - r * 0.75]:
		var at: Vector2 = drive.pos + p
		if world.drivable(Vector3(at.x, 0, at.y)):
			continue
		var v := drive.velocity()
		var push := world.town_pos(roundf(old.x / World.T) + 6, roundf(old.y / World.T) + 7)
		var to := Vector2(push.x, push.z) - at
		var nx := Vector2(signf(to.x), 0)
		if world.drivable(Vector3(at.x - v.x / 60.0 + nx.x * 0.25, 0, at.y)) == false or absf(to.y) > absf(to.x):
			nx = Vector2(0, signf(to.y))
		var into := -v.dot(nx)
		drive.pos = old + nx * 0.03
		if into > 0:
			drive.set_velocity((v + nx * into * 1.25) * 0.985)
			# Burnu duvardan uzağa çevir.
			drive.yaw = clampf(drive.yaw, -0.6, 0.6)
			drive.angle += clampf(-f.cross(nx), -1, 1) * 0.004 * signf(p.dot(f)) * signf(drive.vx + 0.01)
		if into > 3.5 and hit_wait <= 0:
			hit_wait = 1.0
			play("bad")
			if into > 7:
				if trip == "test":
					toast("Güm! Satıcıya hasar parası verdin: " + Data.money(Game.test_crash(cur)), 3)
				else:
					Game.dent(cur)
					toast("Güm! Kaporta ezildi.")
			else:
				toast("Kaldırıma vurdun, dikkat et!")
		return

func _drive_act() -> void:
	match _drive_near():
		"garage":
			play("good")
			Game.commit()
			go("garage", cur)
		"fuel":
			play("cash")
			toast("Depo doldu: " + Data.money(Game.refuel(cur)))
		"depot":
			Game.commit()
			lot_i = 0
			go("depot")

func _drive_quit() -> void:
	if trip == "test":
		go("inspect", cur)
		return
	ask("Yolculuğu bitir", "Çekici arabayı garaja götürsün mü?", [["Çekici çağır: %s" % Data.money(Game.TOW), func():
		Game.tow()
		go("garage", cur)], ["Sürmeye devam", Callable()]])

# --- Depo mezadı ---
func _s_depot() -> void:
	show_car({})
	if world_kind != "depot":
		set_world("depot")
	var lots: Array = Game.s.lots
	while lot_i < lots.size() and lots[lot_i].done:
		lot_i += 1
	if lot_i >= lots.size():
		lot_i = maxi(0, lots.size() - 1)
		body.add_child(label("Mezat bitti", 46, INK, true))
		body.add_child(label("Bütün depolar satıldı. Yeni mezat %d gün sonra." % Game.AUCTION_EVERY, 36))
		foot.add_child(button("Haritaya dön", func(): go("map"), PETROL))
		return
	var l: Dictionary = lots[lot_i]
	var running := not auc.is_empty()
	body.add_child(row([label("Depo %d" % l.n, 46, INK, true), _right(label("%d / %d" % [lot_i + 1, lots.size()], 38, MUTED))]))
	if not running and not get_meta("peek", false):
		body.add_child(label("Kepenk birkaç saniyeliğine açılacak. İyi bak, sonra artırma başlar. Kazanan içindeki her şeyi alır.", 34))
		foot.add_child(button("Harita", func(): go("map"), PETROL))
		foot.add_child(button("Kepengi aç", _peek, YELLOW))
	else:
		var g: Array = Game.lot_guess(l)
		body.add_child(label("%s   Tahmini %s ile %s arası" % ["İçeride: " + model_name(l.car) if not l.car.is_empty() else "İçeride kutular var", Data.money(g[0]), Data.money(g[1])], 33, INK))
		if not l.car.is_empty():
			body.add_child(label("Dıştan görünen: %s. Motorunu bilmiyoruz!" % names(l.car.known), 30, MUTED))
		var who: String = "Teklif yok" if l.leader == "" else ("Sen öndesin" if l.leader == "me" else l.leader + " önde")
		body.add_child(row([label(Data.money(l.price), 60, RED, true), _right(label(who, 38, GREEN if l.leader == "me" else INK, true))]))
		body.add_child(label(auc.get("say", "Kapı açık, içeriye bakın beyler bayanlar!"), 36, MUTED))
		if running:
			var step := Game.bid_step(l)
			foot.add_child(button("Pas geç", _pass, PETROL))
			foot.add_child(button("+%s" % Data.money(step).trim_suffix(" TL"), func(): _bid(false), GREEN, l.leader != "me"))
			foot.add_child(button("Gözdağı +%s" % Data.money(step * 3).trim_suffix(" TL"), func(): _bid(true), RED, l.leader != "me"))
	tip("depot", "Necati Usta", "Amerikan işi mezat bu! İçini tam görmeden alırsın. Dayı Muharrem gaza gelir, Aylin hep son anda atlar. Gözdağı bazen rakibi kaçırır ama cebini de yakar. Kendine bir sınır koy!")

func _peek() -> void:
	set_meta("peek", true)
	play("scrub")
	world.open_unit(lot_i)
	auc = {"wait": 4.5, "call": 0, "say": "Kapı açık, içeriye bakın beyler bayanlar!"}
	draw_screen()

func _bid(big: bool) -> void:
	var l: Dictionary = Game.s.lots[lot_i]
	if Game.my_bid(l, big):
		play("click")
		auc.wait = 1.6
		auc.call = 0
		auc.say = "Yeni teklif geldi: %s!" % Data.money(l.price)
		draw_screen()
	elif Game.s.garage.size() >= Game.slots():
		toast("Garaj dolu. Önce bir araba satman lazım.")
	else:
		toast("O kadar paran yok.")

## Beklemeden çekil: kalan rakipler aralarında hızlıca bitirir.
func _pass() -> void:
	var l: Dictionary = Game.s.lots[lot_i]
	if l.leader == "me":
		toast("Önde olan sensin, geri çekilemezsin!")
		return
	var call := 0
	while call < 3:
		call = 0 if not Game.rival_bid(l, call).is_empty() else call + 1
	_sold_lot()

func _auction_step(dt: float) -> void:
	if modal.visible:
		return
	auc.wait -= dt
	if auc.wait > 0:
		return
	var l: Dictionary = Game.s.lots[lot_i]
	var who := Game.rival_bid(l, auc.call)
	if not who.is_empty():
		play("click")
		auc.call = 0
		auc.wait = randf_range(1.3, 2.4)
		auc.say = "%s: “%s”" % [who.name, who.line]
	else:
		auc.call += 1
		if auc.call >= 3:
			_sold_lot()
			return
		auc.wait = 1.8
		auc.say = ["", "Satıyorum...", "Satıyorum, son çağrı..."][auc.call]
	draw_screen()

func _sold_lot() -> void:
	var l: Dictionary = Game.s.lots[lot_i]
	auc = {}
	set_meta("peek", false)
	var won := Game.settle(l)
	world.open_unit(lot_i, false)
	if won.is_empty():
		var by: String = "Kimse almadı." if l.leader == "" else "%s aldı: %s" % [l.leader, Data.money(l.price)]
		go("depot")
		toast("Sattım! " + by, 3)
		return
	play("cash")
	var list: Array = l.loot.map(func(i): return "%s: %s" % [Data.LOOT[i][0], Data.money(Data.LOOT[i][1])])
	ask("Sattım! Depo %d senin" % l.n, "Ödediğin: %s\n\nKutulardan çıkıp satılanlar:\n%s\n\n%s" % [Data.money(l.price), "\n".join(list),
		"Çekici %s aracını garajına bıraktı." % model_name(l.car) if not l.car.is_empty() else "Bu depoda araba yoktu."], [["Sıradaki depo", func(): go("depot")]])

# --- Elle yapılan işler ---
func _s_job() -> void:
	work.draw()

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
	if modal.visible or screen == "job":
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
