extends Node
## Trafik uzun süre akıyor mu: kilitlenme, iç içe geçme, yoldan çıkma, kırmızıda geçme.
func _ready() -> void:
	var w := World.new()
	add_child(w)
	w.town()
	var c := w.city
	print("ARAÇ ", c.traffic.size(), " yaya ", c.walkers.size(), " park ", c.parked.size(), " duran ", c.folk.size())
	var gone := {}
	var clash := 0
	var off := 0
	var far := Vector3(1000, 0, 0)
	var worst := 0.0
	var red := 0
	for n in 12000:
		var was := c.traffic.map(func(a): return a.cell)
		c.step(0.05, far)
		for i in c.traffic.size():
			var a: Dictionary = c.traffic[i]
			gone[i] = gone.get(i, 0.0) + a.v * 0.05
			if a.wait > worst:
				worst = a.wait
				print("  bekleme ", snappedf(worst, 1), " araba ", i, " ", a.cell, " yön ", a.dir, a.out, " t ", snappedf(a.t, 0.01)) if worst > 60 and int(worst * 20) % 200 == 0 else null
			if w.ground(a.pos) > 0.1 or w.blocked(a.pos):
				off += 1
			if a.cell != was[i] and City.has_light(a.cell) and c.light(a.cell, a.dir) == 0:
				red += 1
			for j in i:
				if a.pos.distance_to(c.traffic[j].pos) < 2.2:
					clash += 1
	print("600 sn: yol ", gone.values().map(func(x): return int(x)), " en uzun bekleme ", worst, " iç içe ", clash, " yoldan çıkan ", off, " kırmızıda ", red)
	get_tree().quit()
