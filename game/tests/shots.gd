extends Node
## Arayüzü baştan sona oynar ve ekran görüntüsü alır.

var out := OS.get_environment("SHOTS")
var m

func snap(n: String) -> void:
	# Çizim yalnız görüntü alırken açık: --fixed-fps 60 ile çalıştır. GPU parçacığı eklenirse bunu kaldır.
	await frames(6)
	RenderingServer.render_loop_enabled = true
	await frames(16 if n == "2_ilanlar" else 4)
	await RenderingServer.frame_post_draw
	if out != "":
		get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")
	RenderingServer.render_loop_enabled = false

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func close() -> void:
	m.modal.visible = false

func find_button(root: Node, text: String) -> Button:
	for b in root.find_children("*", "Button", true, false):
		if b.text.begins_with(text) and b.is_visible_in_tree() and not b.disabled:
			return b
	return null

func press(text: String) -> void:
	var b := find_button(m.ui, text)
	assert(b != null, "düğme yok: " + text)
	if b == null:
		print("HATA düğme yok: ", text)
		get_tree().quit(1)
		return
	b.pressed.emit()
	await frames(2)

func expect(ok: bool, what: String) -> void:
	print("  tamam  " if ok else "  HATA   ", what)
	if not ok:
		get_tree().quit(1)

func touch(at: Vector2, to := Vector2.INF) -> void:
	var xf := get_viewport().get_screen_transform()
	var e := InputEventScreenTouch.new()
	e.pressed = true
	e.position = xf * at
	Input.parse_input_event(e)
	await frames(2)
	if to != Vector2.INF:
		for i in 10:
			var d := InputEventScreenDrag.new()
			d.position = xf * at.lerp(to, (i + 1) / 10.0)
			d.relative = xf.basis_xform((to - at) / 10.0)
			Input.parse_input_event(d)
			await frames(1)
	e = InputEventScreenTouch.new()
	e.pressed = false
	e.position = xf * (at if to == Vector2.INF else to)
	Input.parse_input_event(e)
	await frames(3)

func tap(text: String) -> void:
	await touch(find_button(m.ui, text).get_global_rect().get_center())

## Gerçek dokunma olaylarıyla: dokun, kaydır, çevir, geri tuşu.
func _touch_test() -> void:
	# Masaüstünde dokunmatik ekran yok; kaydırma alanı ancak varsa parmakla kayar.
	Input.emulate_touch_from_mouse = true
	await tap("Tamam usta")
	expect(not m.modal.visible, "dokunma pencereyi kapatır")
	await tap("Telefon")
	expect(m.screen == "market", "dokunma ekran değiştirir")
	await tap("Tamam usta")
	var mid: Vector2 = m.scroll.get_global_rect().get_center()
	await touch(mid, mid - Vector2(0, 400))
	expect(m.scroll.scroll_vertical > 100 and m.screen == "market", "ilanlar parmakla kayar")
	await frames(60)
	m.scroll.scroll_vertical = 0
	await frames(3)
	await tap("Gidip bak")
	expect(m.screen == "inspect", "ilana dokununca araca gidilir")
	await tap("Tamam usta")
	var y0: float = m.yaw
	await touch(Vector2(300, 1250), Vector2(700, 1250))
	expect(absf(m.yaw - y0) > 0.5, "sürükleyince kamera döner")
	var left: int = m.cur.patience
	await tap("Aracın altı")
	expect(m.cur.patience == left - 1, "etikete dokununca kontrol yapılır")
	m.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	expect(m.screen == "market", "geri tuşu çalışır")
	m.yaw = 0.65
	Input.emulate_touch_from_mouse = false

