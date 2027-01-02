class_name Foam
extends Control
## Yıkama, cila ve boyada parmağın altında çıkan damlalar ile tabancanın kendisi.

var dots := []
var tint := Color(1, 1, 1, 0.85)
var jet := Vector2.INF

func add(p: Vector2) -> void:
	for i in 3:
		dots.append({"p": p + Vector2(randf_range(-55, 55), randf_range(-55, 55)), "r": randf_range(10, 30), "t": 1.0})
	queue_redraw()

func _process(dt: float) -> void:
	if dots.is_empty() and jet == Vector2.INF:
		return
	for d in dots:
		d.t -= dt * 1.8
		d.p.y += dt * 90
	dots = dots.filter(func(d): return d.t > 0)
	queue_redraw()

func _draw() -> void:
	for d in dots:
		draw_circle(d.p, d.r * (0.6 + 0.4 * d.t), Color(tint, tint.a * d.t * 0.8))
	if jet == Vector2.INF:
		return
	var n := jet + Vector2(150, 230)
	var dir := (jet - n).normalized()
	var s := dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([n + s * 6, jet + s * 62, jet - s * 62, n - s * 6]), Color(tint, tint.a * 0.45))
	draw_line(n, n - dir * 90, Color("2a3336"), 26, true)
	draw_line(n - dir * 74, n - dir * 90 + Vector2(20, 90), Color("c4402c"), 34, true)
	draw_circle(n, 15, Color("8f9a9b"))
