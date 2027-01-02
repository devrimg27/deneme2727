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

## Seviyeyi ve saati ayarlar.
func lv(n: int, time := 660.0) -> void:
	Game.s.xp = Game.xp_for(n)
	Game.s.level_seen = n
	Game.s.story = {"at": 99, "day": 0}
	Game.s.time = time

## Perde inip kalksın.
func wait_veil() -> void:
	for i in 200:
		await frames(1)
		if m.veil == null:
			break
	await frames(22)

func own_all() -> void:
	for id in Data.ITEMS:
		Game.s.tools[id] = 9

func find_button(root: Node, text: String) -> Button:
	text = Soz.k(text)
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
	await tap("Telefon")
	expect(m.screen == "apps", "dokunma ekran değiştirir")
	await tap("Tamam usta")
	expect(not m.modal.visible, "dokunma pencereyi kapatır")
	await snap("70_telefon")
	m.phone._tab("al")
	await frames(3)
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

## DIL=en DIL_LOG=dosya: turda ekrana çıkıp İngilizcesi bulunamayan yazılar dosyaya eklenir.
func _exit_tree() -> void:
	var where := OS.get_environment("DIL_LOG")
	if where != "" and Dil.on:
		var f := FileAccess.open(where + OS.get_environment("PART"), FileAccess.WRITE)
		f.store_string(JSON.stringify(Dil.missed))

func _ready() -> void:
	Dil.watch = OS.get_environment("DIL_LOG") != ""
	Game.autosave = false
	RenderingServer.render_loop_enabled = false # snap() açar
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
		await _part_cabins(["fistik", "ruzgar", "yayla", "karayel", "bozkir"])
	if part in ["", "10"]:
		await _part_cabins(["firtina", "atmaca", "kafile", "kasirga"])
	if part in ["", "7"]:
		await _part_places()
	if part in ["", "9"]:
		await _part_phone()
	if part in ["", "8"]:
		await _part_race()
	if part in ["", "11"]:
		await _part_money()
	if part in ["", "12"]:
		await _part_trade()
	if part in ["", "13"]:
		await _part_cabins(["keci", "doruk", "minibus", "akbaba", "makam"])
	if part in ["", "16"]:
		await _part_guide()
	if part in ["", "14"]:
		await _part_life()
	if part in ["", "15"]:
		await _part_bonds()
	if part in ["", "17"]:
		await _part_kits()
	if part in ["", "18"]:
		await _part_style()
	if part in ["", "19"]:
		await _part_story()
	if part in ["", "21"]:
		await _part_reel()
	if part in ["", "20"]:
		await _part_faults()
	if part in ["", "22"]:
		await _part_mail()
	if part in ["", "23"]:
		await _part_crash()
	if part in ["", "24"]:
		await _part_crash2()
	if part in ["", "26"]:
		await _part_family()
	if part in ["", "25"]:
		await _part_her()
	print("ARAYÜZ TURU TAMAM ", part)
	get_tree().quit(0)

func _wait(cond: Callable, most := 400) -> void:
	var n := 0
	while not cond.call() and n < most:
		n += 1
		await frames(1)

func _step(id: String) -> void:
	await frames(16)
	var now: String = Guide.STEPS[Game.s.guide][0] if m.guide.active() else "bitti"
	expect(now == id, "sıradaki görev %s: %s" % [id, now])

## Fragman baştan sona: her sahnenin ortasından bir resim.
func _part_reel() -> void:
	m.guide.trailer(true)
	var r: Fragman = m.guide.reel
	await frames(2)
	var only := OS.get_environment("SAHNE").split(",", false)
	for i in Fragman.SHOTS.size():
		await _wait(func(): return r.at == i and r.jobs.is_empty(), 1200)
		expect(r.at == i, "sahne %s" % Fragman.SHOTS[i].what)
		var q: float = Fragman.SHOTS[i].t
		if not only.is_empty() and not Fragman.SHOTS[i].what in only:
			r.t = q
			continue
		for k in ([0.25, 0.8] if q > 4 and q < 10 else [0.5]):
			r.t = maxf(r.t, minf(q * k, 4.0 if q > 10 else 99.0) - 0.5)
			await _wait(func(): return r.t >= minf(q * k, 4.0 if q > 10 else 99.0), 200)
			await snap("21%02d_%s_%d" % [i, Fragman.SHOTS[i].what, int(k * 100)])
		if i < Fragman.SHOTS.size() - 1:
			r.t = maxf(r.t, q - 0.1)
	await press("Hikâyen başlasın")
	expect(m.screen == "room" and m.guide.reel == null and m.town.city.visible, "fragman biter, oyuna dönülür")

## Tanıtım filmi ve ilk araba görevleri, baştan sona.
func _part_guide() -> void:
	var g: Guide = m.guide
	g.boot()
	expect(m.screen == "kim", "yeni oyuncu önce karakterini seçer")
	for k in ["Başörtülü kadın", "Kadın", "Erkek"]:
		await press(k)
		await frames(20)
		await snap("89_kim_" + Game.s.me.kim)
	expect(not Soz.her(), "erkek seçilince hitap erkek kalır")
	await press("Başla")
	expect(m.screen == "tanit" and g.reel != null, "karakterden sonra fragman açılır")
	await frames(20)
	await press("Geç")
	expect(m.screen == "tanit" and g.reel == null and not m.hud.visible, "fragmandan sonra tanıtım gelir")
	for i in Guide.FILM.size():
		await frames(50)
		await snap("90_film%d" % i)
		await press("Devam" if i < Guide.FILM.size() - 1 else "Başlayalım")
	expect(m.screen == "room" and g.active(), "filmden sonra görevler başlar")
	await frames(30)
	await _step("walk")
	await snap("91_yuru")
	var w := func():
		for i in 40:
			m.room.pos += Vector3(0.1, 0, 0)
			await frames(1)
	await w.call()
	await _step("phone")
	await snap("91_telefon")
	expect(g.target != null and g.target.text == "Telefon", "telefon düğmesi parlar")
	await press("Telefon")
	await _step("ad")
	expect(not m.modal.visible, "görev varken aynı ipucu çıkmaz")
	await snap("91_ilanlar")
	m.phone._tab("al")
	await frames(16)
	expect(m.phone.order == 1, "ucuz ilanlar önde")
	await snap("91_ilan")
	await press("İlana bak")
	await _step("loc")
	await press("Mesaj at")
	await frames(16)
	await snap("91_mesaj")
	m.phone.send(m.cur, "konum")
	await frames(70)
	await _step("go")
	var c: Dictionary = m.cur
	expect(c.loc and c.ask <= Game.s.cash, "ilk araba paraya yeter")
	c.loc = false
	await _step("loc")
	m.phone.send(c, "konum")
	c.loc = true
	await frames(70)
	await _step("go")
	await press("Taksiyle git")
	await _step("look")
	await snap("91_bak")
	c.checked = ["body", "tires", "engine"]
	await _step("buy")
	m.outside.start_talk(m.outside.city().stands[int(c.id)])
	await frames(16)
	expect(g.target != null and g.target.text == "Teklif ver", "teklif düğmesi parlar")
	await snap("91_pazarlik")
	Game._buy(c, 90000)
	m.outside.bought(c)
	m.outside.leave_talk()
	await _step("home")
	expect(m.outside.goal != null, "garajın yolu çizilir")
	await snap("91_eve")
	c.erase("out")
	m.go("garage", c)
	await frames(3)
	close()
	await _step("list")
	await snap("91_garaj")
	c.listed = 120000
	await _step("sell")
	Game.s.garage.erase(c)
	Game.s.sold = 1
	m.go("room")
	await _step("sleep")
	var cash: int = Game.s.cash
	Game.s.day = 2
	await _step("bitti")
	expect(Game.s.cash == cash + Guide.REWARD and m.modal.visible, "hediye verilir")
	await snap("91_bitti")
	close()
	await frames(5)
	expect(not g.strip.visible, "görev şeridi kalkar")
	Game.s.guide = -1
	g.boot()
	expect(not g.active() and m.screen == "room", "eski oyuncuya tanıtım çıkmaz")
	close()
	m.settings()
	await press("Tanıtımı izle")
	await frames(10)
	m.back()
	await frames(5)
	expect(m.screen == "room" and not g.active(), "film yeniden izlenir")
	# Yardımı kapatma
	Game.s.day = 1
	Game.s.sold = 0
	Game.s.guide = 0
	await frames(16)
	g.stop_ask()
	await press("Görevleri kapat")
	await frames(16)
	expect(not g.active() and not g.strip.visible, "yardım kapanır")

## Nazar Bayan Kuaförü, sevgiliyle gezme, Züleyha Sare Kafe.
## Kadın oyuncu: karakter seçimi, gardırop, camide kadınlar safı, sevgilisi Emre.
func _part_her() -> void:
	close()
	lv(9)
	Game.s.cash = 500000
	m.go("kim")
	await frames(6)
	await press("Kadın")
	expect(Soz.her() and Game.s.love.name == "Emre" and m.styler.man.who == "kadin", "kadın oyuncu seçilir")
	m.styler.open_wear()
	await frames(10)
	m.styler.draft.merge({"ust": "Kırmızı", "sirt": true}, true)
	m.draw_screen()
	await press("Al ve giy")
	expect(Dress.now().ust == "Kırmızı", "kadın kıyafeti alınır")
	await press("Başörtülü kadın")
	await frames(6)
	expect(m.styler.man.who == "ortulu" and find_label("Başörtüsü"), "başörtülü olunur, örtünün rengi seçilir")
	await snap("80_ortulu")
	await press("Kadın")
	Game.s.time = 790.0
	m.outside.enter(Cami.door() + Vector3(0.4, 0, 0.8), PI)
	close()
	await frames(20)
	expect(m.outside.me.who == "kadin", "sokakta kadın yürür")
	await press("Mahalle Camii")
	await press("Abdest al")
	expect(m.cami.me.who == "ortulu", "abdestte ve namazda başı örtülüdür")
	await _wait(func(): return m.screen == "walk", 1500)
	m.outside.pos = Cami.door()
	await frames(10)
	await press("Mahalle Camii")
	await frames(4)
	await press("Namaza dur")
	var him: float = m.cami.row.filter(func(h): return not h.girl).map(func(h): return h.position.z).max()
	expect(m.cami.me.position.z > him + 1.0 and m.cami.row.filter(func(h): return h.girl).size() == 2, "kadınlar arka safta durur")
	await _wait(func(): return m.cami.t > 12.0, 900)
	await snap("81_kadin_kiyam")
	await _wait(func(): return m.cami.t > 32.0, 1400)
	await snap("82_kadin_oturus")
	await _wait(func(): return m.screen == "walk", 1500)
	await wait_veil()
	expect(Game.prayed(0), "namaz kılınır")
	await _part_bonds()

