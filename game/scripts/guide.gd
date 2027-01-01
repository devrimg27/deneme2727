class_name Guide
extends Control
## Yeni oyuncuya tanıtım: önce mahalleyi gezdiren kısa film, sonra ilk arabayı aldırıp sattıran görevler.
## Görevin bittiği oyunun durumundan anlaşılır; oyuncu hangi yoldan yaparsa yapsın ilerler.

const REWARD := 5000

## [yer, başlık, anlatım]
const FILM := [
	["garage", "Hurdadan zirveye hoş geldin!", "Bu küçük dükkân artık senin, kasada da 130.000 TL var. Hedefin şehrin en büyük galerisini açmak."],
	["seller", "Ucuza al", "Telefonundan ilanlara bak, satıcının yanına git. Arabayı iyice incele: bulduğun her kusur fiyatı düşürür."],
	["mechanic", "Topla, güzelleştir", "Yıka, tamir ettir, boya, motorunu büyüt. Ama hesabını iyi yap: her masraf geri dönmez."],
	["gallery", "Kârla sat, büyü", "İlan ver, alıcıyla pazarlık et, el sıkış. Para biriktikçe garajını büyüt, kendi galerini aç."],
	["kafe", "Mahalle seni bekliyor", "Kafe, kuaför, yarışlar, depo mezatları... Seviye atladıkça yenileri açılır. Haydi, ilk arabanı bulalım!"]]

## [kimlik, yazı, parlayacak düğmeler: ilk görünen parlar]
const STEPS := [
	["walk", "Sol alttaki yuvarlağı parmağınla it ve yürü. Etrafına bakmak için ekranı kaydır.", []],
	["phone", "Telefonunu aç, bütün işler oradan döner.", ["Telefon"]],
	["ad", "İlanlar'a gir, paranın yettiği bir arabanın ilanına bak.", ["İlana bak", "İlanlar", "Telefon"]],
	["loc", "Satıcıya mesaj at, konumunu iste.", ["Gelip bakayım", "Mesaj at", "Mesajlar", "İlana bak", "İlanlar", "Telefon"]],
	["go", "Satıcının yanına git. Yol tarifi bedava, mavi yolu izle. Uzaksa taksiye bin.", ["Yol tarifi", "Mesajlar", "İlana bak   (konum", "İlanlar"]],
	["look", "Arabanın etrafında dolaş, sarı etiketlere dokun. Kusur ararsan ucuza alırsın.", []],
	["buy", "Satıcıyla konuş. Bulduğun kusurları yüzüne söyle, sonra teklif ver ve arabayı al.", ["Teklif ver", "Satıcıyla konuş"]],
	["home", "Araba senin! Arabaya bin, mavi yolu izle ve garajına götür. İstersen çekici çağır.", ["Garaja gir", "Çekici getirsin", "Arabaya bin"]],
	["list", "Arabayı satışa çıkar. Aldığın fiyatın üstüne kârını koy, ama çok abartma.", ["İlanı yayınla", "Dürüstçe yaz", "Satışa çıkar", "İlan ver", "Satışlarım", "Telefon"]],
	["sell", "Alıcılar mesaj atar: cevap ver, çağır, gelince pazarlık et ve sat. Gelen olmazsa yat, sabahı bekle.", ["El sıkış, sat", "Karşıla", "Gelmesini bekle", "Cevapla", "Mesajlar", "Telefon"]],
	["sleep", "İlk satışını yaptın! Gece olunca garajdaki yatağına git, günü bitir.", ["Yat, günü bitir"]]]

var m: Node
var strip: PanelContainer
var text: Label
var scene: PanelContainer
var page := 0
var again := false
var film_t := 0.0
var spot := Vector3.ZERO
var front := Vector3.ZERO
var last := Vector3.INF
var walked := 0.0
var target: Control
var scan_t := 0.0
var clock := 0.0

func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip = PanelContainer.new()
	strip.add_theme_stylebox_override("panel", m.style(Color("fff3cf"), 22, 16))
	text = m.label("", 29, m.INK, true)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var x: Button = m.button("Kapat", stop_ask, Color("e6d9b8"))
	x.size_flags_horizontal = Control.SIZE_FILL
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.custom_minimum_size = Vector2(120, 66)
	x.autowrap_mode = TextServer.AUTOWRAP_OFF
	x.add_theme_font_size_override("font_size", 25)
	strip.add_child(m.row([text, x]))
	strip.visible = false
	add_child(strip)
	m.outside.stick.blockers.append(strip)

func active() -> bool:
	return Game.s.guide >= 0 and Game.s.guide < STEPS.size()

