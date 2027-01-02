class_name Pad
extends Control
## Sürüş kumandası: solda kaydırmalı direksiyon, sağda pedallar. Aynı anda birden çok parmak okur.

## Kenar boşluğu (kamera deliği).
var edge := 24.0
var steer := 0.0
var gas := 0.0
var brake := 0.0
var fingers := {}
## Etrafa bakış: boş yere basıp kaydırınca -1..1.
var look := Vector2.ZERO
var gyro := false
var flip := false
var tilt := 0.0

## Telefonun sağa sola yatıklığı (radyan). Sıfır her zaman telefonun dümdüz durduğu hâldir; jiroskopun açıldığı andaki duruş sayılmaz. Direksiyon gibi çevirince de, masaya paralel tutup yatırınca da çalışır.
static func lean() -> float:
	var g := Input.get_gravity()
	if g.length() < 1:
		g = Input.get_accelerometer()
	return asin(clampf(g.x / g.length(), -1, 1)) if g.length() >= 1 else 0.0

func track() -> Rect2:
	return Rect2(edge - 8, size.y - 362, 400, 344)

## Pedal takımının resmi UNIT ölçeğinde çizilir; yer, resimdeki noktadan bulunur.
const UNIT := 0.78
func _rig(x: float, y: float) -> Vector2:
	return Vector2(size.x - edge - (632 - x) * UNIT, size.y - 12 - (618 - y) * UNIT)

func pedal(i: int) -> Rect2:
	var at := _rig([78, 430][i], 196)
	return Rect2(at, _rig([400, 632][i], 596) - at)

func _face(i: int) -> Rect2:
	var at := _rig([92, 440][i], [160, 174][i])
	return Rect2(at, _rig([378, 612][i], [410, 494][i]) - at)

## Otomatik vites: P park, R geri, N boş, D ileri.
const SEL := ["P", "R", "N", "D"]
var sel := "D"
var kmh := 0.0
var knob_y := 3.0
## Giderken P ya da R'ye geçirmeye kalkınca bir artar.
var refused := 0
var changed := 0
## Direksiyonun gerçek dönüşü (radyan); tam sonu LOCK.
const LOCK := 1.9
var turn := 0.0

func lever() -> Rect2:
	return Rect2(_rig(0, 0).x - 262, size.y - 312, 256, 296)

func choose(k: String) -> void:
	if k == sel:
		return
	if kmh > 4 and (k in ["P", "R"] or sel == "R" and k == "D"):
		refused += 1
		return
	sel = k
	changed += 1

## Parmağın değdiği yere göre pedal: üst yarısı tam basar, aşağı kaydırdıkça hafifler.
func _press(i: int, at: Vector2) -> float:
	var r := pedal(i)
	return clampf(remap((r.end.y - at.y) / r.size.y, 0.0, 0.5, 0.25, 1.0), 0.25, 1.0)

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			var on := ""
			if lever().grow(12).has_point(e.position):
				on = "vites"
			elif track().grow(50).has_point(e.position):
				on = "simit"
			for i in 2:
				if pedal(i).grow(20).has_point(e.position):
					on = str(i)
					Game.buzz(14)
			fingers[e.index] = {"from": e.position, "at": e.position, "on": on, "a": (e.position - track().get_center()).angle()}
			_lever(e.index)
		else:
			fingers.erase(e.index)
	elif e is InputEventScreenDrag and fingers.has(e.index):
		fingers[e.index].at = e.position
		_lever(e.index)

func _lever(i: int) -> void:
	var k: Dictionary = fingers[i]
	if k.on == "vites":
		var r := lever()
		var want: String = SEL[clampi(int((k.at.y - r.position.y) / r.size.y * 4), 0, 3)]
		if want != k.get("ask", ""):
			k.ask = want
			choose(want)

