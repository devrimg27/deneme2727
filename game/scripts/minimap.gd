class_name MiniMap
extends Control
## Köşedeki küçük harita: yollar, sen, garaj, hedefe giden yol.

const R := 120.0
const K := 1.25 # metre başına piksel
var me := Vector3.ZERO
var face := 0.0
var marks := [] # [konum, renk]
var route: Array = []

func _p(w: Vector3) -> Vector2:
	return Vector2(R, R) + Vector2(w.x - me.x, w.z - me.z) * K

func _draw() -> void:
	draw_circle(Vector2(R, R), R, Color("5f7a4a"))
	for row in World.TOWN.size():
		for col in World.TOWN[row].length():
			var k: String = World.TOWN[row][col]
			if k in "tTg":
				continue
			var c := _p(Vector3(col - 6, 0, row - 7) * World.T)
			var h := World.T * K / 2
			if c.distance_to(Vector2(R, R)) > R - h * 0.6:
				continue
			draw_rect(Rect2(c - Vector2(h, h), Vector2(h, h) * 2.04), Color("c9c6bb") if k == "#" else Color("7d7f7c"))
	for i in route.size() - 1:
		var a := _p(route[i])
		var b := _p(route[i + 1])
		if a.distance_to(Vector2(R, R)) < R and b.distance_to(Vector2(R, R)) < R:
			draw_line(a, b, Color("2f6fd0"), 8, true)
	for q in marks:
		var d: Vector2 = (_p(q[0]) - Vector2(R, R)).limit_length(R - 14)
		draw_circle(Vector2(R, R) + d, 12, Color.WHITE)
		draw_circle(Vector2(R, R) + d, 9, q[1])
	var f := Vector2(sin(face), cos(face))
	var o := Vector2(R, R)
	draw_colored_polygon(PackedVector2Array([o + f * 18, o - f * 12 + f.orthogonal() * 12, o - f * 6, o - f * 12 - f.orthogonal() * 12]), Color("c4402c"))
	draw_arc(o, R, 0, TAU, 64, Color("12343b"), 8, true)
