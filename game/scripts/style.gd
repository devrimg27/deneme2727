class_name Style
extends Node
## Özelleştirme: arabanın neonu ve ışıkları, gardırop, tabela, usta kartı ve "Çok oyunculu: yakında" sayfası.
## Gardırop, tabela ve kart kendi küçük sahnesinde (stüdyo) canlı görünür; o sırada arkadaki dünya çizilmez.

const STUDIO := ["kim", "giyim", "tabela", "kart", "kartlar"]
var m: Node
var vp: SubViewport
var cam: Camera3D
var rect: TextureRect
var man: Human
var car: Car
var turn := 0.45
var kind := ""
var back: MeshInstance3D
var floor_: MeshInstance3D
var shop: World
var face: Node3D
var face_key := ""
var card_vp: SubViewport
var art: Card
var draft := {} # denenen kıyafet ya da tabela
var other := {} # bakılan arkadaş kartı

## Arayüz kurulduktan sonra, ilk kullanışta.
func _screen() -> void:
	rect = TextureRect.new()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.visible = false
	rect.gui_input.connect(func(e):
		if e is InputEventScreenDrag or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			turn += e.relative.x * 0.008)
	m.ui.add_child(rect)
	m.ui.move_child(rect, 0)

func _studio() -> void:
	if vp:
		return
	_screen()
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Kit.aa(Viewport.MSAA_4X)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	cam = Camera3D.new()
	var e: Environment = m.env.duplicate()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("26343a")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("dfe6ea")
	e.ambient_light_energy = 0.5
	e.glow_enabled = false
	e.adjustment_enabled = false
	e.fog_enabled = false
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	cam.environment = e
	vp.add_child(cam)
	for q in [[Vector3(-0.75, 0.6, 0), 0.85, Color("fff1dc")], [Vector3(-0.35, -2.3, 0), 0.4, Color("a9c8ff")]]:
		var l := DirectionalLight3D.new()
		l.rotation = q[0]
		l.light_energy = q[1]
		l.light_color = q[2]
		vp.add_child(l)
	back = MeshInstance3D.new()
	back.mesh = QuadMesh.new()
	vp.add_child(back)
	floor_ = MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(26, 9)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("3b4146")
	fm.roughness = 0.35
	floor_.material_override = fm
	vp.add_child(floor_)
	card_vp = SubViewport.new()
	card_vp.size = Vector2i(1200, 675)
	card_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(card_vp)
	art = Card.new()
	art.size = Vector2(1200, 675)
	art.m = m
	card_vp.add_child(art)

func leave_studio() -> void:
	kind = ""
	m.get_viewport().disable_3d = false
	if vp == null:
		return
	rect.visible = false
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	card_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for n in [man, car, shop]:
		if is_instance_valid(n):
			n.queue_free()
	man = null
	car = null
	shop = null
	face_key = ""

## Sahneyi kurar: "insan", "tabela" ya da "kart".
func _show(what: String) -> void:
	_studio()
	kind = what
	rect.visible = true
	m.get_viewport().disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	card_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if what == "kart" else SubViewport.UPDATE_DISABLED
	rect.texture = card_vp.get_texture() if what == "kart" else vp.get_texture()
	back.visible = what != "tabela"
	floor_.visible = what != "tabela"
	back.position = Vector3(0, 1.9, -4.4)
	(back.mesh as QuadMesh).size = Vector2(15.0, 5.6)
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_texture = load("res://env/kapi_%d.jpg" % Game.stage())
	bm.albedo_color = Color(0.95, 0.96, 1.0)
	back.material_override = bm

func step(dt: float) -> void:
	if kind == "":
		return
	var w: float = m.free_w()
	rect.position = Vector2.ZERO
	rect.size = Vector2(w, m.ui.size.y)
	if kind == "kart":
		vp.size = Vector2i(1200, 675)
		cam.fov = 28.5
		var h: float = maxf(car.half / 2.2, 1.0) if is_instance_valid(car) else 1.0
		cam.look_at_from_position(Vector3(2.1, 1.75, 8.3 * h), Vector3(0.95 * h, 0.72, 0))
		if is_instance_valid(car):
			car.rotation.y = -0.62 + (turn - 0.45)
	else:
		vp.size = Vector2i((Vector2(w, m.ui.size.y) * minf(1.0, (900.0 if m.level > 2 else 1080.0) / m.ui.size.y)).round())
		if kind == "insan":
			cam.fov = 32
			cam.look_at_from_position(Vector3(0, 1.25, 3.9), Vector3(0, 0.98, 0))
		else:
			var aspect: float = w / m.ui.size.y
			cam.fov = 40
			cam.look_at_from_position(Vector3((turn - 0.45) * 8.0, 2.4, 9.2 / minf(aspect, 1.6) + 6.0), Vector3(0, 3.3, 0))
	if is_instance_valid(man):
		if kind == "insan":
			man.rotation.y = turn
		man.step(dt)

