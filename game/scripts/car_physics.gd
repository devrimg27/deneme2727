class_name CarPhysics
extends RefCounted
## Dört tekerin ayrı hesaplandığı araç modeli. Temel: Marco Monster "Car Physics for Games" ve spacejack/carphysics2d (MIT);
## üstüne tork eğrisi, otomatik vites, eğrisel lastik kuvveti, çekiş çemberi, her tekerin kendi yükü, kendi zemini
## ve devrilme eklendi. Teker sırası: ön sol, ön sağ, arka sol, arka sağ.
## Yerel eksen: x ileri, y sağ. Pozitif direksiyon sağa döner.

const G := 9.81
const R := 0.3
const GEARS := [3.6, 2.1, 1.42, 1.04, 0.82]
const PEAK := 5600.0
const LIMIT := 6400.0
## Telefonda sürmek zordur: lastik viraja gerçeğinden biraz fazla tutunur.
const VIRAJ := 1.15

var mass := 1200.0
var hp := 100.0
var zip := 1.0 # güçsüz araba ağırdan kalkar (setup)
var mu := 0.95
var stop := 1.0
## Çim ve toprak: soft 0..1 kaç tekerin yumuşak zeminde olduğu, edge sağ (+) ya da sol (-) yanın daha çok battığı.
## dry: asfalttaki tutuş, lug: arazi lastiği ve yüksek araba çimde daha az zorlanır.
var soft := 0.0
var edge := 0.0
var dry := 0.95
var lug := 0.0
var yol := 1.0 # havanın bıraktığı tutuş: kuru asfalt 1, buz 0.2 (Hava.hold)
var zincir := 0.0 # çekişli tekerlerin zincirle tutuşu; 0: zincir yok
var kar := 0.0 # tekerin gömüldüğü kar: yürüme direnci
## Dört çeker. four: araba dört çekerli, mode: 0 yalnız arka, 1 dört çeker, 2 ağır vites (kilitli, yavaş, çok güçlü).
var four := false
var mode := 0
const LOW := 2.5
var stiff := 1.0
var turn := VIRAJ # virajda tutuş çarpanı: sert süspansiyon lastiği yere dik bastırır
var roll := 0.012 # yuvarlanma direnci
## Fren. cap_g: soğuk frenin yapabildiği en büyük yavaşlama (g), bite: basınca dolma hızı, sink: ısıyı atma gücü,
## kor: diskin sıcaklığı 0..1,3. Isınan fren gevşer; büyük fren geç ısınır.
var cap_g := 1.0
var bite := 6.0
var sink := 1.0
var kor := 0.0
var _foot := 0.0
## ABS yoksa sonuna kadar basınca teker kilitlenir: kayan lastik daha az tutar, direksiyon da dinlemez. Ayarlı basmak
## ya da ayağı çekip yeniden basmak kurtarır. jam: ön tekerler ne kadar kilitli (0..1), pulse: ABS şu an çalışıyor.
var abs_on := true
var esp := true
var jam := 0.0
var pulse := false
var rear := false
var base := 2.5
var cda := 0.68

## İki teker arasının yarısı ve ağırlık merkezinin yüksekliği: dar ve yüksek araba daha kolay devrilir.
var side := 0.7
var high := 0.55
## Her tekere binen yük (N) ve yolun o tekeri kaldırmasından gelen ek yük.
var load := [0.0, 0.0, 0.0, 0.0]
var road := [0.0, 0.0, 0.0, 0.0]
## İki teker üstüne kalkış açısı: artı sola, eksi sağa devrilir. over: denge geçti, araba artık takla atıyor.
var tip := 0.0
var tipv := 0.0
var over := false
var landed := 0.0 # havadaki tekerler yere bu hızla düştü
var _lat := 0.0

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
var grade := 0.0 # yokuş: burnun yukarı açısı
var clock := 0.0
var grind := 0 # vitesin geçmeyip hırladığı sayısı
var _grind_at := -9.0
## Lastiklerin zorlanması 0..1 (ön, arka): teker izi ve cıyaklama buna bakar.
var scrub_f := 0.0
var scrub_r := 0.0

