class_name Gauge
extends Control
## Arabanın gerçek gösterge tablosu: 3B kabinde direksiyonun arkasındaki ekrana çizilir. Her modelin kendi kadranı var (LOOKS).

const W := 640.0
const H := 240.0
## tip: tek (tek yuvarlak saat), ikili, uclu, serit (yatay cetvel), spor (ortada devir), kamyon, dijital, sinema (boydan ekran).
## yuz kadran, zemin arkası, ink yazı, ibre, isik ekran rengi, halka çerçeve.
const LOOKS := {
	"cekirge": {"tip": "tek", "yuz": "17181a", "zemin": "0c0c0d", "ink": "f2ead2", "ibre": "f4f0e4", "isik": "ffd890", "halka": "d8dadc"},
	"yoruk": {"tip": "uclu", "yuz": "121314", "zemin": "0b0b0c", "ink": "f0e6cc", "ibre": "ff8a2a", "isik": "ffb45a", "halka": "d8dadc"},
	"serce": {"tip": "serit", "yuz": "101214", "zemin": "08090a", "ink": "eef0ea", "ibre": "ff4a2e", "isik": "a8e0b0", "halka": "b9bdc0"},
	"toros": {"tip": "ikili", "yuz": "14171a", "zemin": "0e1012", "ink": "e8ece8", "ibre": "ffffff", "isik": "8fe0a0", "halka": "3a4044"},
	"sahin": {"tip": "ikili", "yuz": "0b0c0d", "zemin": "101113", "ink": "f4f4f0", "ibre": "ff3a22", "isik": "ffa040", "halka": "26292c"},
	"poyraz": {"tip": "uclu", "yuz": "14181c", "zemin": "1a1e22", "ink": "dfeee6", "ibre": "ff5a2e", "isik": "8cf0a0", "halka": "4a5258"},
	"fistik": {"tip": "tek", "yuz": "f1ead8", "zemin": "14181a", "ink": "2a2622", "ibre": "e8501e", "isik": "ffa040", "halka": "f1ead8"},
	"ruzgar": {"tip": "ikili", "yuz": "0a1420", "zemin": "0c1218", "ink": "e6f1fa", "ibre": "ff4a2e", "isik": "8cc8ff", "halka": "aeb6ba"},
	"yayla": {"tip": "ikili", "yuz": "efe6d2", "zemin": "1a1613", "ink": "2c2620", "ibre": "b8301c", "isik": "ffd890", "halka": "c8a878"},
	"karayel": {"tip": "ikili", "yuz": "0c0a09", "zemin": "0d0c0c", "ink": "ffb05a", "ibre": "ff6a1e", "isik": "ff9632", "halka": "7a7e82"},
	"keci": {"tip": "kamyon", "yuz": "101210", "zemin": "191b19", "ink": "eef0dc", "ibre": "ffb020", "isik": "b8e890", "halka": "5a5e58"},
	"bozkir": {"tip": "kamyon", "yuz": "ecebe4", "zemin": "1c1e20", "ink": "22262a", "ibre": "d02818", "isik": "ff9632", "halka": "c0c4c8"},
	"firtina": {"tip": "uclu", "yuz": "0e0c0b", "zemin": "0a0908", "ink": "ffe2b8", "ibre": "ff7a1e", "isik": "ff9a3a", "halka": "c0c4c8"},
	"atmaca": {"tip": "spor", "yuz": "0c0908", "zemin": "0a0807", "ink": "ff9a3a", "ibre": "ff5a1e", "isik": "ff8a28", "halka": "2c2826"},
	"lodos": {"tip": "spor", "yuz": "0b0c0f", "zemin": "0a0b0d", "ink": "f4f6f8", "ibre": "ff2a22", "isik": "ff4a40", "halka": "c02018"},
	"kafile": {"tip": "ikili", "yuz": "10161c", "zemin": "14181c", "ink": "dcecf8", "ibre": "ff6a2e", "isik": "80c0ff", "halka": "59626a"},
	"minibus": {"tip": "kamyon", "yuz": "0e1012", "zemin": "15181a", "ink": "f0f2f0", "ibre": "ff4a2e", "isik": "ff5a48", "halka": "3c4246"},
	"doruk": {"tip": "uclu", "yuz": "0c1014", "zemin": "0b0d10", "ink": "e8f4ff", "ibre": "ffffff", "isik": "a0d4ff", "halka": "d8dadc"},
	"kervan": {"tip": "kamyon", "yuz": "0f1112", "zemin": "1a1c1d", "ink": "e6e8e0", "ibre": "ff8a20", "isik": "90e8a0", "halka": "484e50"},
	"akbaba": {"tip": "spor", "yuz": "f0efe8", "zemin": "0b0c0d", "ink": "181a1c", "ibre": "e01c14", "isik": "ffd23a", "halka": "26282a"},
	"makam": {"tip": "sinema", "yuz": "0a0e14", "zemin": "070a0e", "ink": "f0ece4", "ibre": "e8b06a", "isik": "e8b06a", "halka": "b08a58"},
	"kasirga": {"tip": "spor", "yuz": "f2c21e", "zemin": "0b0b0c", "ink": "141414", "ibre": "c8140e", "isik": "ff4a40", "halka": "c8ccd0"},
	"yaban": {"tip": "ikili", "yuz": "0e0f0e", "zemin": "151614", "ink": "f0ecd8", "ibre": "ff8a1a", "isik": "ffb860", "halka": "8a8c88"},
	"kartalkaya": {"tip": "sinema", "yuz": "0a0b0d", "zemin": "060708", "ink": "f6f2ea", "ibre": "ffffff", "isik": "e8c890", "halka": "c0a878"},
	"zirve": {"tip": "sinema", "yuz": "0b0e0c", "zemin": "070908", "ink": "f0f4ec", "ibre": "ff7a1e", "isik": "ff9a3a", "halka": "5a6450"},
	"yirtici": {"tip": "sinema", "yuz": "0c0d0f", "zemin": "08090b", "ink": "f2f4f6", "ibre": "ff7a1e", "isik": "ff8a2a", "halka": "ff7a1e"},
	"simsek": {"tip": "dijital", "yuz": "06080c", "zemin": "05070a", "ink": "f0faff", "ibre": "ff2a3c", "isik": "38e0ff", "halka": "38e0ff"},
}
var font: Font
## Kadran iki kattır: sabit yüz (yalnız bir lamba yanınca, kontak dönünce yeniden çizilir) ve üstünde ibreler, sayılar.
var live := Control.new()
var ci: CanvasItem
var mov := false
var face := []
var look: Dictionary = LOOKS.poyraz
var d := {"kmh": 0.0, "rpm": 0.0, "gear": "P", "fuel": 50.0, "heat": 0.5, "km": 0, "trip": 0.0, "top": 200.0, "on": false, "sig": 0, "blink": false, "beam": false, "hand": false, "lamps": [], "dark": 0.0}

