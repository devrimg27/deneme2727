class_name Yay
extends RefCounted
## Arabanın yayları: gövde tekerlerin üstünde ayrı bir ağırlıktır. Frende burnu dalar, gazda arkası çöker,
## virajda dışa yatar, bordürden inince sallanıp durulur. Amortisör bitikse sallanması uzun sürer.

const TRAVEL := 0.085
var w0 := 8.6 # yayın kendi titreşimi: ailelik arabada saniyede 1,4 kez
var y := 0.0 # gövdenin tekerlere göre yüksekliği (m)
var pitch := 0.0 # burun yukarı artı
var roll := 0.0
var vy := 0.0
var vp := 0.0
var vr := 0.0
## Her tekerin gövde düzlemine göre çıkıp inmesi (ön sol, ön sağ, arka sol, arka sağ): tek teker çukura ya da bordüre girince.
var feet := [0.0, 0.0, 0.0, 0.0]
var _old := Vector3.INF
var _way := 0.0

## seat: tekerlerin oturduğu düzlem (yükseklik, yunuslama, yatış). ax, ay: ivme. stiff: yay sertliği, dead: amortisör ölü mü.
func step(dt: float, seat: Vector3, ax: float, ay: float, speed: float, stiff := 1.0, dead := false, rough := 0.0) -> void:
	if _old == Vector3.INF or absf(seat.x - _old.x) > 0.5:
		_old = seat
	# Yol yükselince gövde önce yerinde kalır, yay onu sonra iter.
	y -= seat.x - _old.x
	pitch -= seat.y - _old.y
	roll -= seat.z - _old.z
	_old = seat
	# Asfaltın kendi pürüzü: hız arttıkça sıklaşır.
	_way += speed * dt
	var bump := (sin(_way * 1.7) + sin(_way * 4.1 + 1.0) * 0.6 + sin(_way * 9.3) * 0.3) * (0.16 + rough * 1.1) * clampf(absf(speed) / 14.0, 0, 1)
	var w := w0 * sqrt(stiff)
	var zeta := 0.11 if dead else 0.3 + 0.08 * (stiff - 1.0)
	var left := dt
	while left > 1e-5:
		var h := minf(left, 1.0 / 240)
		left -= h
		vy += (bump - w * w * y - 2.0 * zeta * w * vy) * h
		vp += (w * w * 1.15 * (clampf(ax, -11, 7) * 0.0062 / stiff - pitch) - 2.1 * zeta * w * vp + bump * 0.22 * cos(_way * 2.3)) * h
		vr += (w * w * (clampf(ay, -11, 11) * -0.0088 / stiff - roll) - 2.0 * zeta * w * vr + bump * 0.3 * sin(_way * 1.3)) * h
		y += vy * h
		pitch += vp * h
		roll += vr * h
		# Takoza dayanma
		if absf(y) > TRAVEL:
			y = clampf(y, -TRAVEL, TRAVEL)
			vy *= -0.2
	pitch = clampf(pitch, -0.11, 0.11)
	roll = clampf(roll, -0.14, 0.14)

## Çarpışmanın sarsması: önden vurunca arka havalanır.
func knock(front: float, side: float, into: float) -> void:
	vy += clampf(into * 0.05, 0, 0.7)
	vp -= front * clampf(into * 0.09, 0, 1.3)
	vr += side * clampf(into * 0.08, 0, 1.2)

func still() -> bool:
	return absf(y) + absf(pitch) + absf(roll) + absf(vy) * 0.1 < 0.002
