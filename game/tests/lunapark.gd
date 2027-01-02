extends Node
## Lunapark: takvimi, eski kayıt, giriş (yaya geçer, araba geçmez), beş alet, çarpışan arabaların fiziği, atış, para, gün sonunda sökülmesi.
var bad := 0
var m

func expect(ok: bool, what: String) -> void:
	print("  tamam  " if ok else "HATA: ", what)
	bad += int(not ok)

func secs(s: float) -> void:
	for i in int(s * 60):
		await get_tree().process_frame

func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	_plan()
	_cars()
	await _live()
	print("LUNAPARK TAMAM" if bad == 0 else "LUNAPARK BOZUK %d" % bad)
	get_tree().quit(int(bad > 0))

func _plan() -> void:
	var on := []
	for d in range(1, 29):
		if Lunapark.here(d):
			on.append(d)
	expect(on == [3, 4, 5, 6, 17, 18, 19, 20, 24, 25, 26, 27], "28 günde üç kez gelir: %s" % [on])
	expect(on.all(func(d): return Hava.season(d) != 1) and Lunapark.here(31) and not Lunapark.here(30), "kışın gelmez, her yıl yinelenir")
	var clear := true
	for d in range(1, 60):
		Game.s.day = d
		clear = clear and Lunapark.next_day() >= d and Lunapark.here(Lunapark.next_day()) and Lunapark.about() != ""
	expect(clear, "haritada sıradaki geliş günü hep doğru")
	Game.s.day = 4
	Game.s.time = 11 * 60.0
	expect(Lunapark.here() and not Lunapark.open(), "öğleden önce kapalı")
	Game.s.time = 12 * 60.0 + 1
	expect(Lunapark.open(), "öğlen açılır")
	Game.s.erase("lunapark")
	expect(Lunapark.data().ayi == 0 and Game.s.has("lunapark"), "eski kayıtta defteri yokken de açılır")

func _cars() -> void:
	var a := Lunapark.Tos.new()
	a.gas = 1.0
	for i in 90:
		a.p = Vector2.ZERO
		Lunapark.roll(a, 1 / 60.0)
	expect(a.v.length() > 2.0 and a.v.length() < 5.0, "çarpışan araba yürüyüşten hızlı, koşudan yavaş: %.1f m/sn" % a.v.length())
	a = Lunapark.Tos.new()
	a.v = Vector2(3, 0)
	var b := Lunapark.Tos.new()
	b.p = Vector2(1.5, 0.2)
	var hit := Lunapark.bump(a, b)
	expect(not hit.is_empty() and hit[0] == a and b.v.x > 2.0 and a.v.x < 1.0 and absf(a.v.x + b.v.x - 3.0) < 0.001, "tokuşunca hız öbürüne geçer, momentum korunur")
	expect(a.p.distance_to(b.p) >= 1.71 and Lunapark.bump(a, b).is_empty(), "iki araba iç içe kalmaz, aynı tokuş iki kez sayılmaz")
	var s := 0.0
	a = Lunapark.Tos.new()
	a.gas = 1.0
	a.a = 0.4
	for i in 600:
		s = maxf(s, Lunapark.roll(a, 1 / 20.0))
	expect(s > 1.0 and absf(a.p.x) <= Lunapark.ARENA.x + 0.001 and absf(a.p.y) <= Lunapark.ARENA.y + 0.001, "takılan telefonda bile araba pistten çıkmaz")

func _aim(p: Lunapark) -> void:
	p._cans()
	var n := 0
	for k in p.cans.size():
		var c: Vector3 = p.cans[k].p + Vector3(0, 0.09, 0)
		var h := Lunapark.aimed(Lunapark.MUZZLE, (c - Lunapark.MUZZLE).normalized(), p.cans, p.balls)
		n += int(not h.is_empty() and h.kind == "teneke" and h.i == k)
	expect(n == p.cans.size() and n >= 10, "nişan alınan teneke vurulur: %d/%d" % [n, p.cans.size()])
	n = 0
	for k in p.balls.size():
		var h := Lunapark.aimed(Lunapark.MUZZLE, (p.balls[k].p - Lunapark.MUZZLE).normalized(), p.cans, p.balls)
		n += int(not h.is_empty() and h.kind == "balon" and h.i == k)
	expect(n == p.balls.size() and n > 0, "nişan alınan balon patlar: %d" % n)
	expect(Lunapark.aimed(Lunapark.MUZZLE, Vector3.UP, p.cans, p.balls).is_empty(), "havaya sıkınca ıska")