func _ready() -> void:
	live.size = size
	live.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live.draw.connect(_paint.bind(live, true))
	add_child(live)

func _draw() -> void:
	_paint(self, false)

## Yeni değerler geldi: ibreler hep, sabit yüz yalnız değiştiyse çizilir.
func fresh() -> void:
	var key := [look, d.on, d.sig if d.blink else 0, d.beam, d.hand, d.top, d.fuel < 12, d.heat > 0.8]
	for q in d.lamps:
		key.append([q[0], q[1], q[2] and Lamba.dim()])
	if key != face:
		face = key
		queue_redraw()
	live.queue_redraw()

## Kadranı o arabaya göre seçer, çizildiği ekranı direksiyonun arkasına koyar.
func screen(car: Car, view: SubViewport) -> MeshInstance3D:
	var id: String = car.get_meta("model")
	look = LOOKS.get(id, LOOKS.poyraz)
	view.transparent_bg = look.tip == "tek" # yuvarlak saatin çevresi boş kalır
	var at := car.dash_at()
	var panel := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.44, 0.165) * at[2]
	panel.mesh = mesh
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_texture = view.get_texture()
	mt.albedo_color = Color(0.9, 0.9, 0.9)
	if view.transparent_bg:
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	panel.material_override = mt
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.visibility_range_end = 4.0
	panel.transform = Transform3D(Basis.IDENTITY, at[0]).looking_at(at[0] + at[1])
	car.chassis.add_child(panel)
	return panel

