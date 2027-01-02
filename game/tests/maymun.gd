extends Node
## Kör oyuncu: rastgele düğmelere basar, yürür, sürer, günler geçirir. Her adımda oyunun sağlam kaldığına bakar.
## TOHUM: başlangıç sayısı, ADIM: kaç hamle, SEVIYE: başlangıç seviyesi. AYRINTI=1 her hamleyi yazar.
const Sahte := preload("res://tests/sahte.gd")
const SKIP := ["Çık", "Baştan başla", "Sıfırla", "Kayıt", "Yedek", "Gönder", "Oyundan çık", "Grafik", "Görüntü", "Dil", "Gizlilik", "Ölç"]
var m
var rng := RandomNumberGenerator.new()
var trail := []
var bad := {}
var seen := {}
var screens := {}
var loud := OS.has_environment("AYRINTI")

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func wrong(k: String, what: String) -> void:
	bad[k] = bad.get(k, 0) + 1
	if bad[k] <= 3:
		print("HATA ", k, ": ", what, "\n      iz: ", " > ".join(trail.slice(-9)))

func buttons() -> Array:
	if m.veil != null: # perde ekranı kaplar
		return []
	var root: Node = m.modal if m.modal.visible else (m.harita if m.harita.visible else m.ui)
	return root.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and b.modulate.a > 0.1 and b.text != "Çık")

func money(t: String) -> Array:
	var r := RegEx.create_from_string("(-?[0-9][0-9.]*) TL").search_all(t)
	return r.map(func(x): return x.get_string(1).replace(".", "").to_int())

## Hepsi doğru kalmalı.
func check() -> void:
	var s: Dictionary = Game.s
	if not (s.cash is int):
		wrong("para türü", str(typeof(s.cash)) + " " + str(s.cash))
	var ids := {}
	var bays := {}
	for c in s.garage:
		if ids.has(c.id):
			wrong("ikiz araba", str(c.id) + c.model)
		ids[c.id] = true
		if not c.has("out") and not c.has("tamir"):
			if not c.has("bay"): # odaya girince verilir
				pass
			elif bays.has(int(c.bay)):
				wrong("aynı yerde iki araba", "%s %d, %s" % [c.model, c.bay, s.garage.map(func(x): return [x.model, x.get("bay"), x.has("out")])])
			else:
				bays[int(c.bay)] = true
		if is_nan(float(c.fuel)) or float(c.fuel) < 0 or float(c.fuel) > 100.01:
			wrong("benzin", str(c.fuel))
		var q := {}
		for d in c.defects:
			if q.has(d):
				wrong("aynı kusur iki kez", "%s %s" % [c.model, d])
			q[d] = true
		for d in c.known:
			if not d in c.defects:
				wrong("olmayan kusur biliniyor", "%s %s" % [c.model, d])
		if c.has("out") and not c.has("tamir") and m.world_kind == "town" and not (m.screen == "drive" and is_same(c, m.cur)) and m.world.blocked(Vector3(c.out[0], 0, c.out[1])):
			wrong("araba duvarda", "%s %s" % [c.model, c.out])
	for c in s.market:
		if ids.has(c.id):
			wrong("hem bende hem ilanda", c.model)
	if m.screen == "drive" and m.drive and m.takla == null and m.world.blocked(Vector3(m.drive.pos.x, 0, m.drive.pos.y)):
		trail.append("bekle")
		await frames(90)
		if m.screen == "drive" and m.drive and m.takla == null and m.world.blocked(Vector3(m.drive.pos.x, 0, m.drive.pos.y)):
			wrong("sürülen araba duvarda", str(m.drive.pos))
	if m.where == "out" and m.screen in m.OUT and m.outside.me == null and m.ride.is_empty() and not m.visit.busy() and not m.screen in ["giyim", "kart"]:
		wrong("sokakta insan yok", m.screen)
		m.outside.enter()
	if m.screen in ["walk", "room", "garage"] and not m.hud.visible and m.ride.is_empty() and m.veil == null:
		wrong("düğmeler gizli", m.screen)
	if m.where == "out" and m.screen == "walk" and m.world_kind == "town" and not m.modal.visible and m.ride.is_empty():
		if m.world.blocked(m.outside.pos, 0.3):
			wrong("oyuncu duvarda", str(m.outside.pos))
		if not m.world.inside(m.outside.pos):
			wrong("oyuncu harita dışında", str(m.outside.pos))
	if m.modal.visible and buttons().is_empty() and m.veil == null:
		await frames(200)
		if m.modal.visible and buttons().is_empty():
			wrong("düğmesiz pencere", m.screen)
			m.modal.visible = false
	# Ekranda ham kod, biçim kaçağı
	if not m.modal.visible or true:
		for l in m.ui.find_children("*", "Label", true, false):
			if l.is_visible_in_tree() and (l.text.contains("%s") or l.text.contains("%d") or l.text.contains("<null>") or l.text.contains("nan") and l.text.contains("nan ") and l.text.length() < 5 or l.text.contains("{")):
				wrong("bozuk yazı", m.screen + ": " + l.text.left(80))
	for b in buttons():
		if b.text.contains("%s") or b.text.contains("%d") or b.text.contains("<null>"):
			wrong("bozuk yazı", m.screen + ": " + b.text.left(80))

