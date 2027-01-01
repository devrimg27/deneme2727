extends "res://tests/garaj.gd"
## Dükkân içleri: her biri açılır, ışığı pişmiştir, esnaf ve yazılar yerindedir, kapıdan çıkılır.
## SHOTS=klasör resim çeker. BAK=kafe,banka yalnız onlar. SAAT, KADEME garaj.gd ile aynı.

func _ready() -> void:
	Game.autosave = false
	RenderingServer.render_loop_enabled = false
	Game.rng.seed = 21
	Game.new_game()
	Game.s.xp = Game.xp_for(30)
	Game.s.level_seen = 30
	Game.s.story = {"at": 99, "day": 0}
	var saat := float(OS.get_environment("SAAT")) if OS.has_environment("SAAT") else 660.0
	Game.s.time = saat
	m = load("res://main.tscn").instantiate()
	add_child(m)
	m.ctl.auto = true
	m.auto_turn = false
	if OS.has_environment("KADEME"):
		Game.s.gfx = "elle"
		m.quality(int(OS.get_environment("KADEME")))
	await frames(10)
	m.go("walk")
	await frames(10)
	m.set_world("town")
	await frames(4)
	expect(get_tree().get_nodes_in_group("ic_sokak").size() == Ic.STREET.size(), "sokaktaki pişmiş odaların hepsi yerinde")
	var bak := OS.get_environment("BAK").split(",", false)
	for id in Ic.ODA:
		if not bak.is_empty() and not id in bak:
			continue
		Game.s.time = saat
		m.places.back_to = Callable()
		match id:
			"parca": m.go("parts")
			"banka": m.go("bank")
			"kafe": m.go("kafe")
			"kuafor": m.go("kuafor")
			"hurda":
				Game._make_wrecks()
				m.go("scrap")
			"dugun":
				Aile.data().merge({"tier": 1, "wed": Game.s.day, "step": 1}, true)
				m.yuva.begin()
			"ev":
				Aile.data().married = Game.s.day
				m.yuva.enter_home()
		calm()
		await frames(20)
		var w: World = m.world
		expect(w.ic != null and w.ic.skins.size() >= 3, "%s pişmiş odayla açılır" % id)
		expect(w.photo == "mekan_" + id and ResourceLoader.exists("res://env/%s.hdr" % w.photo) and ResourceLoader.exists("res://env/yansima_%s.jpg" % w.photo), "%s çevre ışığı var" % id)
		expect(w.find_children("*", "Human", true, false).size() > 0 or not w.get_children().filter(func(x): return x is Human).is_empty(), "%s içinde insan var" % id)
		await snap("m_" + id)
		if id in ["dugun", "ev"]:
			m.yuva.leave()
		else:
			m.home()
		await frames(8)
		expect(not is_instance_valid(w) or m.world != w, "%s çıkılır" % id)
	print("MEKAN TAMAM" if bad == 0 else "MEKAN BOZUK %d" % bad)
	get_tree().quit(int(bad > 0))
