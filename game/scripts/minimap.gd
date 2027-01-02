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
	"G": Color("7d7f7c"), "S": Color("7d7f7c"), "W": Color("7d7f7c"), "M": Color("7d7f7c"), "X": Color("7d7f7c"), "H": Color("8f6f52"), "R": Color("a98a7a"), "D": Color("7d7f7c"), "Y": Color("7d7f7c"), "B": Color("7d7f7c"), "F": Color("b3a894"),
	"K": Color("b3a894"), "Q": Color("3f8a46"), "E": Color("c98f8f"), "A": Color("c9a08f"), "J": Color("8f3b3b"), "U": Color("a3a29a")}

signal tapped
var press := -1

## Haritaya dokununca büyük harita açılır. Öteki parmak gazdayken de çalışsın diye dokunuş doğrudan okunur.
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e is InputEventScreenTouch:
		return
	var on: bool = e.position.distance_to(global_position + Vector2(R, R)) < R + 14
	if e.pressed and on:
		press = e.index
	elif not e.pressed and e.index == press:
		press = -1
		if on:
			tapped.emit()

## Yolda sıradaki dönüş: [kaç metre sonra, yön (-1 sol, 1 sağ, 0 hedef, 2 geri)]
static func turn(r: Array, w: World, dir: Vector3) -> Array:
	var q := r.duplicate()
	while q.size() > 2 and (q[1] - q[0]).dot(q[2] - q[1]) < 0:
		q.remove_at(1)
	if q.size() < 2:
		return [0.0, 0]
	if dir != Vector3.ZERO and q[0].distance_to(q[1]) > 5 and (q[1] - q[0]).normalized().dot(dir) < -0.6:
		return [0.0, 2]
	var d := 0.0
	for i in range(1, q.size() - 1):
		d += q[i].distance_to(q[i - 1])
		var a: Vector3 = (q[i] - q[i - 1]).normalized()
		var b: Vector3 = (q[i + 1] - q[i]).normalized()
		if a.dot(b) < 0.72 and d > 3 and i < q.size() - 2 and not (w and w.chain(w._road_near(q[i]))):
			return [d, 1 if a.x * b.z - a.z * b.x > 0 else -1]
	return [d + q[-1].distance_to(q[-2]), 0]

func _p(w: Vector3) -> Vector2:
	return Vector2(R, R) + Vector2(w.x - me.x, w.z - me.z) * K

## Çizginin yuvarlağın içinde kalan parçası.
func _clip(a: Vector2, b: Vector2, c: Color) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / 6.0))
	for i in n:
		var p := a.lerp(b, i / float(n))
		var q := a.lerp(b, (i + 1) / float(n))
		if p.distance_to(Vector2(R, R)) < R - 4 and q.distance_to(Vector2(R, R)) < R - 4:
			draw_line(p, q, c, 13)

## Şehrin kare kare rengi tek küçük resimdir; yuvarlağın içine o resmin parçası serilir.
const OUT := 9 # haritanın dışında kalan kenar
static var _ground: ImageTexture
var ground := Control.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ground.show_behind_parent = true
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.draw.connect(_lay)
	add_child(ground)

static func _tile(col: int, row: int) -> String:
	if row >= 0 and row < World.ROWS and col >= 0 and col < World.COLS:
		return World.TOWN[row][col]
	return "~" if row >= World.ROWS else ("n" if col >= World.COLS and row > 12 else "h")

func _lay() -> void:
	var n := Vector2i(World.COLS, World.ROWS) + Vector2i.ONE * OUT * 2
	if _ground == null:
		var img := Image.create_empty(n.x, n.y, false, Image.FORMAT_RGB8)
		for y in n.y:
			for x in n.x:
				img.set_pixel(x, y, INK.get(_tile(x - OUT, y - OUT), Color("5f7a4a")))
		_ground = ImageTexture.create_from_image(img)
	var o := World.new_pos(0, 0)
	var at := Vector2(me.x - o.x, me.z - o.z) / World.T + Vector2.ONE * (OUT + 0.5)
	var p := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 48:
		var d := Vector2.from_angle(i * TAU / 48)
		p.append(Vector2(R, R) + d * R)
		uv.append(((at + d * R / K / World.T) / Vector2(n)).clamp(Vector2.ZERO, Vector2.ONE))
	ground.draw_colored_polygon(p, Color.WHITE, uv, _ground)