func _ready() -> void:
	Game.autosave = false
	Game.rng.seed = 21
	Game.new_game()
	if not load("res://scripts/main.gd").can_instantiate():
		get_tree().quit(1)
		return
	m = load("res://main.tscn").instantiate()
	add_child(m)
	m.auto_turn = false
	# PART=1, 2 ya da 3: parçalar birbirinden bağımsızdır, aynı anda çalıştırılabilir. Boşsa hepsi.
	var part := OS.get_environment("PART")
	if part in ["", "1"]:
		await _part_buy_drive()
	if part in ["", "2"]:
		await _part_garage()
	if part in ["", "5"]:
		await _part_models()
	if part in ["", "4"]:
		await _part_hands()
	if part in ["", "3"]:
		await _part_worlds()
	print("ARAYÜZ TURU TAMAM ", part)
	get_tree().quit(0)

func _part_buy_drive() -> void:
	await snap("1_hosgeldin")
	await _touch_test()
	await snap("2_ilanlar")
	var c: Dictionary = Game.s.market[0]
	c.model = "yoruk"; c.defects = ["dirt", "fog", "oil", "brakes", "hood"]; c.known = ["dirt", "fog"]; c.color = "Kiremit"
	await press("Gidip bak")
	close()
	await snap("3_kontrol")
	await press("Çalıştır")
	m.yaw = 2.4
	await frames(40)
	await snap("4_duman")
	await press("Yağ çubuğu")
	m.yaw = 0.8
	await frames(30)
	await snap("5_kaput")
	await press("Pazarlık et")
	close()
	await snap("6_pazarlik")
	Game.s.cash = 900000
	m.offer_val = c.ask
	await press("Teklif ver")
	await snap("7_alindi")
	await press("Kendim süreyim")
	await frames(75)
	await snap("31_binis")
	await frames(110)
	expect(m.screen == "drive", "kapıdan binip yola çıkılır")
	close()
	await snap("21_surus")
	m.cabin = true
	await snap("32_iceriden")
	m.cabin = false
	await frames(3)
	m.set_process(false)
	m.car_node.lights(true, true)
	await snap("33_fren")
	m.set_process(true)
	m.car_node.refresh(m.cur)
	var p0: Vector2 = m.drive.pos
	Input.emulate_touch_from_mouse = false
	var g: Vector2 = m.pad.pedal(1).get_center()
	var xf := get_viewport().get_screen_transform()
	var e1 := InputEventScreenTouch.new()
	e1.index = 1; e1.pressed = true; e1.position = xf * g
	Input.parse_input_event(e1)
	var e2 := InputEventScreenTouch.new()
	e2.index = 0; e2.pressed = true; e2.position = xf * m.pad.track().get_center()
	Input.parse_input_event(e2)
	await frames(150)
	expect(m.drive.kmh() > 15 and m.drive.pos.distance_to(p0) > 8, "gaz parmağıyla araba gider")
	var d2 := InputEventScreenDrag.new()
	d2.index = 0; d2.position = xf * (m.pad.track().get_center() + Vector2(200, 0))
	Input.parse_input_event(d2)
	await frames(4)
	expect(m.pad.steer > 0.5 and m.pad.gas > 0.9, "iki parmak aynı anda çalışır")
	await frames(25)
	await snap("22_viraj")
	for q in [e1, e2]:
		q.pressed = false
		Input.parse_input_event(q)
	await frames(200)
	# Kaldırıma dik dalınca yolda kalmalı, geri vitesle kurtulmalı.
	var hit: Vector3 = m.world.town_pos(World.GARAGE.x - 1, World.GARAGE.y + 1)
	m.drive.setup(c); m.drive.set_velocity(Vector2.ZERO); m.drive.angle = -PI / 2; m.drive.pos = Vector2(hit.x, hit.z)
	m.pad.set_process(false); m.pad.set_process_input(false)
	m.pad.gas = 1.0; m.pad.brake = 0.0; m.pad.steer = 0.0
	await frames(240)
	var stuck: Vector2 = m.drive.pos
	expect(m.world.drivable(Vector3(stuck.x, 0, stuck.y)) and stuck.distance_to(Vector2(hit.x, hit.z)) < 40, "kaldırım arabayı tutar")
	m.pad.gas = 0.0; m.pad.brake = 1.0
	await frames(240)
	expect(m.drive.pos.distance_to(stuck) > 2, "geri vitesle kurtulur")
	m.pad.brake = 0.0
	m.pad.set_process(true); m.pad.set_process_input(true)
	m.drive_acc = 0.0
	c.fuel = 40
	var at: Vector3 = m.world.town_pos(World.STATION.x, World.STATION.y - 1)
	m.drive.setup(c); m.drive.set_velocity(Vector2.ZERO); m.drive.angle = 0; m.drive.pos = Vector2(at.x, at.z + 3)
	await frames(90)
	await snap("23_benzinlik")
	await press("Benzin doldur")
	expect(c.fuel == 100, "benzin dolar")
	at = m.world.town_pos(World.GARAGE.x, World.GARAGE.y + 1)
	m.drive.pos = Vector2(at.x, at.z)
	await frames(10)
	await press("Garaja gir")
	expect(m.screen == "garage", "garaja sürerek girilir")
	close()
	m.modal.visible = false