func setup(c: Dictionary, wheelbase := 2.5) -> CarPhysics:
	var m: Dictionary = Data.MODELS[c.model]
	mass = Game.kg(c)
	abs_on = Game.has_aid(c, Game.ABS)
	esp = Game.has_aid(c, Game.ESP)
	var tread: Dictionary = Data.TREADS[c.get("tread", "stok")]
	hp = Game.power(c)
	rear = m.drive == "R"
	four = m.get("four", false)
	mode = int(c.get("cekis", 0)) if four else 0
	base = wheelbase
	mu = grip(c) + 0.07 * Game.mod(c, "tires") + tread.mu - (0.14 if "tires" in c.defects else 0.0)
	dry = mu
	lug = (0.6 if c.get("tread", "stok") == "arazi" else 0.0) + (0.2 if c.get("ride", "stok") == "yuksek" else 0.0)
	roll = 0.012 + tread.roll
	stop = 1.0 - (0.55 if "brakes" in c.defects else 0.0)
	# Fabrika freni fabrika motoruna göredir: motoru büyütüp freni bırakırsan çabuk ısınır.
	var disk := Game.mod(c, "brakes")
	cap_g = 1.0 + 0.22 * clampf((m.hp * 1000.0 / m.kg - 90.0) / 290.0, 0.0, 1.0) + [0.0, 0.1, 0.2, 0.35][disk]
	bite = [6.0, 8.0, 11.0, 14.0][disk]
	sink = (1.0 + 0.6 * clampf((m.hp * 1000.0 / m.kg - 90.0) / 290.0, 0.0, 1.0)) * [1.0, 1.5, 2.2, 3.6][disk] * m.kg / mass
	tired = "chassis" in c.defects or "heavy" in c.defects
	worn = "tires" in c.defects or "brakes" in c.defects
	stiff = 1.0 + 0.35 * Game.mod(c, "susp") + Game.ride_stiff(c)
	set_stiff(stiff)
	cda = 1.0 if m.kg < 3000 and m.kg > 1700 else (3.2 if m.kg >= 3000 else 0.66)
	var d: Dictionary = CarMeta.M[c.model]
	side = 0.0
	for q in d.wheels:
		side += absf(q[2]) / 4.0
	high = 0.38 * minf(d.top, 1.5) + 0.22 * maxf(0.0, d.top - 1.5) + Game.ride_y(c)
	var id := int(c.get("id", 0))
	var way := 1.0 if id % 2 == 0 else -1.0
	# Şanzıman vuruyorsa kimi arabada 2'den, kiminde 3'ten yukarı geçmez.
	cap = 1 + id / 2 % 2 if "gearbox" in c.defects else 4
	pull = way * ((0.07 if "tires" in c.defects else 0.0) + (0.06 if "chassis" in c.defects else 0.0) + (0.04 if "heavy" in c.defects else 0.0))
	bias = way * 0.2 if "brakes" in c.defects else 0.0
	leaky = Game.boils(c)
	sparks = "electric" in c.defects
	if Game.sick(c, "oil") or Game.sick(c, "gasket"):
		hp *= 0.85
	zip = pep(hp, mass)
	var top := pow(hp * 745.7 * 0.85 / (0.5 * 1.2 * cda), 1.0 / 3.0)
	# Motoru güçlendirmek şanzımanı değiştirmez: dişli fabrikadaki gibi kalır, ancak motor devre dayanacaksa uzatılır.
	top = maxf(minf(top, pow(m.hp * 745.7 * 0.85 / (0.6 * cda), 1.0 / 3.0)), top / 1.12)
	final = PEAK * TAU / 60.0 * R / (top * GEARS[-1]) / tread.r
	return self

