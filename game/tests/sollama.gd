extends Node
## Oyuncu yolun ortasında durunca trafik ne yapar: sabırla bekler, düzgünce sollar, yan dönmez, değmez.
func _ready() -> void:
	var w := World.new()
	add_child(w)
	w.town()
	var c := w.city
	var bad := 0
	var passed := 0
	var honks := [0]
	c.honked.connect(func(_p, _m): honks[0] += 1)
	for n in 10:
		seed(n)
		c.rng.seed = n
		c.clock = n * 3.0
		# Trafiğin geçtiği bir yerde, sağ şeritte duran araba
		var a: Dictionary = c.traffic[n]
		while c._arms(a.cell) >= 3 or a.dir != a.out or a.curve or c.traffic.any(func(o): return o != a and o.pos.distance_to(c._at(a, 0.7)) < 9):
			c._advance(a, 7.0)
		var spot := c._at(a, 0.7)
		var ang: float = atan2(-c._way(a).z, c._way(a).x)
		c._advance(a, -a.t * a.len * 0.9)
		a.v = 0.0
		c.hazard_car = true
		var turn := 0.0
		var touch := 0
		var over := 0
		var red := 0
		for k in 2400:
			if k % 200 == 199 and OS.has_environment('AYRINTI'):
				for q in c.traffic:
					if q.pos.distance_to(spot) < 9:
						print('    ', k, ' bekleme ', snappedf(q.wait, 0.1), ' yan ', snappedf(q.side, 0.1), ' geçiyor ', q.pass, ' boş ', c._clear_side(q, c.traffic.find(q), c._way(q)), ' kalan ', snappedf((1 - q.t) * q.len, 0.1), ' kol ', c._arms(q.cell + City.DIRS[q.out]), ' ışık ', City.has_light(q.cell + City.DIRS[q.out]), ' uzak ', snappedf(c._reach(q, c.blocks, 0.0, 16.0), 0.1), ' yandan ', snappedf(c._reach(q, c.blocks, -City.PASS, 16.0), 0.1), ' duran ', snappedf(c.still_t, 1))
			c.hazards = City.body_of(spot, ang)
			var was := c.traffic.map(func(q): return [q.cell, (q.pos - spot).dot(Vector3(cos(ang), 0, -sin(ang)))])
			c.next_patrol = 1e9
			c.next_ambulance = 1e9
			c.step(0.05, Vector3(9000, 0, 0))
			for i in c.traffic.size():
				var q: Dictionary = c.traffic[i]
				if q.side < -2 and was[i][1] <= 0 and q.pos.distance_to(spot) < 6 and (q.pos - spot).dot(Vector3(cos(ang), 0, -sin(ang))) > 0:
					over += 1
				if k > 100 and absi(q.cell.x - was[i][0].x) + absi(q.cell.y - was[i][0].y) == 1 and City.has_light(q.cell) and c.light(q.cell, q.dir) == 0:
					red += 1
					print("    kırmızı ", was[i][0], q.cell, " hız ", snappedf(q.v, 0.1), " yan ", snappedf(q.side, 0.1), " geçiyor ", q.pass, " yeşil ", snappedf(c.left(q.cell, q.dir), 0.1), " engel ", spot.distance_to(q.pos))
				if q.pos.distance_to(spot) > 14 or not q.has("angle"):
					continue
				if q.t > 0.2 and q.dir == q.out and (q.pass or absf(q.side) > 0.1):
					var f := c._way(q)
					var td := absf(angle_difference(q.angle, atan2(-f.z, f.x)))
					if td > deg_to_rad(42) and OS.has_environment("AYRINTI"):
						print("    açı ", roundi(rad_to_deg(td)), " ", [q.cell, q.dir, snappedf(q.t, 0.01), snappedf(q.side, 0.01), snappedf(q.v, 0.1), q.pass, snappedf(q.wait, 0.1), q.curve])
					turn = maxf(turn, td)
				for x in [2.1, 0.0, -2.1]:
					for z in [0.8, -0.8]:
						if City.in_box(q.pos + Vector3(x, 0, z).rotated(Vector3.UP, q.angle), spot, ang, 2.0, 0.8):
							touch += 1
							if touch % 7 == 1:
								print("    değme ", [q.cell, q.dir, q.out, snappedf(q.t, 0.01), snappedf(q.side, 0.01), snappedf(q.v, 0.1), q.pass, snappedf(q.wait, 0.1)], " açı ", snappedf(q.angle, 0.01), " ", ang, " uzak ", q.pos.distance_to(spot))
		passed += over
		print("  yer ", a.cell, " sollayan ", over, " en çok dönüş ", roundi(rad_to_deg(turn)), " derece, değme ", touch, " kırmızı ", red)
		if turn > deg_to_rad(42) or touch > 0 or red > 0:
			bad += 1
	if passed == 0 or honks[0] == 0:
		bad += 1
	print("sollayan ", passed, " korna ", honks[0])
	print("SONUÇ: HEPSİ GEÇTİ" if bad == 0 else "HATA %d yerde" % bad)
	get_tree().quit(bad)