func _part_garage() -> void:
	close()
	var c := Game.make_car()
	c.model = "yoruk"; c.defects = ["dirt", "fog", "oil", "brakes", "hood"]; c.known = c.defects.duplicate(); c.color = "Kiremit"
	c["mastered"] = true
	Game.s.garage = [c]
	Game.s.day = 1
	m.go("garage", c)
	close()
	await press("Özelleştir")
	close()
	Game.s.cash = 5000000
	Game.s.xp = 2000
	m.draw_screen()
	for q in [["engine", 3], ["exhaust", 2], ["susp", 2], ["film", 1]]:
		for i in q[1]:
			await m._tune(q[0])
	expect(Game.mod(c, "engine") == 3 and Game.power(c) > Data.MODELS[c.model].hp * 1.5, "motor yükseltilir")
	m.yaw = 2.6
	await snap("24_atolye")
	await press("Boya ve renk")
	m.set_meta("col", "Turkuaz"); m.set_meta("matte", true); m.draw_screen()
	m.yaw = 0.7
	await snap("25_boya")
	await press("Vazgeç")
	m.go("garage", c)
	Game.s.xp = 200
	Game.s.cash = 800000
	close()
	await snap("8_garaj")
	Game.repair(c, "dirt")
	Game.repair(c, "fog")
	m.draw_screen()
	await snap("11_temiz")
	await press("Satışa çıkar")
	close()
	await snap("12_ilan_ver")
	await press("Dürüstçe yaz")
	await press("Günü bitir")
	await press("Güne başla")
	await press("Alıcılar")
	await snap("13_alicilar")
	await press("Sat")
	await snap("14_satildi")

