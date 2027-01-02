class_name Lamba
extends RefCounted
## Göstergedeki uyarı lambaları: gerçek arabadaki simgeler, elle çizilir. Hem yol göstergesi hem kabin tablosu kullanır.

const RED := Color("ff3b2a")
const AMBER := Color("ffb020")

## Yanan lambalar: [simge, renk, yanıp sönsün mü]. Arıza giderilene kadar sönmez.
static func of(c: Dictionary, p: CarPhysics) -> Array:
	var out := []
	if Game.boils(c):
		out.append(["hararet", RED if p.hot > 0.7 else AMBER, p.hot > 0.7])
	var b := Bakim.of(c)
	if Game.sick(c, "oil") or b.yag <= 8:
		out.append(["yag", RED, b.yag <= 8])
	elif b.yag <= Bakim.LOW:
		out.append(["yag", AMBER, false])
	if p.pulse:
		out.append(["abs", AMBER, false])
	if p.esp and p.slide > 0.12:
		out.append(["esp", AMBER, true])
	if "brakes" in c.defects:
		out.append(["fren", RED, p.braking])
	elif b.fren <= Bakim.LOW:
		out.append(["fren", AMBER, false])
	if "electric" in c.defects or "olu" in c.defects or Game.boils(c) or Game.sick(c, "oil"):
		out.append(["motor", AMBER, p.cut])
	if "gearbox" in c.defects:
		out.append(["vites", AMBER, p.shift > 0.3])
	if p.pull != 0.0:
		out.append(["direksiyon", AMBER, false])
	if "tires" in c.defects or b.teker <= Bakim.LOW:
		out.append(["lastik", AMBER, false])
	return out

static func dim() -> bool:
	return int(Time.get_ticks_msec() / 280) % 2 == 1

## r: simgenin yarı boyu.
static func draw(on: CanvasItem, k: String, at: Vector2, r: float, col: Color) -> void:
	var w := maxf(1.6, r * 0.16)
	var v := func(x: float, y: float) -> Vector2: return at + Vector2(x, y) * r
	var line := func(q: Array, shut := false) -> void:
		var l := PackedVector2Array()
		for i in range(0, q.size(), 2):
			l.append(v.call(q[i], q[i + 1]))
		if shut:
			l.append(l[0])
		Ciz.polyline(on, l, col, w)
	match k:
		"motor":
			line.call([-0.62, -0.35, -0.3, -0.35, -0.12, -0.58, 0.35, -0.58, 0.35, -0.35, 0.55, -0.35, 0.68, -0.1, 0.92, -0.1, 0.92, 0.5, 0.68, 0.5, 0.55, 0.68, -0.25, 0.68, -0.45, 0.42, -0.62, 0.42], true)
			line.call([-0.9, -0.25, -0.9, 0.35])
			line.call([-0.9, 0.05, -0.62, 0.05])
			line.call([-0.15, -0.85, 0.4, -0.85])
			line.call([0.12, -0.85, 0.12, -0.58])
		"yag":
			line.call([-0.6, -0.1, 0.25, -0.1, 0.95, -0.42, 0.35, 0.5, -0.6, 0.5], true)
			line.call([-0.6, 0.0, -0.95, -0.18, -0.95, 0.1, -0.6, 0.3])
			line.call([-0.15, -0.1, -0.15, -0.35])
			line.call([-0.38, -0.35, 0.08, -0.35])
			Ciz.circle(on, v.call(0.98, 0.1), r * 0.12, col)
		"fren":
			Ciz.arc(on, at, r * 0.62, 0, TAU, 28, col, w)
			Ciz.arc(on, at, r * 0.92, -0.8, 0.8, 12, col, w)
			Ciz.arc(on, at, r * 0.92, PI - 0.8, PI + 0.8, 12, col, w)
			line.call([0, -0.34, 0, 0.12])
			Ciz.circle(on, v.call(0, 0.32), w * 0.65, col)
		"abs":
			Ciz.arc(on, at, r * 0.72, 0, TAU, 28, col, w)
			Ciz.arc(on, at, r * 1.0, -0.7, 0.7, 12, col, w)
			Ciz.arc(on, at, r * 1.0, PI - 0.7, PI + 0.7, 12, col, w)
			line.call([-0.5, 0.25, -0.36, -0.25, -0.22, 0.25])
			line.call([-0.44, 0.08, -0.28, 0.08])
			line.call([-0.1, 0.25, -0.1, -0.25, 0.08, -0.2, -0.1, 0, 0.1, 0.12, -0.1, 0.25])
			line.call([0.45, -0.22, 0.24, -0.2, 0.24, -0.02, 0.46, 0.04, 0.44, 0.24, 0.22, 0.24])
		"esp":
			line.call([-0.45, 0.0, -0.32, -0.5, 0.32, -0.5, 0.45, 0.0, 0.5, 0.35, -0.5, 0.35], true)
			line.call([-0.3, 0.5, -0.05, 0.65, -0.35, 0.8, -0.1, 0.95])
			line.call([0.25, 0.5, 0.5, 0.65, 0.2, 0.8, 0.45, 0.95])
		"vites":
			Ciz.arc(on, at, r * 0.6, 0, TAU, 28, col, w)
			for i in 8:
				var a := TAU * i / 8.0
				Ciz.line(on, at + Vector2.from_angle(a) * r * 0.6, at + Vector2.from_angle(a) * r * 0.88, col, w * 1.7)
			line.call([0, -0.32, 0, 0.1])
			Ciz.circle(on, v.call(0, 0.3), w * 0.65, col)
		"hararet":
			line.call([-0.1, -0.85, -0.1, 0.2])
			line.call([-0.1, -0.7, 0.35, -0.7])
			line.call([-0.1, -0.35, 0.35, -0.35])
			Ciz.circle(on, v.call(-0.1, 0.3), r * 0.22, col)
			line.call([-0.95, 0.72, -0.6, 0.58, -0.3, 0.75, 0.0, 0.62, 0.3, 0.75, 0.6, 0.58, 0.95, 0.72])
		"direksiyon":
			Ciz.arc(on, at - Vector2(r * 0.18, 0), r * 0.66, 0, TAU, 28, col, w)
			Ciz.circle(on, at - Vector2(r * 0.18, 0), r * 0.16, col)
			line.call([-0.84, 0.0, 0.48, 0.0])
			line.call([-0.18, 0.0, -0.18, 0.66])
			line.call([0.85, -0.55, 0.85, 0.2])
			Ciz.circle(on, v.call(0.85, 0.5), w * 0.65, col)
		"lastik":
			Ciz.arc(on, at - Vector2(0, r * 0.08), r * 0.66, PI * 0.72, PI * 2.28, 24, col, w)
			line.call([-0.55, 0.4, -0.72, 0.62, 0.72, 0.62, 0.55, 0.4])
			for i in 4:
				line.call([-0.5 + i * 0.33, 0.62, -0.5 + i * 0.33, 0.84])
			line.call([0, -0.42, 0, 0.08])
			Ciz.circle(on, v.call(0, 0.32), w * 0.65, col)