## Oyun açılınca: yeni oyuncuya film, eski oyuncuya bir şey yok.
func boot() -> void:
	if Game.s.guide == -1:
		if Game.s.day == 1 and Game.s.garage.is_empty() and Game.s.sold == 0:
			m.go("kim")
		else:
			Game.s.guide = STEPS.size()

# --- Fragman ---
var reel: Fragman
## Önce hikâyenin fragmanı oynar; yeni oyuncuda ardından mahalle tanıtımı gelir.
func trailer(replay := false) -> void:
	again = replay
	reel = Fragman.new().setup(m, _reel_over)
	add_child(reel)
	m.go("tanit")

func _reel_over() -> void:
	reel.queue_free()
	reel = null
	if again:
		m.go("room")
	else:
		film()

# --- Film ---
func film(replay := false) -> void:
	again = replay
	page = 0
	m.go("tanit")

func draw_film() -> void:
	m.sheet.visible = false
	m.set_world("town")
	m._shadow(70)
	m.show_car({})
	m.town.city.skip = -1
	m.town.city.sync()
	if reel == null:
		_shot()

func _shot() -> void:
	film_t = 0.0
	var id: String = FILM[page][0]
	front = Vector3(0, 0, 1)
	if id == "seller":
		var q := City.spot(Game.s.market[0].spot)
		spot = q.pos
		front = Vector3(0.75, 0, 0.65).rotated(Vector3.UP, q.angle).normalized()
	elif id == "garage":
		spot = m.outside.at_garage()
	else:
		spot = m.outside.place_at(id)
		if id == "gallery":
			front = Vector3(0, 0, -1)
	if scene:
		scene.queue_free()
	scene = PanelContainer.new()
	scene.add_theme_stylebox_override("panel", m.style(Color(m.INK, 0.9), 30, 28))
	var end := page == FILM.size() - 1
	var v: VBoxContainer = m.phone._lines([m.label(FILM[page][1], 50, m.YELLOW, true), m.label(FILM[page][2], 36, m.CREAM)])
	v.add_theme_constant_override("separation", 14)
	var bs := []
	if not end:
		bs.append(m.button("Geç", done, m.PETROL))
	bs.append(m.button("Devam" if not end else ("Tamam" if again else "Başlayalım"), next, m.YELLOW))
	v.add_child(m.row(bs))
	scene.add_child(v)
	add_child(scene)

func next() -> void:
	page += 1
	if page < FILM.size():
		_shot()
	else:
		done()

func done() -> void:
	if reel:
		reel.finish()
		return
	if scene:
		scene.queue_free()
		scene = null
	if not again:
		Game.s.guide = 0
		Game.commit()
	last = Vector3.INF
	walked = 0.0
	m.go("room")

func step_film(dt: float) -> void:
	if reel:
		reel.step(dt)
		return
	film_t += dt
	var far: float = {"seller": 5.0, "kafe": 6.5}.get(FILM[page][0], 11.0)
	var side := front.cross(Vector3.UP) * (3.0 - minf(film_t, 14.0) * 0.45)
	var cam: Camera3D = m.cam
	cam.fov = 52
	cam.near = 0.05
	m.frame(0)
	cam.v_offset = -0.9
	cam.position = spot + front * far + side + Vector3(0, 2.6, 0)
	cam.look_at(spot + Vector3(0, 1.5, 0))
	m.town.city.step(dt, spot)
	m.world.cull(cam.position)
	scene.size = Vector2(1150, 0)
	scene.position = Vector2((size.x - scene.size.x) / 2, size.y - scene.size.y - 40)

# --- Görevler ---
func stop_ask() -> void:
	m.ask("Yardımı kapat", "Görevler kapanır, oyuna kendin devam edersin. Tanıtım filmini Ayarlar'dan yine izleyebilirsin.", [["Devam etsin", Callable()], ["Görevleri kapat", func():
		Game.s.guide = STEPS.size()
		Game.commit()]])

func _met() -> Dictionary:
	for c in Game.s.market:
		if c.loc and not c.gone:
			return c
	return {}

