class_name Gauge
extends Control
## Arabanın gerçek gösterge tablosu: 3B kabinde direksiyonun arkasındaki ekrana çizilir.

const W := 640.0
const H := 240.0
var font: Font
var d := {"kmh": 0.0, "rpm": 0.0, "gear": "P", "fuel": 50.0, "heat": 0.5, "km": 0, "trip": 0.0, "top": 200.0, "on": false, "sig": 0, "blink": false, "beam": false, "hand": false, "lamps": [], "dark": 0.0}

func _dial(c: Vector2, r: float, v: float, n: int, step: int, red: float) -> void:
	draw_circle(c, r, Color("0b0f12"))
	draw_arc(c, r, 0, TAU, 56, Color("aeb6ba"), 3.5, true)
	if red < 1:
		draw_arc(c, r - 8, PI * 0.75 + PI * 1.5 * red, PI * 2.25, 20, Color("e23a2a"), 6, true)
	for i in n * 2 + 1:
		var a := PI * 0.75 + PI * 1.5 * i / (n * 2.0)
		var k := Vector2.from_angle(a)
		draw_line(c + k * (r - 5), c + k * (r - (17 if i % 2 == 0 else 11)), Color.WHITE, 3.0 if i % 2 == 0 else 1.6, true)
		if i % 2 == 0:
			_t(c + k * (r - 31) + Vector2(0, 7), str(i / 2 * step), 19)
	var q := Vector2.from_angle(PI * 0.75 + PI * 1.5 * clampf(v, 0, 1.03))
	draw_line(c - q * 14, c + q * (r - 16), Color("ff4a2e"), 6, true)
	draw_circle(c, 13, Color("20272b"))
	draw_circle(c, 7, Color("59636a"))

func _t(p: Vector2, s: String, size_: int, col := Color.WHITE) -> void:
	draw_string(font, p - Vector2(100, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 200, size_, col)

func _bar(p: Vector2, v: float, a: String, b: String, bad: bool) -> void:
	draw_rect(Rect2(p, Vector2(150, 9)), Color("2a3338"))
	draw_rect(Rect2(p, Vector2(150 * clampf(v, 0.02, 1), 9)), Color("ff5a3c") if bad else Color("cfe6ee"))
	_t(p + Vector2(-13, 12), a, 18)
	_t(p + Vector2(163, 12), b, 18)

func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), Color("12171a"))
	var on: bool = d.on
	var top: float = d.top
	_dial(Vector2(116, 122), 108, d.kmh / top, 5 if top > 160 else 4, roundi(top / (5 if top > 160 else 4)), 2)
	_dial(Vector2(W - 116, 122), 108, d.rpm / 8000.0, 8, 1, 0.8)
	_t(Vector2(116, 184), "km/s", 17, Color("9fb0b8"))
	_t(Vector2(W - 116, 184), "x1000", 17, Color("9fb0b8"))
	var x := W / 2
	draw_rect(Rect2(x - 84, 46, 168, 104), Color("0c1a22"))
	if on:
		_t(Vector2(x - 34, 98), str(roundi(d.kmh)), 58)
		_t(Vector2(x + 50, 95), d.gear, 46, Color("f5b81c"))
	else:
		_t(Vector2(x, 98), "KONTAK", 32, Color("f5b81c"))
	_t(Vector2(x, 137), "%s km" % str(int(d.km)), 21, Color("b8ccd6"))
	_bar(Vector2(x - 75, 165), d.fuel / 100.0, "E", "F", d.fuel < 12)
	_bar(Vector2(x - 75, 187), d.heat, "C", "H", d.heat > 0.8)
	for k in [-1, 1]:
		var lit: bool = d.blink and (d.sig == k or d.sig == 2)
		var c := Vector2(x + 62 * k, 28)
		draw_colored_polygon(PackedVector2Array([c + Vector2(19 * k, 0), c + Vector2(0, -15), c + Vector2(0, -6), c + Vector2(-15 * k, -6), c + Vector2(-15 * k, 6), c + Vector2(0, 6), c + Vector2(0, 15)]), Color("3dff6a") if lit else Color("1d2a22"))
	if d.beam:
		draw_arc(Vector2(x - 4, 28), 11, PI * 0.5, PI * 1.5, 12, Color("52a8ff"), 4, true)
		for i in 3:
			draw_line(Vector2(x + 2, 20 + i * 8), Vector2(x + 14, 20 + i * 8), Color("52a8ff"), 3, true)
	# Kontakta motor çalışmadan bütün lambalar yanar, gerçek arabadaki gibi.
	var all := ["motor", "yag", "fren", "vites", "hararet", "direksiyon", "lastik"]
	var lit := {}
	for q in d.lamps:
		if not q[2] or Lamba.dim():
			lit[q[0]] = q[1]
	for i in all.size():
		var k: String = all[i]
		var c := Vector2(x - 87 + i * 25, 221)
		if not on:
			Lamba.draw(self, k, c, 10.5, Lamba.RED if k in ["yag", "fren", "hararet"] else Lamba.AMBER)
		else:
			Lamba.draw(self, k, c, 10.5, lit.get(k, Color("222b30")))
	draw_arc(Vector2(x + 90, 221), 9, 0, TAU, 20, Lamba.RED if d.hand else Color("222b30"), 2, true)
	_t(Vector2(x + 90, 227), "P", 16, Lamba.RED if d.hand else Color("222b30"))
	if d.dark > 0:
		draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, d.dark))