## Kayıt yazılıp okununca oyun aynı kalmalı.
func trip() -> void:
	var a := JSON.stringify(Game.s, "", true)
	var keep: Dictionary = Game.s
	var d = JSON.parse_string(a)
	if not Game._good(d):
		wrong("kayıt", "okunamaz")
		return
	var cash: int = keep.cash
	var n: int = keep.garage.size()
	var turned: bool = keep.garage.any(func(c): return c.get("ters", false))
	Game._open(d)
	if not turned and Game.s.cash != cash or Game.s.garage.size() != n:
		wrong("kayıt", "açınca değişti: %d %d, araba %d %d" % [cash, Game.s.cash, n, Game.s.garage.size()])
	Game.s = keep

## Telefon ölçümü başladıysa biter: oyuncu o sırada hiçbir yere basamaz.
func measured() -> void:
	await frames(1)
	for o in m.get_children().filter(func(x): return x is Olcum):
		o.quick = 0.02
		while is_instance_valid(o):
			await frames(1)

## Hangi ekranda olursa olsun geri tuşu sonunda serbest bir yere çıkarır.
func way_out() -> void:
	await measured()
	var depo: bool = not m.auc.is_empty() # mezat bitene dek çıkılmaz
	for i in 40:
		if not m.modal.visible and m.screen in ["walk", "room"] and m.ride.is_empty() and m.veil == null:
			return
		if m.modal.visible or m.screen == "drive":
			var l := buttons()
			if m.screen == "drive" and not m.modal.visible:
				m._drive_quit()
				await frames(4)
				continue
			if not l.is_empty():
				l[rng.randi() % l.size()].pressed.emit()
				await measured()
		else:
			m.back()
		await frames(30 if i < 12 else 120)
	if depo or not m.auc.is_empty() or m.screen in ["dugun", "race", "bulusma", "job", "visit", "deal"]:
		await frames(1500)
		return
	wrong("çıkılamayan ekran", "%s %s %s" % [m.screen, m.where, buttons().map(func(b): return b.text).slice(0, 8)])
	m.modal.visible = false
	m.where = "in"
	m.go("room")