func _part_bonds() -> void:
	close()
	lv(9)
	Game.s.cash = 3000000
	Game.s.time = 700.0
	Game.s.garage = []
	var c := Game.make_car()
	c.merge({"model": "poyraz", "defects": [], "known": [], "fuel": 40}, true)
	Game.s.garage = [c]
	close()
	m.harita.open()
	await frames(4)
	expect(find_button(m.harita, "Nazar'ın Kuaförü") != null and find_button(m.harita, "Züleyha Sare Kafe") != null, "ikisi de haritada")
	m.harita.close()
	for id in ["kuafor", "kafe"]:
		expect(m.harita.plan.route(m.outside.at_garage(), Venue.door(id)).size() > 1, "yol gösterilir: " + id)
	m.outside.enter(Venue.door("kuafor"), 0.0)
	close()
	await frames(20)
	for q in [Venue.door("kuafor"), Venue.door("kafe"), Social.spot_at("sahil"), Social.spot_at("park")]:
		expect(not m.world.blocked(q, 0.4), "yer boş")
	expect(m.world.blocked(Venue.cafe_mid() + Vector3(1, 0, -2), 0.3) and m.world.blocked(Venue.salon_mid() + Vector3(0, 0, 2), 0.3), "duvardan geçilmez")
	await press("Nazar Bayan Kuaförü")
	await frames(6)
	await snap("70_kuafor")
	await press("Tanış")
	expect(Game.s.love.met, "tanışılır")
	await press("13:00")
	await _wait(func(): return Game.s.time >= Bonds.READY and not m.veil)
	await press("Kuaförü sen öde")
	await frames(4)
	await snap("70_kuafor_odendi")
	await press("Hadi gezelim")
	await frames(6)
	expect(m.screen == "walk" and Bonds.with_me() and is_instance_valid(m.social.gf), "birlikte çıkılır")
	await press("Gidelim: Sahil")
	expect(m.outside.goal != null, "sahil işaretlenir")
	# Yürürken yanında gelir.
	m.outside.cyaw = PI
	var from: Vector3 = m.outside.pos
	await hold(m.outside.stick.center(), m.outside.stick.center() + Vector2(0, -130), 90)
	expect(m.outside.pos.distance_to(from) > 3, "yürünür")
	var far := 0.0
	for i in 60:
		await frames(1)
		far = m.social.gf.position.distance_to(m.outside.pos)
	expect(far < 2.6 and far > 0.4 and not m.world.blocked(m.social.gf.position, 0.1), "yanında yürür: %.1f m" % far)
	await snap("71_yuru")
	# Arabada yan koltukta oturur.
	m.start_drive(c)
	close()
	await frames(10)
	expect(m.social.gf.get_parent() == m.car_node.chassis and m.social.gf.position.z * m.car_node.eye().z < 0, "yan koltukta oturur")
	# Garajın içinde inince araba garajda kalır; burada sokağa çıkıp inilir.
	m.drive.pos = Vector2(m.outside.pos.x, m.outside.pos.z)
	m.outside.get_out()
	close()
	await frames(20)
	expect(m.social.gf.visible and m.social.gf.global_position.distance_to(m.outside.pos) < 3, "arabadan birlikte inilir")
	# Sahilde sohbet.
	m.outside.pos = Social.spot_at("sahil") + Vector3(1, 0, -2)
	await frames(20)
	var pts: int = Game.s.love.pts
	await press(Soz.ek(Social.title(), "le") + " sohbet et")
	await frames(20)
	await snap("72_sahil")
	for i in 2:
		await press(Bonds.TALKS[m.social.pick][1][0][0])
		await press("Devam et")
	expect(Game.s.love.pts > pts and find_button(m.ui, "Çiçek ver") != null, "yakınlık artar")
	await press("Çiçek ver")
	Game.s.love.pts = 80
	Game.s.love.ring = true
	m.draw_screen()
	await frames(3)
	await snap("73_teklif")
	await press("Benimle evlenir misin?")
	expect(Game.s.love.engaged, "nişanlanılır")
	await press("El ele yürü")
	await frames(10)
	expect(m.screen == "walk" and "sahil" in Game.s.love.done and m.outside.act.text.begins_with(Social.title()), "gezme sürer")
	# Kafe: masada buluşma, ikram, sohbet, fırsat arabası.
	Bonds.cafe().pts = 40
	Bonds.make_deal()
	m.outside.enter(Venue.door("kafe"), PI)
	close()
	await frames(30)
	var deal: Dictionary = Game.s.cafe.deal.c
	var st: Dictionary = m.town.city.stands[int(deal.id)]
	expect(st.car != null and st.man == null, "satılık araba kapının önünde")
	expect(not m.town.city.stands.values().any(func(q): return q != st and q.pos.distance_to(st.pos) < 4.6), "park yeri çakışmaz")
	await press("Züleyha Sare Kafe")
	await frames(10)
	await snap("74_kafe")
	await press(Soz.ek(Social.title(), "le") + " masaya otur")
	await frames(10)
	await press("2 Çay")
	await frames(10)
	await snap("75_masa")
	for i in 2:
		await press(Bonds.TALKS[m.social.pick][1][0][0])
		await press("Devam et")
	await press("Kalkalım")
	await frames(10)
	await press("Züleyha Sare Kafe")
	await frames(4)
	await press("Züleyha Sare'yle sohbet et")
	await press(Bonds.CHATS[m.social.cafe_ask][1][0][0])
	expect(not Bonds.can_chat(), "sohbet edilir")
	Game.s.cash = 9000000
	await press("Satın al")
	expect(deal in Game.s.garage and Game.s.cafe.deal.is_empty(), "araba alınır")
	await press("Çık")
	await frames(20)
	expect(m.town.city.stands[int(deal.id)].mine, "araba kapıda bekler")
	m.outside.pos = Vector3(deal.out[0] + 1.7, 0, deal.out[1])
	await frames(10)
	expect(m.outside.act.text == "Arabaya bin", "binilir: " + m.outside.act.text)
	# Deniz'in hikâyesi ve Kaç Eder? uygulaması
	Game.s.fiyat = {"until": 0, "renew": false, "plan": 0}
	Game.s.story = {"at": 1, "day": 0}
	m.go("apps")
	close()
	await frames(5)
	expect(m.modal.visible, "hikâye bölümü açılır")
	await snap("77_hikaye")
	var said: Array = Story.CHAPTERS[1][3][0]
	await press(said[0])
	await frames(2)
	expect(find_label(said[1]), "cevaba karşılık verir")
	await press("Devam")
	expect(Game.s.story.at == 2, "bölüm biter")
	await frames(10)
	expect(not m.modal.visible, "günde bir bölüm")
	m.phone.open_price()
	await frames(3)
	expect(not find_label("Tahmini fiyat") and find_button(m.ui, "Esnaf paketini al") == null, "üye olmadan fiyat görünmez, üst paket kilitli")
	await snap("77_fiyat_uyelik")
	await press("Başlangıç paketini al")
	await frames(3)
	expect(find_label("Tahmini fiyat"), "üye olunca görünür")
	var model: String = m.phone.query.model
	await press("Sonraki")
	expect(m.phone.query.model != model, "model değişir")
	var hi := func(): return Game.estimate(m.phone.query.model, m.phone.query.year, m.phone.query.km)[1]
	var before: int = hi.call()
	(m.body.find_child("km", true, false) as HSlider).value = 300000
	expect(m.phone.query.km == 300000 and find_label(Data.money(hi.call())) and before > hi.call(), "kilometreye göre değişir")
	await snap("77_fiyat")
	lv(20, Game.s.time)
	await press("Paketler")
	await press("Usta paketini al")
	await frames(3)
	expect(Game.s.fiyat.plan == 2 and find_label("elepir"), "Usta paketi kelepirleri söyler")
	await snap("77_fiyat_usta")
	await press("Geri")
	expect(m.screen == "apps", "telefona dönülür")
	await snap("77_telefon")
	m.go("sell", c)
	await frames(3)
	await snap("77_satis")
	await press("Kaç eder?")
	expect(m.screen == "fiyat" and m.phone.query.model == c.model and m.phone.query.km == int(c.km), "arabanın bilgisi dolu gelir")
	await press("Geri")
	expect(m.screen == "sell" and m.cur == c, "satışa dönülür")
	m.go("apps")
	await frames(3)
	m.go("sevgili")
	await frames(3)
	await snap("76_telefon")
	await press("Evine bırak")
	await frames(10)
	expect(not Bonds.with_me() and m.screen == "walk", "evine bırakılır")

## Garajın basamakları, yorumlar, Selim'in maaşı ve cami.
func _part_life() -> void:
	close()
	lv(26)
	Game.s.cash = 90000000
	Game.s.garage = []
	var c := Game.make_car()
	c.merge({"model": "yoruk", "defects": [], "known": [], "mastered": true}, true)
	Game.s.garage = [c]
	for p in 6:
		m.go("room")
		close()
		await frames(8)
		expect(m.world.get_meta("stage") == p, "garajın %d. hâli" % p)
		# Yatak, alet dolabı ve kapı her hâlde ulaşılır, araba yerleri duvarın içindedir.
		var r: Room = m.room
		for q in [[Room.bed(), "Yat"], [Room.tools() + Vector3(-0.3, 0, 0), "Alet"], [Room.door(), "Dışarı"]]:
			r.pos = q[0]
			await frames(3)
			expect(r.clear(r.pos) and m.outside.act.visible and m.outside.act.text.begins_with(q[1]), "%d: %s" % [p, q[1]])
		for i in Game.slots():
			expect(m.world.bays[i].x + 1.4 < m.world.hi.x, "%d: %d. yer içeride" % [p, i + 1])
		await snap("60_garaj_%d" % p)
		if p < 5:
			expect(Game.grow_garage(), "büyür")
	# Yorumlar
	m.go("apps")
	close()
	await frames(4)
	await press("Aç")
	expect(m.screen == "reviews" and find_label("Senden araba alan herkes"), "yorum sayfası boşken anlatır")
	for q in [["Üniversiteli Mert", 5], ["Avukat Selin", 4], ["Çiftçi Osman", 5], ["Taksici Haydar", 1], ["Hemşire Derya", 5]]:
		Game._review(q[0], "Poyraz 1.4", q[1], q[1] == 1)
	Game.s.faith.respect = 45
	m.draw_screen()
	await frames(4)
	expect(find_label("4,0") and find_label("Mahalle:"), "puan ve mahallenin sözü yazar")
	await snap("61_yorumlar")
	await press("Geri")
	expect(m.screen == "apps", "yorumlardan telefona dönülür")
	await snap("61_telefon")
	# Garajım: kapı, hesap, ad
	Game.s.book.days = []
	Game.pay(12500, "alim")
	Game.take_tip(300000)
	m.go("estate")
	close()
	await frames(4)
	expect(find_label("Garaj açık") and find_label("Bahşişler") and find_label("Araba alımı"), "garajın durumu ve hesabı yazar")
	await snap("68_garajim")
	await press("7 gün")
	expect(m.phone.span == 7 and m.screen == "estate", "haftalık hesap açılır")
	await press("Garajı kapat")
	expect(Game.shut() and find_label("Garaj kapalı"), "garaj kapanır")
	var e: LineEdit = m.body.find_children("*", "LineEdit", true, false)[0]
	e.grab_focus()
	await frames(4)
	expect(e.get_global_rect().position.y < m.get_viewport().get_visible_rect().size.y * 0.35, "yazı alanı klavyenin üstüne kayar")
	e.text = "Şahin Oto"
	await press("Değiştir")
	expect(Game.place_name() == "Şahin Oto", "ad değişir")
	m.scroll.scroll_vertical = 900
	await frames(4)
	await snap("68_garajim_ad")
	m.outside.enter()
	close()
	await frames(6)
	expect(m.world.face.get_meta("p").slice(0, 3) == [5, "Şahin Oto", true], "tabela ve kapı dışarıda değişir")
	m.go("estate")
	await press("Garajı aç")
	expect(not Game.shut(), "garaj açılır")
	m.harita.open()
	await frames(3)
	expect(m.harita.visible and find_button(m.harita, "Şahin Oto") != null, "harita açılır, garajın adı üstünde")
	m.harita.close()
	# Selim
	expect(Game.grow_gallery(), "galeri alınır")
	m.set_meta("gal_from", "apps")
	m.go("gallery")
	expect(find_label("Maaş gününe 30 gün var"), "maaş günü yazar")
	Game.s.staff.ask = "prim"
	m.draw_screen()
	await frames(4)
	await snap("62_selim")
	await press("Ver")
	expect(Game.s.staff.mood == 1, "prim verilir")
	Game.s.staff.gone = true
	m.draw_screen()
	await press("Alacağını öde")
	expect(Game.staffed(), "Selim geri gelir")
	# Cami: kapıdan girilir, abdest alınır, namaz kılınır.
	Game.s.faith.respect = 0
	Game.s.time = 790.0
	m.outside.enter(Cami.door() + Vector3(0.4, 0, 0.8), PI)
	close()
	await frames(20)
	expect(m.outside.free_at(m.outside.pos), "cami kapısının önü açık")
	await press("Mahalle Camii")
	await frames(5)
	expect(m.screen == "cami" and not m.hud.visible, "camide para göstergesi yok")
	var cash: int = Game.s.cash
	await press("500 TL")
	expect(Game.s.cash == cash - 500, "sadaka verilir")
	await press("Abdest al")
	expect(m.screen == "abdest", "şadırvana gidilir")
	expect("abdest almaya" in Konus.last and Konus.last_who == "oyuncu", "abdeste niyet edilir")
	var n := 0
	while m.screen == "abdest" and n < 1500:
		n += 1
		await frames(1)
		if n == 390:
			await snap("63_abdest")
	expect(m.screen == "walk" and Game.washed() and m.outside.free_at(m.outside.pos), "abdest alınır, avluda durulur")
	await frames(10)
	expect(m.outside.act.text == "Abdestin var", "şadırvan bilir")
	m.outside.pos = Cami.door()
	await frames(10)
	await press("Mahalle Camii")
	await frames(4)
	await snap("64_cami")
	var t0 := Time.get_ticks_msec()
	await press("Namaza dur")
	print("    saf %d ms" % (Time.get_ticks_msec() - t0))
	expect(not m.sheet.visible and m.cami.row.size() == 5, "cemaatle saf tutulur")
	expect("öğle namazının farzını" in Konus.last and "uydum imama" in Konus.last, "namaza niyet edilir")
	var heard := {}
	n = 0
	var clock: float = Game.s.time
	while m.cami.phase == "namaz" and n < 3600:
		n += 1
		await frames(1)
		heard[Konus.last] = Konus.last_who
		if n == 740:
			await snap("65_kiyam")
		if n == 1550:
			await snap("66_secde")
		if n == 100:
			clock = Game.s.time
		if n == 900:
			expect(Game.s.time == clock, "namazda saat işlemez")
	expect(heard.get("Allahu ekber", "") == "imam" and heard.has("Esselamu aleykum ve rahmetullah") and heard.has("Semiallahu limen hamideh. Rabbena lekel hamd."), "imam tekbir ve selamı sesli verir")
	await wait_veil()
	expect(m.screen == "walk" and Game.prayed(0) and Game.respect() > 0 and Game.s.time >= clock + 20, "namazdan sonra kapıya çıkılır")
	await frames(10)
	await snap("67_avlu")
	# Kilise caminin yanında: kapıdan girilir, mum yakılır, dua edilir.
	Game.s.time = 860.0
	m.outside.pos = Kilise.door()
	await frames(20)
	expect(m.outside.free_at(m.outside.pos) and Kilise.door().distance_to(Cami.door()) < 60, "kilise camiye komşu, kapısı açık")
	await press("Mahalle Kilisesi")
	await frames(8)
	expect(m.screen == "kilise" and not m.hud.visible, "kilisede para göstergesi yok")
	await snap("67_kilise")
	await press("Mum yak")
	n = 0
	while m.kilise.phase == "mum" and n < 900:
		n += 1
		await frames(1)
	expect(m.kilise.phase == "" and Game.candles() == 1, "mum yakılır")
	var resp: float = Game.respect()
	await press("Otur, dua et")
	n = 0
	while m.kilise.phase == "dua" and n < 2400:
		n += 1
		await frames(1)
		if n == 400:
			await snap("67_dua")
	expect(m.kilise.phase == "" and Game.worshipped() and Game.respect() >= resp, "dua edilir")
	await press("Çık")
	await wait_veil()
	expect(m.screen == "walk" and m.outside.free_at(m.outside.pos), "kiliseden meydana çıkılır")
	# İkindi vakti girince ezan okunur, saat ağırlaşır.
	Game.s.time = 929.4
	await frames(150)
	expect(m.ezan.playing() and m.ezan.which == 1 and m.ezan.pace() < 0.7, "ikindi ezanı okunur")
	var at: float = Game.s.time
	await frames(300)
	expect(Game.s.time - at < 2.5, "ezan boyunca saat yavaş akar")
	m.ezan.t = Ezan.SHORT
	await frames(3)
	expect(not m.ezan.playing() and m.ezan.pace() == 1.0, "ezan bitince saat normale döner")
	# Ayak sesi: ayak yere değdikçe, zemine göre.
	var steps: int = m.steps.count
	await hold(m.outside.stick.center(), m.outside.stick.center() + Vector2(0, -130), 120)
	print("    2 saniyede adım: ", m.steps.count - steps, " zemin: ", m.steps.surface)
	expect(m.steps.count - steps in range(3, 13), "koşarken ayak sesi adımla gelir")
	steps = m.steps.count
	await frames(60)
	expect(m.steps.count - steps <= 1, "dururken ayak sesi yok")
	m.go("room")
	await frames(5)
	expect(m.hud.visible, "gösterge geri gelir")