func _process(dt: float) -> void:
	knob_y = lerpf(knob_y, SEL.find(sel), minf(1, dt * 16)) if absf(knob_y - SEL.find(sel)) > 0.005 else float(SEL.find(sel))
	if not visible:
		fingers.clear()
		steer = 0
		turn = 0
		gas = 0
		brake = 0
		look = Vector2.ZERO
		return
	var s := Input.get_axis("ui_left", "ui_right")
	var g := float(Input.is_action_pressed("ui_up"))
	var b := float(Input.is_action_pressed("ui_down"))
	var c := track().get_center()
	if gyro:
		var v := lean() * (-1.0 if flip else 1.0)
		v = signf(v) * maxf(0.0, absf(v) - 0.025) / 0.55
		tilt = lerpf(tilt, clampf(signf(v) * pow(absf(v), 1.2), -1, 1), minf(1, dt * 14))
		if s == 0:
			s = tilt
	var see := Vector2.ZERO
	var held := false
	for k in fingers.values():
		match k.on:
			"simit":
				held = true
				var q: Vector2 = k.at - c
				if k.from.distance_to(c) < 70:
					# Göbekten tutup yana çekmek de olur.
					turn = clampf(q.x / 190.0, -1, 1) * LOCK
				else:
					if q.length() > 45:
						turn = clampf(turn + wrapf(q.angle() - k.a, -PI, PI), -LOCK, LOCK)
					k.a = q.angle()
			"0", "1":
				# Parmak kalkmadan bir pedaldan ötekine geçilebilir.
				var i := int(k.on)
				if pedal(1 - i).has_point(k.at):
					i = 1 - i
				if i == 1:
					g = maxf(g, _press(1, k.at))
				else:
					b = maxf(b, _press(0, k.at))
			"":
				if k.from.distance_to(k.at) > 26:
					see = ((k.from - k.at) / size.x * 2.6).clamp(-Vector2.ONE, Vector2.ONE)
	if held:
		var v := turn / LOCK
		s = 0.0 if absf(v) < 0.03 else signf(v) * pow(absf(v), 1.25)
	elif s != 0:
		turn = lerpf(turn, s * LOCK, minf(1, dt * 14))
	else:
		# Bırakınca simit kendi kendine toplar.
		turn = move_toward(turn, 0, dt * (2.0 + absf(turn) * 5.0))
		var v := turn / LOCK
		s = signf(v) * pow(absf(v), 1.25)
	# Hızlandıkça direksiyon hassaslaşır: 90'da az çevirmek yeter, park ederken ince ayar kalır.
	steer = s * (1.0 + clampf((kmh - 25.0) / 65.0, 0.0, 1.0) * 1.1 * (1.0 - absf(s)))
	look = look.lerp(see, minf(1, dt * 9))
	gas = move_toward(gas, g, dt * 5)
	brake = move_toward(brake, b, dt * 7)
	# Yol düzken direksiyon takımı yeniden çizilmez.
	var now := [turn, gas, brake, knob_y, sel, gyro, size, edge]
	if now != drawn:
		drawn = now
		queue_redraw()
var drawn := []

const WHEEL := preload("res://ui/direksiyon.png")
const BASE := preload("res://ui/pedal_alt.png")
const SHIFT := preload("res://ui/vites_alt.png")
const KNOB := preload("res://ui/topuz.png")
const PEDALS := [preload("res://ui/fren.png"), preload("res://ui/gaz.png")]
## Vites harflerinin ışığı.
const GLOW := [Color("57b6ff"), Color("ff5a48"), Color("f5b81c"), Color("4be07a")]
## Altlıktaki ışık çizgileri: frenin ve gazınki.
const LED := [[Vector2(70, 521), Vector2(150, 521), Vector2(202, 572)], [Vector2(566, 521), Vector2(480, 521), Vector2(427, 572)]]
static var glass: StyleBoxFlat
static var tile: StyleBoxFlat

## Koyu cam levha: direksiyon takımının, vitesin ve orta düğmelerin altlığı.
static func panel() -> StyleBoxFlat:
	if glass == null:
		glass = StyleBoxFlat.new()
		glass.bg_color = Color(0.035, 0.055, 0.07, 0.72)
		glass.border_color = Color(1, 1, 1, 0.2)
		glass.set_border_width_all(2)
		glass.set_corner_radius_all(30)
		tile = StyleBoxFlat.new()
		tile.set_corner_radius_all(18)
		tile.shadow_size = 16
	return glass