func is_done(id: String) -> bool:
	var own: bool = not Game.s.garage.is_empty() or Game.s.sold > 0
	match id:
		"walk":
			return own or walked > 2.5
		"phone":
			return own or m.screen in ["apps", "market", "ad", "chat", "msgs"]
		"ad":
			return own or m.screen in ["ad", "chat"] or not _met().is_empty()
		"loc":
			return own or not _met().is_empty()
		"go":
			return own or m.screen == "haggle" or (m.world_kind == "town" and Game.s.market.any(func(c): return c.loc and not c.gone and m.outside.pos.distance_to(City.spot(c.spot).pos) < 8))
		"look":
			return own or m.screen == "haggle" or Game.s.market.any(func(c): return c.checked.size() >= 3)
		"buy":
			return own
		"home":
			return Game.s.sold > 0 or (m.screen != "drive" and m.ride.is_empty() and Game.s.garage.any(func(c): return not c.has("out") or c.listed > 0))
		"list":
			return Game.s.sold > 0 or Game.s.garage.any(func(c): return c.listed > 0)
		"sell":
			return Game.s.sold > 0
		"sleep":
			return Game.s.day > 1
	return true

func step(dt: float) -> void:
	var on: bool = active() and not m.booting and not m.screen in ["tanit", "kim", "race", "job", "cami", "abdest", "kilise", "kafe", "kuafor", "bulusma", "dugun", "ev", "lunapark"] and not m.modal.visible and not is_instance_valid(m.veil)
	strip.visible = on
	if not on:
		if target:
			target = null
			queue_redraw()
		return
	if m.screen in ["walk", "room"]:
		var p: Vector3 = m.room.pos if m.screen == "room" else m.outside.pos
		if last.distance_to(p) < 1.0:
			walked += last.distance_to(p)
		last = p
	clock += dt
	scan_t -= dt
	if scan_t <= 0:
		scan_t = 0.2
		_advance()
		if not active():
			strip.visible = false
			return
		text.text = "Görev %d/%d: %s" % [Game.s.guide + 1, STEPS.size(), STEPS[Game.s.guide][1]]
		target = _find(STEPS[Game.s.guide][2])
	queue_redraw()
	var below: bool = m.hud.visible and not m.screen in ["walk", "room"]
	var x: float = m.edge + (440.0 if m.screen == "drive" else (0.0 if below else 680.0))
	var right: float = size.x - m.edge - 270.0 if m.screen in ["walk", "room", "drive"] else m.free_w() - 20.0
	strip.size = Vector2(clampf(right - x, 480, 900), 0)
	strip.position = Vector2(x, m.hud.size.y + 24.0 if below else 14.0)

func _advance() -> void:
	var was: int = Game.s.guide
	# Satıcının ilanı kalktıysa ya da araba başkasına gittiyse baştan ilan ara.
	if STEPS[was][0] in ["go", "look", "buy"] and Game.s.garage.is_empty() and Game.s.sold == 0 and _met().is_empty():
		Game.s.guide = 2
	while active() and is_done(STEPS[Game.s.guide][0]):
		Game.s.guide += 1
	if Game.s.guide <= was:
		return
	m.play("good")
	if not active():
		_finish()
		return
	if STEPS[Game.s.guide][0] == "home":
		m.outside.set_goal(m.outside.at_garage(), "Garajın")
	elif STEPS[was][0] == "home":
		m.outside.set_goal(null)
	Game.commit()

func _finish() -> void:
	Game.s.cash += REWARD
	Game._log("diger")
	Game.s.xp += 20
	Game.commit()
	m.play("cash")
	m.ask("İşi kaptın çırak!", "Aldın, sattın, dükkânı bir gün döndürdün. Artık kendi yolunu çizebilirsin.\n\nNecati Usta'dan hediye: %s. Bundan sonrası sende!" % Data.money(REWARD), [["Sağ ol usta", Callable()]])

func _find(names: Array) -> Control:
	var all: Array = m.ui.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and not strip.is_ancestor_of(b))
	for n in names:
		for b in all:
			if (b.text if b.text != "" else String(b.get_meta("tag", ""))).begins_with(n) and _in_view(b):
				return b
	return null

func _in_view(b: Control) -> bool:
	return not m.scroll.is_ancestor_of(b) or m.scroll.get_global_rect().has_point(b.get_global_rect().get_center())

func _draw() -> void:
	if not strip.visible:
		return
	var k := 0.5 + 0.5 * sin(clock * 5.0)
	var c := Color(m.RED, 0.55 + 0.45 * k)
	if STEPS[Game.s.guide][0] == "walk" and m.screen in ["walk", "room"]:
		draw_arc(m.outside.stick.center(), 150 + 14 * k, 0, TAU, 48, c, 9, true)
	elif is_instance_valid(target) and target.is_visible_in_tree() and _in_view(target):
		var s := StyleBoxFlat.new()
		s.draw_center = false
		s.border_color = c
		s.set_border_width_all(8)
		s.set_corner_radius_all(28)
		draw_style_box(s, target.get_global_rect().grow(6 + 6 * k))
