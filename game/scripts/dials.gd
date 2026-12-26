class_name Dials
extends Control
## Sürüş göstergeleri: hız ibresi, devir ibresi, vites ve benzin.

var kmh := 0.0
var rpm := 0.0
var gear := "1"
var fuel := 50.0
var top := 200.0
var font: Font

func _arc(c: Vector2, r: float, v: float, red: float, ticks: int) -> void:
	draw_circle(c, r + 10, Color(0.05, 0.09, 0.1, 0.88))
	draw_arc(c, r + 4, 0, TAU, 48, Color("8f9a9b"), 4, true)
	draw_arc(c, r - 8, PI * 0.75 + PI * 1.5 * red, PI * 2.25, 24, Color("c4402c"), 7, true)
	for i in ticks + 1:
		var a := PI * 0.75 + PI * 1.5 * i / ticks
		draw_line(c + Vector2.from_angle(a) * (r - 4), c + Vector2.from_angle(a) * (r - 18), Color.WHITE, 3, true)
	var n := PI * 0.75 + PI * 1.5 * clampf(v, 0, 1.03)
	draw_line(c - Vector2.from_angle(n) * 14, c + Vector2.from_angle(n) * (r - 14), Color("f5b81c"), 7, true)
	draw_circle(c, 11, Color("f5b81c"))

func _text(p: Vector2, t: String, s: int, col := Color.WHITE) -> void:
	draw_string(font, p - Vector2(100, 0), t, HORIZONTAL_ALIGNMENT_CENTER, 200, s, col)

func _draw() -> void:
	var a := Vector2(120, 122)
	var b := Vector2(330, 142)
	_arc(b, 82, rpm / 7500.0, 0.85, 7)
	_arc(a, 108, kmh / top, 1.0, 10)
	_text(a + Vector2(0, 62), str(roundi(kmh)), 46)
	_text(a + Vector2(0, 90), "km/s", 22, Color("aab4b5"))
	_text(b + Vector2(0, 52), gear, 42, Color("f5b81c"))
	var low := fuel < 12
	draw_rect(Rect2(0, 250, 412, 16), Color(0.05, 0.09, 0.1, 0.88))
	draw_rect(Rect2(3, 253, 406 * fuel / 100.0, 10), Color("e2553d") if low else Color("7fc08f"))
	_text(Vector2(206, 296), "Benzin %%%d" % ceili(fuel), 26, Color("ff8d78") if low else Color.WHITE)
