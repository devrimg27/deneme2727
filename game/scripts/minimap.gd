class_name MiniMap
extends Control
## Köşedeki küçük harita: yollar, sen, garaj, hedefe giden yol.

const R := 120.0
const K := 1.25 # metre başına piksel
var me := Vector3.ZERO
var face := 0.0
var marks := [] # [konum, renk]
var route: Array = []
var world: World
var bends := []
## Harf -> renk; kır ve park zemin renginde kalır.
const INK := {"#": Color("c9c6bb"), "~": Color("4d86a8"), "s": Color("d8c48e"), "h": Color("49633a"), "f": Color("a99a4e"), "a": Color("7d7f7c"), "b": Color("7d7f7c"), "c": Color("7d7f7c"), "d": Color("7d7f7c"), "O": Color("5f7689"), "V": Color("9a8a78"), "C": Color("8d99a3"), "I": Color("6f7378"), "L": Color("d9a21c"), "p": Color("9b9a94"), "P": Color("b3a894"), "Z": Color("3f8a46"),
	"G": Color("7d7f7c"), "S": Color("7d7f7c"), "W": Color("7d7f7c"), "M": Color("7d7f7c"), "X": Color("7d7f7c"), "H": Color("7d7f7c"), "D": Color("7d7f7c"), "Y": Color("7d7f7c"), "B": Color("7d7f7c"), "F": Color("b3a894")}

func _p(w: Vector3) -> Vector2:
	return Vector2(R, R) + Vector2(w.x - me.x, w.z - me.z) * K

func _draw() -> void:
	draw_circle(Vector2(R, R), R, Color("5f7a4a"))
	var o0 := Vector2i(roundi(me.x / World.T), roundi(me.z / World.T)) + World.ORIGIN
	var h := World.T * K / 2
	for row in range(o0.y - 7, o0.y + 8):
		for col in range(o0.x - 7, o0.x + 8):
			var c := _p(World.new_pos(col, row))
			if c.distance_to(Vector2(R, R)) > R - h * 0.6:
				continue
			var k: String = World.TOWN[row][col] if row >= 0 and row < World.ROWS and col >= 0 and col < World.COLS else ("~" if row >= World.ROWS else "h")
			if k == "=":
				var q := Vector2i(col, row)
				for d in 4:
					var n: Vector2i = q + World.DIRS[d]
					if n.x >= 0 and n.y >= 0 and n.x < World.COLS and n.y < World.ROWS and World.TOWN[n.y][n.x] in "#=":
						bends.append([_p(world.road_mid(q)), _p(world.edge_mid(q, d))] if world else [c, c])
				continue
			if INK.has(k):
				draw_rect(Rect2(c - Vector2(h, h), Vector2(h, h) * 2.04), INK[k])
	for q in bends:
		draw_line(q[0], q[1], Color("e8d9a0"), 14)
		draw_circle(q[0], 7, Color("e8d9a0"))
	bends.clear()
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
