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

func pedal(i: int) -> Rect2:
	return Rect2(size.x - edge - (2 - i) * 222 + 18, size.y - 340, 204, 310)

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
	return Rect2(size.x - edge - 2 * 222 - 124, size.y - 324, 124, 292)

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
const PEDALS := [preload("res://ui/fren.png"), preload("res://ui/gaz.png")]
const GATE := preload("res://ui/vites.png")
const TOP := preload("res://ui/topuz.png")

func _draw() -> void:
	var f := get_theme_default_font()
	var t := track()
	var c := t.get_center()
	Ciz.circle(self, c + Vector2(0, 8), 160, Color(0, 0, 0, 0.16))
	draw_set_transform(c, turn)
	draw_texture_rect(WHEEL, Rect2(-176, -176, 352, 352), false, Color(1, 1, 1, 0.95))
	draw_set_transform(Vector2.ZERO)
	if gyro:
		draw_string_outline(f, t.position + Vector2(0, -14), "Telefonu direksiyon gibi çevir", HORIZONTAL_ALIGNMENT_CENTER, t.size.x, 28, 8, Color(0, 0, 0, 0.6))
		draw_string(f, t.position + Vector2(0, -14), "Telefonu direksiyon gibi çevir", HORIZONTAL_ALIGNMENT_CENTER, t.size.x, 28, Color.WHITE)
	for i in 2:
		press(self, PEDALS[i], pedal(i), brake if i == 0 else gas)
	# Vites kolu
	var r := lever()
	draw_texture_rect(GATE, r, false)
	for i in 4:
		var y := r.position.y + r.size.y * (0.14 + 0.24 * i)
		var on: bool = SEL[i] == sel
		var col := (Color("ff5a48") if i < 2 else Color("4be07a")) if on else Color(1, 1, 1, 0.45)
		draw_string(f, Vector2(r.position.x + 64, y + 15), SEL[i], HORIZONTAL_ALIGNMENT_CENTER, 48, 46 if on else 34, col)
	var p := Vector2(r.position.x + 38, r.position.y + r.size.y * (0.14 + 0.24 * knob_y))
	Ciz.circle(self, p + Vector2(0, 7), 36, Color(0, 0, 0, 0.4))
	draw_texture_rect(TOP, Rect2(p - Vector2(38, 38), Vector2(76, 76)), false)

## Pedal basıldıkça içeri yatar: üstü uzaklaşır, kararır, gölgesi kısalır. Yanındaki çubuk ne kadar bastığını gösterir.
static func press(on: CanvasItem, tex: Texture2D, r: Rect2, v: float) -> void:
	var w := r.size.x
	var h := w * tex.get_height() / tex.get_width()
	var p := r.position + Vector2(0, (r.size.y - h) / 2)
	var top := 0.07 * v * w
	var drop := 0.09 * v * h
	var quad := PackedVector2Array([p + Vector2(top, drop), p + Vector2(w - top, drop), p + Vector2(w, h), p + Vector2(0, h)])
	var uv := PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)])
	var dark := PackedVector2Array()
	for q in quad:
		dark.append(q + Vector2(0, 14 * (1 - v) + 3))
	on.draw_colored_polygon(dark, Color(0, 0, 0, 0.35), uv, tex)
	on.draw_colored_polygon(quad, Color(1, 1, 1).darkened(0.24 * v), uv, tex)
	var green := tex == PEDALS[1]
	if v > 0.02:
		var x := r.end.x + 2.0 if green else r.position.x - 9.0
		on.draw_rect(Rect2(x, p.y + 12, 7, h - 24), Color(0, 0, 0, 0.5))
		on.draw_rect(Rect2(x, p.y + 12 + (h - 24) * (1 - v), 7, (h - 24) * v), Color("4be07a") if green else Color("ff5a48"))