func _c(k: String) -> Color:
	return Color(String(look[k]))

func _t(p: Vector2, s: String, size_: int, col := Color.WHITE) -> void:
	ci.draw_string(font, p - Vector2(100, 0), Dil.c(s), HORIZONTAL_ALIGNMENT_CENTER, 200, size_, col)

## Yuvarlak kadran: n büyük çizgi, her birinin yanında sayı.
func _dial(c: Vector2, r: float, v: float, n: int, step: int, red: float) -> void:
	if mov:
		_needle(c, r - 16, PI * 0.75 + PI * 1.5 * clampf(v, 0, 1.03), 6)
		return
	var ink := _c("ink")
	Ciz.circle(ci, c, r, _c("yuz"))
	Ciz.arc(ci, c, r, 0, TAU, 56, _c("halka"), 4)
	if red < 1:
		Ciz.arc(ci, c, r - 8, PI * 0.75 + PI * 1.5 * red, PI * 2.25, 20, Color("e23a2a"), 6)
	for i in n * 2 + 1:
		var a := PI * 0.75 + PI * 1.5 * i / (n * 2.0)
		var k := Vector2.from_angle(a)
		Ciz.line(ci, c + k * (r - 5), c + k * (r - (17 if i % 2 == 0 else 11)), ink, 3.0 if i % 2 == 0 else 1.6)
		if i % 2 == 0:
			_t(c + k * (r - 31) + Vector2(0, 7), str(i / 2 * step), 19 if r > 90 else 16, ink)

func _needle(c: Vector2, r: float, a: float, w: float) -> void:
	var q := Vector2.from_angle(a)
	Ciz.line(ci, c - q * r * 0.15, c + q * r, _c("ibre"), w)
	Ciz.circle(ci, c, w * 2.1, Color("20272b"))
	Ciz.circle(ci, c, w * 1.1, Color("59636a"))

## Küçük saat: yarım yay üstünde ibre (benzin, hararet).
func _mini(c: Vector2, r: float, v: float, a: String, b: String, bad: bool, ring := true) -> void:
	if mov:
		_needle(c, r - 12, PI * 1.15 + PI * 0.7 * clampf(v, 0, 1), 4)
		return
	var ink := _c("ink")
	if ring:
		Ciz.circle(ci, c, r, _c("yuz"))
		Ciz.arc(ci, c, r, 0, TAU, 40, _c("halka"), 3)
	for i in 5:
		var k := Vector2.from_angle(PI * 1.15 + PI * 0.7 * i / 4.0)
		Ciz.line(ci, c + k * (r - 5), c + k * (r - 13), ink, 2.5)
	var col := Color("ff4a30") if bad else ink
	_t(c + Vector2(-r * 0.5, r * 0.45), a, 17, col)
	_t(c + Vector2(r * 0.5, r * 0.45), b, 17, col)

func _bar(p: Vector2, w: float, v: float, a: String, b: String, bad: bool) -> void:
	if mov:
		ci.draw_rect(Rect2(p, Vector2(w * clampf(v, 0.02, 1), 9)), Color("ff5a3c") if bad else _c("isik"))
		return
	ci.draw_rect(Rect2(p, Vector2(w, 9)), Color(_c("isik"), 0.18))
	_t(p + Vector2(-13, 12), a, 18, _c("isik"))
	_t(p + Vector2(w + 13, 12), b, 18, _c("isik"))

