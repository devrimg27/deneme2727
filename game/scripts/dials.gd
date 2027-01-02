class_name Dials
extends Control
## Sürüş göstergeleri: hız ibresi, devir ibresi, vites ve benzin.

var kmh := 0.0
var rpm := 0.0
var gear := "1"
var fuel := 50.0
var top := 200.0
var font: Font
var limit := 0 # yolun hız sınırı, 0: gösterme
var radar := false
var heat := 0.2 # hararet: 0.5 olağan
var bare := false # kabinde yalnız uyarı lambaları
var lamps := [] # yanan uyarı lambaları (Lamba.of)

const FROM := PI * 0.75
const SPAN := PI * 1.5

## Yanan kısmı renkten renge geçen yay.
func _ring(c: Vector2, r: float, w: float, v: float, a: Color, b: Color, n: int) -> void:
	Ciz.arc(self, c, r, FROM, FROM + SPAN, n + 1, Color(1, 1, 1, 0.13), w)
	var k := v * n
	for i in ceili(k):
		Ciz.arc(self, c, r, FROM + SPAN * i / n, FROM + SPAN * minf(i + 1, k) / n, 2, a.lerp(b, float(i) / n), w)
	if v > 0.01:
		Ciz.circle(self, c + Vector2.from_angle(FROM + SPAN * v) * r, w * 0.5 + 2.5, a.lerp(b, v).lightened(0.55))

func _text(p: Vector2, t: String, s: int, col := Color.WHITE) -> void:
	draw_string(font, p - Vector2(100, 0), Dil.c(t), HORIZONTAL_ALIGNMENT_CENTER, 200, s, col)

func _draw() -> void:
	for i in lamps.size():
		var p := Vector2(28 + i * 62, 30 if bare else 402)
		Ciz.circle(self, p, 27, Color(0.05, 0.09, 0.1, 0.88))
		if not lamps[i][2] or Lamba.dim():
			Lamba.draw(self, lamps[i][0], p, 18, lamps[i][1])
	if bare:
		return
	# Tek saat: dışta devir maviden kırmızıya, ortada hız ve vites. Altında depo ile hararet.
	var a := Vector2(138, 138)
	Ciz.circle(self, a, 136, Color("0a0c10"))
	Ciz.arc(self, a, 133, PI * 0.95, PI * 2.05, 40, Color("c9d3dc"), 4)
	Ciz.arc(self, a, 133, PI * 0.05, PI * 0.95, 32, Color("59636e"), 4)
	Ciz.circle(self, a, 127, Color("05070a"))
	var rev := clampf(rpm / 8000.0, 0, 1)
	_ring(a, 117, 12, rev, Color("1e9bff"), Color("ff2f2a"), 32)
	Ciz.arc(self, a, 108, FROM + SPAN * 0.8, FROM + SPAN, 10, Color("ff2f2a"), 3)
	for i in 33:
		var q := Vector2.from_angle(FROM + SPAN * i / 32)
		var big := i % 4 == 0
		Ciz.line(self, a + q * (104 if big else 109), a + q * 122, Color(1, 1, 1, 0.95 if big else 0.35), 3 if big else 2)
		if big:
			_text(a + q * 89 + Vector2(0, 8), str(i / 4), 23, Color(1, 1, 1, 0.9) if i < 26 else Color("ff7a70"))
	Ciz.arc(self, a, 70, 0, TAU, 48, Color(0.35, 0.6, 0.8, 0.25), 2)
	_text(a + Vector2(0, 18), str(roundi(kmh)), 64)
	_text(a + Vector2(0, 42), "km/s", 21, Color(1, 1, 1, 0.65))
	draw_style_box(_gear_box(), Rect2(a + Vector2(-29, 66), Vector2(58, 50)))
	_text(a + Vector2(0, 104), gear, 40)
	var low := fuel < 12
	var p := PackedVector2Array([Vector2(20, 282), Vector2(258, 282), Vector2(276, 300), Vector2(276, 348), Vector2(258, 366), Vector2(20, 366), Vector2(2, 348), Vector2(2, 300), Vector2(20, 282)])
	draw_colored_polygon(p.slice(0, 8), Color(0.02, 0.03, 0.04, 0.88))
	Ciz.polyline(self, p, Color(0.75, 0.82, 0.88, 0.75), 3)
	_pump(Vector2(32, 305), Color("ff5a48") if low and Lamba.dim() else Color.WHITE)
	_bar(Vector2(58, 305), fuel / 100.0, Color("ff4436") if low else Color("29a9ff"))
	_heat(Vector2(30, 343), Color("ff5a48") if heat > 0.8 and Lamba.dim() else Color.WHITE)
	_bar(Vector2(58, 343), heat, Color("ff4436") if heat > 0.8 else (Color("ffb020") if heat > 0.58 else Color("5fd23c")))
	if limit > 0:
		var s := Vector2(338, 196)
		var over := kmh > limit * 1.1
		if over and int(Time.get_ticks_msec() / 250) % 2 == 0:
			Ciz.circle(self, s, 60, Color(1, 0.75, 0.1, 0.9))
		Ciz.circle(self, s, 50, Color("c4161c"))
		Ciz.circle(self, s, 39, Color("f3f3ef"))
		_text(s + Vector2(0, 16), str(limit), 46, Color("c4161c") if over else Color("15181a"))
		if radar:
			draw_rect(Rect2(s.x - 58, s.y - 100, 116, 38), Color("144a9e"))
			_text(s + Vector2(0, -72), "RADAR", 28)

static var box: StyleBoxFlat
static func _gear_box() -> StyleBoxFlat:
	if box == null:
		box = StyleBoxFlat.new()
		box.bg_color = Color("0d1117")
		box.border_color = Color("7e8b98")
		box.set_border_width_all(2)
		box.set_corner_radius_all(9)
	return box

## Eğik dilimli çubuk.
func _bar(o: Vector2, v: float, col: Color) -> void:
	for i in 10:
		var x := o.x + i * 20.0
		var q := PackedVector2Array([Vector2(x + 7, o.y - 11), Vector2(x + 22, o.y - 11), Vector2(x + 15, o.y + 11), Vector2(x, o.y + 11)])
		Ciz.quad(self, q, Color(1, 1, 1, 0.1))
		var k := clampf(v * 10.0 - i, 0, 1)
		if k > 0:
			q[1] = q[0].lerp(q[1], k)
			q[2] = q[3].lerp(q[2], k)
			Ciz.quad(self, q, col)

## Hararet simgesi: termometre.
func _heat(o: Vector2, k: Color) -> void:
	Ciz.line(self, o + Vector2(0, -12), o + Vector2(0, 6), k, 5)
	Ciz.circle(self, o + Vector2(0, 8), 6, k)
	for i in 3:
		Ciz.line(self, o + Vector2(5, -10 + i * 5), o + Vector2(10, -10 + i * 5), k, 2)

## Benzin pompası simgesi.
func _pump(o: Vector2, k: Color) -> void:
	Ciz.line(self, o + Vector2(-5, -11), o + Vector2(-5, 11), k, 14)
	Ciz.line(self, o + Vector2(-9, -6), o + Vector2(-1, -6), Color(0.05, 0.08, 0.1), 6)
	Ciz.polyline(self, PackedVector2Array([o + Vector2(3, 2), o + Vector2(8, 3), o + Vector2(8, 9), o + Vector2(12, 7), o + Vector2(12, -5), o + Vector2(6, -11)]), k, 3)
