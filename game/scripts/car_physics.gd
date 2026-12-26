class_name CarPhysics
extends RefCounted
## Tek izli (bisiklet) araç modeli. Temel: Marco Monster "Car Physics for Games" ve spacejack/carphysics2d (MIT);
## üstüne tork eğrisi, otomatik vites, eğrisel lastik kuvveti ve çekiş çemberi eklendi.
## Yerel eksen: x ileri, y sağ. Pozitif direksiyon sağa döner.

const G := 9.81
const R := 0.3
const GEARS := [3.6, 2.1, 1.42, 1.04, 0.82]
const PEAK := 5600.0
const LIMIT := 6400.0

var mass := 1200.0
var hp := 100.0
var mu := 0.95
var stop := 1.0
var stiff := 1.0
var rear := false
var base := 2.5
var cda := 0.68

var pos := Vector2.ZERO # dünya x, z
var angle := 0.0 # Godot rotation.y
var vx := 0.0
var vy := 0.0
var yaw := 0.0
var rpm := 900.0
var gear := 0
var steer := 0.0
var ax := 0.0
var ay := 0.0
var shift := 0.0
var slide := 0.0
var final := 4.0

func setup(c: Dictionary, wheelbase := 2.5) -> CarPhysics:
	var m: Dictionary = Data.MODELS[c.model]
	mass = m.kg
	hp = Game.power(c)
	rear = m.drive == "R"
	base = wheelbase
	mu = 0.92 + 0.07 * Game.mod(c, "tires") - (0.14 if "tires" in c.defects else 0.0)
	stop = 1.0 + 0.1 * Game.mod(c, "brakes") - (0.35 if "brakes" in c.defects else 0.0)
	stiff = 1.0 + 0.35 * Game.mod(c, "susp")
	cda = 1.0 if m.kg < 3000 and m.kg > 1700 else (3.2 if m.kg >= 3000 else 0.66)
	if "oil" in c.defects or "gasket" in c.defects:
		hp *= 0.85
	var top := pow(hp * 745.7 * 0.85 / (0.5 * 1.2 * cda), 1.0 / 3.0)
	final = PEAK * TAU / 60.0 * R / (top * GEARS[-1])
	return self

static func curve(r: float) -> float:
	return clampf(1.0 - pow((r - 3900.0) / 5200.0, 2.0), 0.35, 1.0)

func torque(r: float) -> float:
	if r > LIMIT:
		return 0.0
	return hp * 745.7 / (PEAK * TAU / 60.0) / curve(PEAK) * curve(r)

## Hıza göre izin verilen en büyük direksiyon açısı: lastiğin tutabileceğinden fazlasını istemez.
func max_steer() -> float:
	var v := absf(vx)
	return minf(0.6, atan(base * mu * G * 1.05 / maxf(v * v, 1.0)) + 0.045)

func tire(slip: float, load: float, used: float) -> float:
	var left := sqrt(maxf(0.05, 1.0 - used * used))
	return -mu * load * left * sin(1.35 * atan(9.0 * slip))