## Küçük ekran: vites ve toplam yol; kontak kapalıyken KONTAK.
func _lcd(r: Rect2, speed: bool) -> void:
	if not mov:
		ci.draw_rect(r, Color(_c("isik"), 0.1).blend(Color(0, 0, 0, 0.55)))
		ci.draw_rect(r, Color(_c("isik"), 0.35), false, 2)
		return
	var x := r.get_center().x
	var k := r.size.y / 104.0
	if not d.on:
		_t(Vector2(x, r.position.y + 54 * k), "KONTAK", roundi(minf(32 * k, r.size.x / 5.0)), Color("f5b81c"))
	elif speed:
		_t(Vector2(x - r.size.x * 0.2, r.position.y + 54 * k), str(roundi(d.kmh)), roundi(56 * k), _c("isik"))
		_t(Vector2(x + r.size.x * 0.3, r.position.y + 52 * k), d.gear, roundi(44 * k), Color.WHITE)
	else:
		_t(Vector2(x, r.position.y + 58 * k), d.gear, roundi(58 * k), _c("isik"))
	_t(Vector2(x, r.position.y + 92 * k), "%d km" % int(d.km), roundi(minf(21 * maxf(k, 0.75), r.size.x / 5.0)), Color(_c("isik"), 0.85))

func _signals(at: Vector2, gap: float) -> void:
	if mov:
		return
	for k in [-1, 1]:
		var lit: bool = d.blink and (d.sig == k or d.sig == 2)
		var c := at + Vector2(gap * k, 0)
		var col := Color("3dff6a") if lit else Color(0.3, 0.42, 0.34, 0.4)
		Ciz.quad(ci, PackedVector2Array([c + Vector2(19 * k, 0), c + Vector2(0, -15), c + Vector2(0, 15)]), col)
		Ciz.quad(ci, PackedVector2Array([c + Vector2(-15 * k, -6), c + Vector2(0, -6), c + Vector2(0, 6), c + Vector2(-15 * k, 6)]), col)
	if d.beam:
		Ciz.arc(ci, at + Vector2(-4, 0), 11, PI * 0.5, PI * 1.5, 12, Color("52a8ff"), 4)
		for i in 3:
			Ciz.line(ci, at + Vector2(2, -8 + i * 8), at + Vector2(14, -8 + i * 8), Color("52a8ff"), 3)

## Uyarı lambaları. Kontakta motor çalışmadan hepsi yanar, gerçek arabadaki gibi.
func _lamps(at: Vector2, gap: float, r: float) -> void:
	if mov:
		return
	var all := ["motor", "yag", "fren", "vites", "hararet", "direksiyon", "lastik"]
	var lit := {}
	var off := Color(0.5, 0.56, 0.6, 0.16)
	for q in d.lamps:
		if not q[2] or Lamba.dim():
			lit[q[0]] = q[1]
	for i in all.size():
		var k: String = all[i]
		var c := at + Vector2((i - 3.5) * gap, 0)
		if not d.on:
			Lamba.draw(ci, k, c, r, Lamba.RED if k in ["yag", "fren", "hararet"] else Lamba.AMBER)
		else:
			Lamba.draw(ci, k, c, r, lit.get(k, off))
	var h := at + Vector2(3.5 * gap, 0)
	Ciz.arc(ci, h, r * 0.86, 0, TAU, 20, Lamba.RED if d.hand else off, 2)
	_t(h + Vector2(0, r * 0.57), "P", roundi(r * 1.5), Lamba.RED if d.hand else off)

func _speed(c: Vector2, r: float) -> void:
	var top: float = d.top
	var n := 5 if top > 160 else 4
	_dial(c, r, d.kmh / top, n, roundi(top / n), 2)
	if not mov:
		_t(c + Vector2(0, r * 0.58), "km/s", 17, Color(_c("ink"), 0.7))

func _revs(c: Vector2, r: float) -> void:
	_dial(c, r, d.rpm / 8000.0, 8, 1, 0.8)
	if not mov:
		_t(c + Vector2(0, r * 0.58), "x1000", 17, Color(_c("ink"), 0.7))