func _draw() -> void:
	ground.queue_redraw()
	var o0 := Vector2i(roundi(me.x / World.T), roundi(me.z / World.T)) + World.ORIGIN
	var h := World.T * K / 2
	for row in range(o0.y - 7, o0.y + 8):
		for col in range(o0.x - 7, o0.x + 8):
			var c := _p(World.new_pos(col, row))
			if c.distance_to(Vector2(R, R)) > R - h * 0.6:
				continue
			if _tile(col, row) == "=":
				var q := Vector2i(col, row)
				for d in 4:
					var n: Vector2i = q + World.DIRS[d]
					if n.x >= 0 and n.y >= 0 and n.x < World.COLS and n.y < World.ROWS and World.TOWN[n.y][n.x] in "#=":
						bends.append([_p(world.road_mid(q)), _p(world.edge_mid(q, d))] if world else [c, c])
	if me.x > 800:
		for q in [[Dogu.loop(), Color("4a4e52")], [PackedVector2Array([Vector2(897, Dogu.ZB), Vector2(1030, Dogu.ZB)]), Color("e8d9a0")], [Dogu.bridge(), Color("e8d9a0")]]:
			for i in q[0].size() - 1:
				var a := _p(Vector3(q[0][i].x, 0, q[0][i].y))
				var b := _p(Vector3(q[0][i + 1].x, 0, q[0][i + 1].y))
				if a.distance_to(Vector2(R, R)) < R * 2.2 or b.distance_to(Vector2(R, R)) < R * 2.2:
					_clip(a, b, q[1])
	if me.x < -190 or me.x > 560 and me.z < -100:
		var r := Dag.alan(me).road
		for i in range(0, r.size() - 1):
			var a := _p(Vector3(r[i].x, 0, r[i].z))
			var b := _p(Vector3(r[i + 1].x, 0, r[i + 1].z))
			if a.distance_to(Vector2(R, R)) < R * 1.4:
				_clip(a, b, Color("e8d9a0"))
	for q in bends:
		draw_line(q[0], q[1], Color("e8d9a0"), 14)
		Ciz.circle(self, q[0], 7, Color("e8d9a0"))
	bends.clear()
	for i in route.size() - 1:
		var a := _p(route[i])
		var b := _p(route[i + 1])
		if a.distance_to(Vector2(R, R)) < R and b.distance_to(Vector2(R, R)) < R:
			Ciz.line(self, a, b, Color("2f6fd0"), 8)
	for q in marks:
		var d: Vector2 = (_p(q[0]) - Vector2(R, R)).limit_length(R - 14)
		var c := Vector2(R, R) + d
		Ciz.circle(self, c, 17, q[1])
		Ciz.circle(self, c, 14, Color.WHITE)
		Ikon.put(self, q[2], Rect2(c - Vector2(12, 12), Vector2(24, 24)))
	var f := Vector2(sin(face), cos(face))
	var o := Vector2(R, R)
	draw_colored_polygon(PackedVector2Array([o + f * 18, o - f * 12 + f.orthogonal() * 12, o - f * 6, o - f * 12 - f.orthogonal() * 12]), Color("c4402c"))
	Ciz.arc(self, o, R, 0, TAU, 64, Color("12343b"), 8)
	# Büyütme işareti
	var c := Vector2(R * 1.74, R * 0.26)
	Ciz.circle(self, c, 25, Color("12343b"))
	Ciz.arc(self, c + Vector2(-3, -3), 9, 0, TAU, 20, Color("f5b81c"), 4)
	Ciz.line(self, c + Vector2(4, 4), c + Vector2(12, 12), Color("f5b81c"), 5)
	if route.is_empty():
		return
	# Sıradaki dönüş
	var t := turn(route, world, Vector3(f.x, 0, f.y))
	var box := StyleBoxFlat.new()
	box.bg_color = Color("2f6fd0")
	box.set_corner_radius_all(22)
	var b := Rect2(R - 92, R * 2 - 34, 184, 48)
	draw_style_box(box, b)
	var a := b.position + Vector2(34, 24)
	if t[1] == 0:
		Ciz.circle(self, a, 11, Color.WHITE)
		Ciz.circle(self, a, 5, Color("2f6fd0"))
	elif t[1] == 2:
		draw_arc(a + Vector2(0, -2), 9, PI, TAU, 16, Color.WHITE, 5)
		draw_line(a + Vector2(9, -2), a + Vector2(9, 13), Color.WHITE, 5)
		draw_colored_polygon(PackedVector2Array([a + Vector2(-9, 14), a + Vector2(-18, 0), a + Vector2(0, 0)]), Color.WHITE)
	else:
		var s: float = t[1]
		draw_polyline(PackedVector2Array([a + Vector2(-8 * s, 15), a + Vector2(-8 * s, -4), a + Vector2(5 * s, -4)]), Color.WHITE, 6)
		draw_colored_polygon(PackedVector2Array([a + Vector2(18 * s, -4), a + Vector2(4 * s, -15), a + Vector2(4 * s, 7)]), Color.WHITE)
	var say := Dil.c("Geri dön") if t[1] == 2 else "%d m" % (roundi(t[0] / 5) * 5)
	draw_string(preload("res://fonts/Baloo2.ttf"), b.position + Vector2(58, 34), say, HORIZONTAL_ALIGNMENT_LEFT, 120, 28, Color.WHITE)