func _part_worlds() -> void:
	close()
	var sc := Game.make_car()
	sc.model = "karayel"; sc.defects = []; sc.color = "Beyaz"
	for i in World.STREETS.size():
		sc.id = i
		m.go("inspect", sc)
		close()
		await snap("30_sokak%d" % i)
	for k in ["poyraz", "kervan", "firtina"]:
		var x := Game.make_car()
		x.model = k; x.defects = []; x.color = "Turkuaz" if k == "poyraz" else "Hardal"
		Game.s.garage = [x]
		close()
		m.go("garage", x)
		close()
		await snap("15_" + k)
	var f: Dictionary = m.cur
	f.defects = ["dirt", "fog", "hood"]
	m.car_node.refresh(f)
	await snap("16_kirli")
	f.defects = []
	m.yaw = 3.7
	m.car_node.refresh(f)
	await snap("17_arka")
	m.go("inspect", f)
	m.yaw = 0.65
	close()
	await snap("18_kontrol")
	Game.s.garage = []
	Game.s.cash = 3000000
	Game.s.day = 3
	Game._make_lots()
	m.go("map")
	await snap("20_harita")
	await press("MEZAT")
	close()
	await snap("26_mezat")
	await press("Kepengi aç")
	await frames(90)
	await snap("27_kepenk")
	for k in 60:
		var bb: Button = null
		for q in m.foot.get_children():
			if q.text.begins_with("+") and not q.disabled:
				bb = q
		if bb:
			bb.pressed.emit()
		await frames(40)
		if k == 3:
			await snap("28_artirma")
		if m.modal.visible or m.auc.is_empty():
			break
	expect(Game.s.lots[0].done, "mezat sonuçlanır")
	await snap("29_sonuc")
	close()
	Game.s.lots = []
	m.auc = {}
	m.go("map")
	var n0: int = Game.s.market.filter(func(q): return not q.gone).size()
	await frames(3)
	expect(m.pins.get_child_count() == n0 + 1, "haritada garaj ve bütün ilanlar var")
	await tap("USTA GARAJ")
	expect(m.screen == "garage", "haritadan garaja gidilir")
	m.go("catalog")
	await snap("19_katalog")
	if OS.get_environment("ICON") != "":
		RenderingServer.render_loop_enabled = true
		var vp: SubViewport = m.thumb_vp
		vp.size = Vector2i(512, 512)
		var ic: Camera3D = vp.get_child(0)
		ic.environment.background_color = Color("f5b81c")
		ic.fov = 32
		var y := Game.make_car()
		y.model = "poyraz"; y.color = "Kiremit"; y.defects = []
		vp.add_child(Car.new().build(y))
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await frames(4)
		vp.get_texture().get_image().save_png(OS.get_environment("ICON"))


## Parmak gibi basıp sürükler.
func rub(a: Vector2, b: Vector2, steps := 6) -> void:
	m.work.press(a)
	for i in steps:
		m.work.drag(a.lerp(b, float(i + 1) / steps), (b - a) / steps)
	m.work.release()
	await frames(1)

func scrub_all(name_: String, shot_at := 6) -> void:
	var k: String = m.work.kind
	for n in 70:
		var mid: float = m.screen_at(Vector3(0, 0.6, 0)).y
		var y: float = mid - 260 + (n * 97) % 520
		await rub(Vector2(60, y), Vector2(1020, y + 40), 10)
		if n == shot_at:
			m.foam.jet = Vector2(480, mid)
			await snap(name_)
		if m.work.kind != k:
			print("    ", k, " ", n + 1, " sürtmede bitti")
			return
		if n % 8 == 7:
			m.work.turn += PI / 3
			await frames(30)
	print("    ", k, " kapsama ", m.work.prog)

func nut_taps() -> void:
	var ph: String = m.work.phase
	for i in 12:
		if m.work.phase != ph:
			return
		for q in m.work.nuts:
			if q.in == (ph == "loosen"):
				m.work.press(m.screen_at(m.work.node.get_parent().to_global(q.at)))
				await frames(3)
				break