## Defter, garaj büyütme, galeri ve jiroskop.
func _part_trade() -> void:
	close()
	lv(16)
	Game.s.cash = 5000000
	Game.s.garage = []
	for k in ["doruk", "keci", "akbaba", "makam", "minibus"]:
		var x := Game.make_car()
		x.merge({"model": k, "defects": ["oil"] if k == "keci" else [], "known": ["oil"] if k == "keci" else [], "mastered": true, "fuel": 80, "paid": 500000, "spent": 12000}, true)
		Game.s.garage.append(x)
	m.go("deals")
	close()
	expect(find_label("Henüz araba satmadın") , "boş defter söyler")
	m.go("estate")
	close()
	await frames(6)
	await snap("90_garaj_buyut")
	var n := Game.slots()
	await press("Genişlet")
	expect(Game.slots() == n + 1, "garaj büyür")
	m.set_meta("gal_from", "apps")
	m.go("gallery")
	close()
	await frames(6)
	await snap("91_galeri_satilik")
	await press("Satın al")
	expect(Game.s.gal == 1 and Game.gallery_slots() == 4, "galeri alınır")
	for i in 4:
		m.go("garage", Game.s.garage[i])
		close()
		await frames(3)
		await press("Galeriye gönder")
	expect(Game.shown().size() == 4 and Game.free_stand() == -1 and Game.housed().size() == 1, "dört araba galeride")
	# Fiyat ver, eleman satsın.
	var c: Dictionary = Game.shown()[0]
	m.go("gallery")
	close()
	await press("Fiyat ver")
	expect(m.screen == "sell" and m.cur == c, "galeriden fiyat ekranı")
	await press("İlanı yayınla")
	expect(m.screen == "gallery" and c.listed > 0, "galeriye dönülür")
	await frames(6)
	await snap("92_galeri")
	var gate: Vector3 = m.outside.place_at("gallery")
	m.outside.enter(gate + Vector3(-1, 0, -11), 0.0)
	close()
	await frames(120)
	await snap("93_galeri_disari")
	m.outside.pos = gate
	await frames(10)
	expect(m.outside.act.visible and Game.gallery_name() in m.outside.act.text, "galerinin kapısı açılır")
	for i in 6:
		m.outside.pos = gate + Vector3(0, 0, i * 1.5)
		expect(not m.world.blocked(m.outside.pos, 0.28), "galerinin içine yürünür %d" % i)
	await frames(60)
	await snap("94_galeri_ici")
	Game.s.time = 600.0
	c.listed = int(Game.known_value(c) * 0.9)
	for i in 400:
		if not c in Game.s.garage:
			break
		if Game.s.time > 1200:
			Game.next_day()
			Game.s.time = 600.0
		Game.tick(10)
	expect(not c in Game.s.garage and Game.s.deals.size() == 1 and int(Game.s.deals[0].id) == int(c.id), "eleman satar, deftere yazılır")
	Game.s.deals.append({"id": 3, "model": "keci", "year": 2004, "km": 212000, "paid": 610000, "spent": 38500, "got": 571000, "profit": -77500, "how": "satış", "day": 3, "fine": 0})
	m.go("deals")
	close()
	await frames(6)
	await snap("95_defter")
	m.go("apps")
	close()
	await frames(6)
	await snap("96_telefon")
	# Galerideki arabaya binip başka yere bırakınca sergiden çıkar.
	var d: Dictionary = Game.shown()[0]
	m.outside.enter(Vector3(d.out[0], 0, d.out[1]) + Vector3(0, 0, -3), 0.0)
	m.outside.ride_from(d)
	await frames(200)
	expect(m.screen == "drive", "galerideki arabaya binilir")
	m.drive.pos = Vector2(World.new_pos(33, 19).x, World.new_pos(33, 19).z + 1.75)
	m.outside.get_out()
	expect(not d.has("gal") and Game.free_stand() >= 0, "sokağa bırakınca sergiden çıkar")
	# Jiroskop: açıldığı andaki duruş sıfır sayılmaz.
	m.start_drive(d, [World.new_pos(33, 19).x, World.new_pos(33, 19).z + 1.75, 0.0])
	m.set_gyro(true)
	expect(not m.pad.has_method("calibrate"), "jiroskopun sıfırı sabit")
	m.set_gyro(false)

func find_label(t: String) -> bool:
	return m.ui.find_children("*", "Label", true, false).any(func(l): return t in l.text)

## Reklam, mağaza, arkadaş yarışı ve kayıt taşıma ekranları.
func _part_money() -> void:
	close()
	lv(25)
	Game.s.day = 5
	Game.s.cash = 400000
	var c := Game.make_car()
	c.model = "simsek"; c.defects = []; c.known = []; c["mastered"] = true; c.fuel = 100
	Game.s.garage = [c]
	m.go("apps")
	close()
	expect(find_button(m.ui, "Mağaza") != null, "Mağaza herkese görünür")
	# Köşe gölgesi ekranın önünde durur: gölgelendiricisi bozulursa ortada gri kare çıkar.
	expect(m.lens.kose.material_override.shader.get_mode() == Shader.MODE_SPATIAL, "köşe gölgesi sağlam")
	m.go("work", c)
	close()
	await frames(6)
	await snap("80_modifiye")
	m.go("engines")
	await frames(6)
	await snap("81_ozel_motor")
	await press("199,99")
	expect(m.screen == "pack" and m.foot.get_child(1).text == "Satın al: 199,99 TL", "anahtar satın alma sayfasını açar, mağaza yokken fiyat görünür")
	await press("Satın al: 199")
	expect(m.modal.visible and not Store.has("motor"), "ödeme bağlı değilken sorar, hak vermez")
	close()
	m.back()
	expect(m.screen == "engines", "geri gelince motor listesi")
	m.set_meta("look", Game.look_of(c))
	m.go("paint")
	expect(find_button(m.ui, "Karbon fiber") != null and find_button(m.ui, "Kristal pullu") != null, "özel boyalar herkese görünür")
	var a := Sahte.Rek.new()
	var b := Sahte.Mag.new()
	Store.owned = []
	close()
	Store.setup(a, b)
	await frames(3)
	await press("Şerit, numara")
	await press("Ebru")
	await frames(8)
	await press("Renk")
	await press("Bukalemun")
	await frames(8)
	expect(find_button(m.ui, "Koleksiyon paketi") != null and find_button(m.ui, "Uygula") == null, "paket parçası denenir ama almadan takılmaz")
	await snap("90_deneme")
	m.go("apps")
	close()
	await snap("91_telefon")
	b.list = {"motor": "99,99 TL", "yukseltme": "89,99 TL", "vitrin": "59,99 TL", "hepsi": "249,99 TL", "reklamsiz": "79,99 TL", "koleksiyon": "49,99 TL"}
	b.prices.emit(b.list)
	await frames(2)
	await press("Mağaza")
	await snap("92_magaza")
	await press("99")
	await frames(3)
	await snap("82_paket")
	b.next = "iptal"
	await press("Satın al: 99")
	expect(m.screen == "pack" and not Store.has("motor"), "iptal ekranda anlatılır")
	b.next = "ok"
	await press("Satın al: 99")
	expect(Store.has("motor"), "satın alındı")
	await snap("82_paket_alindi")
	m.go("engines", c)
	await press("Tak, ilk sefer bedava")
	await wait_veil()
	expect(Game.engine(c) == "fisek", "özel motor takıldı")
	await frames(5)
	await snap("83_takildi")
	await press("✓ Takılı, sök")
	await wait_veil()
	expect(Game.engine(c) == "stok", "söküldü")
	m.open_pack("vitrin")
	await press("Satın al: 59")
	m.go("rimshop", c)
	for id in ["kral", "neon", "elmas"]:
		c["ozel"] = {"rim": id}
		m.draw_screen()
		m.car_node.refresh(c)
		await frames(8)
		await snap("84_jant_" + id)
	c.erase("ozel")
	var had: int = Game.s.cash
	Game.s.cash = 9000000
	for q in [["ride", "yer", "tread", "genis"], ["ride", "arazi", "tread", "arazi"]]:
		var money: int = Game.s.cash
		var cost := Game.stance_cost(c, q[0], q[1]) + Game.stance_cost(c, q[2], q[3])
		var ok := Game.set_stance(c, q[0], q[1])
		ok = Game.set_stance(c, q[2], q[3]) and ok
		expect(ok and Game.s.cash == money - cost, "duruş ve lastik takılır, parası düşer (%d, %d, %d)" % [money, cost, Game.s.cash])
		m.draw_screen()
		m.car_node.refresh(c)
		await frames(90)
		await snap("84_durus_" + q[1])
	expect(m.car_node.chassis.position.y > 0.15 and m.car_node.wheels[0].get_child_count() == 1, "arazi duruşu gözle görülür")
	Game.set_stance(c, "ride", "stok"); Game.set_stance(c, "tread", "stok")
	Game.s.cash = had
	m.car_node.refresh(c)
	await frames(90)
	expect(absf(m.car_node.chassis.position.y) < 0.001 and m.car_node.wheels[0].position.is_equal_approx(m.car_node.wheels[0].get_meta("home")), "fabrika ayarına döner")
	m.go("exhausts", c)
	await frames(4)
	await snap("85_egzoz")
	m.go("exhausts", c)
	await frames(4)
	c.erase("ozel")
	m.open_pack("hepsi")
	await frames(3)
	await snap("86_hepsi")
	await press("Geri")
	expect(m.screen == "exhausts", "geldiği yere döner")
	# Gün sonu reklamı ve sabah hakkı
	m.go("room")
	m.end_day()
	await wait_veil()
	expect(a.shown == ["ara"] and m.modal.visible, "gün bitince ara reklam, sonra sabah")
	await snap("93_sabah")
	var cash: int = Game.s.cash
	await press("Reklam izle")
	expect(a.shown[-1] == "odul" and Game.s.cash == cash + Game.rent() / 2 and not m.modal.visible, "kiranın yarısı geri gelir")
	# Reklam açıkken ekran kilitli, yarıda kalırsa sabah ekranı yitmez
	a.hold = true
	c = Game.s.garage[0]
	Game.s.time = 700.0
	Game.list_car(c, int(Game.known_value(c) * 0.85), true)
	m.go("buyers", c)
	await snap("94_one_cikar")
	await press("Reklam izle")
	expect(m.modal.visible and find_button(m.modal, "") == null, "reklam açılırken ekran kilitli")
	a.open.call(true)
	await frames(3)
	expect(not m.modal.visible and c.has("boost"), "ilan öne çıktı")
	a.hold = false
	for i in 900:
		await frames(1)
		if Game.s.chats.size() >= 2:
			break
	expect(Game.s.chats.size() >= 2, "alıcılar yazdı")
	# Satış: bahşiş
	var t: Dictionary = Game.s.chats[0]
	t.b.offer = 200000
	if not t.b in c.buyers:
		c.buyers.append(t.b)
	close()
	m.greet(c, t.b)
	await frames(30)
	close()
	Game.sell(c, t.b)
	m.visit._sold_box()
	await frames(3)
	await snap("95_satildi")
	cash = Game.s.cash
	await press("Reklam izle")
	await frames(5)
	expect(Game.s.cash == cash + Game.tip_of(200000) and m.screen == "room", "bahşiş geldi, garaja dönüldü")
	# Kayıt kodu
	close()
	m.save_menu()
	await snap("96_kayit")
	Net.link = Pano.new()
	await press("Kaydımı")
	close()
	cash = Game.s.cash
	Game.s.cash = 1
	m._load_code()
	await snap("96_yukle")
	await press("Evet")
	expect(Game.s.cash == cash, "kayıt kodla geri geldi")
	# Arkadaş yarışı
	c = Game.make_car()
	c.model = "poyraz"; c.defects = []; c.known = []
	Game.s.garage = [c]
	var x := c.duplicate(true)
	x.merge({"model": "firtina", "skin": "alev", "skin1": "Limon", "skin2": "Turuncu", "color": "Siyah"}, true)
	var tr := []
	for i in 70:
		tr.append(minf(410.0, 2.4 * pow((i + 1) * 0.2, 2.0)))
	Net._me = {"id": "arkadas", "name": "Emre"}
	Net.link.send(Net.challenge(x, 12.9, tr))
	m.go("friends")
	await press("Kopyaladığım kodu")
	await snap("97_arkadas")
	await press("Yarış")
	await frames(20)
	close()
	await snap("98_arkadas_yarisi")
	await press("Çizgiye")
	close()
	var r: Race = m.race
	var n := 0
	while r.phase == "run" and n < 3000:
		n += 1
		r.gas = r.t >= Race.GO or r.revs < 4200
		if r.me.rpm > 5800 and r.t > Race.GO and r.me.shift <= 0:
			r.shift()
		if n % 6 == 0:
			await frames(1)
		else:
			r.step(1.0 / 60)
		if n == 500:
			await snap("98_yolda")
			r.fingers = {}
	await frames(5)
	expect(absf(r.foe_time - 12.9) < 0.05 and not r.won and Game.s.garage.size() == 1, "arkadaşın kaydı kendi süresinde bitirdi (%.2f)" % r.foe_time)
	await snap("99_sonuc")
	await press("Arkadaşına meydan oku")
	expect(not Net.rival(Net.link.fetch("yaris")).is_empty(), "kendi kodun hazır")
	close()
	await press("Telefona dön")
	expect(m.screen == "friends", "yarıştan telefona dönülür")