func _live() -> void:
	Game.s.day = 4
	Game.s.time = 14 * 60.0
	Game.s.story = {"at": 99, "day": 0}
	Game.s.cash = 50000
	m = load("res://main.tscn").instantiate()
	add_child(m)
	RenderingServer.render_loop_enabled = false
	while m.booting:
		await get_tree().process_frame
	m.outside.enter(Lunapark.gate() + Vector3(0, 0, 1.5), PI)
	await secs(1)
	var g: Lunapark = m.town.park
	m.modal.visible = false
	expect(g.up != null and g.things.size() > 10, "kuruldu: %d engel" % g.things.size())
	_aim(g)
	# Giriş: yaya dubaların arasından geçer, araba geçmez; her kapıya yürüyerek varılır.
	var city = m.town.city
	var z0 := Lunapark.gate().z
	var walk := false
	var car := true
	for k in range(-50, 51):
		var w := true
		var c := true
		for j in range(-30, 90):
			var q := Vector3(Lunapark.AT.x + k * 0.1, 0, z0 + j * -0.1)
			if m.town.blocked(q, 0.3) or not city.thing_at(q, 0.3).is_empty():
				w = false
			if m.town.blocked(q, 0.85) or not city.thing_at(q, 0.85).is_empty():
				c = false
		walk = walk or w
		car = car and not c
	expect(walk and car, "girişten yaya geçer, araba geçmez")
	for id in Lunapark.PUT:
		var q := Lunapark.door(id)
		expect(not m.town.blocked(q, 0.3) and city.thing_at(q, 0.3).is_empty() and g.near(q) == id, "%s: önünde durulur" % Lunapark.NAME[id])
	expect(m.town.surface(Lunapark.AT) == "asfalt" and absf(m.town.ground(Lunapark.AT)) < 0.01, "alan düz asfalt")
	for id in ["dolap", "araba", "gemi", "fincan"]:
		var was := int(Game.s.cash)
		m.outside.pos = Lunapark.door(id)
		await secs(0.2)
		g.start(m, id, Lunapark.PRICE[id])
		expect(m.screen == "lunapark" and int(Game.s.cash) == was - Lunapark.PRICE[id], "%s: para ödenir, binilir" % id)
		var top := -INF
		var low := INF
		for i in int(g.total * 60) + 120:
			if g.ride == "":
				break
			top = maxf(top, g.eye().origin.y)
			low = minf(low, g.eye().origin.y)
			await get_tree().process_frame
		expect(g.ride == "" and m.screen == "walk" and m.outside.pos.distance_to(Lunapark.door(id)) < 1.5, "%s: süresi bitince kapıda inilir (göz %.1f–%.1f m)" % [id, low, top])
		if id == "dolap":
			expect(top > 20.0, "dönme dolap bir turda tepeye çıkar")
		elif id == "gemi":
			expect(top - low > 2.0, "gondol sallanır")
		m.modal.visible = false
	# Erken inmek de olur, geri tuşu da.
	g.start(m, "dolap", 150)
	await secs(0.5)
	m._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await secs(0.2)
	expect(g.ride == "" and m.screen == "walk", "geri tuşu aletten indirir")
	# Atış: on mermi on teneke; ayı rafa.
	m.outside.pos = Lunapark.door("atis")
	g.start(m, "atis", 200)
	await secs(0.3)
	for k in 10:
		var c: Vector3 = g.cans[k].p + Vector3(0, 0.09, 0) - Lunapark.MUZZLE
		# El titrer: sallantı çıkarılır.
		await secs(0.6)
		var sway := Vector2(sin(g.clock * 1.1) * 0.006 + sin(g.clock * 2.7) * 0.002, sin(g.clock * 1.7) * 0.005)
		g.look = Vector2(atan2(-c.x, -c.z), atan2(c.y, Vector2(c.x, c.z).length())) - sway - Vector2(0, g.kick)
		g.fire()
	expect(g.score == 10, "10 mermi 10 teneke: %d" % g.score)
	await secs(1.5)
	expect(g.ride == "" and Lunapark.data().ayi == 1 and Lunapark.data().atis == 10, "oyuncak ayı kazanılır, rekor yazılır")
	m.modal.visible = false
	g.start(m, "seker", 80)
	await secs(0.5)
	expect(g.sweet > 0, "pamuk şeker elde")
	# Parasız binilmez.
	Game.s.cash = 10
	g.start(m, "gemi", 150)
	expect(g.ride == "" and int(Game.s.cash) == 10, "parası yetmeyen binemez")
	# Gidince alan boş, yol açık.
	Game.s.day = 7
	await secs(0.5)
	expect(g.up == null and city.thing_at(Lunapark.AT + Lunapark.PUT.dolap[0], 0.3).is_empty(), "gün bitince sökülür, alan boş kalır")
	Game.s.day = 17
	await secs(0.5)
	expect(g.up != null, "sonraki gelişinde yeniden kurulur")
