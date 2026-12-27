class_name Tus
extends Button
## Sürüşteki yuvarlak düğme: metal halkalı kauçuk taban, üstünde simge, altında adı.

const BASE := preload("res://ui/tus.png")
var kind := ""
var lit := false
var col := Color("f5b81c")

func setup(k: String, name_: String) -> Tus:
	kind = k
	text = name_
	clip_text = true # yazıyı biz çizeriz, düğme onun için büyümesin
	focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color", "font_outline_color"]:
		add_theme_color_override(st, Color.TRANSPARENT)
	return self

func _draw() -> void:
	var big := size.y > 180
	var fs := 30 if big else 23
	var r := minf(size.x, size.y - fs - 8) / 2
	var o := Vector2(size.x / 2, r)
	var z := 0.93 if is_pressed() else 1.0
	if lit:
		draw_circle(o, r + 7, Color(col, 0.28))
	draw_texture_rect(BASE, Rect2(o - Vector2(r, r) * z, Vector2(r, r) * 2 * z), false, Color(0.75, 0.75, 0.75) if is_pressed() else Color.WHITE)
	if lit:
		draw_arc(o, r * 0.84 * z, 0, TAU, 40, col, 5, true)
	draw_set_transform(o, 0, Vector2.ONE * z * r / 50.0)
	_icon(Vector2.ZERO, col.lightened(0.3) if lit else Color("e8eef0"))
	draw_set_transform(Vector2.ZERO)
	var f := get_theme_default_font()
	draw_string_outline(f, Vector2(-30, size.y - 6), text, HORIZONTAL_ALIGNMENT_CENTER, size.x + 60, fs, 7, Color(0.02, 0.05, 0.06, 0.85))
	draw_string(f, Vector2(-30, size.y - 6), text, HORIZONTAL_ALIGNMENT_CENTER, size.x + 60, fs, Color.WHITE)

func _icon(o: Vector2, k: Color) -> void:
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
		"view": # kamera
			draw_rect(Rect2(o.x - 24, o.y - 13, 34, 27), k, false, 4)
			draw_colored_polygon(PackedVector2Array([o + Vector2(13, -3), o + Vector2(25, -12), o + Vector2(25, 13), o + Vector2(13, 4)]), k)
			draw_circle(o + Vector2(-7, 0), 5, k)
		"gyro": # yan yatan telefon
			draw_polyline(PackedVector2Array([o + Vector2(-17, -4), o + Vector2(12, -13), o + Vector2(17, 4), o + Vector2(-12, 13), o + Vector2(-17, -4)]), k, 4, true)
			draw_arc(o, 27, -PI * 0.42, -PI * 0.08, 10, k, 4, true)
			draw_arc(o, 27, PI * 0.58, PI * 0.92, 10, k, 4, true)
		"tow": # çekici
			draw_polyline(PackedVector2Array([o + Vector2(-26, 9), o + Vector2(-26, 2), o + Vector2(4, 2), o + Vector2(4, -13), o + Vector2(15, -13), o + Vector2(24, 0), o + Vector2(24, 9), o + Vector2(-26, 9)]), k, 4, true)
			draw_line(o + Vector2(2, 0), o + Vector2(-20, -18), k, 4, true)
			draw_line(o + Vector2(-20, -18), o + Vector2(-20, -7), k, 3, true)
			draw_circle(o + Vector2(-14, 12), 6, k)
			draw_circle(o + Vector2(13, 12), 6, k)
		"out": # kapıdan çıkan adam
			draw_polyline(PackedVector2Array([o + Vector2(0, -22), o + Vector2(-20, -22), o + Vector2(-20, 20), o + Vector2(0, 20)]), k, 4, true)
			draw_line(o + Vector2(-8, 0), o + Vector2(16, 0), k, 5, true)
			draw_colored_polygon(PackedVector2Array([o + Vector2(26, 0), o + Vector2(12, -11), o + Vector2(12, 11)]), k)
		"air": # inen kalkan araba
			draw_line(o + Vector2(-23, 17), o + Vector2(23, 17), k, 4, true)
			for d in [-1, 1]:
				draw_line(o + Vector2(d * 12, -12), o + Vector2(d * 12, 6), k, 4, true)
				draw_colored_polygon(PackedVector2Array([o + Vector2(d * 12, -22 if d > 0 else 14), o + Vector2(d * 12 - 8, -9 if d > 0 else 2), o + Vector2(d * 12 + 8, -9 if d > 0 else 2)]), k)
		"shift": # yarışta vites
			draw_line(o + Vector2(0, 24), o + Vector2(0, -8), k, 7, true)
			draw_colored_polygon(PackedVector2Array([o + Vector2(0, -27), o + Vector2(-16, -7), o + Vector2(16, -7)]), k)