func set_stiff(v: float) -> void:
	stiff = v
	turn = VIRAJ * (1.0 + 0.055 * clampf((v - 1.0) / 1.05, -0.3, 1.2))

## Bu sıcaklıkta frenin yapabildiği yavaşlama (g).
func brake_g(heat: float) -> float:
	return cap_g * (1.0 - 0.42 * smoothstep(0.35, 1.1, heat / sqrt(sink)))

## Güçlü arabanın lastiği de iyidir, gücünü yere basar. Sonradan takılan motorun payı daha azdır: kalanını lastik almak tamamlar.
static func grip(c: Dictionary) -> float:
	var m: Dictionary = Data.MODELS[c.model]
	return 0.9 + 0.21 * clampf((maxf(m.hp, Game.power(c) * 0.6) * 1000.0 / m.kg - 90.0) / 290.0, 0.0, 1.0)

static func pep(power: float, kg: float) -> float:
	return clampf(pow(power * 1000.0 / kg / 125.0, 0.5), 0.74, 1.0)

static func curve(r: float) -> float:
	return clampf(1.0 - pow((r - 3900.0) / 5200.0, 2.0), 0.35, 1.0)

func torque(r: float) -> float:
	if r > LIMIT:
		return 0.0
	return hp * 745.7 / (PEAK * TAU / 60.0) / curve(PEAK) * curve(r)

## Hıza göre izin verilen en büyük direksiyon açısı: lastiğin tutabileceğinden fazlasını istemez.
func max_steer() -> float:
	var v := absf(vx)
	# Yüksek araçta denge sistemi, devirecek kadar sert dönüşe izin vermez.
	return minf(0.6, atan(base * minf(mu * turn, side / high * 0.92) * G * 1.05 / maxf(v * v, 1.0)) + 0.045)

static func tire(slip: float, hold: float, used: float) -> float:
	return -hold * sqrt(maxf(0.05, 1.0 - used * used)) * sin(1.35 * atan(9.0 * slip))

## Yana kayarken tekere vuran engel (bordür, duvar) arabayı o yana devirmeye çalışır. dir: +1 sağa, v: çarpma hızı.
func trip(dir: float, v: float) -> void:
	tipv -= dir * v * high / _girth()

func _girth() -> float:
	return high * high + 1.6 * side * side

## İki teker üstünde denge: yanal kuvvet ağırlığı yenerse iç tekerler kalkar. ay: yanal ivme (sağa artı).
func _tilt(dt: float, a: float) -> void:
	if over:
		return
	var d := signf(tip) if tip != 0.0 else (signf(tipv) if tipv != 0.0 else signf(a))
	var p := absf(tip)
	var acc := (a * d * (high * cos(p) + side * sin(p)) - G * (side * cos(p) - high * sin(p))) / _girth()
	if p == 0.0 and tipv == 0.0 and acc <= 0.0:
		return
	tipv += d * acc * dt
	tip += tipv * dt
	if tip * d <= 0.0:
		landed = maxf(landed, absf(tipv))
		tip = 0.0
		tipv = 0.0
	elif absf(tip) > atan(side / high) * 0.8:
		over = true

## Geçmeyen vites: hırlar, araba silkelenir.
func no_gear() -> void:
	_grind_at = clock
	grind += 1
	shift = 0.55

