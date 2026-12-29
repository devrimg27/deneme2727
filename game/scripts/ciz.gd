class_name Ciz
extends RefCounted
## Yumuşak kenarlı çizgi, yay ve daire. Godot'nun yumuşatılmış çizgisi her seferinde ekran kartında yeni bir ağ yaratır:
## göstergede yüzlercesi içeriden sürüşü yavaşlatıyordu. Buradakiler tek resimden kesilen dörtgenlerdir, hepsi bir kerede basılır.

const SMALL := 40.0 # küçük daire resminin yarıçapı
static var _tex: ImageTexture

## Resim: 0-256 büyük daire, 256-352 küçük daire, 352'den sonra kalınlığa göre çizgi kesitleri (yarım piksel arayla).
static func tex() -> ImageTexture:
	if _tex == null:
		var img := Image.create_empty(512, 256, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 0))
		for q in [[128, 126.0], [304, SMALL]]:
			var r: float = q[1]
			for y in range(maxi(0, 128 - int(r) - 2), mini(256, 128 + int(r) + 2)):
				for x in range(q[0] - int(r) - 1, q[0] + int(r) + 1):
					img.set_pixel(x, y, Color(1, 1, 1, clampf(r + 0.5 - Vector2(x + 0.5 - q[0], y + 0.5 - 128).length(), 0, 1)))
		for i in range(1, 41):
			var w := i * 0.5
			for y in 256:
				var a := clampf(w / 2 + 0.5 - absf((y + 0.5) / 256.0 - 0.5) * (w + 2), 0, 1) * minf(w, 1)
				for x in 3:
					img.set_pixel(353 + i * 3 + x, y, Color(1, 1, 1, a))
		_tex = ImageTexture.create_from_image(img)
	return _tex

static func circle(on: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var big := r > 24
	var k := (r + 0.5) / (126.0 if big else SMALL)
	var h := 128.0 if big else SMALL + 2
	var o := 128.0 if big else 304.0
	on.draw_texture_rect_region(tex(), Rect2(c - Vector2(h, h) * k, Vector2(h, h) * 2 * k), Rect2(o - h, 128 - h, h * 2, h * 2), col)

static func _uv(w: float) -> float:
	return (353 + clampi(roundi(w * 2), 1, 40) * 3 + 1.5) / 512.0

static func line(on: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	if a.is_equal_approx(b):
		return
	var u := _uv(w)
	var n := (b - a).orthogonal().normalized() * (w / 2 + 1)
	on.draw_primitive(PackedVector2Array([a - n, b - n, b + n, a + n]), PackedColorArray([col, col, col, col]), PackedVector2Array([Vector2(u, 0), Vector2(u, 0), Vector2(u, 1), Vector2(u, 1)]), tex())

## Uçları birbirine oturan parçalar: köşelerde boşluk da üst üste binme de olmaz.
static func polyline(on: CanvasItem, p: PackedVector2Array, col: Color, w: float) -> void:
	var n := p.size()
	if n < 2:
		return
	var shut := n > 2 and p[0].is_equal_approx(p[n - 1])
	var u := _uv(w)
	var cols := PackedColorArray([col, col, col, col])
	var uv := PackedVector2Array([Vector2(u, 0), Vector2(u, 0), Vector2(u, 1), Vector2(u, 1)])
	var side := PackedVector2Array()
	for i in n:
		var d1 := (p[i] - p[i - 1]).normalized() if i > 0 else ((p[0] - p[n - 2]).normalized() if shut else (p[1] - p[0]).normalized())
		var d2 := (p[i + 1] - p[i]).normalized() if i < n - 1 else ((p[1] - p[0]).normalized() if shut else d1)
		var m := (d1 + d2).normalized() if d1.dot(d2) > -0.95 else d1
		side.append(m.orthogonal() * (w / 2 + 1) / maxf(0.45, m.dot(d1)))
	for i in n - 1:
		on.draw_primitive(PackedVector2Array([p[i] - side[i], p[i + 1] - side[i + 1], p[i + 1] + side[i + 1], p[i] + side[i]]), cols, uv, tex())

static func arc(on: CanvasItem, c: Vector2, r: float, from: float, to: float, n: int, col: Color, w: float) -> void:
	var u := _uv(w)
	var cols := PackedColorArray([col, col, col, col])
	var uv := PackedVector2Array([Vector2(u, 0), Vector2(u, 0), Vector2(u, 1), Vector2(u, 1)])
	var a := Vector2.from_angle(from)
	var r0 := maxf(0, r - w / 2 - 1)
	var r1 := r + w / 2 + 1
	for i in range(1, n):
		var b := Vector2.from_angle(lerpf(from, to, i / float(n - 1)))
		on.draw_primitive(PackedVector2Array([c + a * r0, c + b * r0, c + b * r1, c + a * r1]), cols, uv, tex())
		a = b

## İçi dolu, dışbükey dörtgen (ya da üçgen).
static func quad(on: CanvasItem, p: PackedVector2Array, col: Color) -> void:
	var cols := PackedColorArray()
	var uv := PackedVector2Array()
	for i in p.size():
		cols.append(col)
		uv.append(Vector2(0.25, 0.5))
	on.draw_primitive(p, cols, uv, tex())