class Pano extends Net.Link:
	var t := ""
	func send(msg: Dictionary, text := "") -> bool:
		t = text + Net.pack(msg)
		return true
	func fetch(kind: String) -> Dictionary:
		return Net.unpack(t, kind)

## Kuzeye doğru önce kaldırım, sonra duvar gelen; araba boyunca boş bir sokak noktası.
func _wall_spot() -> Vector3:
	for i in 80:
		var p: Vector3 = m.world.town_pos(10, 14) + Vector3((i % 40) * 7, 0, (i / 40) * 70)
		var free := func(d: float) -> bool:
			for k in 14:
				if m._hit(Vector2(p.x - 1.3 + (k % 7) * 0.43, p.z - d - (0.5 if k > 6 else 0.0))):
					return false
			return true
		if m.world._val(p) != 0 or not range(-3, 10).all(free) or (m.town.city.parked + m.town.city.stands.values() + m.town.city.folk).any(func(q): return q.pos.distance_to(p - Vector3(0, 0, 5)) < 7):
			continue
		if m.world._val(p - Vector3(0, 0, 7)) == 1 and range(10, 14).any(func(d): return m.world._val(p - Vector3(0, 0, d)) == 2):
			return p
	assert(false, "duvar yeri yok")
	return Vector3.ZERO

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
	await touch(Vector2(1300, 600), Vector2(1000, 600))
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
	# Kusurları elle verdik: fiyatı da bu arabaya yakışır olsun ki pazarlık payı kalsın.
	c.ask = roundi(Game.clean_value(c) * 0.0007) * 1000
	c.floor = c.ask * 0.9
	c.counter = 0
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
	# Önüne trafik çıkarsa çarpıp durabilir: ulaştığı en yüksek hıza bakılır.
	var quick := 0.0
	for i in 210: # güçsüz araba ağırdan kalkar
		await frames(1)
		quick = maxf(quick, m.drive.kmh())
	expect(quick > 15 and m.drive.pos.distance_to(p0) > 8, "gaz parmağıyla araba gider (%.0f km/s, %.1f m, gaz %.1f, motor %s, el freni %s)" % [quick, m.drive.pos.distance_to(p0), m.pad.gas, m.ctl.on, m.ctl.hand])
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
	# Kademeli pedal, elle çevrilen direksiyon ve vites kolu.
	var pd: Pad = m.pad
	var touch := func(at: Vector2, on: bool):
		var t := InputEventScreenTouch.new()
		t.index = 3; t.pressed = on; t.position = xf * at
		Input.parse_input_event(t)
	m.drive.set_velocity(Vector2.ZERO)
	var foot := Rect2(pd.pedal(1))
	touch.call(Vector2(foot.get_center().x, foot.end.y - 20), true)
	await frames(40)
	expect(pd.gas > 0.2 and pd.gas < 0.6, "pedalın altı hafif basar (%.2f)" % pd.gas)
	touch.call(foot.get_center(), false)
	await frames(30)
	touch.call(pd.track().get_center() + Vector2(0, -140), true)
	await frames(3)
	for i in 8:
		var dr := InputEventScreenDrag.new()
		dr.index = 3; dr.position = xf * (pd.track().get_center() + Vector2.from_angle(-PI / 2 - (i + 1) * 0.17) * 140)
		Input.parse_input_event(dr)
		await frames(1)
	await frames(2)
	expect(pd.steer < -0.5 and absf(pd.turn + 1.36) < 0.1, "direksiyon parmakla döner (%.2f, %.2f)" % [pd.steer, pd.turn])
	touch.call(Vector2.ZERO, false)
	await frames(90)
	expect(pd.steer == 0.0, "bırakınca toplar")
	m.drive.set_velocity(Vector2.ZERO)
	for q in [["P", 0], ["R", 1], ["N", 2], ["D", 3]]:
		var lr := pd.lever()
		touch.call(lr.position + Vector2(60, lr.size.y * (0.125 + 0.25 * q[1])), true)
		await frames(3)
		expect(pd.sel == q[0], "vites kolu %s'ye geçer" % q[0])
		touch.call(Vector2.ZERO, false)
		await frames(2)
	pd.kmh = 30.0
	pd.choose("R")
	expect(pd.sel == "D" and pd.refused > 0, "giderken geri vitese geçmez")
	# Kaldırıma çıkılır, duvara vurunca sac göçer ve araba durur, geri vitesle kurtulunur.
	var hit := _wall_spot()
	m.town.city.traffic.clear()
	m.drive.setup(c, m.car_node.base); m.drive.set_velocity(Vector2.ZERO); m.drive.angle = PI / 2; m.drive.pos = Vector2(hit.x, hit.z)
	m.pad.set_process(false); m.pad.set_process_input(false)
	m.pad.gas = 1.0; m.pad.brake = 0.0; m.pad.steer = 0.0
	var high := 0.0
	c.defects.erase("dent")
	for i in 200:
		await frames(1)
		high = maxf(high, m.car_node.position.y)
	if high < 0.12:
		for k in 30:
			var q: Vector2 = m.drive.pos + Vector2(-0.95 + (k % 5) * 0.48, -1.4 - k / 5 * 0.3)
			if m._hit(q):
				print("    engel ", q, " duvar ", m.world.blocked(Vector3(q.x, 0, q.y)), " şey ", City.touch(m.bumps, Vector3(q.x, 0, q.y)), " ", m.bumps.map(func(b): return [b.pos, b.get("kind", ""), b.get("c", {}).get("model", b.get("look", ""))]))
	expect(high > 0.12, "araba kaldırıma çıkar (%s'den %s'e, %s)" % [hit, m.car_node.position, m.modal.visible])
	var stuck: Vector2 = m.drive.pos
	expect(not m._hit(stuck) and stuck.distance_to(Vector2(hit.x, hit.z)) < 14 and m.drive.kmh() < 8, "duvar arabayı durdurur")
	expect("dent" in c.defects and c.dents.size() > 0 and m.car_node.dented.size() > 0, "çarpınca sac göçer")
	m.pad.sel = "R"
	await frames(200)
	m.pad.gas = 0.0
	await frames(60)
	m.pad.sel = "D"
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
	# Benzin yolda biter: benzinlik mi, garaj mı?
	Store.owned = []
	for free in [false, true]:
		at = m.world.town_pos(24, 22)
		m.drive.pos = Vector2(at.x, at.z + 1.75)
		m.drive.set_velocity(Vector2.ZERO)
		Game.s.cash = 50000 if not free else -100
		c.fuel = 0.0
		await frames(6)
		if free:
			m._no_gas(c, true)
			await frames(3)
		await snap("23_benzin_bitti" + ("_bedava" if free else ""))
		await press("Benzinliğe")
		await frames(120)
		var left: int = Game.s.cash
		expect(m.screen == "drive" and not m.modal.visible and m._drive_near() == "fuel", "çekici benzinliğe bırakır")
		expect(c.fuel == (20.0 if free else 100.0) and left == (-600 if free else 50000 - Game.tow_cost(c) - 2500), "benzinlikte depo dolar: %d%%, kasa %d" % [c.fuel, left])
		await snap("23_pompada")
	Game.s.cash = 50000
	m.drive.set_velocity(Vector2.ZERO)
	var start: Vector2 = m.drive.pos
	m.ctl.on = true
	m.pad.set_process(false); m.pad.set_process_input(false)
	m.pad.sel = "D"
	m.pad.gas = 0.6
	await frames(240)
	m.pad.gas = 0.0
	m.pad.set_process(true); m.pad.set_process_input(true)
	expect(m.drive.pos.distance_to(start) > 4.0, "pompadan yola çıkılır")
	c.fuel = 0.0
	m.drive.set_velocity(Vector2.ZERO)
	await frames(6)
	await press("Garaja")
	await frames(20)
	expect(m.screen in ["garage", "room"] and c.fuel == 0.0 and Game.s.cash == 50000 - Game.tow_cost(c), "istersen garaja çeker")
	m.start_drive(c)
	await frames(4)
	await press("Olur")
	expect(c.fuel == 100.0, "garajda boş depo çekiciyle dolar")
	c.fuel = 100.0
	m.start_drive(c)
	await frames(30)
	at = m.world.town_pos(World.GARAGE.x, World.GARAGE.y + 1)
	m.drive.pos = Vector2(at.x, at.z)
	await frames(10)
	await press("Garaja gir")
	expect(m.screen in ["garage", "room"], "garaja sürerek girilir")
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
	Game.s.cash = 5000000
	lv(30)
	own_all()
	m.go("work", c)
	close()
	var hp0 := Game.power(c)
	await snap("24_atolye")
	m.go("engines")
	await snap("24_motorlar")
	var pick: String = Game.engines_for(c).filter(func(k): return Data.ENGINES[k].level <= 30)[-1]
	m._set_engine(pick)
	await wait_veil()
	expect(c.engine == pick and Game.power(c) > hp0 * 1.3, "motor değişir: %s, %d beygir" % [pick, roundi(Game.power(c))])
	m.go("exhausts")
	await snap("24_egzozlar")
	m._set_exhaust("titan")
	await wait_veil()
	expect(Game.exhaust(c) == "titan", "egzoz değişir")
	m.go("work")
	for i in 2:
		m._tune("susp")
		await wait_veil()
	expect(Game.mod(c, "susp") == 2, "modifiye takılır")
	m.set_meta("look", Game.look_of(c))
	m.go("paint")
	m.yaw = 0.7
	await snap("25_boya")
	m.get_meta("look").merge({"color": "Mor", "finish": "inci", "iki": "tavan", "iki_renk": "Siyah", "dov": "kurt", "dov_renk": "Beyaz", "num": 27}, true)
	m.draw_screen()
	await snap("25_sticker")
	await press("Vazgeç")
	expect(c.color == "Kiremit", "vazgeçince boya değişmez")
	m.go("plate")
	m.set_meta("plate_style", "mor"); m.set_meta("plate_text", "34 USTA 27"); m.draw_screen()
	await snap("25_plaka")
	await press("Tak:")
	expect(c.plate_style == "mor" and c.plate == "34 USTA 27", "özel plaka takılır")
	m.go("garage", c)
	lv(2)
	Game.s.tools = {}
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
	expect(m.screen == "buyers" and c.listed > 0, "ilana çıkar")
	m.go("room")
	await frames(10)
	m.room.pos = Room.bed()
	await frames(6)
	await press("Yat, günü bitir")
	find_button(m.modal, "Yat, günü bitir").pressed.emit()
	await wait_veil()
	c.buyers = [{"here": true, "eta": 0.0, "name": "Pazarcı Sultan", "line": "Son ne olur? Nakit elimde.", "max": c.listed * 0.93, "seen": ["oil", "brakes", "hood"], "offer": int(c.listed * 0.8 / 1000) * 1000, "mood": 2}]
	await snap("13_gunaydin")
	await press("Güne başla")
	m.knock(c, c.buyers[0])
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
	c.buyers[0].mood = 2; c.buyers[0].max = c.listed * 0.93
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
	expect(m.screen == "room" and not m.visit.busy(), "sahne toplanır")
	# Sokakta duran araba da satılır; beklemeden konuşulur, vazgeçilir, sonra satılır.
	for i in [8, 2]:
		var d := Game.make_car()
		d.id = 950 + i
		d.model = "poyraz"; d.defects = ["fog"]; d.known = ["fog"]
		var q := City.spot(i)
		d["out"] = [q.pos.x, q.pos.z, q.angle]
		Game.s.garage = [d]
		Game.list_car(d, 200000, true)
		d.buyers = [{"here": true, "eta": 0.0, "name": "Baba Kemal", "line": "Aile arabası bakıyorum.", "max": 190000.0, "seen": ["fog"], "offer": 170000, "mood": 2}]
		m.go("buyers", d)
		await press("Karşıla")
		close()
		await frames(200)
		await snap("64_sokakta_%d" % i)
		expect(m.cam.is_position_in_frustum(m.visit.car.global_position + Vector3(0, 0.7, 0)) and m.visit.car.is_visible_in_tree(), "satılan araba ekranda: %s araba %s kamera %s" % [m.visit.at, m.visit.car.global_position, m.cam.global_position])
		await press("Beklemeden")
		await frames(90)
		expect(m.screen == "deal", "sokaktaki arabada pazarlık: " + q.name)
		var keep: Dictionary = d.buyers[0].duplicate(true)
		await press("Vazgeç")
		await frames(5)
		expect(d.buyers.is_empty(), "anlaşamayan alıcı gider")
		Game.s.time = 660.0
		d.buyers = [keep]
		expect(m.screen == "walk" and d in Game.s.garage and d.has("out"), "vazgeçince araba yerinde kalır")
		if i == 8:
			# Alıcı kızıp giderse sahne en çok iki saniyede kapanır.
			var e: Dictionary = d.buyers[0].duplicate(true)
			m.go("buyers", d)
			await press("Karşıla")
			close()
			await frames(20)
			await press("Beklemeden")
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
		await press("Karşıla")
		close()
		await frames(20)
		await press("Beklemeden")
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
	lv(10, 780)
	Game.s.day = 3
	Game._make_lots()
	Game.s.level_seen = 10
	for q in Game.s.market:
		q.loc = true
	m.harita.open()
	await snap("20_harita")
	await press("Depo Mezadı")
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
	m.home()
	await frames(3)
	m.harita.open()
	var n0: int = Game.s.market.filter(func(q): return not q.gone).size()
	await frames(3)
	expect(m.harita.spots.size() >= n0 + 7, "haritada garaj, işyerleri ve bütün ilanlar var")
	m.harita.close()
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
	lv(14)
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
	own_all()
	Game.s.time = 660.0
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
	c.defects.append("rims"); c.known.append("rims")
	m.go("garage", c)
	m.work.surface("rims", c)
	await frames(40)
	await snap("48_jant")
	for i in 200:
		if m.work.kind == "":
			break
		var l2: Vector2 = m.screen_at(m.work.node.global_position)
		await rub(l2 + Vector2(-60, 0), l2 + Vector2(70, 8))
	expect(not "rims" in c.defects, "ovunca jant parlar")
	for job in [["wheel", "brakes"], ["lamp", "lamp"], ["bumper", "bumper"]]:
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
		expect(Game.buy_part(c, job[1], false) and Game.s.cash < cash, "parça alınır")
		m.draw_screen()
		await press("Bagajdaki")
		expect(not job[1] in c.defects, job[0] + ": yeni parça kusuru giderir")
		if job[0] == "wheel":
			await press("Türbin")
			expect(c.rim == "turbin", "jant değişir")
		else:
			await press("Parçayı yerine tak")
		await frames(50)
		await nut_taps()
		expect(m.screen == "garage" and m.work.kind == "", job[0] + ": iş biter")
		await frames(25)
	expect(m._lack(Data.TOOLS.engine[0]) == "usta", "motor işi garajda yapılamaz, ustaya gider")
	Game.mend(c, "oil")
	await snap("44_bitti")
	c.color = "Beyaz"
	m.go("work", c)
	close()
	m.set_meta("look", Game.look_of(c))
	m.go("paint")
	m.get_meta("look").merge({"color": "Gece mavisi", "skin": "serit", "skin1": "Beyaz"}, true)
	m.draw_screen()
	await press("Uygula")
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
	lv(14)
	own_all()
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
func _part_cabins(list: Array) -> void:
	close()
	var i := 0
	for id in list:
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

