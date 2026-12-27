class_name Cabin
extends Control
## Arabanın kumandaları: kontak, far, sinyal, silecek, radyo, cam, el freni. Düğmeler ekranda, etkisi arabada görünür.

const KEYS := ["motor", "beam", "left", "hazard", "right", "hand", "wipe", "radio", "window", "dome", "washer", "horn"]
const NAMES := {"motor": "Motor", "beam": "Far", "left": "Sol", "hazard": "Dörtlü", "right": "Sağ", "hand": "El freni", "wipe": "Silecek", "radio": "Radyo", "window": "Cam", "dome": "Lamba", "washer": "Fıskiye", "horn": "Korna"}
const SONGS := ["Kapalı", "Mahalle FM: Oyun havası", "Gece FM: Uzun yol", "Usta FM: Telli türkü"]

var m
var car: Car
var c := {}
## Motor çalışıyor mu? crank: marş basıyor, kalan süre.
var on := false
var crank := 0.0
var fail := false
## Testler ve hazır sahneler için: marşı beklemeden çalıştır.
var auto := false
var beam := false
## Akşam farı bu yolculukta kendiliğinden yandı mı.
var dusk := false
var sig := 0
var wipe := false
var hand := false
var radio := 0
var window := false
var dome := true
var heat := 0.2
var clock := 0.0
var blink := false
var knobs := {}
var start_b: Button
var view: SubViewport
var gauge: Gauge
var panel: MeshInstance3D
var arms := []
var arm_t := 0.0
var spray := 0.0
var glass_l: Array = []
var flash := {}
var fume: CPUParticles3D
var snd := {}
var turned := 0.0
## Orta düğmelerin merkezi.
var mid := 960.0

class Knob extends Button:
	var kind := ""
	var lit := false
	var col := Color("f5b81c")
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.06, 0.1, 0.12, 0.8) if not lit else Color(col.darkened(0.55), 0.92)
		s.border_color = col if lit else Color(1, 1, 1, 0.22)
		s.set_border_width_all(4 if lit else 2)
		s.set_corner_radius_all(20)
		if is_pressed():
			r = r.grow(-4)
		draw_style_box(s, r)
		var k := col.lightened(0.25) if lit else Color("e8eef0")
		var o := Vector2(size.x / 2, size.y * 0.37)
		match kind:
			"motor":
				draw_arc(o, 19, -PI * 0.32, PI * 1.32, 24, k, 6, true)
				draw_line(o + Vector2(0, -24), o + Vector2(0, -3), k, 6, true)
			"beam":
				draw_arc(o + Vector2(-2, 0), 17, PI * 0.5, PI * 1.5, 16, k, 5, true)
				draw_line(o + Vector2(-2, -17), o + Vector2(-2, 17), k, 5)
				for i in 3:
					draw_line(o + Vector2(6, -12 + i * 12), o + Vector2(24, -12 + i * 12), k, 4)
			"left", "right":
				var d := -1.0 if kind == "left" else 1.0
				draw_colored_polygon(PackedVector2Array([o + Vector2(26 * d, 0), o + Vector2(0, -20), o + Vector2(0, -8), o + Vector2(-22 * d, -8), o + Vector2(-22 * d, 8), o + Vector2(0, 8), o + Vector2(0, 20)]), k)
			"hazard":
				for q in [22.0, 11.0]:
					var p := PackedVector2Array()
					for i in 4:
						p.append(o + Vector2(0, 4) + Vector2.from_angle(-PI / 2 + i * TAU / 3) * q)
					draw_polyline(p, Color("ff5a48") if not lit else k, 5, true)
			"hand":
				draw_arc(o, 15, 0, TAU, 24, k, 4, true)
				draw_arc(o, 24, -PI * 0.3, PI * 0.3, 10, k, 4, true)
				draw_arc(o, 24, PI * 0.7, PI * 1.3, 10, k, 4, true)
				draw_string(get_theme_default_font(), o + Vector2(-20, 10), "P", HORIZONTAL_ALIGNMENT_CENTER, 40, 26, k)
			"wipe":
				draw_arc(o + Vector2(0, 18), 34, -PI * 0.82, -PI * 0.18, 16, k, 4, true)
				draw_line(o + Vector2(0, 18), o + Vector2(17, -13), k, 6, true)
				draw_circle(o + Vector2(0, 18), 5, k)
			"radio":
				draw_circle(o + Vector2(-9, 13), 8, k)
				draw_circle(o + Vector2(13, 9), 8, k)
				draw_line(o + Vector2(-3, 13), o + Vector2(-3, -17), k, 5)
				draw_line(o + Vector2(19, 9), o + Vector2(19, -21), k, 5)
				draw_line(o + Vector2(-3, -15), o + Vector2(19, -19), k, 8)
			"window":
				draw_polyline(PackedVector2Array([o + Vector2(-24, 16), o + Vector2(-10, -18), o + Vector2(24, -18), o + Vector2(24, 16), o + Vector2(-24, 16)]), k, 4, true)
				draw_line(o + Vector2(6, -8), o + Vector2(6, 8), k, 4)
				draw_line(o + Vector2(-1, 2), o + Vector2(6, 9), k, 4)
				draw_line(o + Vector2(13, 2), o + Vector2(6, 9), k, 4)
			"dome":
				draw_circle(o, 11, k)
				for i in 8:
					var q := Vector2.from_angle(i * TAU / 8)
					draw_line(o + q * 16, o + q * 23, k, 4, true)
			"washer":
				for i in 3:
					draw_arc(o + Vector2(0, 20), 20 + i * 9, -PI * (0.62 + i * 0.05), -PI * (0.38 - i * 0.05), 8, k, 4, true)
				draw_circle(o + Vector2(0, 16), 5, k)
			"horn":
				draw_colored_polygon(PackedVector2Array([o + Vector2(-22, -6), o + Vector2(-8, -6), o + Vector2(10, -19), o + Vector2(10, 19), o + Vector2(-8, 6), o + Vector2(-22, 6)]), k)
				draw_arc(o + Vector2(10, 0), 14, -PI * 0.3, PI * 0.3, 8, k, 4, true)
		draw_string(get_theme_default_font(), Vector2(0, size.y - 13), NAMES[kind], HORIZONTAL_ALIGNMENT_CENTER, size.x, 25, Color.WHITE)

