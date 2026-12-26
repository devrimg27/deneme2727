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
	await tap("İlanlar")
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
	await press("Garaja geç")
	close()
	await snap("8_garaj")
	await press("Yıka")
	await frames(3)
	for i in 400:
		if m.game_mode == "":
			break
		var e := InputEventMouseMotion.new()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		e.position = m.cam.unproject_position(Vector3(0, 0.7, 0)) + Vector2(sin(i) * 150, cos(i) * 60)
		e.relative = Vector2(60, 20)
		m._unhandled_input(e)
		if i == 45:
			await snap("9_yikama")
	assert(not "dirt" in c.defects)
	await press("Parlat")
	await snap("10_far")
	m.end_game(true)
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
	for k in ["poyraz", "bozkir", "firtina"]:
		var x := Game.make_car()
		x.model = k; x.defects = []; x.color = "Turkuaz" if k == "poyraz" else "Hardal"
		Game.s.garage = [x]
		await press("Bereket" if k == "poyraz" else "Garaj")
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
	print("ARAYÜZ TURU TAMAM")
	get_tree().quit(0)