## Garajın içi, dükkânlar, banka, tamirci, ekspertiz, hurdacı, mesajlar.
func _part_places() -> void:
	close()
	lv(8)
	Game.s.cash = 400000
	Game.s.garage = []
	for q in [["yoruk", ["dirt", "fog", "brakes", "gasket"]], ["poyraz", ["rims", "tires"]], ["lodos", ["dent"]]]:
		var c := Game.make_car()
		c.model = q[0]; c.defects = q[1].duplicate(); c.known = c.defects.filter(func(d): return d != "gasket"); c["mastered"] = false; c.fuel = 50; c.color = "Kiremit" if q[0] == "yoruk" else "Beyaz"
		Game.s.garage.append(c)
	var a: Dictionary = Game.s.garage[0]
	Game.s.tools = {"far_kit": 3, "obd": 1, "boyaolcer": 1}
	m.go("room")
	close()
	await frames(30)
	await snap("71_garaj_ici")
	m.room.pos = Vector3(-3.4, 0, 4.6)
	m.room.cyaw = PI
	await frames(40)
	await snap("71_garaj_arabalar")
	var z0: Vector3 = m.room.pos
	await hold(m.outside.stick.center(), m.outside.stick.center() + Vector2(0, -130), 60)
	expect(m.room.pos.distance_to(z0) > 2 and m.room.clear(m.room.pos), "garajda yürünür, arabanın içinden geçilmez")
	m.room.pos = Room.tools() + Vector3(-1.2, 0, 0)
	m.room.cyaw = PI / 2 - 0.4
	await frames(40)
	await snap("71_garaj_alet")
	await press("Alet dolabı")
	await snap("71_aletler")
	await press("Kapat")
	m.room.pos = m.room.at(a) + Vector3(1.55, 0, 0.5)
	await frames(8)
	await press("%s: işlem" % Data.MODELS[a.model].name)
	expect(m.screen == "garage" and m.cur == a, "arabanın yanından işlem ekranı açılır")
	close()
	await snap("71_islem")
	await press("Garajda gez")
	m.room.pos = Room.door()
	await frames(8)
	await press("Dışarı çık")
	expect(m.screen == "walk", "kapıdan sokağa çıkılır")
	close()
	# Yedek parçacı
	for id in ["parts", "bank", "mechanic", "expert", "scrap"]:
		m.outside.pos = m.outside.place_at(id) + Vector3(0, 0, 1.2) if id != "scrap" else Hurda.door()
		m.outside.cyaw = PI
		m.outside.face = PI
		await frames(25)
		await snap("72_onu_" + id)
		expect(m.outside.act.visible and m.outside.act.text.begins_with(Data.PLACES[id]), "kapıda düğme çıkar: " + id)
	m.outside._visit_place("parts")
	close()
	await frames(20)
	await snap("73_parcaci")
	m.places.choose("anahtar")
	await frames(6)
	await snap("73_parca_sec")
	await press("Al:")
	expect(Game.has("anahtar"), "alet satın alınır")
	var cash: int = Game.s.cash
	expect(Game.buy_part(a, "brakes", false) and Game.s.cash < cash, "sıfır parça alınır")
	await press("Çık")
	expect(m.screen == "walk", "dükkândan çıkılır")
	m.outside._visit_place("bank")
	await frames(30)
	await snap("74_banka")
	cash = Game.s.cash
	await press("Krediyi çek")
	expect(Game.s.cash > cash and not Game.s.loan.is_empty(), "kredi çekilir")
	await snap("74_banka_borc")
	await press("Çık")
	# Tamirci
	Game.s.time = 660.0
	m.tow_to_mech(a)
	await wait_veil()
	close()
	await snap("75_tamirci")
	await press("Lifte al")
	await wait_veil()
	expect("gasket" in a.known, "usta gizli kusuru bulur")
	close()
	await press("Ekspres")
	await wait_veil()
	expect(not "gasket" in a.defects, "usta tamir eder")
	await press("Modifiye")
	close()
	await snap("75_modifiye")
	# Tamircide parça denerken araba görünür: geniş atölyede, kamera parçanın yanına döner.
	m.go("kits")
	close()
	m.look_at_part("kanat")
	await frames(90)
	var seen_at: Vector2 = m.screen_at(m.car_node.global_position + Vector3(0, 0.6, 0))
	expect(m.world_kind == "usta" and m.cam.global_position.x < -2.0 and seen_at.x > 100 and seen_at.x < m.free_w(), "tamircide denenen parça görünür")
	await snap("75_usta_parca")
	m.go("work")
	await press("Geri")
	expect(m.screen == "mechanic", "modifiyeden tamirciye dönülür")
	await press("Çekici eve")
	expect(m.screen == "garage", "çekici geri getirir")
	# Arabayı bırak: atölyede kalır, usta arar, kapıdan alınır.
	a.defects.append("lamp"); a.known.append("lamp")
	Game.s.time = 660.0
	m.tow_to_mech(a)
	await wait_veil()
	close()
	await snap("75_birak")
	await press("Bırak")
	await frames(10)
	expect(a.has("tamir") and m.screen == "room" and m.modal.visible, "araba ustada kalır, sen evdesin")
	await press("Emanet araba")
	close()
	expect(not Tamir.loaner().is_empty(), "usta emanet araba verir")
	m.outside.enter(m.outside.place_at("mechanic") + Vector3(0, 0, 1.0), PI)
	await frames(60)
	m.outside._visit_place("mechanic")
	close()
	await frames(50)
	expect(m.screen == "atolye" and not m.world.city.folk.filter(func(q): return q.has("usta")).is_empty(), "usta arabanın başında çalışır")
	await snap("75_atolye")
	Game.tick(90)
	await frames(6)
	expect(Tamir.ready(a) and find_label("hazır, kapının önünde"), "iş bitince usta arar")
	await snap("75_telefon")
	close()
	m.go("atolye")
	await press("Arabamı al")
	for i in 260:
		await frames(1)
		if m.screen == "drive":
			break
	expect(m.screen == "drive" and not a.has("tamir") and Tamir.loaner().is_empty(), "araba tamirhaneden sürülerek alınır")
	m._drive_quit()
	await frames(5)
	close()
	Game.s.time = 660.0
	# Kendin sürüp girme
	m.start_drive(a)
	close()
	for id in ["mechanic", "expert"]:
		var p: Vector3 = m.outside.place_at(id)
		m.drive.pos = Vector2(p.x, p.z + 1)
		m.drive.set_velocity(Vector2.ZERO)
		await frames(6)
		await m._drive_act()
		if id == "expert":
			await frames(3)
			await snap("76_muayene")
			find_button(m.modal, "Ekspertiz").pressed.emit()
			await frames(3)
		await wait_veil()
		close()
		expect(m.screen == {"mechanic": "mechanic", "expert": "report"}[id], "arabayla girilir: " + id)
		if id == "mechanic":
			await snap("75_bakim")
			await press("Yenile")
			await wait_veil()
			expect(Bakim.of(a).yag == 100.0, "usta beklerken yağı yeniler")
			await press("Arabayı al")
		else:
			await snap("76_ekspertiz")
			await press("Tamam")
		expect(m.screen == "drive", "arabayla çıkılır: " + id)
	# Yolda biten yağ, patlayan lastik, polis kontrolü
	m.ctl.on = true
	a.bakim.yag = 0.0
	m._worn("yag_bitti", a)
	await frames(3)
	await snap("76_yagsiz")
	find_button(m.modal, "Yağ getirt").pressed.emit()
	await frames(3)
	expect(a.bakim.yag == 60.0, "yola yağ getirtilir")
	a.bakim.teker = 0.001
	a.defects.erase("tires")
	m._worn(Bakim.wear(a, 50, 0, 0), a)
	await frames(3)
	find_button(m.modal, "Stepneyi").pressed.emit()
	await frames(3)
	expect("tires" in a.defects and m.drive.worn, "patlayan lastik sürüşe yansır")
	a.muayene = -5
	a.erase("cevrildi")
	Game.s["evrak"] = true
	var q := Bakim.check(a)
	m._fined("evrak", q.cost, q.text, {})
	await frames(3)
	await snap("76_evrak_cezasi")
	close()
	m._inspect_here(a)
	await wait_veil()
	expect(not Bakim.valid(a, "muayene"), "patlak lastikli araba muayeneden kalır")
	close()
	m.go("evrak")
	await snap("76_evrak")
	m.go("drive")
	m._drive_quit()
	await frames(5)
	close()
	Game.s.time = 660.0
	Game._make_wrecks()
	m.outside.pos = Hurda.door()
	m.outside.enter()
	await frames(10)
	expect(m.outside.act.text.begins_with("Hurdacı"), "barakanın kapısı")
	m.outside._visit_place("scrap")
	await frames(20)
	await snap("77_hurdaci")
	await press("Çık")
## Telefondaki mesajlar, uygulamalar, uyku, seviye atlama.
func _part_phone() -> void:
	close()
	lv(8)
	var a := Game.make_car()
	a.model = "yoruk"; a.defects = ["dirt"]; a.known = ["dirt"]
	Game.s.garage = [a]
	m.go("room")
	Game.list_car(a, int(Game.known_value(a)), true)
	Game.s.time = 545.0
	for i in 200:
		Game.tick(3)
		if not Game.s.chats.is_empty():
			break
	await frames(5)
	await snap("78_bildirim")
	expect(not Game.s.chats.is_empty(), "alıcı mesaj atar")
	m.go("msgs")
	await snap("78_mesajlar")
	var q: Dictionary = Game.s.chats[0]
	m.phone.open_t = q
	m.go("thread")
	for i in 8:
		var r := Game.replies(q)
		if r.is_empty():
			break
		m.phone.answer(q, r[0][0])
		await frames(3)
		for k in 4:
			if not q.wait and not q.done and q.stage != "yolda":
				Game.tick(4)
	await snap("78_konusma")
	for s_ in ["apps", "road", "bankapp", "raceapp", "tools", "market"]:
		m.go(s_)
		close()
		await snap("79_" + s_)
	Game.s.time = 1330.0
	var n0: int = Game.s.chats.size()
	Game.tick(231)
	expect(Game.s.chats.size() == n0, "gece kimse yazmaz")
	m.go("room")
	await frames(10)
	expect(m.modal.visible, "gece ikide uyku bastırır")
	await snap("79_uyku")
	await press("Uyu")
	await wait_veil()
	expect(Game.s.day == 2 and Game.s.time < 600, "sabah olur")
	close()
	lv(9)
	Game.s.level_seen = 8
	await frames(5)
	expect(m.modal.visible, "seviye atlama kutlanır")
	await snap("79_seviye")
	m.modal.visible = false
	await _cheats()

## Kaporacı, kusur saklayan satıcı, sabır kutuları ve hesap sorma.
func _cheats() -> void:
	Game.s.sold = 3
	Game.s.time = 700.0
	Game.s.cash = 3000000
	var c := Game.make_car("yoruk")
	c.merge({"huy": "kazikci", "seller": 1, "defects": ["gasket", "dirt"], "known": ["dirt"], "told": ["dirt"], "spot": 0, "patience": 1, "sabir": 4}, true)
	c.erase("who")
	var t := Satici.trap()
	Game.s.garage = []
	Game.s.market = [c, t]
	m.go("chat", t)
	for id in ["var", "foto", "konum"]:
		Game.message(t, id)
	m.draw_screen()
	await frames(4)
	await press("Kapora gönder")
	find_button(m.modal, "Gönder").pressed.emit()
	await frames(6)
	await snap("79_kaporaci")
	expect(t.get("kacti", false), "kaporacı kaçar")
	await press("Şikâyet sayfası")
	await press("Savcılığa şikâyet et")
	expect(Game.s.kacan[0].state == "sikayet", "şikâyet edilir")
	m.show_car({})
	m.where = "out"
	m.set_world("town")
	m.outside.enter(City.spot(0).pos + Vector3(0, 0, -2.2), 0.0)
	await frames(90)
	close()
	expect(not m.outside.city().stands.has(int(t.id)), "kaporacının arabası sokakta yoktur")
	await press("Çay ısmarla")
	await press("Güzel söz")
	expect(c.patience == 2, "çay sabrı artırır, kazıkçıya laf işlemez")
	await snap("79_sabir")
	Game.message(c, "kusur")
	Game.offer(c, c.ask)
	Game.checkup(c)
	m.phone.tab = "sat"
	m.go("market")
	await frames(4)
	await press("Satıcı kusur gizlemiş")
	await press("Ara, hesabını sor")
	await press("1")
	await snap("79_hesap")
	await press("Dava aç")
	expect(m.screen == "dava" and Game.s.cases[0].get("kind", "") == "satici", "satıcıya dava açılır")
	await snap("79_dava")
	Game.s.day += 4
	Game._judge(Game.s.cases[0], [])
	m.draw_screen()
	await frames(4)
	m.phone.tab = "al"

