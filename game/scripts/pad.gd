class_name Pad
extends Control
## Sürüş kumandası: solda kaydırmalı direksiyon, sağda pedallar. Aynı anda birden çok parmak okur.

## Kenar boşluğu (kamera deliği).
var edge := 24.0
var steer := 0.0
var gas := 0.0
var brake := 0.0
var fingers := {}
## Etrafa bakış: boş yere basıp kaydırınca -1..1.
var look := Vector2.ZERO
var gyro := false
var flip := false
var zero := 0.0
var tilt := 0.0

## Telefonun sağa sola yatıklığı (radyan). Direksiyon gibi çevirince de, masaya paralel tutup yatırınca da çalışır.
static func lean() -> float:
	var g := Input.get_gravity()
	if g.length() < 1:
		g = Input.get_accelerometer()
	return asin(clampf(g.x / g.length(), -1, 1)) if g.length() >= 1 else 0.0

func calibrate() -> void:
	zero = clampf(lean(), -0.5, 0.5)
	tilt = 0.0

func track() -> Rect2:
	return Rect2(edge, size.y - 230, 500, 180)

func pedal(i: int) -> Rect2:
	return Rect2(size.x - edge - (2 - i) * 222 + 18, size.y - 340, 204, 310)

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			fingers[e.index] = {"from": e.position, "at": e.position}
		else:
			fingers.erase(e.index)
	elif e is InputEventScreenDrag and fingers.has(e.index):
		fingers[e.index].at = e.position

func _process(dt: float) -> void:
	if not visible:
		fingers.clear()
		steer = 0
		gas = 0
		brake = 0
		look = Vector2.ZERO
		return
	var s := Input.get_axis("ui_left", "ui_right")
	var g := float(Input.is_action_pressed("ui_up"))
	var b := float(Input.is_action_pressed("ui_down"))
	var t := track()
	if gyro:
		var v := (lean() - zero) * (-1.0 if flip else 1.0)
		v = signf(v) * maxf(0.0, absf(v) - 0.025) / 0.55
		tilt = lerpf(tilt, clampf(signf(v) * pow(absf(v), 1.2), -1, 1), minf(1, dt * 14))
		if s == 0:
			s = tilt
	var see := Vector2.ZERO
	for k in fingers.values():
		if k.from.y < size.y - 400 and k.from.distance_to(k.at) > 26:
			see = ((k.from - k.at) / size.x * 2.6).clamp(-Vector2.ONE, Vector2.ONE)
		if t.grow(60).has_point(k.from):
			var v := clampf((k.at.x - t.get_center().x) / (t.size.x * 0.42), -1, 1)
			# Küçük ölü bölge, ortada daha hassas.
			s = 0.0 if absf(v) < 0.06 else signf(v) * pow(absf(v), 1.35)
		elif pedal(1).grow(20).has_point(k.at):
			g = 1
		elif pedal(0).grow(20).has_point(k.at):
			b = 1
	steer = s
	look = look.lerp(see, minf(1, dt * 9))
	gas = move_toward(gas, g, dt * 5)
	brake = move_toward(brake, b, dt * 7)
	queue_redraw()

func _draw() -> void:
	var f := get_theme_default_font()
	var t := track()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.13, 0.15, 0.55)
	box.set_corner_radius_all(int(t.size.y / 2))
	draw_style_box(box, t)
	var c := t.get_center() + Vector2(steer * t.size.x * 0.36, 0)
	draw_circle(c, 82, Color("f5b81c"))
	draw_circle(c, 56, Color("17262b"))
	for a in [PI / 2, PI * 1.17, PI * 1.83]:
		draw_line(c, c + Vector2.from_angle(a + steer * 1.4) * 64, Color("f5b81c"), 15)
	if gyro:
		draw_string(f, t.position + Vector2(0, t.size.y + 38), "Telefonu direksiyon gibi çevir", HORIZONTAL_ALIGNMENT_CENTER, t.size.x, 28, Color.WHITE)
	for i in 2:
		var r := pedal(i)
		var on := brake if i == 0 else gas
		var p := StyleBoxFlat.new()
		p.bg_color = (Color("c4402c") if i == 0 else Color("2f7d4f")).lightened(on * 0.25)
		p.bg_color.a = 0.65 + on * 0.3
		p.set_corner_radius_all(34)
		draw_style_box(p, r.grow(-on * 8))
		draw_string(f, r.position + Vector2(0, r.size.y / 2 + 14), "FREN" if i == 0 else "GAZ", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 42, Color.WHITE)