func _man(q: Dictionary) -> void:
	var kim: String = q.get("kim", Game.s.me.get("kim", ""))
	if is_instance_valid(man) and man.who != Dress.WHO[kim].model:
		man.queue_free()
		man = null
	if not is_instance_valid(man):
		man = Human.new().build(Dress.WHO[kim].model)
		man.idle = "dur"
		vp.add_child(man)
	Dress.wear(man, q)

# --- Araba: neon, far, cam, yazı ---
func _picks(look: Dictionary, key: String, table: Dictionary, per := 5) -> void:
	var items := []
	for id in table:
		var c := Color(String(table[id].hex))
		var b: Button = m.button(table[id].name, func():
			look[key] = id
			if key == "neon" and look.neon_mode == "gokkusagi":
				look.neon_mode = "sabit"
			m._keep_scroll(), c)
		_mark(b, c, look[key] == id)
		items.append(b)
		if items.size() == per:
			m.body.add_child(m.row(items, 9))
			items = []
	_rest(items, per)

func _rest(items: Array, per: int) -> void:
	if items.is_empty():
		return
	while items.size() < per:
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		items.append(gap)
	m.body.add_child(m.row(items, 9))

func _mark(b: Button, c: Color, on: bool) -> void:
	b.custom_minimum_size.y = 84
	b.add_theme_font_size_override("font_size", 25)
	if on:
		for st in ["normal", "hover"]:
			var sb: StyleBoxFlat = m.style(c, 22, 8)
			sb.set_border_width_all(9)
			sb.border_color = m.YELLOW if c.get_luminance() < 0.6 or c.h > 0.2 else m.INK
			b.add_theme_stylebox_override(st, sb)

func _title(t: String) -> void:
	m.body.add_child(m.label(t, 34, m.INK, true))

## Kısa yazılı seçenek düğmeleri. list: [[kimlik, ad, açık mı, paketli mi]]
func _options(list: Array, now, pick: Callable, per := 3) -> void:
	var items := []
	for q in list:
		var b: Button = m.button(q[1], pick.bind(q[0]), m.YELLOW if q[0] == now else (m.GOLD_CARD if q.size() > 3 and q[3] else Color("e6d9b8")), q.size() < 3 or q[2])
		b.custom_minimum_size.y = 84
		b.add_theme_font_size_override("font_size", 27)
		items.append(b)
		if items.size() == per:
			m.body.add_child(m.row(items, 9))
			items = []
	_rest(items, per)

func glow_text(c: Dictionary) -> String:
	var q := Game.glow_of(c)
	var l := []
	if Game.has_neon(q):
		l.append("gökkuşağı neon" if q.neon_mode == "gokkusagi" else Data.NEONS[q.neon].name.to_lower() + " neon")
	if q.yazi != "":
		l.append("“%s”" % q.yazi)
	return ", ".join(l) if not l.is_empty() else "Orijinal"

