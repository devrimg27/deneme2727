extends Node
## Trafik uzun süre akıyor mu: kilitlenme, iç içe geçme, yoldan çıkma, kırmızıda geçme.
func _ready() -> void:
	seed(7)
	Game.rng.seed = 7
	var w := World.new()
	add_child(w)
	w.town()
	var c := w.city
	print("ARAÇ ", c.traffic.size(), " yaya ", c.walkers.size(), " park ", c.parked.size(), " duran ", c.folk.size())
	var gone := {}
	var trace := {}
	var clash := 0
	var off := 0
	var far := Vector3(9000, 0, 0)
	var worst := 0.0
	var red := 0
	for n in 12000:
		c.next_patrol = 1e9
		c.next_ambulance = 1e9
		var was := c.traffic.map(func(a): return a.cell)
		c.step(0.05, far)
		for i in c.traffic.size():
			var a: Dictionary = c.traffic[i]
			gone[i] = gone.get(i, 0.0) + a.v * 0.05
			if a.wait > worst:
				worst = a.wait
				print("  bekleme ", snappedf(worst, 1), " araba ", i, " ", a.cell, " yön ", a.dir, a.out, " t ", snappedf(a.t, 0.01)) if worst > 60 and int(worst * 20) % 200 == 0 else null
			if w.ground(a.pos) - Bozuk.at(a.pos) > 0.1 or w.blocked(a.pos):
				off += 1
			if a.cell != was[i] and City.has_light(a.cell) and c.light(a.cell, a.dir) == 0:
				red += 1
				print("  kırmızı ", was[i], a.cell, " hız ", snappedf(a.v, 0.1), " yan ", snappedf(a.side, 0.1), " geçiyor ", a.pass, " ne zamandır ", trace.get(i))
			trace[i] = [snappedf((1 - a.t) * a.len, 0.1), snappedf(a.v, 0.1), snappedf(a.wait, 0.1), c.left(a.cell + City.DIRS[a.out], a.out)] if not trace.has(i) or absf((1 - a.t) * a.len - 6.0) < 0.6 else trace[i]
			for j in i:
				if a.pos.distance_to(c.traffic[j].pos) < 2.2:
					clash += 1
					if clash % 15 == 1:
						var o: Dictionary = c.traffic[j]
						print("  iç içe ", [a.cell, a.dir, a.out, snappedf(a.t, 0.01), snappedf(a.side, 0.1), snappedf(a.wait, 0.1), a.pass, c.claims.get(a.cell, []).map(func(z): return [c.traffic.find(z), z.go]), i, j], [o.cell, o.dir, o.out, snappedf(o.t, 0.01), snappedf(o.side, 0.1), snappedf(o.wait, 0.1), o.pass])
	print("600 sn: yol ", gone.values().map(func(x): return int(x)), " en uzun bekleme ", worst, " iç içe ", clash, " yoldan çıkan ", off, " kırmızıda ", red)
	var bad := []
	for q in [["iç içe geçme", clash, 0], ["yoldan çıkma", off, 0], ["kırmızıda geçme", red, 0], ["en uzun bekleme", worst, 60.0]]:
		if q[1] > q[2]:
			bad.append("%s: %s (sınır %s)" % q)
	if gone.values().min() < 1000:
		bad.append("bir araba takıldı, yalnız %d metre gitti" % gone.values().min())
	print("SONUÇ: HEPSİ GEÇTİ" if bad.is_empty() else "HATA " + ", ".join(bad))
	get_tree().quit(bad.size())