func setup(main) -> void:
	m = main
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in KEYS:
		var b := Knob.new()
		b.kind = k
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(tap.bind(k))
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		add_child(b)
		knobs[k] = b
	start_b = m.button("MOTORU ÇALIŞTIR", tap.bind("motor"), m.YELLOW)
	add_child(start_b)
	for n in ["mars", "mars_uzun", "mars_yok", "tik", "tak", "dugme", "elfren", "silecek", "cam", "loop_ruzgar", "radyo1", "radyo2", "radyo3"]:
		var p := AudioStreamPlayer.new()
		var w: AudioStreamWAV = load("res://audio/%s.wav" % n)
		if n.begins_with("radyo") or n.begins_with("loop"):
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_end = w.data.size() / 2
		p.stream = w
		add_child(p)
		snd[n] = p
	view = SubViewport.new()
	view.size = Vector2i(Gauge.W, Gauge.H)
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	gauge = Gauge.new()
	gauge.font = m.bold
	gauge.size = view.size
	view.add_child(gauge)
	add_child(view)

func say(n: String, db := 0.0) -> void:
	if Game.s.sound:
		snd[n].volume_db = db
		snd[n].play()

## Sürüşe başlarken: motor kapalı, kabin bu arabaya göre döşenir.
func enter(n: Car, data: Dictionary) -> void:
	c = data
	on = false
	crank = 0
	sig = 0
	wipe = false
	hand = false
	window = false
	beam = false
	dusk = false
	spray = 0
	arm_t = 0
	heat = 0.2
	if car != n or not is_instance_valid(panel):
		car = n
		_fit()
	if auto:
		on = true
	_apply()

func leave() -> void:
	on = false
	sig = 0
	beam = false
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for k in snd:
		snd[k].stop()
	if is_instance_valid(car):
		car.headlights(false)
		for k in flash:
			if is_instance_valid(flash[k]):
				flash[k].visible = false
		if is_instance_valid(fume):
			fume.emitting = false
		for a in arms:
			if is_instance_valid(a):
				a.visible = false