func _paint(on: CanvasItem, moving: bool) -> void:
	ci = on
	mov = moving
	var x := W / 2
	var fuel: float = d.fuel / 100.0
	var low: bool = d.fuel < 12
	var hot: bool = d.heat > 0.8
	if look.tip != "tek" and not mov:
		ci.draw_rect(Rect2(0, 0, W, H), _c("zemin"))
	match look.tip:
		"tek":
			var c := Vector2(x, H / 2)
			_speed(c, 113)
			_lcd(Rect2(x - 40, 128, 80, 46), false)
			for k in [[-1, fuel, low, "E"], [1, d.heat, hot, "H"]]: # iki yanda ince benzin ve ısı çizgisi
				if not mov:
					Ciz.line(ci, c + Vector2(50 * k[0], 34), c + Vector2(50 * k[0], -14), Color(_c("ink"), 0.25), 6)
					continue
				Ciz.line(ci, c + Vector2(50 * k[0], 34), c + Vector2(50 * k[0], 34 - 48 * clampf(k[1], 0.04, 1)), Color("ff4a30") if k[2] else _c("ibre"), 6)
			_signals(c + Vector2(0, -40), 26)
			_lamps(Vector2(x, 196), 14.5, 6.6)
		"ikili":
			_speed(Vector2(116, 122), 108)
			_revs(Vector2(W - 116, 122), 108)
			_signals(Vector2(x, 28), 62)
			_lcd(Rect2(x - 84, 46, 168, 104), true)
			_bar(Vector2(x - 75, 165), 150, fuel, "E", "F", low)
			_bar(Vector2(x - 75, 187), 150, d.heat, "C", "H", hot)
			_lamps(Vector2(x, 221), 25, 10.5)
		"uclu":
			_mini(Vector2(92, 104), 82, fuel, "E", "F", low)
			_speed(Vector2(x, 112), 108)
			_revs(Vector2(W - 92, 104), 86)
			_lcd(Rect2(x - 34, 130, 68, 44), false)
			_mini(Vector2(92, 128), 44, d.heat, "C", "H", hot, false)
			_signals(Vector2(x, 72), 34)
			_lamps(Vector2(128, 222), 29, 11)
		"serit": # yatay hız cetveli
			var r := Rect2(24, 20, 410, 96)
			var top: float = d.top
			if not mov:
				ci.draw_rect(r, _c("yuz"))
				ci.draw_rect(r, _c("halka"), false, 4)
			for i in 0 if mov else 21:
				var p := r.position.x + 22 + (r.size.x - 44) * i / 20.0
				Ciz.line(ci, Vector2(p, 74), Vector2(p, 92 if i % 4 == 0 else 84), _c("ink"), 3 if i % 4 == 0 else 1.6)
				if i % 4 == 0:
					_t(Vector2(p, 60), str(roundi(top * i / 20.0)), 24, _c("ink"))
			var v := r.position.x + 22 + (r.size.x - 44) * clampf(d.kmh / top, 0, 1.03)
			if mov:
				Ciz.line(ci, Vector2(v, 30), Vector2(v, 106), _c("ibre"), 6)
			_revs(Vector2(538, 118), 92)
			_mini(Vector2(76, 172), 46, fuel, "E", "F", low)
			_mini(Vector2(184, 172), 46, d.heat, "C", "H", hot)
			_lcd(Rect2(284, 126, 106, 70), true)
			_signals(Vector2(337, 160), 80)
			_lamps(Vector2(338, 218), 23, 9.5)
		"spor": # devir ortada, hız sayıyla
			_revs(Vector2(x, 118), 114)
			_lcd(Rect2(x - 44, 124, 88, 58), true)
			_speed(Vector2(106, 106), 88)
			_mini(Vector2(W - 142, 82), 60, fuel, "E", "F", low)
			_mini(Vector2(W - 52, 130), 48, d.heat, "C", "H", hot)
			_signals(Vector2(x, 78), 30)
			_lamps(Vector2(106, 218), 24, 9.5)
			if mov:
				_t(Vector2(W - 130, 206), "TURBO" if d.rpm > 3200 and d.on else "%d km" % int(d.km), 24, _c("isik"))
		"kamyon":
			_speed(Vector2(150, 118), 104)
			_revs(Vector2(W - 150, 118), 104)
			_mini(Vector2(x, 58), 50, fuel, "E", "F", low)
			_lcd(Rect2(x - 58, 114, 116, 66), true)
			_bar(Vector2(x - 40, 188), 80, d.heat, "C", "H", hot)
			_signals(Vector2(x, 24), 282)
			_lamps(Vector2(x, 222), 25, 10)
		_: # sayısal: dijital (yatay devir çubuğu) ve sinema (iki halka, ortada yol)
			var glow := _c("isik")
			if look.tip == "dijital":
				for i in 32 if mov else 0:
					var on_: bool = d.on and i < d.rpm / 8000.0 * 32
					var h := 18.0 + i * 0.9
					ci.draw_rect(Rect2(38 + i * 17.7, 58 - h, 13, h), (Color("ff2a3c") if i > 25 else glow) if on_ else Color(glow, 0.13))
				if mov:
					_t(Vector2(x, 158), str(roundi(d.kmh)) if d.on else "KONTAK", 104 if d.on else 46, _c("ink"))
					_t(Vector2(130, 140), d.gear, 74, glow)
					_t(Vector2(W - 120, 116), "%d km" % int(d.km), 24, _c("ink"))
				else:
					_t(Vector2(x, 188), "km/s", 22, Color(glow, 0.8))
				_bar(Vector2(W - 180, 132), 120, fuel, "E", "F", low)
				_bar(Vector2(W - 180, 156), 120, d.heat, "C", "H", hot)
				_signals(Vector2(x, 90), 120)
			else:
				for q in [[118.0, d.kmh / d.top, str(roundi(d.kmh)), "km/s"], [W - 118.0, d.rpm / 8000.0, "%.1f" % (d.rpm / 1000.0), "x1000"]]:
					var c := Vector2(q[0], 112)
					if mov:
						Ciz.arc(ci, c, 94, PI * 0.75, PI * 0.75 + PI * 1.5 * clampf(q[1], 0.004, 1), 32, _c("ibre"), 14)
						_t(c + Vector2(0, 16), q[2] if d.on else "-", 56, _c("ink"))
						continue
					Ciz.arc(ci, c, 94, PI * 0.75, PI * 2.25, 48, Color(glow, 0.18), 14)
					for i in 11:
						var k := Vector2.from_angle(PI * 0.75 + PI * 0.15 * i)
						Ciz.line(ci, c + k * 80, c + k * 72, Color(_c("ink"), 0.6), 2.5)
					_t(c + Vector2(0, 44), q[3], 19, Color(_c("ink"), 0.65))
				# ortada kayan yol
				var s := fmod(Time.get_ticks_msec() / 1000.0 * d.kmh * 0.03, 1.0)
				if not mov:
					Ciz.quad(ci, PackedVector2Array([Vector2(x - 20, 62), Vector2(x + 20, 62), Vector2(x + 78, 150), Vector2(x - 78, 150)]), Color(glow, 0.14))
				for i in 4 if mov else 0:
					var f := pow((i + s) / 4.0, 2.0)
					ci.draw_rect(Rect2(x - 1 - f * 3, 62 + f * 80, 2 + f * 6, 3 + f * 12), Color(_c("ink"), 0.8))
				if mov:
					_t(Vector2(x, 128), d.gear if d.on else "KONTAK", 50 if d.on else 28, Color.WHITE)
					_t(Vector2(x, 172), "%d km" % int(d.km), 21, _c("ink"))
				_bar(Vector2(x - 60, 182), 120, fuel, "E", "F", low)
				_bar(Vector2(68, 206), 100, d.heat, "C", "H", hot)
				_signals(Vector2(x, 34), 62)
			_lamps(Vector2(x, 220), 25, 10.5)
	if mov and d.dark > 0:
		if look.tip == "tek":
			Ciz.circle(ci, Vector2(x, H / 2), 114, Color(0, 0, 0, d.dark))
		else:
			ci.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, d.dark))
