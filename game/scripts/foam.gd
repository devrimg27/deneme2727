class_name Foam
extends Control
## Yıkama ve parlatmada parmağın altında çıkan köpük.

var dots := []
var tint := Color(1, 1, 1, 0.85)

func add(p: Vector2) -> void:
	for i in 3:
		dots.append({"p": p + Vector2(randf_range(-55, 55), randf_range(-55, 55)), "r": randf_range(14, 40), "t": 1.0})
	queue_redraw()

func _process(dt: float) -> void:
	if dots.is_empty():
		return
	for d in dots:
		d.t -= dt * 1.3
		d.p.y += dt * 50
	dots = dots.filter(func(d): return d.t > 0)
	queue_redraw()

func _draw() -> void:
	for d in dots:
		draw_circle(d.p, d.r * (0.6 + 0.4 * d.t), Color(tint, tint.a * d.t))