func step(dt: float, gas: float, brake: float, wheel: float) -> void:
	# Direksiyon elden hızlı, merkeze daha yavaş döner.
	var want := wheel * max_steer()
	steer = move_toward(steer, want, dt * (1.6 if absf(want) > absf(steer) else 2.4) * (0.35 + 0.65 / (1.0 + absf(vx) * 0.05)))
	var back := gear < 0
	if vx < 0.6 and brake > 0.1 and gas < 0.1:
		back = true
	elif gas > 0.1 and vx > -0.6:
		back = false
	if back:
		gear = -1
	elif gear < 0:
		gear = 0
	var ratio: float = 3.4 if back else GEARS[gear]
	var wheel_rpm := absf(vx) / R * 60.0 / TAU * ratio * final
	var pedal := brake if back else gas
	shift = maxf(0.0, shift - dt)
	rpm = lerpf(rpm, clampf(maxf(wheel_rpm, 900.0 + pedal * 1900.0 * float(gear <= 0)), 900.0, LIMIT + 200), minf(1.0, dt * 14.0))
	if not back and shift <= 0.0:
		if gear < 4 and wheel_rpm > lerpf(2600.0, 5900.0, gas):
			gear += 1
			shift = 0.28
		elif gear > 0 and wheel_rpm / GEARS[gear] * GEARS[gear - 1] < lerpf(1900.0, 4600.0, gas):
			gear -= 1
			shift = 0.2
	# Ağırlık aktarımı: gazda arkaya, frende öne.
	var n := mass * G
	var move := clampf(mass * ax * 0.52 / base, -n * 0.35, n * 0.35)
	var nf := n * 0.54 - move
	var nr := n * 0.46 + move
	var drive := 0.0
	if shift <= 0.0:
		drive = torque(maxf(rpm, 1000.0)) * ratio * final * 0.85 / R * pedal
	# Denge kontrolü: arka kayınca gazı kısar.
	drive *= clampf(1.0 - (slide - 0.09) * 7.0, 0.1, 1.0)
	if back:
		drive = -drive if vx > -7.0 else 0.0
	# Çekiş kontrolü ve ABS: lastik kilitlenmez, patinaj sınırda kalır.
	var driven := nr if rear else nf
	drive = clampf(drive, -mu * driven * 0.92, mu * driven * 0.92)
	var hold := (gas if back else brake) * stop
	var stopf := minf(hold * mu * 0.95, mu * 0.98) * n * float(absf(vx) > 0.05)
	var idle := (0.0 if pedal > 0.05 else 0.025 * n * (1.0 - 0.12 * gear)) * float(absf(vx) > 0.3)
	var s := signf(vx)
	var fx := drive - s * (stopf + idle + 0.012 * n * float(absf(vx) > 0.05)) - 0.6 * cda * vx * absf(vx)
	var uf := clampf((absf(drive) * float(not rear) + stopf * 0.6) / (mu * nf), 0.0, 0.95)
	var ur := clampf((absf(drive) * float(rear) + stopf * 0.4) / (mu * nr), 0.0, 0.95)
	var a := base * 0.46
	var b := base * 0.54
	var old := vx
	if vx > 3.0:
		var sf := atan2(vy + a * yaw, vx) - steer
		var sr := atan2(vy - b * yaw, vx)
		var ff := tire(sf, nf, uf)
		var fr := tire(sr, nr, ur)
		ay = (ff * cos(steer) + fr) / mass
		vy += (ay - vx * yaw) * dt
		yaw += (a * ff * cos(steer) - b * fr) / (mass * a * b * 1.15) * dt
		yaw *= 1.0 - 0.6 * dt
		slide = absf(sr)
		vx += (fx / mass - ff * sin(steer) / mass + vy * yaw) * dt
	else:
		# Düşük hızda kayma modeli titrer, tekerlek izini doğrudan takip et.
		vx += fx / mass * dt
		var k := minf(1.0, dt * 12.0)
		yaw = lerpf(yaw, vx * tan(steer) / base, k)
		vy = lerpf(vy, yaw * b, k)
		ay = vx * yaw
		slide = 0.0
	if drive == 0.0 and s != 0.0 and signf(vx) != s:
		vx = 0.0
	ax = lerpf(ax, (vx - old) / dt, minf(1.0, dt * 10.0))
	angle -= yaw * dt
	pos += velocity() * dt

func velocity() -> Vector2:
	return Vector2(cos(angle) * vx + sin(angle) * vy, -sin(angle) * vx + cos(angle) * vy)

func set_velocity(v: Vector2) -> void:
	vx = v.x * cos(angle) - v.y * sin(angle)
	vy = v.x * sin(angle) + v.y * cos(angle)

func kmh() -> float:
	return absf(vx) * 3.6