## Akşam sokağı ve yarış.
func _part_race() -> void:
	close()
	lv(16, 1230.0)
	Game.s.day = 3
	Game.s.cash = 300000
	var c := Game.make_car()
	c.model = "poyraz"; c.defects = []; c.known = []; c["mastered"] = true; c.fuel = 80
	c.merge({"color": "Turuncu", "finish": "metalik", "skin": "alev", "skin1": "Siyah", "skin2": "Limon", "num": 7, "plate_style": "siyah", "rim": "turbin"}, true)
	Game.s.garage = [c]
	m.start_drive(c)
	m.cabin = false
	close()
	await frames(30)
	await snap("80_gece_surus")
	var p: Vector3 = m.outside.place_at("race")
	m.drive.pos = Vector2(p.x + 20, p.z - 1.75)
	m.drive.angle = PI
	m.drive.set_velocity(Vector2.ZERO)
	await frames(80)
	await snap("80_sahil")
	m.drive.pos = Vector2(p.x, p.z + 1.75)
	await frames(5)
	await press("Yarışa gir")
	await frames(10)
	close()
	await snap("81_yaris_secim")
	for k in ["fun", "bet", "pink"]:
		if k == "pink":
			c.engine = Game.engines_for(c)[-1]
			c.mods = {"ecu": 2, "turbo": 2, "tires": 2}
		var n := 0
		var least := 99.0
		# Kusursuz oynayan biri: orijinal arabayla yine de geçememeli.
		var r: Race = m.race
		r._choose(k)
		await frames(20)
		if k == "fun":
			await snap("81_rakip")
		r._start()
		close()
		var shots_ := {60: "82_isik", 215: "82_kalkis", 420: "82_yolda"}
		while r.phase == "run" and n < 3000:
			n += 1
			r.gas = r.t >= Race.GO or r.revs < 4200
			if r.me.rpm > 5800 and r.t > Race.GO and r.me.shift <= 0:
				r.shift()
			if k == "fun" or n % 12 == 0:
				await frames(1)
			else:
				r.step(1.0 / 60)
			if k == "fun" and shots_.has(n):
				await snap(shots_[n])
				r.fingers = {}
		await frames(5)
		await snap("83_sonuc_" + k)
		print("    ", k, " ben %.2f rakip %.2f" % [r.my_time, r.foe_time])
		expect(r.won == (k == "pink"), "%s: %s" % [k, "güçlü araba kazanır" if k == "pink" else "orijinal araba kazanamaz"])
		if k != "pink":
			await press("Bir yarış daha")
	expect(Game.s.garage.size() == 2, "ruhsatına kazanınca araba senin olur")
	await press("Yola dön")
	expect(m.screen == "drive", "yarıştan yola dönülür")
	await frames(5)
	await press("Arabadan in")
	close()
	await frames(30)
	await snap("84_gece_yuruyus")

## Tampon ekranı, havalı süspansiyonun gözle görülür inip kalkması ve paketle gelen araba.
func _part_kits() -> void:
	close()
	lv(25)
	var c := Game.make_car()
	c.model = "poyraz"; c.defects = []; c.known = []; c["mastered"] = true; c.fuel = 100
	Game.s.garage = [c]
	Game.s.tools = {"anahtar": true, "kriko": true}
	m.where = "in"
	var had: int = Game.s.cash
	var park: int = Game.s.park
	var owned: Array = Store.owned.duplicate()
	Game.s.cash = 9000000
	m.go("work", c)
	await frames(4)
	close()
	m.go("kits", c)
	await frames(6)
	await press("Üstünde gör")
	await frames(4)
	expect(m.car_node.kits.values().any(func(l): return l.any(func(q): return q.visible)) and c.get("kit", []).is_empty(), "takmadan üstünde görünür")
	await snap("87_parca")
	expect(find_button(m.ui, "Satın al") != null or find_button(m.ui, Store.price("govde")) != null, "özel tampon altın anahtarla satılır")
	Store.owned = ["govde"]
	for id in Game.kits_for(c.model):
		Game.set_kit(c, id, true)
	Game.set_stance(c, "ride", "hava")
	m.car_node.refresh(c)
	m.go("rimshop", c)
	await frames(70)
	var y0: float = m.car_node.chassis.position.y
	await press("Yere indir")
	await frames(8)
	var y1: float = m.car_node.chassis.position.y
	await frames(90)
	var y2: float = m.car_node.chassis.position.y
	expect(y2 < y1 and y1 < y0 and absf(y0 - y2 - 0.085) < 0.005, "havalı süspansiyon göz önünde iner: %.3f, %.3f, %.3f" % [y0, y1, y2])
	await snap("87_hava_yerde")
	await press("Kaldır")
	await frames(100)
	expect(m.car_node.chassis.position.y > y2 + 0.17, "kalkar")
	await snap("87_hava_kalkik")
	Game.s.market = Game.s.market.filter(func(q): return not Data.MODELS[q.model].has("pack"))
	Store.owned = ["efsane", "arazi"]
	Store.changed.emit()
	m.where = "in"
	m.go("room")
	await frames(3)
	expect(not Game.s.market.any(func(q): return Data.MODELS[q.model].has("pack")) and Game.s.pack_wait.size() == 2, "paket alınınca araba hemen düşmez")
	Game.s.pack_wait.efsane = 0.1
	await frames(20)
	expect(Game.s.market.any(func(q): return Data.MODELS[q.model].get("pack", "") == "efsane"), "süre dolunca ilana düşer")
	m.go("rimshop", c)
	await frames(3)
	Game.s.park = 4
	m.open_pack("efsane")
	await frames(20)
	await snap("87_efsane")
	for k in ["sahin", "toros", "serce", "yirtici"]:
		m.phone._bring(k)
		await frames(3)
		var g := Game.gift_of(k)
		expect(not g.is_empty(), k + " garaja gelir")
		m.where = "in"
		m.go("garage", g)
		close()
		await frames(40)
		expect(m.car_node.kits.size() == Game.kits_for(k).size(), k + " parçalarıyla durur")
		await snap("88_" + k)
		if k != "sahin":
			Game.put_away(g)
	m.where = "in"
	m.go("room")
	await frames(20)
	await snap("88_garaj")
	# Yolda giderken de düğmeyle iner.
	var sh := Game.gift_of("sahin")
	m.start_drive(sh)
	await frames(40)
	close()
	expect(m.screen == "drive" and m.air_b.visible and m.air_b.text == "Yere indir", "sürüşte hava düğmesi görünür")
	var up: float = m.car_node.chassis.position.y
	m.air_b.pressed.emit()
	await frames(80)
	expect(m.car_node.chassis.position.y < up - 0.07 and m.air_b.text == "Kaldır", "sürüşte iner")
	await snap("88_surus")
	sh.erase("out")
	m.go("garage", c)
	Store.owned = owned
	Game.check_gifts()
	Game.s.vault = {}
	c.erase("kit")
	c.erase("air")
	c["ride"] = "stok"
	Game.s.cash = had
	Game.s.park = park
	m.cur = c
	m.where = "in"
	m.go("work", c)
	await frames(4)

## Kademe düşünce geri tırmanmaz; en altta da zorlanırsa 30 kareye sabitlenir.
func _judge_test() -> void:
	var cap := Engine.max_fps
	Engine.max_fps = 60
	m.quality(2)
	m.best = 1
	m.low = 0
	m.calm = 0
	for i in 40:
		m.judge(20.0)
	expect(m.level == m.LEVELS.size() - 1 and Engine.max_fps == 30, "zorlanan telefonda en hafif görüntü ve sabit 30 kare")
	Engine.max_fps = 60
	m.quality(3)
	m.best = 3
	for i in 200:
		m.judge(60.0)
	expect(m.level == 3, "zorlandığı kademeye geri çıkmaz")
	m.best = 1
	var kind: String = m.world_kind
	m.world_kind = "town"
	for i in 200:
		m.judge(60.0)
	m.world_kind = kind
	expect(m.level == 1, "rahat telefonda güzelleşir")
	m.quality(0)
	Engine.max_fps = cap

## Neon, gardırop, tabela, usta kartı ve çok oyunculu sayfası.
## Büyük harita, hikâye ve mahkeme.
func _part_story() -> void:
	close()
	lv(10, 660)
	Game.s.day = 9
	Game.s.sold = 3
	Game.s.yol = Story.YOL.duplicate(true)
	Game.s.yol.day = 9 # haber kendiliğinden gelip haritayı kapatmasın
	Game.s.cash = 400000
	var c := Game.make_car()
	c.merge({"model": "ruzgar", "defects": [], "known": [], "fuel": 90}, true)
	Game.s.garage = [c]
	for q in Game.s.market:
		q.loc = true
	m.outside.enter(Harita.home_pos(), 0.0)
	await wait_veil()
	close()
	# Mini haritaya dokununca büyür
	var small: Control = m.outside.map
	expect(small.is_visible_in_tree(), "sokakta mini harita var")
	await touch(small.get_global_rect().get_center())
	expect(m.harita.visible and get_tree().paused, "mini haritaya dokununca büyük harita açılır, oyun bekler")
	await snap("190_buyuk_harita")
	await press("Nazar'ın Kuaförü")
	expect(m.outside.goal != null and m.outside.goal.distance_to(Venue.door("kuafor")) < 12 and m.harita.route.size() > 1, "kuaför seçilince yolu çizilir")
	await snap("191_harita_yol")
	await press("Yola çık")
	expect(not m.harita.visible and not get_tree().paused and m.outside.goal != null, "harita kapanır, yol mini haritada kalır")
	await frames(20)
	await snap("192_mini_yol")
	m.harita.open()
	await press("Yolu kapat")
	expect(m.outside.goal == null, "yol kapanır")
	m.back()
	expect(not m.harita.visible and not get_tree().paused, "geri tuşu haritayı kapatır")
	# Arabadayken de açılır
	# Hikâye
	Game.s.yol.day = 0
	expect(Story.call_due() == 0, "hikâyenin ilk haberi hazır")
	m._saga_call(0)
	await snap("193_hikaye_haber")
	await press("Yol tarifi ver")
	expect(m.harita.visible and m.outside.goal.distance_to(Story.stop().pos) < 1, "hikâyenin yolu çizilir")
	m.harita.close()
	var at: Vector3 = Story.stop().pos
	m.outside.enter(at + Vector3(0, 0, 3), 0.0)
	await wait_veil()
	for i in 60:
		await frames(5)
		if m.modal.visible:
			break
	expect(m.modal.visible and find_label("Yadigâr"), "yerine varınca Necati Usta anlatır")
	await snap("194_hikaye")
	await press("O arabayı bulup")
	expect(int(Game.s.yol.at) == 1 and Story.parts() == ["Fotoğraf"], "cevap verilir, fotoğraf bulunur")
	await press("Devam")
	close()
	m.go("apps")
	await frames(3)
	close()
	await snap("195_telefon")
	# Günlük iş: kurye iki durakta tamamlanır, parası gelir
	Game.s.sold = maxi(Game.s.sold, 1)
	Gunluk.make("kurye")
	m.town.city.sync()
	m.go("gorev")
	await frames(3)
	expect(find_label("Bugünün işi") and find_label(Gunluk.title()), "günlük iş görevler sayfasında")
	await snap("195_gunluk")
	await press("Yol tarifi")
	expect(m.harita.visible and m.outside.goal.distance_to(Gunluk.stop().pos) < 1, "günlük işin yolu çizilir")
	m.harita.close()
	var was_cash: int = Game.s.cash
	var won := Gunluk.prize() + (Gunluk.bonus() if Gunluk.steps_left() == 1 else 0)
	for b in ["Aldım", "Buyur"]:
		m.outside.enter(Gunluk.stop().pos, 0.0)
		await wait_veil()
		for i in 60:
			await frames(5)
			if m.modal.visible:
				break
		await snap("195_gunluk_" + b.to_lower())
		await press(b)
	expect(Gunluk.data().done and Game.s.cash == was_cash + won, "emanet teslim edilir, para gelir")
	for i in 40:
		await frames(5)
		if m.modal.visible:
			break
	expect(find_label("Bugünün işi bitti"), "iş bitince haber verilir")
	await press("Bereket")
	m.go("hikaye")
	await snap("196_yadigar")
	# Eski cevapların izleri: en uzun bölümler ekrana sığmalı
	for i in [4, 8, 11]:
		Game.s.yol.at = i
		Game.s.yol.call = true
		Game.s.yol.picks = range(i).map(func(_i): return 1)
		m._saga(i)
		await frames(3)
		var box: Control = m.modal.get_child(m.modal.get_child_count() - 1).get_child(0)
		expect(find_label(Story.text(i).right(40)) and m.modal.get_global_rect().grow(1).encloses(box.get_global_rect()), "bölüm %d ekrana sığar" % (i + 1))
		await snap("196_iz_%d" % i)
		m.modal.visible = false
	Game.s.yol.at = 12
	Game.s.yol.picks = range(12).map(func(_i): return 1)
	Game.s.yol.call = false
	m.go("hikaye")
	await snap("196_yadigar_son")
	Game.s.cash = 400000
	# Mahkeme
	Game.sue({"id": 1, "who": "Hakan Bey", "car": "Rüzgar", "price": 420000, "cost": 60000, "found": ["gasket", "km"]})
	m._sued(Game.s.cases[0])
	await snap("197_dava_haberi")
	await press("Dosyaya bak")
	expect(m.screen == "dava" and find_label("Hakan Bey"), "dava dosyası açılır")
	await snap("198_mahkeme")
	close()