func _draw() -> void:
	var f := get_theme_default_font()
	var t := track()
	var c := t.get_center()
	Ciz.circle(self, c + Vector2(0, 6), 168, Color(0, 0, 0, 0.2))
	draw_set_transform(c, turn)
	draw_texture_rect(WHEEL, Rect2(-188, -184, 376, 360), false)
	draw_set_transform(Vector2.ZERO)
	if gyro:
		draw_string_outline(f, t.position + Vector2(0, -14), Dil.c("Telefonu direksiyon gibi çevir"), HORIZONTAL_ALIGNMENT_CENTER, t.size.x, 28, 8, Color(0, 0, 0, 0.6))
		draw_string(f, t.position + Vector2(0, -14), Dil.c("Telefonu direksiyon gibi çevir"), HORIZONTAL_ALIGNMENT_CENTER, t.size.x, 28, Color.WHITE)
	draw_texture_rect(BASE, Rect2(_rig(0, 334), Vector2(640, 284) * UNIT), false)
	for i in 2:
		var v: float = brake if i == 0 else gas
		if v > 0.02:
			for w in [[20.0, 0.14], [11.0, 0.3], [4.0, 1.0]]:
				for k in 2:
					Ciz.line(self, _rig(LED[i][k].x, LED[i][k].y), _rig(LED[i][k + 1].x, LED[i][k + 1].y), Color([Color("ff3b28"), Color("35ff7e")][i].lightened(0.5 if w[1] == 1.0 else 0.0), float(w[1]) * v), w[0])
		press(self, PEDALS[i], _face(i), v)
		var q := _face(i)
		draw_string_outline(f, q.position + Vector2(0, -9), Dil.c(["FREN", "GAZ"][i]), HORIZONTAL_ALIGNMENT_CENTER, q.size.x, 23, 7, Color(0, 0, 0, 0.6))
		draw_string(f, q.position + Vector2(0, -9), Dil.c(["FREN", "GAZ"][i]), HORIZONTAL_ALIGNMENT_CENTER, q.size.x, 23, Color(1, 1, 1, 0.9))
	# Vites: deri körüklü kol, yanındaki cam levhada P R N D. Seçilenin altında ışıklı taş kayar, topuz da onunla oynar.
	var r := lever()
	var g := Rect2(r.position.x, r.position.y + 6, 68, r.size.y - 12)
	draw_style_box(panel(), g)
	var at := SEL.find(sel)
	tile.bg_color = GLOW[at]
	tile.shadow_color = Color(GLOW[at], 0.45)
	draw_style_box(tile, Rect2(g.position.x + 7, g.position.y + 8 + 68.0 * knob_y, 54, 64))
	for i in 4:
		var near := clampf(1.0 - absf(knob_y - i), 0, 1)
		var fs := 30 + int(12 * near)
		draw_string(f, Vector2(g.position.x, g.position.y + 40 + 68 * i + fs * 0.34), SEL[i], HORIZONTAL_ALIGNMENT_CENTER, g.size.x, fs, Color(1, 1, 1, 0.62).lerp(Color("0b1418"), near))
	var o := Vector2(r.position.x + 72, r.end.y - 194)
	draw_texture_rect(SHIFT, Rect2(o, Vector2(186, 195)), false)
	var k := o + Vector2(57, -59 + (knob_y - 1.5) * 9)
	draw_texture_rect(KNOB, Rect2(k, Vector2(76, 95)), false)
	draw_string(f, k + Vector2(0, 33), sel, HORIZONTAL_ALIGNMENT_CENTER, 76, 32, GLOW[at].lightened(0.25))

## Pedal basıldıkça içeri yatar: üstü uzaklaşır, kararır, gölgesi kısalır. Resim r'nin içine oranı bozulmadan oturur.
static func press(on: CanvasItem, tex: Texture2D, r: Rect2, v: float) -> void:
	var s := tex.get_size() * minf(r.size.x / tex.get_width(), r.size.y / tex.get_height())
	var w := s.x
	var h := s.y
	var p := r.position + (r.size - s) / 2
	var top := 0.06 * v * w
	var drop := 0.11 * v * h
	var quad := PackedVector2Array([p + Vector2(top, drop), p + Vector2(w - top, drop), p + Vector2(w, h), p + Vector2(0, h)])
	var uv := PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)])
	var dark := PackedVector2Array()
	for q in quad:
		dark.append(q + Vector2(0, 12 * (1 - v) + 2))
	on.draw_colored_polygon(dark, Color(0, 0, 0, 0.45), uv, tex)
	on.draw_colored_polygon(quad, Color(1, 1, 1).darkened(0.25 * v), uv, tex)
