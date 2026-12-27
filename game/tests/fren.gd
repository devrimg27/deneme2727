extends Node
## Fren ve direksiyon ölçümü: savrulma açısı, durma yolu, iz.
var bad := 0
## most: en çok yol (m), skid: en çok arka kayma (derece)
func run(k: String, defects: Array, v0: float, brake: float, wheel: float, hand := false, most := INF, skid := INF) -> void:
	var p := CarPhysics.new().setup({"model": k, "defects": defects, "id": 1}, 2.5)
	p.vx = v0 / 3.6
	var slip := 0.0
	var scr := 0.0
	var t := 0.0
	while p.vx > 0.5 and t < 9:
		p.hand = hand
		p.step(1 / 120.0, 0, brake, wheel if t > 0.3 else 0.0)
		if p.vx > 4:
			slip = maxf(slip, rad_to_deg(p.slide))
		scr = maxf(scr, maxf(p.scrub_f, p.scrub_r))
		t += 1 / 120.0
	print("%-9s %s %d km/s fren %.1f direksiyon %.1f %s: arka kayma %.1f°, dönüş %.0f°, yol %.0f m, iz %.2f" % [k, defects, v0, brake, wheel, "EL FRENİ" if hand else "", slip, rad_to_deg(-p.angle), p.pos.length(), scr])
	if p.pos.length() > most or slip > skid or not is_finite(p.vx):
		bad += 1
		print("  HATA: sınır yol %.0f m, kayma %.0f°" % [most, skid])
func _ready() -> void:
	for k in ["poyraz", "karayel", "simsek", "kervan"]:
		run(k, [], 90, 1, 0, false, 46, 1)
		run(k, [], 90, 1, 1, false, 46, 10)
		run(k, [], 60, 1, 1, false, 22, 10)
		run(k, ["tires", "brakes"], 90, 1, 1)
		run(k, [], 60, 0, 1, true)
	print("SONUÇ: ", "HEPSİ GEÇTİ" if bad == 0 else "%d HATA" % bad)
	get_tree().quit(bad)

func _enter_tree() -> void:
	for k in ["fistik", "poyraz", "karayel", "kafile"]:
		var p := CarPhysics.new().setup({"model": k, "defects": [], "id": 1})
		for i in 720:
			p.step(1 / 120.0, 1, 0, 0)
		var s := []
		for i in 600:
			p.step(1 / 120.0, 0.6, 0, 1)
			if i % 60 == 0:
				s.append("%d:%.2f/%.2f" % [p.kmh(), p.slide, p.yaw])
		print(k, " gazlı viraj hız:kayma/dönüş ", s)