## Arızalar yolda hissedilir, lambaları göstergede yanar.
func _part_faults() -> void:
	close()
	lv(6, 660)
	Game.s.yol.day = Game.s.day
	Game.s.day = Game.s.yol.day
	var c := Game.make_car()
	c.merge({"id": 4, "model": "ruzgar", "defects": ["gearbox", "brakes", "tires", "gasket", "electric"], "known": [], "fuel": 90}, true)
	Game.s.garage = [c]
	var a: Vector3 = World.new_pos(30, 19) + Vector3(0, 0, 1.75)
	m.start_drive(c, [a.x, a.z, 0.0])
	await wait_veil()
	close()
	m.town.city.traffic.clear()
	m.town.city.next_patrol = 1e9
	m.town.city.next_ambulance = 1e9
	m.ctl.on = true
	m.ctl.hand = false
	m.pad.set_process(false); m.pad.set_process_input(false)
	m.pad.gas = 1.0; m.pad.brake = 0.0; m.pad.steer = 0.0
	var z0: float = m.drive.pos.y
	var most := 0.0
	for i in 330: # beş arızalı araba ikinci vitesin sonuna 16 saniyede varabilir
		await frames(3)
		most = maxf(most, absf(m.drive.pos.y - z0))
		if most > 1.0:
			m.drive.pos.y = z0 # yolda tut, duvara gitmesin
			m.drive.angle = 0.0
		if m.drive.grind > 0:
			break
	expect(m.drive.cap == 1 and m.drive.gear <= 1 and m.drive.grind > 0, "şanzıman arızalı: 3. vitese geçmez, hırlar")
	expect(most > 1.0, "direksiyon bir yana çeker")
	expect(m.dials.lamps.size() == 6, "göstergede altı lamba yanar: %d" % m.dials.lamps.size())
	m.drive.hot = 0.95
	await frames(30)
	m.cabin = false
	await frames(12)
	await snap("200_ariza")
	m.cabin = true
	await frames(30)
	await snap("201_ariza_kabin")
	m.cabin = false
	m.pad.gas = 0.0
	await frames(30)
	# Çimde: az tutar, toprak izi ve toz kalkar
	c.merge({"defects": []}, true)
	var free := Vector3.INF
	for i in 4000:
		var p := World.new_pos(3 + i % 80, 3 + i / 80 * 0.5)
		if range(-2, 12).all(func(k): return m.world.is_soft(p + Vector3(k * 3, 0, 0)) and not m.world.blocked(p + Vector3(k * 3, 0, 0), 3.0)):
			free = p
			break
	expect(free != Vector3.INF, "arabanın girebileceği çim var")
	m.start_drive(c, [free.x, free.z, 0.0])
	await wait_veil()
	close()
	m.ctl.on = true
	m.ctl.hand = false
	m.pad.gas = 1.0; m.pad.steer = 0.0
	await frames(330)
	expect(m.drive.soft == 1.0 and m.drive.mu < m.drive.dry * 0.7 and m.dust.emitting, "çimde tutuş düşer, toz kalkar: %.1f %.2f %d km/s" % [m.drive.soft, m.drive.mu, m.drive.kmh()])
	await snap("202_cim")
	m.pad.gas = 0.0
	m.pad.brake = 1.0
	await frames(100)
	m.pad.brake = 0.0
	expect(m.skid.multimesh.visible_instance_count > 20, "toprakta teker izi kalır: %d" % m.skid.multimesh.visible_instance_count)
	m.pad.look.x = 1.0 # arkaya bak
	await frames(12)
	await snap("203_cim_iz")
	m.pad.look.x = 0.0
	m.pad.set_process(true); m.pad.set_process_input(true)

func _part_style() -> void:
	close()
	_judge_test()
	lv(16)
	var owned: Array = Store.owned.duplicate()
	Store.owned = []
	var c := Game.make_car()
	c.model = "poyraz"; c.defects = []; c.known = []; c["mastered"] = true; c.fuel = 80; c.color = "Siyah"
	Game.s.garage = [c]
	Game.s.cash = 3000000
	m.where = "in"
	m.go("work", c)
	await frames(4)
	close()
	m.go("isik", c)
	await frames(4)
	var q: Dictionary = m.get_meta("glow")
	q.merge({"neon": "mor", "far": "buz", "cam": "bronz", "yazi": "Hatalıysam ara", "yazi_yer": "iki"}, true)
	m.draw_screen()
	await frames(8)
	await snap("92_neon")
	expect(m.car_node.neon.visible and m.car_node.banners.size() == 2 and not c.has("neon"), "neon ve yazı takmadan görünür")
	m.yaw = PI - 0.6
	await frames(8)
	await snap("92_neon_arka")
	var had: int = Game.s.cash
	await press("Tak: ")
	expect(c.neon == "mor" and Game.s.cash < had and m.screen == "work", "neon parayla takılır")
	m.go("isik", c)
	await frames(3)
	await press("Gökkuşağı")
	expect(find_button(m.foot, Store.ITEMS.vitrin.name) != null, "gökkuşağı neon paketten gelir")
	m.back()
	await frames(3)
	expect(m.screen == "work" and Game.glow_of(c).neon_mode == "sabit", "vazgeçince eski hâli kalır")
	# Gardırop
	m.go("room")
	await frames(6)
	m.go("apps")
	await frames(3)
	close()
	await snap("93_telefon")
	m.styler.open_wear()
	await frames(4)
	expect(m.styler.kind == "insan" and get_viewport().disable_3d, "gardırop kendi sahnesinde")
	for look in [{"ust": "Lacivert", "alt": "Bej", "ayak": "Beyaz", "bas": "kasket", "bas_renk": "Gri", "goz": "gunes"}, {"ust": "Kırmızı", "ust2": "Siyah", "desen": "kol", "alt": "Siyah", "bas": "ters", "goz": "yok", "sirt": true}, {"ust": "Haki", "ust2": "Siyah", "desen": "kamuflaj", "bas": "fotr", "bas_renk": "Bordo", "goz": "altin", "sirt": false}, {"ust": "Beyaz", "ust2": "Mavi", "desen": "cizgi", "alt": "Gri", "bas": "bere", "goz": "numara"}]:
		m.styler.draft.merge(look, true)
		m.styler.turn = PI + 0.3 if look.get("sirt", false) else 0.35
		m.draw_screen()
		await frames(12)
		await snap("93_giyim_%s" % look.bas)
	Game.s.xp = Game.xp_for(20)
	Game.s.level_seen = 20
	had = Game.s.cash
	m.draw_screen()
	await press("Al ve giy")
	expect(Game.s.cash < had and Game.wear_cost(m.styler.draft) == 0 and Dress.now().bas == "bere", "kıyafet bir kere alınır")
	m.back()
	await frames(4)
	expect(m.screen == "apps" and not get_viewport().disable_3d, "telefona dönülür, dünya geri gelir")
	# Tabela
	for st in [0, 3, 5]:
		Game.s.park = st + (0 if st == 0 else 0)
		m.styler.leave_studio()
		m.styler.open_sign()
		m.styler.draft.merge({"zemin": "lacivert", "yazi": "turkuaz", "neon": true, "slogan": "Temiz araç, dürüst usta"}, true)
		m.draw_screen()
		await frames(8)
		await snap("94_tabela_%d" % st)
	await press("As: ")
	expect(Game.s.sign.zemin == "lacivert", "tabela asılır")
	# Kart
	Game.s.sold = 41
	Game.s.wins = 12
	m.go("cokoyuncu")
	await frames(4)
	await snap("95_cokoyunculu")
	await press("Kartımı hazırla")
	await frames(12)
	await snap("95_kart")
	m.styler.card_vp.get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/95_kart_resmi.png")
	var msg: Dictionary = JSON.parse_string(JSON.stringify(Net.card()))
	msg.id = "arkadas"
	msg.name = "Volkan"
	Game.s.card.friends = [msg]
	await press("Arkadaş kartları")
	await frames(4)
	expect(m.screen == "kartlar" and m.styler.kind == "", "kart listesi")
	await press("Bak")
	await frames(8)
	await snap("95_arkadas")
	expect(find_label("Volkan"), "arkadaşın kartı açılır")
	m.back()
	await frames(2)
	m.back()
	await frames(2)
	expect(m.screen == "cokoyuncu", "geri dönülür: " + m.screen)
	m.back()
	m.back()
	await frames(6)
	# Sokakta kıyafet ve neonlu araba, gece.
	Game.s.time = 1290.0
	m.start_drive(c)
	m.cabin = false
	close()
	await frames(40)
	await snap("96_gece_neon")
	Store.owned = owned

## Kaza: hıza göre hasar, kopan tampon, hurdadan parça, ölen motor, telefon ölçümü.
func _part_crash() -> void:
	close()
	lv(6, 660)
	Game.s.yol.day = Game.s.day
	Game.s.cash = 900000
	Game.s.wrecks = []
	var c := Game.make_car()
	Game.s.garage = [c]
	m.set_world("town")
	var hit := _wall_spot()
	var no := 0
	for q in [[5.0, []], [8.0, ["bumper"]], [12.0, ["bumper_off", "lamp"]], [16.0, ["bumper_off", "lamp", "cam", "radiator"]], [22.0, ["bumper_off", "lamp", "cam", "radiator", "olu"]]]:
		no += 1
		c.merge({"id": 4, "model": "sahin", "color": "Beyaz", "defects": [], "known": [], "dents": [], "fuel": 90, "parts": {}}, true)
		c.erase("tampon")
		m.go("room")
		close()
		m.start_drive(c, [hit.x, hit.z, PI / 2])
		await wait_veil()
		close()
		m.town.city.traffic.clear()
		m.ctl.on = true
		m.pad.set_process(false); m.pad.set_process_input(false)
		m.pad.gas = 0.0; m.pad.brake = 0.0; m.pad.steer = 0.0
		m.drive.pos = Vector2(hit.x, hit.z)
		m.drive.angle = PI / 2
		m.drive.set_velocity(Vector2(0, -q[0] * 1.02))
		var worst := 0.0
		for i in 200:
			var t0 := Time.get_ticks_usec()
			await frames(1)
			worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
			if not c.dents.is_empty():
				break
			m.drive.set_velocity(Vector2(0, -q[0] * 1.02))
		expect(not c.dents.is_empty(), "%.0f m/sn duvara vurur" % q[0])
		expect(c.defects.filter(func(d): return d != "dent") == q[1], "%.0f m/sn hasarı: %s" % [q[0], c.defects])
		expect(m.car_node.parts.bumperf.visible != ("bumper_off" in q[1]) and m.kaza.loose.size() == int("bumper_off" in q[1]), "tampon kopar")
		print("    en uzun kare %.0f ms, savrulma %.2f, hız %.1f" % [worst, m.drive.yaw, m.drive.vx])
		await frames(3)
		await snap("70_kaza_%d_an" % no)
		await frames(75)
		expect(m.ctl.on == (q[0] < 11.0), "motor %.0f m/sn'de %s" % [q[0], "çalışır" if q[0] < 11.0 else "stop eder"])
		m.set_process(false)
		var cf: Transform3D = m.car_node.global_transform
		m.cam.h_offset = 0; m.cam.v_offset = 0
		m.cam.fov = 45
		m.cam.global_transform = Transform3D(Basis.IDENTITY, cf * Vector3(5.0, 1.6, -2.6)).looking_at(cf * Vector3(1.2, 0.6, 0))
		await snap("71_kaza_%d_hasar" % no)
		m.set_process(true)
		if no == 4:
			m.cabin = true
			await frames(5)
			await snap("72_kaza_kabin")
			m.cabin = false
	await frames(150)
	expect(m.modal.visible and find_label("Motor çalışmıyor!"), "ölen motor çekici sorar")
	await snap("73_motor_oldu")
	close()
	m.go("garage", c)
	await frames(4)
	m.start_drive(c)
	expect(m.modal.visible and m.screen == "garage", "ölü motorla yola çıkılmaz")
	await press("Tamirciye çeksin")
	await wait_veil()
	close()
	await frames(6)
	expect(m.screen == "mechanic" and find_button(m.ui, "Ekspres") != null, "çekici tamirciye götürür")
	await snap("74_usta")
	m.cur = c
	# Hurdacı: aynı model varsa sökülür, yoksa yarına kalır.
	while not Game.yard_has("sahin"):
		Game.s.day += 1
	m.cur = c
	while "tampon" in Hurda.donor("sahin").get("sokuk", ["tampon"]):
		Game.s.day += 1
	await _wreck_part(c)
	m.go("garage", c)
	m.go("mechanic", c)
	await frames(6)
	close()
	m.places.picked = ["bumper_off"]
	m.draw_screen()
	await press("Ekspres")
	await wait_veil()
	await frames(6)
	expect(not "bumper_off" in c.defects and m.car_node.parts.bumperf.visible, "çıkma tampon takılır")
	await snap("76_cikma_tampon")
	# Alet varsa garajda kendin takarsın: kopmuş tamponda sökme adımı yoktur.
	own_all()
	c.defects.append("bumper_off"); c.known.append("bumper_off")
	c["parts"] = {"bumper_off": "new"}
	m.go("garage", c)
	await frames(6)
	m.work.unbolt("bumper", c)
	await frames(4)
	expect(m.work.phase == "choose" and not m.work.node.visible, "kopmuş tampon sökülmez")
	await press("Bagajdaki sıfır")
	await frames(6)
	await press("Parçayı yerine tak")
	await frames(60)
	expect(m.work.phase == "tighten" and m.work.node.visible, "yeni tampon yerine oturur")
	for q in m.work.nuts.duplicate():
		m.work._tap_nut(m.screen_at(m.work.node.get_parent().to_global(q.at)))
		await frames(4)
	await frames(40)
	expect(m.screen == "garage" and not "bumper_off" in c.defects and m.car_node.parts.bumperf.visible, "tampon elle takılır")
	while Game.yard_has("sahin"):
		Game.s.day += 1
	m.go("scrap")
	await frames(6)
	expect(find_label("Bugün Şahan 1.6 yok"), "o model yoksa söylenir")
	await press("Gelince ara")
	expect("sahin" in Game.s.ister, "Şeref'e haber bırakılır")
	# Araba hurdaya satılır: pazarlık, onay; araba bahçede kalır.
	var cash: int = Game.s.cash
	var junk := Game.make_car("yoruk")
	junk["paid"] = 1
	junk["spent"] = 0
	junk["buyers"] = []
	Game.s.garage.append(junk)
	m.draw_screen()
	await frames(4)
	var before: Array = Game.s.garage.duplicate()
	await press("Biraz daha ver")
	await press("Sat: ")
	find_button(m.modal, "Sat").pressed.emit()
	await frames(4)
	var sold: Array = before.filter(func(q): return not q in Game.s.garage)
	expect(Game.s.cash > cash and sold.size() == 1 and Hurda.cars().any(func(q): return q.id == sold[0].id), "araba Şeref'e satılır, hurdalıkta durur")