func glow() -> void:
	m._stage()
	var c: Dictionary = m.cur
	if int(m.get_meta("glow_of", -1)) != int(c.id):
		m.set_meta("glow_of", int(c.id))
		m.set_meta("glow", Game.glow_of(c))
	var q: Dictionary = m.get_meta("glow")
	var show := c.duplicate()
	show.merge(q, true)
	m.car_node.refresh(show)
	m.car_node.night_lights(q.far != Game.glow_of(c).far or q.far != "stok")
	m.body.add_child(m.label("Neon, far ve cam", 44, m.INK, true))
	if Game.level() < Data.GLOW_LEVEL:
		m.body.add_child(m.label("Seviye %d'da takılır. Şimdilik üstünde deneyebilirsin." % Data.GLOW_LEVEL, 30, m.RED))
	_title("Araba altı neonu")
	_picks(q, "neon", Data.NEONS)
	_options(Data.NEON_MODES.keys().map(func(k):
		var x: Dictionary = Data.NEON_MODES[k]
		var ok: bool = Game.level() >= x.level
		return [k, x.name if ok else "%s\nseviye %d" % [x.name, x.level], ok, x.has("pack")]), q.neon_mode, func(k):
		q.neon_mode = k
		if q.neon == "yok" and k != "gokkusagi":
			q.neon = "mavi"
		m._keep_scroll(), 4)
	_title("Far rengi")
	_picks(q, "far", Data.BEAMS, 4)
	_title("Cam rengi")
	_picks(q, "cam", Data.TINTS, 4)
	_title("Cam yazısı")
	var e := LineEdit.new()
	e.text = q.yazi
	e.placeholder_text = "Ne yazsın? Örnek: Hatalıysam ara"
	e.max_length = Data.BANNER_MAX
	m.field(e)
	e.text_changed.connect(func(t): q.yazi = t)
	e.text_submitted.connect(func(_t): m._keep_scroll())
	m.body.add_child(e)
	_options(Data.BANNERS.map(func(t): return [t, t]) + [["", "Yazı olmasın"]], q.yazi, func(t):
		q.yazi = t
		m._keep_scroll(), 4)
	if q.yazi != "":
		_options([["arka", "Arka camda"], ["on", "Ön camda"], ["iki", "İkisinde"]], q.yazi_yer, func(k):
			q.yazi_yer = k
			m._keep_scroll())
		_picks(q, "yazi_renk", Data.SIGN_INKS)
	var done := func():
		m.remove_meta("glow_of")
		m.car_node.night_lights(false)
	m.foot.add_child(m.button("Vazgeç", func():
		done.call()
		m.car_node.refresh(c)
		m.go("work"), m.PETROL))
	if q.neon_mode == "gokkusagi" and not Store.has("vitrin") and Game.glow_of(c).neon_mode != "gokkusagi":
		m._pack_foot("vitrin")
		return
	var ok: bool = Game.level() >= Data.GLOW_LEVEL
	m.foot.add_child(m.button("Tak: " + Data.money(Game.glow_cost(c, Game.glow_of(c), q)) if ok else "Seviye %d olunca" % Data.GLOW_LEVEL, func():
		if not Game.set_glow(c, q):
			m.toast("Paran yetmiyor.")
			return
		m.play("cash")
		m.forget(c)
		done.call()
		m.car_node.refresh(c)
		m.go("work")
		m.toast("Takıldı, güle güle kullan!"), m.GREEN, ok and q != Game.glow_of(c)))

# --- Gardırop ---
func open_wear() -> void:
	draft = Dress.PLAIN.merged(Dress.now(), true)
	m.set_meta("wear_from", "kart" if m.screen == "kart" else "apps")
	turn = 0.35
	m.go("giyim")

func _cloths(key: String, title: String) -> void:
	_title(title)
	var items := []
	for k in Data.CLOTH:
		var c := Color(String(Data.CLOTH[k]))
		var b: Button = m.button("İlk" if k == "Orijinal" else "", func():
			draft[key] = k
			m._keep_scroll(), c)
		_mark(b, c, draft[key] == k)
		if k == "Orijinal":
			b.add_theme_font_size_override("font_size", 25)
		items.append(b)
		if items.size() == 8:
			m.body.add_child(m.row(items, 9))
			items = []

const FOLK := [["", "Erkek"], ["kadin", "Kadın"], ["ortulu", "Başörtülü kadın"]]

## Oyunun başında: kim olarak oynayacaksın?
func who() -> void:
	_show("insan")
	_man(Dress.PLAIN)
	m.body.add_child(m.label("Sen kimsin?", 50, m.INK, true))
	m.body.add_child(m.label("Karakterini seç. Sonradan telefondaki Gardırop'tan değiştirebilirsin.", 32, m.MUTED))
	for q in FOLK:
		m.body.add_child(m.button(q[1], func():
			turn = 0.35
			Soz.pick(q[0])
			m.draw_screen(), m.YELLOW if Game.s.me.kim == q[0] else Color("e6d9b8")))
	m.foot.add_child(m.button("Başla", m.guide.trailer, m.GREEN))

func _become(kim: String) -> void:
	Soz.pick(kim)
	for h in [m.outside.me, m.social.gf]:
		if is_instance_valid(h):
			h.queue_free()
	m.outside.me = null
	m.social.gf = null
	turn = 0.35
	m._keep_scroll()

