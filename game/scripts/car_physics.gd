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
## Çim ve toprak: soft 0..1 kaç tekerin yumuşak zeminde olduğu, edge sağ (+) ya da sol (-) yanın daha çok battığı.
## dry: asfalttaki tutuş, lug: arazi lastiği ve yüksek araba çimde daha az zorlanır.
var soft := 0.0
var edge := 0.0
var dry := 0.95
var lug := 0.0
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
## Vites kolu: 1 ileri, -1 geri, 2 boşta; 0 iken frene basılı tutunca kendiliğinden geri gider.
var sel := 0
var steer := 0.0
var ax := 0.0
var ay := 0.0
var shift := 0.0
var slide := 0.0
var final := 4.0
## Motor çalışıyor mu, el freni çekili mi; brakes: balata bitikse tekerlek kilitlenebilir.
var on := true
var hand := false
## Yarışta vitesi oyuncu atar.
var manual := false
var worn := false
var tired := false # amortisör bitik: gövde sallanır durur
## Arızalar. cap: şanzımanın geçebildiği son vites (4: sağlam), pull: direksiyonun çektiği yan ve ağırlığı,
## leaky: conta yanık, hot: hararet 0..1, sparks: beyin arızası motoru tekletir, cut: şu an tekliyor.
var cap := 4
var pull := 0.0
var bias := 0.0
var leaky := false
var hot := 0.0
var sparks := false
var cut := false
var braking := false
## Kaza sersemliği: bu süre boyunca araba sürücüyü dinlemez, savrulup kayar.
var daze := 0.0
## Sokakta kalkışı biraz canlandırır; yarış ve ölçümler gerçek değerle yapılır.
var push := 1.0
var clock := 0.0
var grind := 0 # vitesin geçmeyip hırladığı sayısı
var _grind_at := -9.0
## Lastiklerin zorlanması 0..1 (ön, arka): teker izi ve cıyaklama buna bakar.
var scrub_f := 0.0
var scrub_r := 0.0

func setup(c: Dictionary, wheelbase := 2.5) -> CarPhysics:
	var m: Dictionary = Data.MODELS[c.model]
	mass = m.kg
	hp = Game.power(c)
	rear = m.drive == "R"
	base = wheelbase
	mu = 0.92 + 0.07 * Game.mod(c, "tires") - (0.14 if "tires" in c.defects else 0.0)
	dry = mu
	lug = (0.6 if c.get("tread", "stok") == "arazi" else 0.0) + (0.2 if c.get("ride", "stok") == "yuksek" else 0.0)
	stop = 1.0 + 0.1 * Game.mod(c, "brakes") - (0.55 if "brakes" in c.defects else 0.0)
	tired = "chassis" in c.defects or "heavy" in c.defects
	worn = "tires" in c.defects or "brakes" in c.defects
	stiff = 1.0 + 0.35 * Game.mod(c, "susp") + Game.ride_stiff(c)
	cda = 1.0 if m.kg < 3000 and m.kg > 1700 else (3.2 if m.kg >= 3000 else 0.66)
	var id := int(c.get("id", 0))
	var side := 1.0 if id % 2 == 0 else -1.0
	# Şanzıman vuruyorsa kimi arabada 2'den, kiminde 3'ten yukarı geçmez.
	cap = 1 + id / 2 % 2 if "gearbox" in c.defects else 4
	pull = side * ((0.07 if "tires" in c.defects else 0.0) + (0.06 if "chassis" in c.defects else 0.0) + (0.04 if "heavy" in c.defects else 0.0))
	bias = side * 0.2 if "brakes" in c.defects else 0.0
	leaky = Game.boils(c)
	sparks = "electric" in c.defects
	if Game.sick(c, "oil") or Game.sick(c, "gasket"):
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

## Geçmeyen vites: hırlar, araba silkelenir.
func no_gear() -> void:
	_grind_at = clock
	grind += 1
	shift = 0.55

