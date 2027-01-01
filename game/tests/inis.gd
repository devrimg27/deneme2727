extends "res://tests/garaj.gd"
## Işınlanma: taksi, arabadan inme ve kayıt açılışı oyuncuyu hiçbir yerde duvarın ya da arabanın içine koymaz.

func _sound(q: Vector3) -> bool:
	return m.world.inside(q) and not m.world.blocked(q, 0.3) and m.outside.city().thing_at(q, 0.28, false).is_empty()

func _ready() -> void:
	Game.autosave = false
	RenderingServer.render_loop_enabled = false
	Game.rng.seed = 5
	Game.new_game()
	Game.s.xp = Game.xp_for(30)
	Game.s.level_seen = 30
	Game.s.story = {"at": 99, "day": 0}
	Game.s.cash = 90000000
	m = load("res://main.tscn").instantiate()
	add_child(m)
	m.auto_turn = false
	await frames(10)
	m.go("walk")
	m.set_world("town")
	await frames(6)
	var o: Outside = m.outside
	# Haritadaki her yer
	m.harita._gather()
	var spots: Array = m.harita.spots.duplicate()
	for i in World.PARK.size():
		spots.append({"name": "satıcı " + World.PARK[i][4], "pos": City.spot(i).pos})
	var hits := []
	var far := []
	for q in spots:
		o.taxi(q.pos, q.name)
		calm()
		if not _sound(o.pos):
			hits.append([q.name, o.pos])
		if o.pos.distance_to(Vector3(q.pos.x, o.pos.y, q.pos.z)) > 14:
			far.append([q.name, o.pos.distance_to(q.pos)])
	expect(hits.is_empty(), "taksi %d yerde açığa bırakır %s" % [spots.size(), hits.slice(0, 5)])
	expect(far.is_empty(), "taksi hedefin yanına bırakır %s" % [far.slice(0, 5)])
	# Rastgele bırakılmış arabalar: yanına inilir, yanından taksiyle dönülür.
	var c := Game.make_car("poyraz")
	c.merge({"model": "poyraz", "bay": 0, "paid": 1, "spent": 1, "fuel": 90, "defects": [], "known": []}, true)
	Game.s.garage = [c]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var behind := 0
	hits = []
	far = []
	var n := 0
	var hug := 0
	while n < 700:
		var p := Vector3(rng.randf_range(-280, 930), 0, rng.randf_range(-290, 95))
		if not m.world.inside(p) or m.world.blocked(p, 1.3):
			continue
		# Yarısı duvar dibinde olsun.
		if n % 2 == 0 and not m.world.blocked(p, 3.0):
			continue
		n += 1
		hug += int(m.world.blocked(p, 3.0))
		c["out"] = [p.x, p.z, rng.randf() * TAU]
		o.city().sync()
		var q := o.landing(p, 4.5)
		if not _sound(q):
			hits.append(q)
		if q.distance_to(p) > 15:
			far.append([p, q])
		behind += int(not o.clear_way(p, q))
	expect(hits.is_empty(), "%d park yerinde (%d'i duvar dibi) taksi açığa bırakır %s" % [n, hug, hits.slice(0, 4)])
	expect(far.size() < 4 and behind < 4, "arabanın yanına, duvarın önüne bırakır (uzak %s, arkada %d)" % [far.slice(0, 4), behind])
	# Duvarın içinden başlayan kayıt
	hits = []
	n = 0
	while n < 120:
		var p := Vector3(rng.randf_range(-280, 900), 0, rng.randf_range(-290, 95))
		if not m.world.wall_at(p) or not m.world.inside(p):
			continue
		n += 1
		o.enter(p, 0.0)
		calm()
		if not _sound(o.pos) and o.pos.distance_to(p) < 39:
			hits.append(p)
	expect(hits.is_empty(), "duvar içinde kalmış kayıt sokağa çıkar %s" % [hits.slice(0, 4)])
	print("INIS TAMAM" if bad == 0 else "INIS BOZUK")
	get_tree().quit(int(bad > 0))