func _fit() -> void:
	var q: Dictionary = DashMeta.M[c.model]
	var s: Vector3 = car.parts.steer.get_meta("home")
	var e := car.eye()
	var d := (s + Vector3(0, q.up, 0) - e).normalized()
	panel = MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.44, 0.165) * q.far
	panel.mesh = mesh
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_texture = view.get_texture()
	mt.albedo_color = Color(0.9, 0.9, 0.9)
	panel.material_override = mt
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.visibility_range_end = 4.0
	panel.transform = Transform3D(Basis.IDENTITY, e + d * q.far).looking_at(e + d * 3)
	car.chassis.add_child(panel)
	# Silecekler: ön camın dış yüzünde, alttan dönen iki kol.
	arms.clear()
	var g: Array = q.glass
	if g[1] > 0 and g[3] > 0 and absf(g[3] - g[1]) > 0.02:
		var up := Vector3(g[2] - g[0], g[3] - g[1], 0).normalized()
		var foot := Vector3(g[0], g[1], 0) - up * 0.16
		var nor := Vector3(up.y, -up.x, 0)
		var dark := Car.mat(Color("15181a"), 0.6)
		for z in [-car.extent.z * 0.62, car.extent.z * 0.02]:
			var a := Node3D.new()
			a.transform = Transform3D(Basis(Vector3.BACK, up, -nor).orthonormalized(), foot + Vector3(0, 0, z) + nor * 0.025)
			var bar := Car.box(a, Vector3(0.012, 0.46, 0.008), Vector3(0, 0.24, 0), dark)
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			car.chassis.add_child(a)
			arms.append(a)
	glass_l = []
	if car.parts.has("doorl"):
		for x in car.parts.doorl.get_children():
			if x is MeshInstance3D and x.material_override == car.glass:
				glass_l.append([x, x.position.y])
	# Sinyal ışıkları: her köşede küçük, parlayan bir nokta.
	flash.clear()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.albedo_color = Color(1.0, 0.5, 0.06)
	var gt := GradientTexture2D.new()
	gt.gradient = Gradient.new()
	gt.gradient.set_color(0, Color.WHITE)
	gt.gradient.set_color(1, Color(1, 1, 1, 0))
	gt.gradient.add_point(0.28, Color(1, 1, 1, 0.55))
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1, 0.5)
	glow.albedo_texture = gt
	var spots := car.lamp_spots()
	var back: float = CarMeta.M[c.model].back
	for k in 4:
		var side := -1 if k % 2 == 0 else 1
		var f := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.42, 0.42)
		f.mesh = qm
		f.material_override = glow
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.position = (spots[k % 2] + Vector3(0.12, 0, 0.12 * side)) if k < 2 else Vector3(back - 0.06, spots[0].y + 0.06, car.extent.z * 0.8 * side)
		f.visible = false
		car.chassis.add_child(f)
		flash[k] = f
	fume = car.engine_smoke(c)

func tap(k: String) -> void:
	if k != "motor":
		say("dugme", -8)
	match k:
		"motor":
			if on:
				if m.drive.kmh() > 8:
					m.toast("Giderken motoru kapatma! Önce dur.")
					return
				on = false
				say("dugme")
			elif crank <= 0:
				_crank()
		"beam":
			beam = not beam
		"left":
			sig = 0 if sig == -1 else -1
			turned = 0
		"right":
			sig = 0 if sig == 1 else 1
			turned = 0
		"hazard":
			sig = 0 if sig == 2 else 2
		"hand":
			hand = not hand
			say("elfren")
		"wipe":
			wipe = not wipe
		"washer":
			spray = 1.4
		"radio":
			radio = (radio + 1) % SONGS.size()
			m.toast("Radyo: " + SONGS[radio])
		"window":
			window = not window
			say("cam")
		"dome":
			dome = not dome
		"horn":
			m.horn()
	clock = 0
	_apply()

## Marş: sağlam motor hemen, hasta motor uzun basar; beyin arızalıysa bazen almaz.
func _crank() -> void:
	if float(c.fuel) <= 0:
		m.toast("Depo boş, motor almıyor.")
		say("mars_yok")
		return
	fail = "electric" in c.defects and randf() < 0.35 or Game.sick(c, "gasket") and randf() < 0.2
	var sick := false
	for d in ["oil", "gasket", "electric"]:
		sick = sick or (d in c.defects if d == "electric" else Game.sick(c, d))
	var n := "mars_yok" if fail else ("mars_uzun" if sick else "mars")
	crank = {"mars": 0.75, "mars_uzun": 1.7, "mars_yok": 1.3}[n]
	say(n)

func _apply() -> void:
	if not is_instance_valid(car):
		return
	car.headlights(beam)
	for k in ["radyo1", "radyo2", "radyo3"]:
		var want: bool = radio > 0 and k == "radyo%d" % radio and Game.s.sound
		if want and not snd[k].playing:
			snd[k].play()
		elif not want:
			snd[k].stop()
	for q in glass_l:
		if is_instance_valid(q[0]):
			create_tween().tween_property(q[0], "position:y", q[1] - (0.42 if window else 0.0), 0.8)