func step(dt: float, gas: float, brake: float, wheel: float) -> void:
	# Direksiyon elden hızlı, merkeze daha yavaş döner.
	clock += dt
	mu = dry * (1.0 - soft * lerpf(0.36, 0.12, lug))
	braking = brake > 0.3 and vx > 2.0
	if daze > 0.0:
		_spin(dt)
		return
	# Kabak lastik ve eğri şase hep bir yana çeker; balata bitikse frende de savurur.
	var drag := (edge * 0.12 * (1.0 - lug) + pull * (1.0 + 0.45 * sin(clock * 0.8)) + bias * brake * float(gear >= 0)) * clampf((vx - 2.0) / 9.0, 0, 1)
	var want := clampf(wheel + drag, -1.0, 1.0) * max_steer()
	steer = move_toward(steer, want, dt * (1.6 if absf(want) > absf(steer) else 2.4) * (0.35 + 0.65 / (1.0 + absf(vx) * 0.05)))
	var back := gear < 0
	if sel != 0:
		back = sel < 0
	elif vx < 0.6 and brake > 0.1 and gas < 0.1:
		back = true
	elif gas > 0.1 and vx > -0.6:
		back = false
	if back:
		gear = -1
	elif gear < 0:
		gear = 0
	var ratio: float = 3.4 if back else GEARS[gear]
	var wheel_rpm := absf(vx) / R * 60.0 / TAU * ratio * final
	var pedal := (brake if back else gas) * float(on and sel != 2)
	if leaky:
		# Su eksildikçe yüklendiğin her an ısınır, kaynayınca motor çeker gitmez.
		hot = clampf(hot + dt * (pedal * 0.022 + 0.002 if on and pedal > 0.15 else -0.012), 0.0, 1.0)
		pedal *= lerpf(1.0, 0.4, clampf((hot - 0.75) * 5.0, 0, 1))
	cut = sparks and on and fmod(clock, 11.0) > 10.35
	if cut and fmod(clock, 0.24) < 0.17:
		pedal = 0.0
	shift = maxf(0.0, shift - dt)
	rpm = lerpf(rpm, 0.0 if not on else clampf(maxf(wheel_rpm, 900.0 + pedal * 1900.0 * float(gear <= 0)), 900.0, LIMIT + 200), minf(1.0, dt * 14.0))
	if not back and shift <= 0.0 and not manual:
		if gear < 4 and wheel_rpm > lerpf(2600.0, 5900.0, gas):
			if gear < cap:
				gear += 1
				shift = 0.28 if cap == 4 else 0.6
			elif cap < 4 and clock - _grind_at > 2.6:
				no_gear()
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
		drive = torque(maxf(rpm, 1000.0)) * ratio * final * 0.85 / R * pedal * push
	# Denge kontrolü: arka kayınca gazı kısar.
	drive *= clampf(1.0 - (slide - 0.09) * 7.0, 0.1, 1.0)
	if back:
		drive = -drive if vx > -7.0 else 0.0
	# Çekiş kontrolü ve ABS: lastik kilitlenmez, patinaj sınırda kalır.
	var driven := nr if rear else nf
	drive = clampf(drive, -mu * driven * 0.92, mu * driven * 0.92)
	var hold := (gas if back else brake) * stop
	# Fren kuvveti ABS sınırında kalır ve iki aksa yük oranında dağılır; direksiyon kırıkken biraz gevşer ki araba dönmeyi sürdürsün.
	var moving := float(absf(vx) > 0.05)
	var lean := 1.0 - 0.3 * clampf(absf(steer) / maxf(max_steer(), 0.01), 0, 1) * float(vx > 3.0)
	var stopf := minf(hold * mu * 0.95, mu * 0.94) * lean * n * moving
	var hb := mu * nr * 0.72 * moving * float(hand)
	if hand:
		drive *= 0.25
	var idle := (0.0 if pedal > 0.05 else 0.025 * n * (1.0 - 0.12 * gear)) * float(absf(vx) > 0.3)
	var s := signf(vx)
	var bf := stopf * nf / n
	var br := minf(stopf * nr / n * 0.92 + hb, mu * nr * 0.94)
	var fx := drive - s * (bf + br + idle + (0.012 + soft * lerpf(0.065, 0.025, lug)) * n * moving) - 0.6 * cda * vx * absf(vx)
	var uf := clampf((absf(drive) * float(not rear) + bf) / (mu * nf), 0.0, 0.88 if stopf > 0.0 else 0.95)
	var ur := clampf((absf(drive) * float(rear) + br) / (mu * nr), 0.0, 0.8 if stopf > 0.0 else 0.95)
	if hand and vx > 3.0:
		ur = 0.965
	var a := base * 0.46
	var b := base * 0.54
	var old := vx
	if vx > 3.0:
		# Toprakta araba yana kayarken daha geç toplanır.
		var help := 1.0 - 0.5 * soft
		var sf := atan2(vy + a * yaw, vx) - steer
		var sr := atan2(vy - b * yaw, vx)
		var ff := tire(sf, nf, uf)
		var fr := tire(sr, nr, ur)
		ay = (ff * cos(steer) + fr) / mass
		vy += (ay - vx * yaw) * dt
		yaw += (a * ff * cos(steer) - b * fr) / (mass * a * b * 1.15) * dt
		yaw *= 1.0 - 0.6 * dt
		slide = absf(sr)
		# Denge sistemi (ESP): frende ve virajda savrulmayı toplar; el freni çekiliyken karışmaz.
		if not hand:
			var ref := clampf(vx * tan(steer) / base, -0.92 * mu * G / vx, 0.92 * mu * G / vx)
			if absf(yaw) > absf(ref) or yaw * ref < 0.0:
				yaw = lerpf(yaw, ref, minf(1.0, help * (5.0 if stopf > 0.0 else 3.0) * clampf(absf(sr) * 9.0, 0, 1) * dt))
			vy = lerpf(vy, yaw * b, minf(1.0, help * 5.0 * clampf((absf(sr) - 0.09) * 10.0, 0, 1) * dt))
			if stopf > 0.0:
				vy = lerpf(vy, yaw * b, minf(1.0, 3.0 * dt))
		vx += (fx / mass - ff * sin(steer) / mass + vy * yaw) * dt
	else:
		# Düşük hızda kayma modeli titrer, tekerlek izini doğrudan takip et.
		vx += fx / mass * dt
		var k := minf(1.0, dt * 12.0)
		yaw = lerpf(yaw, vx * tan(steer) / base, k)
		vy = lerpf(vy, yaw * b, k)
		ay = vx * yaw
		slide = 0.0
	var quick := clampf((absf(vx) - 3.0) / 4.0, 0, 1)
	var lock := clampf(((gas if back else brake) - 0.75) * 4.0, 0, 1) * quick
	var spin := clampf((torque(maxf(rpm, 1000.0)) * ratio * final * 0.85 / R * pedal / (mu * driven) - 0.95) * 1.6, 0, 1) * float(gear == 0 and vx > 0.2 and vx < 9.0)
	var skew := clampf((slide - 0.11) * 7.0, 0, 1) * quick
	scrub_f = maxf(maxf(lock * (1.0 if worn else 0.75), skew * 0.6), spin * float(not rear))
	scrub_r = maxf(maxf(lock * (0.8 if worn else 0.4), skew), maxf(spin * float(rear), float(hand) * quick))
	if drive == 0.0 and s != 0.0 and signf(vx) != s:
		vx = 0.0
	ax = lerpf(ax, (vx - old) / dt, minf(1.0, dt * 10.0))
	angle -= yaw * dt
	pos += velocity() * dt

func _spin(dt: float) -> void:
	daze -= dt
	var v := velocity()
	v = v.move_toward(Vector2.ZERO, 6.5 * dt)
	yaw *= 1.0 - 1.3 * dt
	angle -= yaw * dt
	set_velocity(v)
	pos += v * dt
	steer = move_toward(steer, clampf(-yaw * 0.15, -0.4, 0.4), dt * 2.0)
	rpm = lerpf(rpm, 900.0 * float(on), minf(1.0, dt * 6.0))
	ax = lerpf(ax, 0.0, minf(1.0, dt * 6.0))
	ay = 0.0
	slide = 0.0
	scrub_f = clampf(v.length() / 6.0, 0.0, 0.9)
	scrub_r = scrub_f

func velocity() -> Vector2:
	return Vector2(cos(angle) * vx + sin(angle) * vy, -sin(angle) * vx + cos(angle) * vy)

func set_velocity(v: Vector2) -> void:
	vx = v.x * cos(angle) - v.y * sin(angle)
	vy = v.x * sin(angle) + v.y * cos(angle)

func kmh() -> float:
	return absf(vx) * 3.6