func wear() -> void:
	if draft.is_empty() or not draft.has("ust"):
		draft = Dress.PLAIN.merged(Dress.now(), true)
	_show("insan")
	_man(draft)
	m.body.add_child(m.label("Gardırop", 44, m.INK, true))
	m.body.add_child(m.label("Üstünde dene, beğenince al. Aldığın parça dolabında durur, sonra bedava giyersin. Döndürmek için kaydır.", 29, m.MUTED))
	_title("Karakter")
	_options(FOLK, Game.s.me.get("kim", ""), _become)
	var scarf: bool = Game.s.me.get("kim", "") == "ortulu"
	if scarf:
		_title("Başörtüsünün bağlanışı")
		_options(Data.SCARVES.keys().map(func(k): return [k, Data.SCARVES[k].name]), draft.esarp_tip, func(k):
			draft.esarp_tip = k
			turn = 0.35
			m._keep_scroll())
		_cloths("esarp", "Başörtüsünün rengi")
		if draft.esarp_tip != "sal":
			_options(["duz", "cicek", "puantiye", "cizgi", "ekose"].map(func(k): return [k, Data.PATTERNS[k].name]), draft.esarp_desen, func(k):
				draft.esarp_desen = k
				m._keep_scroll())
			if draft.esarp_desen != "duz" and draft.desen == "duz":
				_cloths("ust2", "Desenin rengi")
	_title("Hazır takımlar")
	var kim: String = Game.s.me.get("kim", "")
	var sets := Data.SETS.filter(func(x): return x.get("kim", kim) == kim)
	_options(range(sets.size()).map(func(i): return [i, sets[i].name]), -1, func(i):
		var keep := {"sirt": draft.sirt, "esarp": draft.esarp, "esarp_tip": draft.esarp_tip, "esarp_desen": draft.esarp_desen}
		draft = Dress.PLAIN.merged(keep, true).merged(sets[i].on, true).merged(sets[i].get("ek", {}).get(kim, {}), true)
		turn = 0.35
		m._keep_scroll())
	_options([[0, "Hepsini çıkar, ilk hâlim"]], -1, func(_i):
		draft = Dress.PLAIN.duplicate()
		m._keep_scroll(), 1)
	var cuts: Dictionary = Data.OUTFITS.get(kim, {})
	var suit: bool = not cuts.is_empty() and draft.kalip_alt in Dress.SUITS and (not scarf or draft.kalip != "")
	if not cuts.is_empty() and not suit:
		_title("Üstüne ne giysin")
		_options(cuts.ust.keys().filter(func(k): return not scarf or k != "" or draft.esarp_tip == "sal").map(func(k): return [k, cuts.ust[k].name]), draft.kalip if draft.kalip != "" or not scarf or draft.esarp_tip == "sal" else "hirka", func(k):
			draft.kalip = k
			turn = 0.35
			m._keep_scroll())
	_cloths("ust", "Rengi" if not cuts.is_empty() else "Üst")
	_options(Data.PATTERNS.keys().map(func(k): return [k, Data.PATTERNS[k].name]), draft.desen, func(k):
		draft.desen = k
		m._keep_scroll())
	if draft.desen != "duz":
		_cloths("ust2", "Desenin rengi")
	_options([[false, "Sırtı boş"], [true, "Sırtında garajın adı"]], draft.sirt, func(v):
		draft.sirt = v
		turn = PI + 0.25 if v else 0.35
		m._keep_scroll(), 2)
	if not cuts.is_empty():
		_title("Altına ne giysin")
		_options(cuts.alt.keys().map(func(k): return [k, cuts.alt[k].name]), draft.kalip_alt if cuts.alt.has(draft.kalip_alt) and (not scarf or draft.kalip != "" or draft.esarp_tip != "sal") else "", func(k):
			draft.kalip_alt = k
			if scarf and k != "" and draft.kalip == "": # uzun tunik tek parçadır
				draft.kalip = "hirka"
			turn = 0.35
			m._keep_scroll())
	if not suit:
		_cloths("alt", "Rengi" if not cuts.is_empty() else "Pantolon")
		if not cuts.is_empty() and draft.kalip_alt != "":
			_options(["duz", "cicek", "puantiye", "cizgi", "ekose", "kamuflaj"].map(func(k): return [k, Data.PATTERNS[k].name]), draft.alt_desen, func(k):
				draft.alt_desen = k
				m._keep_scroll())
			if draft.alt_desen != "duz":
				_cloths("alt2", "Desenin rengi")
	_cloths("ayak", "Ayakkabı")
	for t in [["bas", "Şapka", Data.HATS], ["goz", "Gözlük", Data.GLASSES], ["pelerin", "Pelerin", Data.CAPES]]:
		if scarf and t[0] == "bas":
			continue
		_title(t[1])
		_options(t[2].keys().map(func(k):
			var x: Dictionary = t[2][k]
			var ok: bool = Game.level() >= x.get("level", 1)
			return [k, x.name if ok else "%s\nseviye %d" % [x.name, x.level], ok]), draft[t[0]], func(k):
			draft[t[0]] = k
			turn = 0.35
			m._keep_scroll())
		if t[0] == "bas" and draft.bas != "yok":
			_cloths("bas_renk", "Şapkanın rengi")
	m.foot.add_child(m.button("Geri", m.back, m.PETROL))
	var cost := Game.wear_cost(draft)
	m.foot.add_child(m.button("Giy" if cost == 0 else "Al ve giy: " + Data.money(cost), func():
		if not Game.wear(draft):
			m.toast("Paran yetmiyor.")
			return
		m.play("cash" if cost > 0 else "good")
		if is_instance_valid(m.outside.me):
			Dress.wear(m.outside.me)
		m.toast("Hayırlı olsun, yakıştı!")
		m._keep_scroll(), m.GREEN, draft != Dress.PLAIN.merged(Dress.now(), true)))

