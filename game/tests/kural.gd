extends Node3D
## Polis, ambulans, radar, ceza. SHOTS verilirse resim çeker (--fixed-fps ister).
var bad := []
func check(ok: bool, t: String) -> void:
	print("TAMAM " if ok else "HATA  ", t)
	if not ok:
		bad.append(t)

func _ready() -> void:
	seed(int(OS.get_environment("TOHUM")) if OS.has_environment("TOHUM") else 3)
	Game.autosave = false
	Game.new_game()
	Game.rng.seed = 3
	var w := World.new()
	add_child(w)
	w.town()
	var c := w.city
	if OS.has_environment("TOHUM"):
		c.rng.seed = int(OS.get_environment("TOHUM"))
	var r := w.rules
	print("levha ", r.get_meta("signs"), " radar yeri ", r.radar_spots().size())
	check(r.get_meta("signs") > 25 and r.radar_spots().size() > 8, "levhalar ve radar yerleri var")
	for d in 30:
		Game.s.day = d + 1
		r.new_day()
		if r.radars.size() == 0 or r.radars.any(func(q): return w.limit(q.cell) < 70):
			check(false, "gün %d radarı yanlış" % d)
	check(c.parked.filter(func(q): return q.has("cop")).size() in [2, 3, 4], "günde birkaç polis arabası durur")
	if OS.has_environment("SHOTS"):
		await _shots(w)
		get_tree().quit()
		return
	c.next_crash = 1e9 # kaza yapanların arkasında beklemesi doğal
	# Ambulans on kere çağrılır: yetişsin, takılmasın, kimseye girmesin.
	var me := w.town_pos(18, 19) + Vector3(0, 0, -6.2)
	var came := 0
	var worst := 0.0
	var locked := 0.0
	var clash := 0
	var red := 0
	var crossed := 0
	for n in 10:
		c.next_ambulance = 1e9
		var a := c.call_out("ambulans", me)
		if a.is_empty():
			continue
		var best := 999.0
		var t := 0.0
		while c.siren == a and t < 120:
			var was := c.traffic.map(func(q): return [q, q.cell])
			c.step(0.05, me)
			t += 0.05
			best = minf(best, a.pos.distance_to(me))
			worst = maxf(worst, a.wait)
			for q in c.traffic:
				if q.wait > locked and q.crash <= 0 and City.has_light(q.cell + World.DIRS[q.out]) == false:
					locked = q.wait
			if OS.has_environment("AYRINTI"):
				for q in c.traffic:
					if q.wait > 40 and fmod(q.wait, 20.0) < 0.05:
						print("   . ", [q.get("kind", ""), q.cell, q.dir, q.out, snappedf(q.t, 0.01), snappedf(q.side, 0.1), snappedf(q.wait, 0.1), c.claims.get(q.cell + World.DIRS[q.out], []).map(func(o): return [o.get("kind", ""), o.cell, o.go, snappedf(o.wait, 0.1)])], c.traffic.filter(func(o): return o != q and o.pos.distance_to(q.pos) < 14).map(func(o): return [o.get("kind", ""), o.cell, o.dir, o.out, snappedf(o.t, 0.01), snappedf(o.side, 0.1), snappedf(o.wait, 0.1)]))
			for q in was:
				if (q[0].cell - q[1]).length() == 1 and City.has_light(q[0].cell) and c.light(q[0].cell, q[0].dir) == 0:
					if q[0].get("siren", false):
						crossed += 1
					elif not q[0].has("kind"):
						red += 1
			for o in c.traffic:
				if o != a and a.has("angle") and o.has("angle") and o.crash <= 0 and _hit(a, o):
					clash += 1
					if clash % 60 == 1:
						print("    çarpışma ", o.get("kind", "araba"), " hız ", snappedf(a.v, 0.1), "/", snappedf(o.v, 0.1), " yan ", snappedf(a.side, 0.1), "/", snappedf(o.side, 0.1), " yön ", a.dir, a.out, "/", o.dir, o.out, " t ", snappedf(a.t, 0.01), "/", snappedf(o.t, 0.01), " kare ", a.cell, o.cell, " bekle ", snappedf(a.wait, 0.1), "/", snappedf(o.wait, 0.1), " geç ", a.pass, o.pass)
		came += int(best < 26)
		print("  ambulans ", n, " en yakın ", snappedf(best, 0.1), " süre ", snappedf(t, 1), " yol ", a.cell)
		if a in c.traffic:
			c.leaving.append(a)
		c.step(0.05, me)
	check(came >= 9, "ambulans yanına gelir (%d/10)" % came)
	check(worst < 12, "ambulans takılmaz (%.1f sn)" % worst)
	check(locked < 90, "hiçbir araba kavşakta kilitlenmez (%.0f sn)" % locked)
	check(clash < 60, "ambulans kimsenin içinden geçmez (%d kare)" % clash)
	check(crossed > 3, "ambulans kırmızıda durmaz (%d)" % crossed)
	check(red == 0, "ötekiler kırmızıda durur")
	# Ambulansa çarpıp yanında durunca da takılmaz; hastayı alıp gider.
	var picked := 0
	var freed := 0
	var stuck := 0.0
	for n in 6:
		c.next_ambulance = 1e9
		var a := c.call_out("ambulans", me)
		var t := 0.0
		var hit := false
		var mine := Vector3.ZERO
		var took := false
		var went := 0.0 # hastaneye giderken aynı sokaktan yine geçebilir: en çok uzaklaştığı sayılır
		while not a.is_empty() and a in c.traffic and t < 100 and not a.get("done", false):
			c.step(0.05, me)
			t += 0.05
			if not hit and a.car and a.crash <= 0 and a.pos.distance_to(me) < (60 if n % 2 else 40):
				hit = true
				var f := Vector3(cos(a.angle), 0, -sin(a.angle))
				# Araba ambulansın tam arkasına dayanmış ya da yanına sürtmüş kalır.
				mine = a.pos - f * 3.0 if n < 3 else a.pos + Vector3(-f.z, 0, f.x) * 1.9
				c.shove(a, f * 1.2, a.pos - f * 2.0, 9.0)
				c.hazard_car = true
				c.hazards = City.body_of(mine, a.angle)
			took = took or not c.rescue.is_empty()
			if hit:
				went = maxf(went, a.pos.distance_to(mine))
			if a.crash <= 0:
				stuck = maxf(stuck, a.wait)
		picked += int(took)
		freed += int(went > 25)
		print("  çarpılan ambulans ", n, " vuruldu ", hit, " hasta ", took, " uzaklaştı ", snappedf(went, 1), " süre ", snappedf(t, 1), " bekleme ", snappedf(stuck, 0.1))
		c.hazards = []
		c.hazard_car = false
		if a in c.traffic:
			c.leaving.append(a)
		c.siren = {}
		for k in 12:
			c.step(0.05, me)
	check(freed == 6, "çarpılan ambulans yoluna devam eder (%d/6)" % freed)
	check(picked >= 5, "ambulans hastayı alır (%d/6)" % picked)
	check(stuck < 15, "çarpışmadan sonra takılmaz (%.1f sn)" % stuck)
	c.next_crash = 25.0
	# Devriye gelir gider
	c.next_patrol = 0
	for k in 6: # görev arabalarına altı adımda bir bakılır
		c.step(0.05, me)
	check(c.traffic.any(func(q): return q.get("kind", "") == "polis"), "devriye çıkar")
	# Kırmızı ışık: polis yoksa ceza yok, varsa var.
	var got := []
	r.fined.connect(func(k, cost, text, cop): got.append([k, cost]))
	var lit := Vector2i(24, 19)
	check(City.has_light(lit), "kavşakta ışık var")
	while c.light(lit, 0) != 0:
		c.clock += 0.5
	var p := w.town_pos(lit.x, lit.y)
	for q in c.traffic + c.parked:
		if q.has("cop") or q.get("kind", "") == "polis":
			q.pos = Vector3(900, 0, 900)
	r.last = lit - Vector2i(1, 0)
	r.watch(p - Vector3(6.5, 0, 0), 0.0, 40, 0.02)
	check(got.is_empty(), "polis yoksa kırmızıda ceza yazılmaz")
	c.parked[0].merge({"cop": true, "pos": p + Vector3(18, 0, 0), "car": Node3D.new()}, true)
	r.last = lit - Vector2i(1, 0)
	r.watch(p - Vector3(6.5, 0, 0), 0.0, 40, 0.02)
	check(got.size() == 1 and got[0] == ["isik", Kural.RED_FINE], "polis görürse ceza yazar")
	c.parked[0].car.free()
	c.parked[0].car = null
	# Garajından kırmızıda çıkana polis de olsa ceza yok.
	var ev := w.cell_of(Vector3(0, 0, -28))
	var bekci := {"c": City.service_car("polis", 9), "pos": Vector3(6, 0, -24), "angle": 0.0, "car": null, "man": null, "cop": true}
	for n in 400:
		if c.light(ev, 1) == 0:
			break
		c.step(0.1, Vector3(0, 0, -36))
	bekci.car = Node3D.new()
	c.parked.append(bekci)
	var once := got.size()
	r.wait = 0.0
	r.last = w.cell_of(Vector3(0, 0, -42))
	r.watch(Vector3(0, 0, -33), -PI / 2, 20, 0.02)
	check(City.has_light(ev) and c.light(ev, 1) == 0 and not c.police_near(Vector3(0, 0, -33)).is_empty() and got.size() == once, "garajdan çıkana kırmızı ışık cezası yazılmaz")
	c.parked.erase(bekci)
	bekci.car.free()
	got.clear()
	var rd: Dictionary = r.radars[0]
	r.watch(w.town_pos(rd.cell.x, rd.cell.y), 0.0, w.limit(rd.cell), 0.02)
	check(got.is_empty(), "sınırda giden radara yakalanmaz")
	rd.hit = 0.0
	r.watch(w.town_pos(rd.cell.x, rd.cell.y), 0.0, w.limit(rd.cell) * 1.4, 0.02)
	r.watch(w.town_pos(rd.cell.x, rd.cell.y), 0.0, w.limit(rd.cell) * 1.4, 0.02)
	check(got == [["radar", 7000]], "hızlı giden radara bir kere yakalanır %s" % [got])
	print("SONUÇ: HEPSİ GEÇTİ" if bad.is_empty() else "HATA " + ", ".join(bad))
	get_tree().quit(bad.size())

