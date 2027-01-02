extends Node3D
## Hız ölçümü: kurma süreleri ve şehirde bir karelik işlem süresi (ms).
func ms(f: Callable, n := 1) -> float:
	var t := Time.get_ticks_usec()
	for i in n:
		f.call()
	return (Time.get_ticks_usec() - t) / 1000.0 / n

func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	var w := World.new()
	add_child(w)
	print("mahalle kurma %.0f ms" % ms(func(): w.town()))
	var first := []
	var again := []
	for k in Data.MODELS:
		for lite in [true, false]:
			var c := {"id": 1, "model": k, "color": "Beyaz", "defects": [], "plate": "34 A 1"}
			var made := []
			first.append(ms(func(): made.append(Car.new().build(c, lite))))
			again.append(ms(func(): made.append(Car.new().build(c, lite))))
			for q in made:
				q.free()
	print("araba ilk kurma ort %.1f en çok %.1f | sonraki ort %.1f en çok %.1f" % [avg(first), first.max(), avg(again), again.max()])
	var h1 := []
	var h2 := []
	for i in 10:
		var made := []
		h1.append(ms(func(): made.append(Human.new().build("y%d" % (i + 1)))))
		h2.append(ms(func(): made.append(Human.new().build("y%d" % (i + 1)))))
		for q in made:
			q.free()
	print("insan ilk ort %.1f en çok %.1f | sonraki ort %.1f en çok %.1f" % [avg(h1), h1.max(), avg(h2), h2.max()])
	var c := w.city
	c.sync()
	var t := []
	for i in 1800:
		var p := w.town_pos(17 + fmod(i / 300.0, 6.0), 22)
		t.append(ms(func(): c.step(1 / 60.0, p)))
	t.sort()
	print("şehir adımı ort %.2f p95 %.2f p99 %.2f en çok %.2f" % [avg(t), t[1710], t[1782], t[-1]])
	var tris := 0
	print("dokular %.0f MB" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6))
	get_tree().quit()

func avg(a: Array) -> float:
	var s := 0.0
	for x in a:
		s += x
	return s / a.size()