func _part_hands() -> void:
	close()
	var c := Game.make_car()
	c.id = 900
	c.model = "poyraz"; c.color = "Beyaz"; c.defects = ["dirt", "fog", "lamp", "bumper", "oil", "tires", "brakes"]; c.known = c.defects.duplicate()
	c["mastered"] = true
	c.fuel = 60
	Game.s.garage = [c]
	Game.s.cash = 900000
	Game.s.day = 1
	m.go("garage", c)
	close()
	m.auto_turn = false
	m.yaw = 0.75
	await snap("40_garaj")
	# Parçaya gerçek dokunuş.
	var n: Car = m.car_node
	for q in ["doorr", "hood"]:
		var b: AABB = n.parts[q].get_meta("box")
		await m.tap_part(m.screen_at(n.parts[q].to_global(b.get_center() + (Vector3(0.1, -0.2, 0) if q == "doorr" else Vector3(0, b.size.y * 0.4, 0.2)))))
		expect(n.opened.get(q, false), "dokununca açılır: " + q)
	await frames(35)
	await snap("41_acik")
	await press("Yıka")
	await frames(40)
	await scrub_all("42_kopuk")
	expect(m.work.kind == "water", "köpükten sonra su gelir")
	await scrub_all("43_su", 5)
	expect(not "dirt" in c.defects, "yıkayınca kir gider")
	await press("Parlat")
	await frames(40)
	for i in 110:
		if m.work.kind == "":
			break
		var l: Vector2 = m.screen_at(m.car_node.parts["lampl" if i % 2 else "lampr"].global_position)
		await rub(l + Vector2(-30, 0), l + Vector2(35, 5))
	expect(not "fog" in c.defects, "ovunca far açılır")
	for job in [["wheel", "brakes"], ["lamp", "lamp"], ["bumper", "bumper"], ["engine", "oil"]]:
		m.work.unbolt(job[0], c)
		close()
		await frames(50)
		await snap("50_%s" % job[0])
		await nut_taps()
		expect(m.work.phase == "pull", job[0] + ": somunlar sökülür")
		await frames(20)
		m.work.press(Vector2.ZERO)
		await frames(40)
		await snap("51_%s" % job[0])
		var cash: int = Game.s.cash
		await press("Sıfır")
		expect(not job[1] in c.defects and Game.s.cash < cash, job[0] + ": yeni parça kusuru giderir")
		if job[0] == "wheel":
			await press("Türbin")
			expect(c.rim == "turbin", "jant değişir")
		else:
			await press("Parçayı yerine tak")
		await frames(50)
		await nut_taps()
		expect(m.screen == "garage" and m.work.kind == "", job[0] + ": iş biter")
		await frames(25)
	await snap("44_bitti")
	c.color = "Beyaz"
	await press("Özelleştir")
	close()
	await press("Boya ve renk")
	m.set_meta("col", "Gece mavisi"); m.set_meta("matte", false); m.draw_screen()
	await press("Gece mavisi boya")
	await frames(40)
	await scrub_all("45_boya", 5)
	expect(m.screen == "garage" and c.color == "Gece mavisi", "tabancayla boyanır")
	await snap("46_boyandi")
	# Test sürüşü
	var t := Game.make_car()
	t.model = "yoruk"; t.id = 901; t.defects = ["gearbox"]; t.known = []; t.patience = 4
	m.go("inspect", t)
	close()
	await press("Test sürüşü")
	await frames(180)
	expect(m.screen == "drive" and m.trip == "test" and t.patience == 2, "test sürüşü başlar")
	close()
	m.trip_m = 100
	await frames(2)
	expect("gearbox" in t.known, "yolda şanzıman kendini belli eder")
	m._drive_quit()
	await snap("47_test_sonu")
	expect(m.screen == "inspect", "satıcıya dönülür")

## Diğer modellerde her sökme işi: kadraj ve bitiş.
func _part_models() -> void:
	close()
	Game.s.cash = 900000
	for id in ["cekirge", "yoruk", "lodos", "kervan"]:
		var c := Game.make_car()
		c.id = 800 + hash(id) % 90
		c.model = id; c.defects = ["lamp", "bumper"]; c.known = ["lamp", "bumper"]; c["mastered"] = true
		Game.s.garage = [c]
		m.go("garage", c)
		for job in ["wheel", "lamp", "bumper", "engine"]:
			if not Work.can(m.car_node, job):
				continue
			m.work.unbolt(job, c)
			close()
			await frames(50)
			await snap("6_%s_%s" % [id, job])
			await nut_taps()
			expect(m.work.phase == "pull", id + " " + job + ": somunlar ekranda ve sökülür")
			m.work.quit()
			await frames(25)
		m.auto_turn = false
		m.car_node.open_part("rearr" if id == "kervan" else "trunk", true)
		m.yaw = 2.6
		await frames(40)
		await snap("6_%s_x" % id)