func step(dt: float, inside: bool) -> void:
	if not is_instance_valid(car):
		return
	var p: CarPhysics = m.drive
	if crank > 0:
		crank -= dt
		if crank <= 0:
			if fail:
				m.toast("Motor almadı, bir daha dene!")
			else:
				on = true
				Input.vibrate_handheld(60)
				if Game.sick(c, "oil") or Game.sick(c, "gasket"):
					m.tip("smoke", "Necati Usta", "Kaputtan duman çıkıyorsa motor hastadır!\n\nBeyaz buhar: conta yanmış. Mavi duman: motor yağ yakıyor. Göstergedeki ışıklara da bak, sonra atölyede hallederiz.")
	elif not on and m.pad.gas > 0.6 and p.kmh() < 1 and not has_meta("told"):
		set_meta("told", true)
		m.toast("Önce motoru çalıştır!")
	if on and float(c.fuel) <= 0:
		on = false
	# Sinyal: tık tık, dönüş bitince kendiliğinden kapanır.
	var was := blink
	clock += dt
	blink = sig != 0 and fmod(clock, 0.72) < 0.36
	if blink != was and sig != 0:
		say("tik" if blink else "tak", -10)
	if absi(sig) == 1:
		if p.steer * sig > 0.12:
			turned += dt
		elif turned > 0.6 and absf(p.steer) < 0.04:
			sig = 0
	for k in flash:
		var side := -1 if k % 2 == 0 else 1
		flash[k].visible = blink and (sig == 2 or sig == side)
	# Hararet: conta yanıksa ibre kırmızıya gider.
	var hot := 0.5
	if Game.sick(c, "gasket"):
		hot = 0.97
	elif Game.sick(c, "oil"):
		hot = 0.66
	heat = move_toward(heat, hot if on else 0.2, dt * (0.03 if on else 0.01))
	if fume:
		fume.emitting = on
		fume.speed_scale = 0.8 + p.rpm / 5000.0
	spray = maxf(0, spray - dt)
	if wipe or spray > 0 or arm_t > 0:
		var before := arm_t
		arm_t += dt / 1.15
		if before < 0.02:
			say("silecek", -6)
		if arm_t >= 1:
			arm_t = 0.0
	for a in arms:
		a.visible = true
		var y := sin(arm_t * PI) * 1.55
		a.basis = a.get_meta("rest", a.basis) if a.has_meta("rest") else a.basis
		if not a.has_meta("rest"):
			a.set_meta("rest", a.basis)
		a.basis = a.get_meta("rest") * Basis(Vector3.BACK, -1.48 + y)
	var wind := clampf(p.kmh() / 90.0, 0, 1) * (1.0 if window else 0.22)
	m._level(snd.loop_ruzgar, wind if wind > 0.05 else 0.0)
	if radio > 0:
		snd["radyo%d" % radio].volume_db = (-9 if inside else -20) - (22 if m.ezan.playing() else 0)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if inside else SubViewport.UPDATE_DISABLED
	if inside:
		var d := gauge.d
		d.on = on
		d.kmh = p.kmh()
		d.rpm = p.rpm
		d.gear = ("P" if hand and p.kmh() < 1 else ("R" if p.gear < 0 else ("N" if p.kmh() < 0.5 and m.pad.gas < 0.05 else str(p.gear + 1))))
		d.fuel = float(c.fuel) if on or crank > 0 else 0.0
		d.heat = heat
		d.km = c.get("km", 0)
		d.top = m.dials.top
		d.sig = sig
		d.blink = blink
		d.beam = beam
		d.hand = hand
		d.oil = Game.sick(c, "oil")
		d.engine = Game.sick(c, "oil") or Game.sick(c, "gasket") or "electric" in c.defects or "gearbox" in c.defects
		d.brake = "brakes" in c.defects
		d.dark = 0.55 if crank > 0 and fmod(clock, 0.2) < 0.1 else (0.35 if "electric" in c.defects and on and fmod(clock, 5.3) < 0.09 else 0.0)
		gauge.queue_redraw()
	_place(inside)

func lit(k: String) -> bool:
	match k:
		"motor": return on
		"beam": return beam
		"left": return blink and sig in [-1, 2]
		"right": return blink and sig in [1, 2]
		"hazard": return sig == 2
		"hand": return hand
		"wipe": return wipe
		"radio": return radio > 0
		"window": return window
		"dome": return dome
		"washer": return spray > 0
	return false

func _place(inside: bool) -> void:
	size = m.ui.size
	# Direksiyonla pedalların arasındaki boşluk.
	var a: float = m.edge + 520
	var z: float = size.x - m.edge - 450
	mid = (a + z) / 2
	var w := minf((z - a - 50) / 6.0, 150)
	a = mid - w * 3 - 25
	var y := size.y - 134
	for i in KEYS.size():
		var k: String = KEYS[i]
		var b: Knob = knobs[k]
		b.visible = i < 6 or inside
		b.disabled = k == "window" and glass_l.is_empty()
		b.modulate.a = 0.4 if b.disabled else 1.0
		b.size = Vector2(w, 104)
		b.position = Vector2(a + (i % 6) * (w + 10), y - 114 * (i / 6))
		var l := lit(k)
		b.col = Color("ff5a48") if k in ["hand", "hazard"] else (Color("4be07a") if k in ["left", "right", "motor"] else Color("f5b81c"))
		if l != b.lit:
			b.lit = l
			b.queue_redraw()
	start_b.visible = not on and crank <= 0
	start_b.size = Vector2(560, 116)
	start_b.position = Vector2(mid - 280, size.y - (400 if inside else 270))
	start_b.modulate = Color.WHITE.lerp(Color(1.25, 1.2, 1.0), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006))