func press() -> void:
	var l := buttons().filter(func(b): return not SKIP.any(func(k): return b.text.begins_with(k)))
	if l.is_empty():
		return
	# Az basılmış düğme öne geçer.
	var b: Button = l[rng.randi() % l.size()]
	for i in 8:
		var x: Button = l[rng.randi() % l.size()]
		if seen.get(m.screen + x.text, 0) < seen.get(m.screen + b.text, 0):
			b = x
	var key: String = m.screen + b.text
	seen[key] = seen.get(key, 0) + 1
	var cash: int = Game.s.cash
	var t := b.text.replace("\n", " ")
	var from: String = m.screen
	trail.append("[%s] %s" % [from, t.left(42)])
	if loud:
		print("  ", trail[-1], "  ", cash)
	var due := money(t)
	var day: int = Game.s.day
	var far: bool = m.where == "out" and m.outside.pos.distance_to(Harita.home_pos()) > 25.0 and m.screen != "drive"
	b.pressed.emit()
	await measured()
	var twice := rng.randf() < 0.15 # hızlı çift dokunuş
	await frames(2)
	if twice and m.veil == null and is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled and not b.text.begins_with("+"):
		trail.append("(bir daha)")
		cash = Game.s.cash
		t = b.text.replace("\n", " ")
		due = money(t)
		b.pressed.emit()
		await frames(2)
	for k in 300: # çekici yolda, usta çalışıyor: perde kalkınca bakılır
		if m.veil == null:
			break
		await frames(1)
	var paid: int = cash - Game.s.cash
	if far and m.where == "in" and m.veil == null and not ["çek", "Çek", "Uyu", "uyu", "garaja", "Garaja"].any(func(k): return t.contains(k)):
		wrong("ışınlandı: %s %s" % [from, t.left(24)], "")
	# Düğmede yazan para ile kasadan çıkan para aynı olmalı.
	if due.size() == 1 and paid > 0 and paid != due[0] and Game.s.day == day and not t.contains("+"):
		wrong("yazan %s, alınan başka" % from, "“%s” yazıyor, %d TL gitti. Defter: %s" % [t, paid, Game.s.book.days.slice(-1)])
	if due.is_empty() and not t.contains(" paketini al") and not t.begins_with("Kaç") and not t.begins_with("112") and from != "haggle" and paid > 2000 and Game.s.day == day:
		wrong("habersiz para: %s %s" % [from, t.left(20)], "%d TL" % paid)

func drive() -> void:
	m.ctl.on = true
	m.pad.set_process(false)
	m.pad.set_process_input(false)
	m.pad.sel = "D" if rng.randf() < 0.8 else "R"
	m.pad.gas = rng.randf_range(0.3, 1.0)
	m.pad.brake = 0.0
	trail.append("sür")
	for i in rng.randi_range(2, 8):
		if m.screen != "drive" or m.modal.visible:
			break
		m.pad.steer = rng.randf_range(-1, 1)
		await frames(60)
	if m.screen == "drive":
		m.pad.gas = 0.0
		m.pad.brake = 0.0
		if m.drive and rng.randf() < 0.5:
			m.drive.set_velocity(Vector2.ZERO)
			await frames(4)
	m.pad.set_process(true)
	m.pad.set_process_input(true)

## Bir yerin kapısında belirir; yakında düğme çıkarsa basılır.
func visit_place() -> void:
	m.harita.close() # gerçek oyunda harita açıkken yer değişmez
	m.harita._gather()
	var q: Dictionary = m.harita.spots[rng.randi() % m.harita.spots.size()]
	for h in Game.s.market:
		h.loc = h.loc or rng.randf() < 0.3
	if rng.randf() < 0.8:
		Game.s.time = rng.randi_range(600, 1020)
	trail.append("git " + q.name)
	m.outside.taxi(q.pos, q.name)
	await frames(20)
	if m.screen == "walk" and not m.modal.visible and m.veil == null:
		m.outside.pos = m.outside.landing(q.pos, 0.0)
	await frames(20)

## Oyun kapanıp yeniden açılır: kayıt dosyasındaki gibi yazıya dökülüp geri okunur.
func open_game() -> void:
	if is_instance_valid(m):
		trail.append("KAPAT AÇ")
		m.free()
		Game._open(JSON.parse_string(JSON.stringify(Game.s)))
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await frames(10)
	Store.setup(Sahte.Rek.new(), Sahte.Mag.new())
	m.modal.visible = false