## Hurdalıkta gezip hurdanın üstünden tampon sökmek.
func _wreck_part(c: Dictionary) -> void:
	Game.s.time = 700.0
	m.show_car({})
	m.where = "out"
	m.set_world("town")
	m.outside.enter(Hurda.gate() + Vector3(0, 0, -2), PI)
	await frames(120)
	close()
	var q := {}
	for t in m.world.yard.things:
		if t.w.model == "sahin" and not t.whole:
			q = t
	expect(not q.is_empty() and q.car != null, "hurdalar bahçede")
	await snap("75_hurdalik")
	m.outside.pos = q.pos + Vector3(0.6, 0, 1.9)
	await frames(30)
	expect(m.outside.free_at(m.outside.pos) and not m.outside.free_at(q.pos), "hurdanın yanında durulur, içinden geçilmez")
	await press("Şahan 1.6: bak")
	await frames(40)
	expect(m.screen == "hurda" and not q.car.lite, "hurdanın başına geçilir")
	close()
	await snap("75_hurda")
	m.places.want_part("tampon")
	await frames(4)
	await press("Sök, al")
	await wait_veil()
	await frames(6)
	expect(c.parts.get("bumper_off", "") == "used" and "tampon" in q.w.sokuk, "tampon bagajda, hurdadan eksildi")
	# Arabanın üstüne dokununca da parça sorulur.
	m.yaw = 0.0
	await frames(60)
	m.places.tap_wreck(m.cam.unproject_position(q.pos + Vector3(0, 1.0, 0)))
	await frames(6)
	expect(m.modal.visible or m.toast_l.text != "", "parçaya dokununca sorulur")
	m.modal.visible = false
	await press("Geri")
	await frames(6)
	expect(m.screen == "walk", "geri çıkılır")

func _part_crash2() -> void:
	close()
	lv(6, 660)
	Game.s.yol.day = Game.s.day
	m.set_world("town")
	var hit := _wall_spot()
	var e := Game.make_car()
	e.merge({"id": 96, "model": "poyraz", "color": "Beyaz", "defects": [], "known": [], "dents": []}, true)
	m.start_drive(e, [hit.x, hit.z, PI / 2])
	await wait_veil()
	close()
	m.cabin = false
	# Trafikteki arabaya vurunca o da savrulur, sonra yoluna döner. Ağır kaza sonrası motor hâli değişmez.
	var city: City = m.town.city
	var other := {}
	m.pad.gas = 0.0
	city.sync()
	for i in 900:
		await frames(1)
		var l := city.traffic.filter(func(q): return q.car != null and not q.has("kind") and q.crash <= 0 and q.pos.distance_to(m.car_node.position) < 60)
		if not l.is_empty():
			other = l[0]
			break
	if not other.is_empty():
		var p0: Vector3 = other.pos
		m._crash(Vector2(m.car_node.half, 0.4), 12.0, other)
		await frames(50)
		expect(other.crash > 0 and other.pos.distance_to(p0) > 0.2 and not other.c.dents.is_empty(), "vurulan araba savrulur, sacı göçer")
		for i in 900:
			await frames(1)
			if city.shoved.is_empty():
				break
		expect(other.crash <= 0 and city.shoved.is_empty(), "sonra yoluna döner")
	else:
		expect(false, "yakında trafik arabası yok")
	# Tamponu gövdeyle bir olan modeller
	for k in ["ruzgar", "doruk", "simsek", "keci"]:
		var d := Game.make_car()
		d.merge({"id": 60 + hash(k) % 30, "model": k, "color": "Hardal", "defects": [], "known": [], "dents": []}, true)
		m.start_drive(d, [hit.x, hit.z, PI / 2])
		await wait_veil()
		close()
		m.town.city.traffic.clear()
		m.cabin = false
		await frames(10)
		m._crash(Vector2(m.car_node.half, 0), 16.0, {})
		await frames(70)
		await get_tree().create_timer(0.8, true, false, true).timeout # hesap arka planda, gerçek zaman ister
		for w in 200:
			if m.kaza.loose[0].n.get_child_count() > 0:
				break
			OS.delay_msec(10)
			await frames(1)
		expect("bumper_off" in d.defects and m.kaza.loose.size() == 1 and m.kaza.loose[0].n.get_child_count() > 0, k + ": tampon gövdeden ayrılır")
		m.set_process(false)
		var tf: Transform3D = m.car_node.global_transform
		m.cam.fov = 45
		m.cam.global_transform = Transform3D(Basis.IDENTITY, tf * Vector3(5.4, 1.7, -2.8)).looking_at(tf * Vector3(1.2, 0.6, 0))
		await snap("77_" + k)
		m.set_process(true)
	# Hız hissi: dururken ve hızlıyken aynı yol
	var d := Game.make_car()
	d.merge({"id": 95, "model": "poyraz", "color": "Beyaz", "defects": [], "known": [], "dents": []}, true)
	var road: Vector3 = World.new_pos(30, 19) + Vector3(0, 0, 1.75)
	for v in [2.0, 14.0, 30.0]:
		m.start_drive(d, [road.x, road.z, 0.0])
		await wait_veil()
		close()
		m.cabin = false
		m.ctl.on = true
		m.pad.set_process(false); m.pad.set_process_input(false)
		m.pad.gas = 0.6
		for i in 90:
			m.drive.set_velocity(Vector2(v, 0))
			m.drive.pos = Vector2(road.x, road.z)
			m.drive.angle = 0.0
			m.town.city.traffic.clear()
			await frames(1)
		print("    %d km/sa: görüş %.0f, uzaklık %.1f, rüzgâr %s" % [v * 3.6, m.cam.fov, m.cam.position.distance_to(m.car_node.position), m.ctl.snd.loop_ruzgar.playing])
		await snap("78_hiz_%d" % v)
		if v == 30.0:
			expect(m.cam.fov > 68 and m.ctl.snd.loop_ruzgar.playing, "hızda görüş açılır, rüzgâr duyulur")
	# Telefon ölçümü: bitince oyuncu kaldığı yerdedir
	m.outside.enter(m.outside.place_at("mechanic") + Vector3(0, 0, 3))
	await frames(3)
	close()
	var stood: Vector3 = m.outside.pos
	var o := Olcum.run(m)
	o.quick = 0.02
	for i in 900:
		await frames(1)
		if not is_instance_valid(o):
			break
	expect(m.screen == "walk" and m.outside.pos.distance_to(stood) < 1.0, "ölçümden sonra oyuncu kaldığı yerde")
	expect(m.modal.visible and find_label("Ölçüm bitti") and m.is_processing() and m.ui.visible and not get_viewport().disable_3d, "ölçüm biter, her şey geri gelir")
	await press("Bize gönder")
	expect(Bildir.draft.begins_with("Ölçüm") and Bildir.draft.split("\n").size() == 18, "ölçüm maile yazılır: " + Bildir.draft)
	Bildir.draft = ""
	close()

## Düğün, ev ve çocuk: baştan sona, erkek ve başörtülü kadın oyuncuyla.
func _part_family() -> void:
	for who in ["", "ortulu"]:
		close()
		Game.new_game()
		lv(8, 660)
		Game.s.story = {"at": 99, "day": 0, "picks": []}
		Game.s.cash = 3000000
		if who != "":
			Soz.pick(who)
		var c := Game.make_car("sahin")
		c.defects = ["dirt"]
		c.known = ["dirt"]
		c["bay"] = 3
		Game.s.garage = [c]
		var l: Dictionary = Bonds.love()
		l.met = true
		l.ring = true
		l.engaged = true
		l.pts = 90
		m.go("sevgili")
		await frames(3)
		await snap("260_plan" + who)
		Aile.plan(1)
		Aile.data().wed = Game.s.day
		Game.s.time = 800.0
		Aile.decorate(c)
		Aile.fetch()
		m.yuva.hall_door()
		await _until(func(): return m.yuva.phase == "giris")
		await snap("261_giris" + who)
		await press("Nikâha geç")
		await _until(func(): return m.yuva.phase == "imza")
		await press("Evet!")
		await _until(func(): return m.yuva.phase == "taki")
		expect(Aile.married(), "evlendiler")
		await _until(func(): return find_button(m.ui, "Hepsini al") != null)
		await press("Hepsini al")
		await _until(func(): return m.yuva.phase == "foto")
		await frames(4)
		await press("Fotoğraf çektir")
		await _until(func(): return m.yuva.phase == "dans")
		await snap("262_dans" + who)
		await press("Evinize gidin")
		await _until(func(): return m.screen == "ev")
		await frames(4)
		await snap("263_ev" + who)
		await press("Uyu, günü bitir")
		await _until(func(): return Game.s.day == 2)
		await wait_veil()
		await wait_veil()
		close()
		expect(m.screen == "ev", "sabah evde uyanılır")
		Game.s.time = 500.0
		m.draw_screen()
		await press("Birlikte kahvaltı et")
		await frames(6)
		await snap("264_kahvalti" + who)
		await press("Afiyet olsun, kalkalım")
		Aile.data().baby = {"state": "bebek", "day": Game.s.day + 5, "kim": "oglan", "name": ""}
		m.yuva.enter_home()
		await frames(4)
		await snap("265_bebek" + who)
		await press("Adını koy")
		Aile.child_name("Deniz")
		Aile.data().baby.state = "cocuk"
		Aile.data().visit = Game.s.day
		m.yuva.enter_home()
		await frames(3)
		await press("Çık")
		await _until(func(): return m.screen == "walk")
		Game.s.time = 930.0
		close()
		m.go("room")
		await frames(4)
		expect(is_instance_valid(m.room.kid) and not "dirt" in c.defects, "çocuk garajda, arabayı yıkadı")
		m.room._kid_talk()
		await frames(2)
		await snap("266_garajda" + who)
		await press("Harçlık ver: " + Data.money(Aile.POCKET))
		expect(Aile.data().cash == Game.s.day, "harçlık verildi")
		close()
		m.go("giyim")
		await frames(4)
		await press("Süper kahraman")
		await frames(4)
		await snap("267_kahraman" + who)

func _until(ok: Callable) -> void:
	for i in 3000:
		if ok.call():
			return
		await frames(1)
	expect(false, "beklenen sahne gelmedi: %s / %s" % [m.screen, m.yuva.phase])

## Bize yaz: mail hazırlanır, oyuncu kendi uygulamasından gönderir.
func _part_mail() -> void:
	close()
	lv(6, 660)
	var urls := []
	var works := [true]
	Bildir.opener = func(u: String) -> int:
		urls.append(u)
		return OK if works[0] else FAILED
	m.settings()
	await frames(3)
	var box: Control = m.modal.get_child(m.modal.get_child_count() - 1).get_child(0)
	expect(m.modal.get_global_rect().grow(1).encloses(box.get_global_rect()), "ayarlar ekrana sığar")
	await snap("210_ayarlar")
	await press("Bize yaz")
	await frames(3)
	var e: TextEdit = m.modal.find_children("*", "TextEdit", true, false)[-1]
	box = m.modal.get_child(m.modal.get_child_count() - 1).get_child(0)
	expect(m.modal.get_global_rect().grow(1).encloses(box.get_global_rect()), "yazma kartı ekrana sığar")
	expect(e.get_global_rect().end.y < m.ui.size.y * 0.42, "klavye yazılanı kapatmaz: %d / %d" % [e.get_global_rect().end.y, m.ui.size.y])
	await snap("211_bize_yaz")
	await press("Maili hazırla")
	expect(urls.is_empty() and m.modal.visible, "boş mesaj gitmez")
	await press("Öneri")
	var text := "Şanzıman çok güzel & hızlı!\nBir de kırmızı ışıkta %50 bekleme olsun?"
	e.text = text
	e.text_changed.emit()
	await snap("212_yazildi")
	await press("Vazgeç")
	expect(not m.modal.visible and Bildir.draft == text, "vazgeçince yazılan kaybolmaz")
	Bildir.open(m)
	await frames(3)
	e = m.modal.find_children("*", "TextEdit", true, false)[-1]
	expect(e.text == text, "yeniden açınca yazdığın durur")
	await press("Maili hazırla")
	expect(urls.size() == 1 and urls[0].begins_with("mailto:" + Bildir.MAIL + "?subject=") and urls[0].count("&") == 1 and urls[0].count("?") == 1 and not " " in urls[0] and not "\n" in urls[0], "mail bağlantısı düzgün")
	var body: String = urls[0].split("&body=")[1].uri_decode().replace("\r\n", "\n")
	expect(body.begins_with(text) and "Sürüm: " in body and "seviye 6" in body and urls[0].split("&body=")[0].uri_decode().contains("[Öneri] Hurdadan Zirveye"), "yazılan, konu ve telefon bilgisi mailde")
	await snap("213_hazir")
	await press("Mesajı kopyala")
	expect(m.modal.visible and find_label(Bildir.MAIL), "kopyalayınca pencere açık kalır")
	await press("Tamam")
	expect(Bildir.draft == "" and not m.modal.visible, "gönderilince yazı temizlenir")
	works[0] = false
	Bildir.draft = "ğ".repeat(Bildir.MOST)
	Bildir.send(m)
	expect(find_label("Mail uygulaması açılmadı") and urls[1].length() < 9000, "mail uygulaması yoksa adres ve kopyalama çıkar: %d" % urls[1].length())
	Bildir.draft = ""
	m.modal.visible = false
	m.go("apps")
	await frames(3)
	m.modal.visible = false
	m.scroll.scroll_vertical = 99999
	await frames(3)
	await snap("214_telefon")
	Bildir.opener = Callable()
