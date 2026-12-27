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

## Parmağı basılı tutar.
func hold(a: Vector2, b: Vector2, n: int) -> void:
	var xf := get_viewport().get_screen_transform()
	var e := InputEventScreenTouch.new()
	e.index = 3; e.pressed = true; e.position = xf * a
	Input.parse_input_event(e)
	await frames(1)
	var d := InputEventScreenDrag.new()
	d.index = 3; d.position = xf * b
	Input.parse_input_event(d)
	await frames(n)
	e = InputEventScreenTouch.new()
	e.index = 3; e.position = xf * b
	Input.parse_input_event(e)
	await frames(2)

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
	await tap("İlana bak")
	expect(m.screen == "ad", "ilan sayfası açılır")
	await tap("Mesaj at")
	expect(m.screen == "chat", "satıcıya yazılır")
	await tap(Data.ASKS.var)
	await frames(70)
	expect(m.cur.chat.size() == 1, "satıcı cevap verir")
	m.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	expect(m.screen == "ad", "geri tuşu çalışır")
	m.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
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
	m.ctl.auto = true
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
	if part in ["", "6"]:
		await _part_cabins()
	print("ARAYÜZ TURU TAMAM ", part)
	get_tree().quit(0)

func _part_buy_drive() -> void:
	await snap("1_hosgeldin")
	await _touch_test()
	await snap("2_ilanlar")
	var c: Dictionary = Game.s.market[0]
	c.model = "yoruk"; c.defects = ["dirt", "fog", "oil", "brakes", "hood", "taxi"]; c.known = ["dirt", "fog"]; c.told = ["dirt", "fog"]; c.color = "Kiremit"
	c.spot = 0; c.seller = 4; c.year = 1984; c.patience = 5
	for q in Game.s.market:
		if q != c and q.spot == 0:
			q.spot = 11
	m.go("ad", c)
	await frames(20)
	await snap("3_ilan")
	await press("Mesaj")
	for id in ["kusur", "sasi", "konum"]:
		m.phone.send(c, id)
		await frames(65)
	await snap("4_mesaj")
	await press("Yol tarifi")
	expect(m.screen == "walk" and m.outside.goal != null, "yol tarifiyle sokağa çıkılır")
	close()
	await frames(20)
	await snap("5_sokak")
	# Sol topuzla yürü.
	var a0: Vector3 = m.outside.pos
	await hold(m.outside.stick.center(), m.outside.stick.center() + Vector2(0, -130), 60)
	expect(m.outside.pos.distance_to(a0) > 2, "topuzla yürünür")
	var yaw0: float = m.outside.cyaw
	await touch(Vector2(700, 900), Vector2(400, 900))
	expect(absf(m.outside.cyaw - yaw0) > 0.5, "sürükleyince etrafa bakılır")
	m.go("chat", c)
	await press("Taksiyle git")
	expect(m.screen == "walk" and m.outside.pos.distance_to(City.spot(0).pos) < 9, "taksi satıcıya götürür")
	await frames(30)
	var o: Outside = m.outside
	var st: Dictionary = o.city().stands[int(c.id)]
	expect(st.car != null and st.man != null, "satıcı arabasının başında")
	o.pos = st.pos + Vector3(2.6, 0, 2.5).rotated(Vector3.UP, st.angle)
	o.cyaw = atan2(st.pos.x - o.pos.x, st.pos.z - o.pos.z)
	o.face = o.cyaw
	await frames(50)
	await snap("6_satici")
	await press("Yağ çubuğu")
	await frames(45)
	await snap("7_yag")
	expect("engine" in c.checked, "yakındaki etiket kontrol eder")
	await frames(80)
	o.pos = st.pos + Vector3(-3.1, 0, 1.4).rotated(Vector3.UP, st.angle)
	o.cyaw = atan2(st.pos.x - o.pos.x, st.pos.z - o.pos.z)
	await frames(30)
	await press("Çalıştır")
	await frames(110)
	expect("oil" in c.known, "duman bulgulara yazılır")
	o.pos = st.pos + Vector3(-1.2, 0, 1.9).rotated(Vector3.UP, st.angle)
	await frames(30)
	await press("Tekerlekler")
	await frames(110)
	m.phone.vin_from = "walk"
	c.vin_known = true
	m.go("vin", c)
	await press("Hepsini sorgula")
	await snap("8_sasi")
	expect("taxi" in c.known, "şasi sorgu taksi çıkmasını bulur")
	await press("Geri")
	o.pos = o.city().man_spot(st) + Vector3(0.3, 0, 1.5).rotated(Vector3.UP, st.angle)
	await frames(30)
	await press("Satıcıyla konuş")
	close()
	await frames(50)
	await snap("9_pazarlik")
	var ask1: int = c.ask
	await press("Motor yağ yakıyor")
	expect(c.ask < ask1 and "oil" in c.argued, "bulguyu söyleyince fiyat düşer")
	await frames(20)
	await snap("10_indirim")
	Game.s.cash = 900000
	m.offer_val = c.ask
	await press("Teklif ver")
	await frames(10)
	await snap("11_alindi")
	expect(c in Game.s.garage and c.has("out"), "araba alınır, olduğu yerde durur")
	await press("Bin, kendim")
	await frames(75)
	await snap("31_binis")
	await frames(110)
	expect(m.screen == "drive", "kapıdan binip yola çıkılır")
	close()
	m.cabin = false
	await frames(20)
	await snap("21_surus")
	m.ctl.tap("motor")
	m.pad.set_process(false)
	m.pad.gas = 1.0
	await frames(40)
	expect(not m.ctl.on and m.drive.kmh() < 1 and m.ctl.start_b.visible, "motor kapalıyken gaz işlemez")
	await press("MOTORU ÇALIŞTIR")
	await frames(120)
	expect(m.ctl.on or m.ctl.fail, "düğmeyle motor çalışır")
	close()
	m.ctl.on = true
	m.pad.gas = 0.0
	for k in ["beam", "left", "wipe", "hand", "window", "radio", "dome", "washer", "horn", "hazard"]:
		m.ctl.tap(k)
		await frames(8)
		expect(k == "horn" or m.ctl.lit(k) or m.ctl.sig == -1 or not m.ctl.dome, "kumanda çalışır: " + k)
	for k in ["beam", "hazard", "wipe", "hand", "window", "radio", "radio", "radio", "dome"]:
		m.ctl.tap(k)
	m.pad.set_process(true)
	m.drive.set_velocity(Vector2.ZERO)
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
	expect(m.drive.kmh() > 15 and m.drive.pos.distance_to(p0) > 8, "gaz parmağıyla araba gider (%.0f km/s, %.1f m, gaz %.1f, motor %s, el freni %s)" % [m.drive.kmh(), m.drive.pos.distance_to(p0), m.pad.gas, m.ctl.on, m.ctl.hand])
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
	# Kaldırıma çıkılır, duvara vurunca sac göçer ve araba durur, geri vitesle kurtulunur.
	var hit: Vector3 = m.world.town_pos(5, 8)
	m.town.city.traffic.clear()
	m.drive.setup(c, m.car_node.base); m.drive.set_velocity(Vector2.ZERO); m.drive.angle = PI / 2; m.drive.pos = Vector2(hit.x, hit.z)
	m.pad.set_process(false); m.pad.set_process_input(false)
	m.pad.gas = 1.0; m.pad.brake = 0.0; m.pad.steer = 0.0
	var high := 0.0
	c.defects.erase("dent")
	for i in 200:
		await frames(1)
		high = maxf(high, m.car_node.position.y)
	expect(high > 0.12, "araba kaldırıma çıkar")
	var stuck: Vector2 = m.drive.pos
	expect(not m._hit(stuck) and stuck.distance_to(Vector2(hit.x, hit.z)) < 14 and m.drive.kmh() < 8, "duvar arabayı durdurur")
	expect("dent" in c.defects and c.dents.size() > 0 and m.car_node.dented.size() > 0, "çarpınca sac göçer")
	m.pad.gas = 0.0; m.pad.brake = 1.0
	await frames(200)
	expect(m.drive.pos.distance_to(stuck) > 2, "geri vitesle kurtulur")
	m.set_process(false)
	var cf: Transform3D = m.car_node.global_transform
	m.cam.fov = 45
	m.cam.global_transform = Transform3D(Basis.IDENTITY, cf * Vector3(5.6, 1.5, -1.6)).looking_at(cf * Vector3(1.6, 0.6, 0))
	await snap("34_hasar")
	m.set_process(true)
	m.pad.gas = 0.0; m.pad.brake = 0.0
	m.drive.set_velocity(Vector2.ZERO)
	await frames(4)
	await press("Arabadan in")
	expect(m.screen == "walk" and c.has("out"), "arabadan inilir")
	close()
	await frames(30)
	await snap("35_indi")
	await press("Arabaya bin")
	await frames(190)
	expect(m.screen == "drive" and not c.has("out"), "yeniden binilir")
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
	c.buyers = [{"name": "Pazarcı Sultan", "line": "Son ne olur? Nakit elimde.", "max": c.listed * 0.93, "seen": ["oil", "brakes", "hood"], "offer": int(c.listed * 0.8 / 1000) * 1000, "mood": 2}]
	await press("Güne başla")
	await snap("13_kapida")
	await press("Karşıla")
	close()
	expect(m.screen == "visit" and m.visit.man != null, "alıcı yürüyerek gelir")
	await frames(330)
	await snap("60_geliyor")
	var shot := false
	var held := 0
	while m.screen == "visit" and held < 3600:
		held += 1
		await frames(1)
		if not shot and m.visit.line == Visit.SAY.brakes:
			shot = true
			await frames(30)
			await snap("61_bakiyor")
	expect(m.screen == "deal" and shot, "arabaya bakar, kusuru yüzüne söyler, pazarlığa oturur (%d kare)" % held)
	await frames(60)
	await snap("62_pazarlik")
	await press("Cevap ver")
	await frames(30)
	m.offer_val = c.listed
	await press("Bunu iste")
	expect(m.visit.phase == "talk" and c.buyers[0].mood == 1, "fazla isteyince direnir")
	await frames(30)
	var cash: int = Game.s.cash
	await press("El sıkış")
	await frames(330)
	await snap("63_gidiyor")
	for i in 600:
		if m.modal.visible:
			break
		await frames(1)
	await snap("14_satildi")
	expect(Game.s.cash > cash and not c in Game.s.garage, "alıcı parayı verir, binip gider")
	await press("Bereket")
	await frames(3)
	expect(m.screen == "garage" and not m.visit.busy(), "sahne toplanır")
	# Sokakta duran araba da satılır; beklemeden konuşulur, vazgeçilir, sonra satılır.
	for i in [8, 2]:
		var d := Game.make_car()
		d.id = 950 + i
		d.model = "poyraz"; d.defects = ["fog"]; d.known = ["fog"]
		var q := City.spot(i)
		d["out"] = [q.pos.x, q.pos.z, q.angle]
		Game.s.garage = [d]
		Game.list_car(d, 200000, true)
		d.buyers = [{"name": "Baba Kemal", "line": "Aile arabası bakıyorum.", "max": 190000.0, "seen": ["fog"], "offer": 170000, "mood": 2}]
		m.go("buyers", d)
		await press("Karşıla")
		close()
		await frames(200)
		await snap("64_sokakta_%d" % i)
		expect(m.cam.is_position_in_frustum(m.visit.car.global_position + Vector3(0, 0.7, 0)) and m.visit.car.is_visible_in_tree(), "satılan araba ekranda: %s araba %s kamera %s" % [m.visit.at, m.visit.car.global_position, m.cam.global_position])
		await press("Beklemeden")
		await frames(90)
		expect(m.screen == "deal", "sokaktaki arabada pazarlık: " + q.name)
		await press("Vazgeç")
		await frames(5)
		expect(m.screen == "walk" and d in Game.s.garage and d.has("out"), "vazgeçince araba yerinde kalır")
		if i == 8:
			# Alıcı kızıp giderse sahne en çok iki saniyede kapanır.
			var e: Dictionary = d.buyers[0].duplicate(true)
			m.go("buyers", d)
			await press("Tekrar konuş")
			for k in 900:
				if m.screen == "deal":
					break
				await frames(1)
			d.buyers[0].mood = 1
			m.offer_val = 200000
			await press("Bunu iste")
			expect(m.visit.phase == "leave", "sabrı bitince gider")
			var n := 0
			while m.visit.busy() and n < 900:
				n += 1
				await frames(1)
			expect(n < 130, "anlaşma olmayınca beklemeden dönülür (%.1f sn)" % (n / 60.0))
			d.buyers = [e]
		m.go("buyers", d)
		await press("Tekrar konuş")
		for k in 900:
			if m.screen == "deal":
				break
			await frames(1)
		await press("El sıkış")
		for k in 900:
			if m.modal.visible:
				break
			await frames(1)
		await press("Bereket")
		await frames(5)
		expect(m.screen == "walk" and Game.s.garage.is_empty(), "sokakta satılır")