# --- Tabela ---
func open_sign() -> void:
	draft = Game.s.sign.duplicate()
	turn = 0.45
	m.go("tabela")

func sign_() -> void:
	if not draft.has("zemin"):
		draft = Game.s.sign.duplicate()
	_show("tabela")
	if not is_instance_valid(shop):
		shop = World.new()
		vp.add_child(shop)
		Car.box(shop, Vector3(40, 0.1, 30), Vector3(0, -0.05, 10), Decor.clad("zemin", Color("c9c6bf"), 3.0))
		var tall: float = [5.4, 5.4, 5.4, 5.1, 6.1, 6.7][Game.stage()]
		var brick := Decor.clad("tugla", Color("e8d6c8"), 2.0)
		for q in [[-7.0, -6.0, 0.0, 3.4], [-2.0, -1.0, 0.0, 3.4], [3.0, 4.2, 0.0, 3.4], [5.4, 7.0, 0.0, 3.4], [4.2, 5.4, 2.3, 3.4], [-7.0, 7.0, 3.4, tall]]:
			Car.box(shop, Vector3(q[1] - q[0], q[3] - q[2], 0.2), Vector3((q[0] + q[1]) / 2, (q[2] + q[3]) / 2, -0.14), brick)
		Car.box(shop, Vector3(1.2, 2.3, 0.06), Vector3(4.8, 1.15, -0.2), Car.mat(Color("3b4247"), 0.5, 0.4))
		var gates := Node3D.new()
		gates.position = Vector3(5, 0, -Salon.FRONT - 0.3)
		shop.add_child(gates)
		for x in Salon.LANES:
			Salon._blind(gates, Game.stage(), x, false)
	var key := str(draft) + Game.place_name()
	if key != face_key:
		face_key = key
		if is_instance_valid(face):
			face.queue_free()
		face = Node3D.new()
		shop.add_child(face)
		Decor.front(shop, face, Game.stage(), draft)
	m.body.add_child(m.label("Tabela", 44, m.INK, true))
	_title("Zemin rengi")
	_picks(draft, "zemin", Data.SIGN_COLORS)
	_title("Yazı rengi")
	_picks(draft, "yazi", Data.SIGN_INKS)
	_title("Yazının cinsi")
	if Game.stage() < 5:
		var ok: bool = Game.level() >= Data.NEON_SIGN_LEVEL
		_options([[false, "Boya"], [true, "Işıklı neon" if ok else "Işıklı neon\nseviye %d" % Data.NEON_SIGN_LEVEL, ok]], draft.neon, func(v):
			draft.neon = v
			m._keep_scroll(), 2)
	else:
		m.body.add_child(m.label("Büyük garajın tabelası zaten ışıklı.", 29, m.MUTED))
	_title("Alt yazı")
	var e := LineEdit.new()
	e.text = draft.slogan
	e.placeholder_text = "Örnek: Alım Satım Takas"
	e.max_length = Data.SLOGAN_MAX
	m.field(e)
	e.text_changed.connect(func(t): draft.slogan = t)
	e.text_submitted.connect(func(_t): m._keep_scroll())
	m.body.add_child(e)
	_options(Data.SLOGANS.map(func(t): return [t, t]) + [["", "Alt yazı olmasın"]], draft.slogan, func(t):
		draft.slogan = t
		m._keep_scroll())
	m.body.add_child(m.label("Garajın adını Garajım uygulamasından değiştirirsin.", 27, m.MUTED))
	m.foot.add_child(m.button("Geri", m.back, m.PETROL))
	m.foot.add_child(m.button("As: " + Data.money(Game.sign_cost(draft)), func():
		if not Game.set_sign(draft):
			m.toast("Paran yetmiyor.")
			return
		m.play("cash")
		if m.world_kind == "town":
			m.world.front()
		m.toast("Yeni tabelan asıldı!")
		m._keep_scroll(), m.GREEN, draft != Game.s.sign))