## İki araba (4.4 x 1.8) iç içe mi?
func _hit(a: Dictionary, b: Dictionary) -> bool:
	if a.pos.distance_to(b.pos) > 5:
		return false
	for q in [[a, b], [b, a]]:
		var f := Vector3(cos(q[0].angle), 0, -sin(q[0].angle))
		var g := Vector3(cos(q[1].angle), 0, -sin(q[1].angle))
		for ax in [f, Vector3(-f.z, 0, f.x)]:
			var half: float = (2.1 if ax == f else 0.85) + absf(g.dot(ax)) * 2.1 + absf(Vector3(-g.z, 0, g.x).dot(ax)) * 0.85
			if absf((b.pos - a.pos).dot(ax)) > half:
				return false
	return true

func _shots(w: World) -> void:
	RenderingServer.render_loop_enabled = false
	var we := WorldEnvironment.new()
	var e := Environment.new()
	we.environment = e
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = PanoramaSkyMaterial.new()
	e.sky.sky_material.panorama = load("res://env/gok.hdr")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(we)
	var l := DirectionalLight3D.new()
	l.directional_shadow_max_distance = 70
	l.shadow_enabled = true
	add_child(l)
	World.daylight(e, l, 0.0)
	var cam := Camera3D.new()
	cam.fov = 55
	cam.far = 900
	add_child(cam)
	var n := 0
	var views := []
	var rd: Dictionary = w.rules.radars[0]
	var out := Vector3(rd.pos.x, 0, rd.pos.z)
	var cop: Dictionary = w.city.parked.filter(func(q): return q.has("cop") and not q.has("civil"))[0]
	views.append([(w.town_pos(rd.cell.x, rd.cell.y) + out) / 2 + (cop.pos - out).normalized() * -11 + Vector3(0, 2, 0), out + Vector3(0, 1.2, 0)])
	var g := Vector3(cos(cop.angle), 0, -sin(cop.angle))
	views.append([cop.pos + g * 5 + Vector3(g.z, 0, -g.x) * 4 + Vector3(0, 1.7, 0), cop.pos + Vector3(0, 0.8, 0)])
	for q in views:
		await _snap(w, cam, q[0], q[1], n)
		n += 1
	for kind in ["ambulans", "polis"]:
		w.city.next_ambulance = 1e9
		w.city.next_patrol = 1e9
		var me := w.town_pos(24, 21)
		var a := w.city.call_out(kind, me, true, 20, 60)
		var side := 1.0
		for k in 900:
			w.city.step(0.05, a.pos)
			if a.car and a.v > 5 and a.dir == a.out and k > 60:
				break
		a["flash"] = 5.0
		w.city.clock = ceilf(w.city.clock) + 0.05
		var f := Vector3(cos(a.angle), 0, -sin(a.angle))
		await _snap(w, cam, a.pos + f * 6.5 + Vector3(-f.z, 0, f.x) * 3.6 + Vector3(0, 1.9, 0), a.pos + Vector3(0, 0.9, 0), n)
		n += 1
		await _snap(w, cam, a.pos - f * 11 + Vector3(-f.z, 0, f.x) * 1.5 + Vector3(0, 2.6, 0), a.pos + f * 6 + Vector3(0, 1.0, 0), n)
		n += 1

func _snap(w: World, cam: Camera3D, at: Vector3, to: Vector3, n: int) -> void:
	cam.look_at_from_position(at, to)
	for f in 14:
		w.city.step(0.0, at)
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for f in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/s%d.png" % [OS.get_environment("SHOTS"), n])
	RenderingServer.render_loop_enabled = false