func step(dt: float, gas: float, brake: float, wheel: float) -> void:
	# Direksiyon elden hızlı, merkeze daha yavaş döner.
	clock += dt
	# Zincir yalnız takıldığı aksı tutundurur: önden çekişlide ön, arkadan itişlide arka tekerler.
	var wayf := zincir if zincir > 0.0 and (not rear or mode > 0) else yol
	var wayr := zincir if zincir > 0.0 and (rear or mode > 0) else yol
	mu = dry * (wayf + wayr) * 0.5 * (1.0 - soft * lerpf(0.36, 0.12, lug))
	braking = brake > 0.3 and vx > 2.0
	if daze > 0.0:
		_spin(dt)
		return
	# Kabak lastik ve eğri şase hep bir yana çeker; balata bitikse frende de savurur.
	var drag := (edge * 0.12 * (1.0 - lug) + pull * (1.0 + 0.45 * sin(clock * 0.8)) + bias * brake * float(gear >= 0)) * clampf((vx - 2.0) / 9.0, 0, 1)
	var want := clampf(wheel + drag, -1.0, 1.0) * max_steer()
	steer = move_toward(steer, want, dt * (1.6 if absf(want) > absf(steer) else 2.4) * (0.85 + 0.15 * stiff) * (0.35 + 0.65 / (1.0 + absf(vx) * 0.05)))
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
	var ratio: float = (3.4 if back else GEARS[gear]) * (LOW if mode == 2 else 1.0)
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
	var move := clampf(mass * ax * high * 0.93 / base, -n * 0.35, n * 0.35)
	var nf := n * 0.54 - move
	var nr := n * 0.46 + move
	# Virajda yük dıştaki tekerlere biner, içtekiler hafifler; tümsek ve çukur da o tekerin yükünü değiştirir.
	_lat = lerpf(_lat, ay, minf(1.0, dt * 9.0))
	var over_f := mass * _lat * high / (2.0 * side)
	var lf := clampf(over_f * 0.56 + (road[0] - road[1]) * 0.5, -nf / 2, nf / 2)
	var lr := clampf(over_f * 0.44 + (road[2] - road[3]) * 0.5, -nr / 2, nr / 2)
	if tip != 0.0:
		lf = signf(tip) * nf / 2
		lr = signf(tip) * nr / 2
	var af := nf / 2 + clampf((road[0] + road[1]) * 0.5, -nf * 0.2, nf * 0.2)
	var ar := nr / 2 + clampf((road[2] + road[3]) * 0.5, -nr * 0.2, nr * 0.2)
	load[0] = maxf(0.0, af + lf)
	load[1] = maxf(0.0, af - lf)
	load[2] = maxf(0.0, ar + lr)
	load[3] = maxf(0.0, ar - lr)
	# Her teker kendi zemininde tutunur; fazla yüklenen lastik yüküne göre biraz daha az tutar.
	var sl := clampf(soft - edge * 0.5, 0.0, 1.0)
	var sr := clampf(soft + edge * 0.5, 0.0, 1.0)
	var hold4 := [0.0, 0.0, 0.0, 0.0]
	for i in 4:
		var s4 := sl if i % 2 == 0 else sr
		var usual := n * (0.27 if i < 2 else 0.23)
		hold4[i] = dry * (wayf if i < 2 else wayr) * (1.0 - s4 * lerpf(0.36, 0.12, lug)) * load[i] * clampf(1.05 - 0.05 * load[i] / usual, 0.85, 1.04)
	var drive := 0.0
	if shift <= 0.0:
		drive = torque(maxf(rpm, 1000.0)) * ratio * final * 0.85 / R * pedal * push * zip
	# Denge kontrolü: arka kayınca gazı kısar.
	drive *= clampf(1.0 - (slide - 0.09) * (7.0 if esp else 3.5), 0.1 if esp else 0.45, 1.0)
	if back:
		drive = -drive if vx > -7.0 else 0.0
	# Çekiş kontrolü ve ABS: lastik kilitlenmez, patinaj sınırda kalır.
	var driven := n if mode > 0 else (nr if rear else nf)
	# Diferansiyel gücü iki tekere eşit böler: havadaki ya da çimdeki teker fazlasını alamaz.
	# Dört çekerde güç dört tekere bölünür; ağır viteste kilit, boşa dönen tekerin payını tutunana verir.
	var pull4 := [0.0, 0.0, 0.0, 0.0]
	if mode > 0:
		var all := 0.0
		for i in 4:
			all += hold4[i]
		for i in 4:
			var part: float = drive * (hold4[i] / maxf(all, 1.0) if mode == 2 else 0.25)
			pull4[i] = clampf(part, -hold4[i] * 0.92, hold4[i] * 0.92)
	else:
		for i in [2, 3] if rear else [0, 1]:
			pull4[i] = clampf(drive * 0.5, -hold4[i] * 0.92, hold4[i] * 0.92)
	drive = pull4[0] + pull4[1] + pull4[2] + pull4[3]
	var foot := gas if back else brake
	_foot = move_toward(_foot, foot, dt * bite) if foot > _foot else foot
	var hold := _foot * stop
	# Fren kuvveti ABS sınırında kalır ve iki aksa yük oranında dağılır; direksiyon kırıkken biraz gevşer ki araba dönmeyi sürdürsün.
	var moving := float(absf(vx) > 0.05)
	var lean := 1.0 - 0.3 * clampf(absf(steer) / maxf(max_steer(), 0.01), 0, 1) * float(vx > 3.0)
	var stopk := minf(minf(hold * 0.95, 0.94), brake_g(kor) * minf(_foot, 1.0) / maxf(mu, 0.05)) * lean * moving
	# Ayağın istediği fren, lastiğin tutabildiğinin kaç katı?
	var ask := brake_g(kor) * 1.12 * hold / maxf(mu, 0.05)
	pulse = abs_on and ask > 1.05 and absf(vx) > 2.0
	if not abs_on:
		if ask > 1.0 and absf(vx) > 1.5:
			jam = move_toward(jam, 1.0, dt * 6.0 * minf(ask, 1.5))
		elif ask < 0.9 or absf(vx) < 1.0:
			jam = move_toward(jam, 0.0, dt * 9.0)
		# Kilitli teker kuru yolda beşte bir, ıslakta daha çok tutuş yitirir; karda ve toprakta önüne yığıp durur.
		var skate := lerpf(lerpf(0.68, 0.79, clampf((yol - 0.5) * 2.5, 0.0, 1.0)), 0.93, maxf(soft, clampf(kar, 0.0, 1.0)))
		stopk = lerpf(minf(ask, 0.97) * lean, skate, jam) * moving
	# Duran her metre diski ısıtır, rüzgâr soğutur.
	kor = clampf(kor + (stopk * mu * G * absf(vx) / (1150.0 * sink) - kor * (0.006 + 0.0005 * absf(vx))) * dt, 0.0, 1.3)
	var stopf := stopk * mu * n
	if hand:
		drive *= 0.25
		for i in 4:
			pull4[i] *= 0.25
	var idle := (0.0 if pedal > 0.05 else 0.025 * n * (1.0 - 0.12 * gear)) * float(absf(vx) > 0.3)
	var s := signf(vx)
	var fx := -s * idle - 0.6 * cda * vx * absf(vx)
	if absf(vx) > 0.3 or pedal > 0.05: # duran arabayı vites tutar
		fx -= n * sin(grade)
	var long4 := [0.0, 0.0, 0.0, 0.0]
	var used := [0.0, 0.0, 0.0, 0.0]
	for i in 4:
		var h4: float = hold4[i]
		var go: float = pull4[i]
		var br := h4 * stopk
		if i >= 2:
			br = minf(br * 0.92 + h4 * 0.72 * moving * float(hand), h4 * 0.94)
		var drag4: float = (roll + kar * 0.055 + (sl if i % 2 == 0 else sr) * lerpf(0.065, 0.025, lug)) * load[i] * moving
		long4[i] = go - s * (br + drag4)
		fx += long4[i]
		used[i] = clampf((absf(go) + br) / maxf(h4, 1.0), 0.0, (0.88 if i < 2 else 0.8) if stopf > 0.0 else 0.95)
		if jam > 0.0:
			used[i] = lerpf(used[i], 0.985 if i < 2 else 0.88, jam)
		if hand and vx > 3.0 and i >= 2:
			used[i] = 0.965
	var a := base * 0.46
	var b := base * 0.54
	var old := vx
	if vx > 3.0:
		# Toprakta araba yana kayarken daha geç toplanır.
		var help := 1.0 - 0.5 * soft
		var back_slip := atan2(vy - b * yaw, vx)
		var ff := 0.0
		var fr := 0.0
		var twist := 0.0
		for i in 4:
			var z := -side if i % 2 == 0 else side
			var across := vy + (a if i < 2 else -b) * yaw
			var along := maxf(1.0, vx - yaw * z)
			# İçteki ön teker biraz daha çok kırılır (Ackermann).
			var fy := tire(atan2(across, along) - (steer * (1.0 + z * steer / base) if i < 2 else 0.0), hold4[i] * turn, used[i])
			# Toprakta yan kayan teker saplanır: zemini kürer, araba o yana devrilebilir.
			var dig := sl if i % 2 == 0 else sr
			if dig > 0.0 and absf(across) > 3.0:
				fy -= signf(across) * dig * load[i] * clampf((absf(across) - 3.0) * 0.1, 0.0, 0.9)
			if i < 2:
				ff += fy
			else:
				fr += fy
			twist -= z * long4[i]
		ay = (ff * cos(steer) + fr) / mass
		vy += (ay - vx * yaw) * dt
		yaw += (a * ff * cos(steer) - b * fr + twist) / (mass * a * b * 1.15) * dt
		yaw *= 1.0 - 0.6 * dt
		slide = absf(back_slip)
		# Denge sistemi (ESP): frende ve virajda savrulmayı toplar; el freni çekiliyken karışmaz.
		if not hand:
			var care := 1.0 if esp else 0.45 # ESP yoksa toplamak sürücüye kalır
			var ref := clampf(vx * tan(steer) / base, -0.92 * turn * mu * G / vx, 0.92 * turn * mu * G / vx)
			if absf(yaw) > absf(ref) or yaw * ref < 0.0:
				yaw = lerpf(yaw, ref, minf(1.0, help * care * (5.0 if stopf > 0.0 else 3.0) * clampf(slide * 9.0, 0, 1) * dt))
			vy = lerpf(vy, yaw * b, minf(1.0, help * care * 5.0 * clampf((slide - 0.09) * 10.0, 0, 1) * dt))
			if stopf > 0.0:
				vy = lerpf(vy, yaw * b, minf(1.0, 3.0 * care * dt))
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
	if abs_on: # ABS'li araba iz bırakmaz denecek kadar az bırakır
		lock *= 0.5
	else:
		lock = jam * quick
	scrub_f = maxf(maxf(lock * (1.0 if worn or jam > 0.0 else 0.75), skew * 0.6), spin * float(not rear or mode > 0))
	scrub_r = maxf(maxf(lock * (0.8 if worn else 0.4), skew), maxf(spin * float(rear or mode > 0), float(hand) * quick))
	_tilt(dt, ay)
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
	_tilt(dt, -6.5 * clampf(vy / 2.0, -1.0, 1.0) * absf(vy) / maxf(v.length(), 1.0))
	steer = move_toward(steer, clampf(-yaw * 0.15, -0.4, 0.4), dt * 2.0)
	rpm = lerpf(rpm, 900.0 * float(on), minf(1.0, dt * 6.0))
	ax = lerpf(ax, 0.0, minf(1.0, dt * 6.0))
	ay = 0.0
	slide = 0.0
	jam = 0.0
	pulse = false
	scrub_f = clampf(v.length() / 6.0, 0.0, 0.9)
	scrub_r = scrub_f

func velocity() -> Vector2:
	return Vector2(cos(angle) * vx + sin(angle) * vy, -sin(angle) * vx + cos(angle) * vy)

func set_velocity(v: Vector2) -> void:
	vx = v.x * cos(angle) - v.y * sin(angle)
	vy = v.x * sin(angle) + v.y * cos(angle)

func kmh() -> float:
	return absf(vx) * 3.6