# --- Usta kartı ---
func open_card(q := {}) -> void:
	other = q
	turn = 0.45
	m.go("kart")

func card() -> void:
	var mine := other.is_empty()
	var q := Net.safe_card(Net.card()) if mine else other
	_show("kart")
	if is_instance_valid(car):
		car.queue_free()
		car = null
	if not q.car.is_empty():
		car = Car.new().build(q.car)
		car.rotation.y = -0.62
		vp.add_child(car)
	_man(q.me)
	var h: float = maxf(car.half / 2.2, 1.0) if is_instance_valid(car) else 1.0
	man.position = Vector3(-1.72 * h, 0, 1.15) if is_instance_valid(car) else Vector3(0.4, 0, 2.0)
	man.rotation.y = 0.35
	art.q = q
	art.pic = vp.get_texture()
	art.queue_redraw()
	if not mine:
		m.body.add_child(m.label("%s" % q.name, 44, m.INK, true))
		m.body.add_child(m.label("Arkadaşının usta kartı.", 32, m.MUTED))
		m.foot.add_child(m.button("Geri", m.back, m.PETROL))
		m.foot.add_child(m.button("Kartı sil", func():
			Game.s.card.friends = Game.s.card.friends.filter(func(x): return x.get("id") != q.get("id"))
			Game.commit()
			other = {}
			m.go("kartlar"), Color("e6d9b8")))
		return
	m.body.add_child(m.label("Usta kartın", 44, m.INK, true))
	m.body.add_child(m.label("Seni, en sevdiğin arabayı ve başarılarını gösterir. Çok oyunculu gelince öteki ustalar seni bu kartla görecek.", 30, m.MUTED))
	_title("Adın")
	var e := LineEdit.new()
	e.text = Net.me().name
	e.placeholder_text = "Adın"
	e.max_length = 16
	m.field(e)
	e.text_changed.connect(func(t):
		Net.set_name(t)
		art.q.name = Net.clean_name(t) if t.strip_edges() != "" else "Bir usta"
		art.queue_redraw())
	m.body.add_child(e)
	_title("Kartın rengi")
	_options(Data.CARDS.keys().map(func(k):
		var x: Dictionary = Data.CARDS[k]
		var ok: bool = Game.level() >= x.get("level", 1)
		return [k, x.name if ok else "%s\nseviye %d" % [x.name, x.level], ok]), Game.s.card.theme, func(k):
		Game.s.card.theme = k
		Game.commit()
		m._keep_scroll())
	_title("Kartındaki araba")
	if Game.s.garage.is_empty():
		m.body.add_child(m.label("Garajın boş. Araba alınca kartında görünür.", 30, m.MUTED))
	var now := Game.card_car()
	_options(Game.s.garage.map(func(c): return [int(c.id), m.model_name(c)]), int(now.id) if not now.is_empty() else 0, func(id):
		Game.s.card.car = id
		Game.commit()
		m._keep_scroll(), 2)
	m.body.add_child(m.button("Kıyafetini değiştir", open_wear, Color("e6d9b8")))
	m.body.add_child(m.row([m.button("Arkadaşına gönder", _send, m.YELLOW), m.button("Resmini kaydet", _save, Color("e6d9b8"))]))
	m.foot.add_child(m.button("Geri", m.back, m.PETROL))
	m.foot.add_child(m.button("Arkadaş kartları (%d)" % Game.s.card.friends.size(), func(): m.go("kartlar"), m.GREEN))