func wander() -> void:
	trail.append("yürü")
	m.outside.stick.set_process(false)
	for i in 4:
		if m.screen != "walk" or m.modal.visible:
			break
		m.outside.stick.vec = Vector2.from_angle(rng.randf() * TAU)
		await frames(40)
	m.outside.stick.vec = Vector2.ZERO
	m.outside.stick.set_process(true)

func _ready() -> void:
	Game.autosave = false
	RenderingServer.render_loop_enabled = false # --fixed-fps ister
	var t := OS.get_environment("TOHUM").to_int()
	rng.seed = t * 7919 + 1
	Game.rng.seed = t
	seed(t)
	Game.new_game()
	var lv := OS.get_environment("SEVIYE").to_int() if OS.has_environment("SEVIYE") else 1
	Game.s.xp = Game.xp_for(lv)
	Game.s.level_seen = lv
	if lv > 1:
		Game.s.guide = 99
		Game.s.story = {"at": 99, "day": 0}
		Game.s.cash = lv * 60000
	if lv > 1:
		var all := Data.MODELS.keys()
		Game.s.park = 3
		if lv >= 16:
			Game.s.gal = 1
			Game._hire()
		for i in 4:
			var c := Game.make_car(all[rng.randi() % all.size()])
			c.merge({"paid": 1000, "spent": 0, "listed": 0, "buyers": [], "bay": i}, true)
			Game.s.garage.append(c)
		Soz.pick(["erkek", "kadin", "ortulu"][t % 3] if t % 3 < Style.FOLK.size() else Style.FOLK[0][0])
		if t % 2 == 1:
			Game.s.love.pts = 100
			Aile.data().merge({"tier": t % 3, "married": Game.s.day - rng.randi_range(0, 70), "step": 9}, true)
		for i in rng.randi_range(0, 6):
			Game.next_day()
	await open_game()
	var n := OS.get_environment("ADIM").to_int() if OS.has_environment("ADIM") else 400
	var t0 := Time.get_ticks_msec()
	for i in n:
		if Time.get_ticks_msec() - t0 > 75000:
			print("süre doldu, %d hamle" % i)
			break
		if not m.modal.visible and m.screen == "drive" and rng.randf() < 0.6:
			await drive()
		elif not m.modal.visible and m.screen == "walk" and rng.randf() < 0.2:
			await wander()
		elif not m.modal.visible and m.screen in ["room", "apps", "garage"] and m.veil == null and m.ride.is_empty() and rng.randf() < 0.12:
			trail.append("SOKAĞA")
			m.outside.enter()
		elif rng.randf() < 0.05 and m.veil == null:
			trail.append("geri tuşu")
			m.back()
		elif not m.modal.visible and m.screen == "walk" and m.veil == null and rng.randf() < 0.3:
			await visit_place()
		elif rng.randf() < 0.03:
			trail.append("zaman")
			Game.tick(rng.randi_range(30, 300))
		else:
			await press()
		await frames(rng.randi_range(2, 25))
		screens[m.screen] = screens.get(m.screen, 0) + 1
		await check()
		if rng.randf() < 0.012:
			await open_game()
		if i % 40 == 39:
			trip()
			trail.append("ÇIKIŞ")
			await way_out()
			if rng.randf() < 0.5 and Game.s.cash < 50000:
				Game.s.cash += 300000
	print("gün %d, kasa %d, araba %d, seviye %d, %d değişik düğme" % [Game.s.day, Game.s.cash, Game.s.garage.size(), Game.level(), seen.size()])
	print("EKRAN ", JSON.stringify(screens))
	print("MAYMUN TAMAM" if bad.is_empty() else "MAYMUN BOZUK %s" % bad)
	get_tree().quit(int(not bad.is_empty()))