func _part_worlds() -> void:
	close()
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
	Game.s.garage = []
	Game.s.cash = 3000000
	Game.s.day = 3
	Game._make_lots()
	for q in Game.s.market:
		q.loc = true
	m.go("map")
	await snap("20_harita")
	await press("MEZAT")
	await press("Taksiyle git")
	expect(m.screen == "walk", "mezata taksiyle gidilir")
	close()
	await frames(10)
	await press("Mezata gir")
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
	m.where = "in"
	m.go("map")
	var n0: int = Game.s.market.filter(func(q): return not q.gone).size()
	await frames(3)
	expect(m.pins.get_child_count() == n0 + 2, "haritada garaj ve bütün ilanlar var")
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
		var mid: float = m.screen_at(m.stage + Vector3(0, 0.6, 0)).y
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
	await press("Yıkamaya götür")
	await press("Kendim götüreyim")
	await frames(190)
	expect(m.screen == "drive" and m.outside.goal != null, "yıkamaya sürülür")
	close()
	var w: Vector3 = m.wash_at()
	m.drive.pos = Vector2(w.x, w.z)
	m.drive.set_velocity(Vector2.ZERO)
	await frames(30)
	await snap("49_yikama_yeri")
	await press("Arabayı yıka")
	await press("Kendim yıkarım")
	close()
	await frames(50)
	await scrub_all("42_kopuk")
	expect(m.work.kind == "water", "köpükten sonra su gelir")
	await scrub_all("43_su", 5)
	expect(not "dirt" in c.defects, "yıkayınca kir gider")
	expect(m.screen == "drive", "yıkamadan sonra arabayla çıkılır")
	await frames(40)
	await snap("49_temiz")
	m.go("garage", c)
	await press("Parlat")
	await frames(40)
	expect(m.cam.position.distance_to(m.car_node.lamp_spots()[m.work.lamp]) < 2, "far cilasında kamera farın dibinde")
	for i in 110:
		if m.work.kind == "":
			break
		if m.work.lamp == 1 and m.work.done[1] == 0:
			await frames(40)
		var l: Vector2 = m.screen_at(m.car_node.lamp_spots()[m.work.lamp])
		await rub(l + Vector2(-60, 0), l + Vector2(70, 8))
		if i == 14:
			await snap("48_cila")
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
	t.spot = 2
	Game.s.market = [t]
	m.outside.taxi(City.spot(2).pos, "deneme")
	await frames(20)
	m.outside.start_talk(m.outside.city().stands[901])
	close()
	await press("Test sürüşü")
	await frames(190)
	expect(m.screen == "drive" and m.trip == "test" and t.patience == 2, "test sürüşü başlar")
	close()
	m.trip_m = 100
	await frames(2)
	expect("gearbox" in t.known, "yolda şanzıman kendini belli eder")
	m._drive_quit()
	await frames(20)
	await snap("47_test_sonu")
	expect(m.screen == "walk" and m.outside.city().stands[901].man != null, "satıcıya dönülür")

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

## İçi hazır olmayan modellerde sürücü gözü ve ezik.
func _part_cabins() -> void:
	close()
	var i := 0
	for id in ["fistik", "ruzgar", "yayla", "karayel", "bozkir", "firtina", "atmaca", "kafile", "kasirga"]:
		var c := Game.make_car()
		c.id = 700 + i
		i += 1
		c.model = id; c.defects = ["dent"]; c.known = ["dent"]; c["mastered"] = true; c.fuel = 50
		Game.s.garage = [c]
		m.cabin = true
		m.start_drive(c)
		close()
		await frames(6)
		await snap("7_%s_ic" % id)
		m.set_process(false)
		m.car_node.cockpit(false)
		m.car_node.refresh(c)
		var cf: Transform3D = m.car_node.global_transform
		m.cam.fov = 45
		m.cam.global_transform = Transform3D(Basis.IDENTITY, cf * Vector3(5.6, 1.8, 3.0)).looking_at(cf * Vector3(0.8, 0.6, 0))
		await snap("7_%s_x" % id)
		m.set_process(true)
		m.go("garage", c)
		close()
		m.show_car({})