func _send() -> void:
	Net.link.send(Net.card(), "%s, Hurdadan Zirveye oyunundaki usta kartım! Bu mesajın tamamını kopyala, oyunda Telefon > Çok oyunculu > Arkadaş kartları sayfasında ekle." % Game.place_name())
	m.play("good")
	m.toast("Kartının kodu kopyalandı. WhatsApp'ı aç, arkadaşına yapıştır.", 4)

func _save() -> void:
	await RenderingServer.frame_post_draw
	var im := card_vp.get_texture().get_image()
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var path := dir.path_join("Hurdadan Zirveye %s.png" % Time.get_datetime_string_from_system().replace(":", "-").replace("T", " "))
	if im and dir != "" and im.save_png(path) == OK and FileAccess.file_exists(path):
		m.play("good")
		m.toast("Kartın telefonunun Resimler klasörüne kaydedildi.", 3.5)
	else:
		m.toast("Telefon kaydetmeye izin vermedi. Kart ekrandayken ekran görüntüsü al.", 4)

func cards() -> void:
	other = {}
	leave_studio()
	m.phone._app("Arkadaş kartları", "%d kart" % Game.s.card.friends.size())
	m.body.add_child(m.label("Arkadaşının gönderdiği mesajın tamamını kopyala, aşağıdaki düğmeye bas.", 32))
	m.body.add_child(m.button("Kopyaladığım kartı ekle", _paste, m.YELLOW))
	for msg in Game.s.card.friends:
		var q := Net.safe_card(msg)
		if q.is_empty():
			continue
		q["id"] = msg.get("id")
		m.body.add_child(m.card([m.row([m.phone._lines([m.label(q.name, 36, m.INK, true), m.label("%s, seviye %d" % [q.place, q.level], 29, m.MUTED)]), m._fit(m.button("Bak", open_card.bind(q), m.GREEN))])]))
	if Game.s.card.friends.is_empty():
		m.body.add_child(m.label("Henüz kart yok. Kendi kartını gönder, arkadaşın da sana göndersin.", 30, m.MUTED))
	m.foot.add_child(m.button("Geri", m.back, m.PETROL))

func _paste() -> void:
	var msg: Dictionary = Net.link.fetch("kart")
	if msg.is_empty() or Net.safe_card(msg).is_empty():
		m.toast("Panoda usta kartı yok. Mesajın tamamını kopyaladığından emin ol.", 3.4)
		return
	Game.s.card.friends = Game.s.card.friends.filter(func(x): return x.get("id") != msg.get("id"))
	Game.s.card.friends.push_front(msg)
	Game.s.card.friends = Game.s.card.friends.slice(0, 20)
	Game.commit()
	m.play("good")
	m.draw_screen()

# --- Çok oyunculu: yakında ---
const SOON := [
	["Online yarış", "Türkiye'nin dört yanındaki ustalarla sahil yolunda kapış."],
	["Ustalar pazarı", "Topladığın arabayı başka oyunculara sat, onlarınkini al."],
	["Garaj gezmesi", "Arkadaşının garajına misafir ol, arabalarına yakından bak."],
	["Ustalar sıralaması", "En hızlı, en zengin, en dürüst usta kim? Haftalık liste."]]

func online() -> void:
	var l: Label = m.label("YAKINDA", 34, Color("17262b"), true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tag: PanelContainer = m.card([l], m.YELLOW)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_END
	tag.custom_minimum_size.x = 230
	m.body.add_child(m.card([m.row([m.label("Çok oyunculu", 46, m.CREAM, true), tag]), m.label("Üstünde çalışıyoruz. Bir oyun güncellemesiyle gelecek; kaydın ve arabaların aynen kalacak.", 30, m.CREAM)], Color("3a1d6e")))
	_title("Neler gelecek?")
	for q in SOON:
		m.body.add_child(m.card([m.label(q[0], 35, m.INK, true), m.label(q[1], 29, m.MUTED)]))
	_title("Şimdiden hazırlan")
	m.body.add_child(m.card([m.label("Usta kartın", 35, m.INK, true), m.label("Adını, rengini, kıyafetini ve vitrin arabanı seç. Herkes seni böyle görecek.", 29, m.MUTED), m.button("Kartımı hazırla", open_card, m.YELLOW)], Color("fff3cf")))
	m.body.add_child(m.card([m.label("Bugün arkadaşınla oynayabilirsin", 35, m.INK, true), m.label("Yarışını kodla gönder, arkadaşın senin kaydına karşı yarışsın. İnternet hesabı istemez.", 29, m.MUTED), m.row([m.button("Arkadaş yarışı", func():
		m.set_meta("friends_from", "online")
		m.go("friends"), m.GREEN), m.button("Arkadaş kartları", func(): m.go("kartlar"), Color("e6d9b8"))])], Color("e3efe6")))
	m.foot.add_child(m.button("Geri", m.back, m.PETROL))

# --- Kartın çizimi ---
class Card extends Control:
	var m: Node
	var q := {}
	var pic: Texture2D
	func _t(p: Vector2, t: String, s: int, c: Color, w := -1.0, a := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		var f: Font = m.bold
		t = Dil.c(t)
		if w > 0:
			while s > 16 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > w:
				s -= 2
		draw_string(f, p, t, a, w, s, c)
	func _draw() -> void:
		if q.is_empty():
			return
		var th: Dictionary = Data.CARDS[q.theme]
		var a := Color(String(th.a))
		var b := Color(String(th.b))
		var hi := Color(String(th.hi))
		draw_texture_rect(pic, Rect2(0, 0, 1200, 675), false)
		# Sağda bilgi alanı: eğik kenarlı.
		var side := PackedVector2Array([Vector2(810, 0), Vector2(1200, 0), Vector2(1200, 675), Vector2(730, 675)])
		draw_polygon(side, [Color(b, 0.96), Color(b, 0.96), Color(a, 0.98), Color(a, 0.98)])
		draw_line(Vector2(810, 0), Vector2(730, 675), hi, 7, true)
		draw_polygon(PackedVector2Array([Vector2(0, 540), Vector2(746, 540), Vector2(730, 675), Vector2(0, 675)]), [Color(a, 0.0), Color(a, 0.0), Color(a, 0.95), Color(a, 0.95)])
		_t(Vector2(836, 84), q.name, 60, Color.WHITE, 330)
		var r := ""
		for x in Data.RANKS:
			if q.level >= x[0]:
				r = x[1]
		_t(Vector2(832, 130), "%s, seviye %d" % [r, q.level], 32, hi, 334)
		draw_line(Vector2(828, 156), Vector2(1166, 156), Color(hi, 0.6), 3)
		var y := 206.0
		for x in [["Satılan araba", str(q.sold)], ["Yarış galibiyeti", str(q.wins)], ["Müşteri puanı", ("%.1f" % q.rating).replace(".", ",") if q.votes > 0 else "yeni"], ["Dükkânda", "%d gün" % q.day]]:
			_t(Vector2(822, y), x[0], 27, Color(1, 1, 1, 0.75), 210)
			_t(Vector2(1030, y), x[1], 32, Color.WHITE, 140, HORIZONTAL_ALIGNMENT_RIGHT)
			y += 48
		if not q.car.is_empty():
			var f := Game.figures(q.car)
			draw_style_box(_box(Color(0, 0, 0, 0.32)), Rect2(782, 396, 392, 182))
			_t(Vector2(802, 442), Data.MODELS[q.car.model].name, 38, hi, 352)
			for x in [[0, "%d" % roundi(q.car.hp), "beygir"], [1, "%d" % f[1], "km/s"], [2, ("%.1f" % f[0]).replace(".", ","), "0-100 sn"]]:
				_t(Vector2(792 + x[0] * 126, 514), x[1], 44, Color.WHITE, 120, HORIZONTAL_ALIGNMENT_CENTER)
				_t(Vector2(792 + x[0] * 126, 552), x[2], 23, Color(1, 1, 1, 0.7), 120, HORIZONTAL_ALIGNMENT_CENTER)
		_t(Vector2(770, 642), "HURDADAN ZİRVEYE", 28, Color(hi, 0.95), 400, HORIZONTAL_ALIGNMENT_RIGHT)
		_t(Vector2(34, 640), Game.caps(q.place), 58, Color.WHITE, 670)
		draw_rect(Rect2(4, 4, 1192, 667), hi, false, 8)
	func _box(c: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(20)
		return s
