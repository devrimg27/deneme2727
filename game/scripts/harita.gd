class_name Harita
extends Control
## Büyük harita: küçük haritaya dokununca açılır. Bir yere dokununca yolu çizilir. Açıkken oyun durur.

const PANEL := 640.0
const LOW := 1.15
const HIGH := 7.0

var m: Node
var plan: World # yalnız yol hesabı için; sahneye girmez
var ground: Node2D
var top: Control
var side: VBoxContainer
var zoom := 2.6
var mid := Vector2.ZERO # ekranın ortasındaki yer (metre)
var spots := [] # {id, name, pos, kind, about, taxi}
var sel := {}
var route: Array = []
var fingers := {}
var press := Vector2.ZERO
var moved := false

const INKS := {"yer": Color("2f86c9"), "kapali": Color("7b807d"), "ev": Color("e8694f"), "satici": Color("f5b81c"), "araba": Color("3f8f5c"), "semt": Color("8a5fc0"), "hikaye": Color("d23a7a"), "bayrak": Color("17262b")}
## Her yerin kendi simgesi.
const ICONS := {"garaj": "garaj", "karakol": "karakol", "yuva": "yuva", "dugun": "dugun", "market": "market", "yayla": "yayla", "lunapark": "lunapark", "zincirci": "zincirci", "istasyon": "istasyon", "yikama": "yikama", "parts": "parts", "bank": "banka", "mechanic": "mechanic", "expert": "expert", "scrap": "scrap", "depot": "depot", "race": "bayrak", "gallery": "galeri", "cami": "cami", "kilise": "kilise", "kuafor": "kuafor", "kafe": "kafe",
	"araba": "araba", "satici": "ilan", "hikaye": "unlem", "zirve": "dag", "gunluk": "gorev", "bayrak": "igne", "kule": "saat", "stadyum": "stadyum", "okul": "okul", "hastane": "hastane", "liman": "liman", "fener": "fener", "tayfun": "plaza", "tepe": "villa", "plaza": "sehir", "halisaha": "top", "pist": "yaris", "kopru": "taksi", "sahil": "sahil", "kordon": "park"}
## Üstteki seçim: yalnız aradığını göster.
const TABS := [["harita", "Hepsi", []], ["unlem", "Görev", ["hikaye"]], ["ilan", "Satıcı", ["satici"]], ["mechanic", "Dükkân", ["yer", "kapali"]], ["araba", "Benim", ["ev", "araba"]], ["sahil", "Gez", ["semt"]]]
var tab := 0

static func icon(q: Dictionary) -> String:
	return ICONS.get(q.id, "igne")

func seen(q: Dictionary) -> bool:
	return tab == 0 or q.kind in TABS[tab][2] or is_same(q, sel) or q.kind == "bayrak"

const SHORT := {"parts": "Yedek Parça", "bank": "Banka", "mechanic": "Necati Usta", "expert": "Ekspertiz", "scrap": "Hurdacı", "depot": "Depo Mezadı", "race": "Yarış", "gallery": "Oto Galeri", "cami": "Cami", "kilise": "Kilise", "kuafor": "Nazar'ın Kuaförü", "kafe": "Züleyha Sare Kafe"}

func build(main: Node) -> void:
	m = main
	name = "Harita"
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	plan = World.new()
	ground = Node2D.new() # Control olsaydı köşesi ekrandan çıkınca harita hiç çizilmezdi
	ground.draw.connect(_draw_ground)
	add_child(ground)
	top = Control.new()
	top.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	top.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.draw.connect(_draw_top)
	add_child(top)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", m.style(m.CREAM, 0, 26))
	p.anchor_left = 1
	p.anchor_right = 1
	p.anchor_bottom = 1
	p.offset_left = -PANEL - m.edge
	p.offset_right = 0
	add_child(p)
	side = VBoxContainer.new()
	side.add_theme_constant_override("separation", 14)
	p.add_child(side)
	for i in 2:
		var b: Button = m.button(["+", "−"][i], _zoom_by.bind([1.45, 1 / 1.45][i], Vector2.INF), m.PETROL)
		b.name = "zoom%d" % i
		b.size = Vector2(96, 96)
		b.custom_minimum_size = Vector2(96, 96)
		b.add_theme_font_size_override("font_size", 52)
		add_child(b)

func _exit_tree() -> void:
	if is_instance_valid(plan):
		plan.free()

# --- Açma kapama ---
func open() -> void:
	if visible or m.modal.visible or m.veil:
		return
	m.play("click")
	_gather()
	var o: Outside = m.outside
	tab = 0
	sel = {}
	route = []
	if o.goal != null:
		for q in spots:
			if q.pos.distance_to(o.goal) < 1:
				sel = q
		if sel.is_empty():
			sel = {"id": "bayrak", "name": o.goal_name, "pos": o.goal, "kind": "bayrak", "about": ""}
			spots.append(sel)
		route = plan.route(me(), o.goal)
	mid = Vector2(me().x, me().z)
	zoom = 2.6
	fingers.clear()
	visible = true
	get_tree().paused = true
	_side()
	_move(Vector2.ZERO)

## Haritayı açar ve yeri seçer: telefondaki "Yol tarifi" düğmeleri.
func show_place(id: String) -> void:
	open()
	for q in spots:
		if visible and q.id == id:
			choose(q, true)
			return

func close() -> void:
	visible = false
	get_tree().paused = false

func driving() -> bool:
	return m.screen == "drive" and is_instance_valid(m.car_node)

func me() -> Vector3:
	if driving():
		return m.car_node.position
	if m.where == "mech":
		return m.outside.place_at("mechanic")
	return m.outside.pos if m.where == "out" else home_pos()

## Hikâyedeki yerin haritadaki adı.
static func sight(id: String) -> String:
	return World.SIGHTS[id][0] if World.SIGHTS.has(id) else ("Necati Usta'nın tamirhanesi" if id == "mechanic" else "garajının önü")

static func home_pos() -> Vector3:
	return World.new_pos(World.GARAGE.x, World.GARAGE.y) + Vector3(0, 0, 6.8)

func _face() -> float:
	return m.drive.angle + PI / 2 if driving() else m.outside.face

## Haritadaki yerler: dükkânlar, semtler, satıcılar, kendi arabaların, hikâyedeki durak.
func _gather() -> void:
	spots = [{"id": "garaj", "name": Game.place_name(), "pos": home_pos(), "kind": "ev", "about": "Senin garajın"}]
	var o: Outside = m.outside
	var stop := Story.stop()
	if not stop.is_empty():
		spots.append({"id": "hikaye", "name": stop.name, "pos": stop.pos, "kind": "hikaye", "about": stop.about})
	var day := Gunluk.stop()
	if not day.is_empty():
		spots.append({"id": "gunluk", "name": day.name, "pos": day.pos, "kind": "hikaye", "about": day.about})
	var z := Zirve.stop()
	if not z.is_empty():
		spots.append({"id": "zirve", "name": z.name, "pos": z.pos, "kind": "hikaye", "about": z.about})
	if z.is_empty() or z.pos != Zirve.station():
		spots.append({"id": "karakol", "name": "Arama Kurtarma", "pos": Zirve.station(), "kind": "yer", "about": "Doruk yolundaki karakol"})
	for id in ["kuafor", "kafe", "parts", "mechanic", "bank", "expert", "scrap", "gallery", "cami", "kilise", "depot", "race"]:
		var on := Game.unlocked(id) and Game.open(id)
		var about := "Şu an açık" if on else ("Seviye %d olunca açılır" % Data.PLACE_LEVEL[id] if not Game.unlocked(id) else ("Çarşamba, Cuma ve Pazar akşamı" if id == "race" else ("Bugün mezat yok" if id == "depot" and Game.s.lots.is_empty() else "Şu an kapalı. %s" % Game.hours(id))))
		if id in ["cami", "kilise"]:
			about = Data.PLACES[id]
		spots.append({"id": id, "name": Game.name_of(id, SHORT[id]), "pos": o.place_at(id), "kind": "yer" if on or id in ["cami", "kilise"] else "kapali", "about": about})
	if Aile.married():
		spots.append({"id": "yuva", "name": "Evimiz", "pos": YuvaSokak.door("ev"), "kind": "ev", "about": "%s seni bekliyor" % Bonds.love().name})
	spots.append({"id": "dugun", "name": "Düğün Salonu", "pos": YuvaSokak.door("dugun"), "kind": "hikaye" if Aile.planned() else "kapali", "about": "Bugün düğünün var!" if Aile.today() else ("%d gün sonra düğünün var" % (Aile.data().wed - Game.s.day) if Aile.planned() else "Mahallenin düğünleri burada olur")})
	if Aile.data().bread == "istedi":
		spots.append({"id": "market", "name": "Market", "pos": Outside.SHOP, "kind": "hikaye", "about": "Eve iki ekmek al"})
	spots.append({"id": "yayla", "name": "Yayla Köyü", "pos": Yayla.spot().pos, "kind": "yer", "about": "Dede bugün araba satıyor" if not Yayla.car().is_empty() else ("Kar yağınca Dede nadir araba satar" if Game.level() >= Yayla.OPEN else "Dağın tepesindeki köy")})
	spots.append({"id": "lunapark", "name": "Lunapark" if Lunapark.here() else "Panayır Alanı", "pos": Lunapark.gate(), "kind": "yer" if Lunapark.here() else "kapali", "about": Lunapark.about()})
	spots.append({"id": "zincirci", "name": "Zincirci", "pos": Zincir.shop(), "kind": "yer", "about": "Kar zinciri satar"})
	spots.append({"id": "istasyon", "name": "Benzinlik", "pos": World.new_pos(World.STATION.x, World.STATION.y - 0.5), "kind": "yer", "about": "Benzin al"})
	spots.append({"id": "yikama", "name": "Oto Yıkama", "pos": World.new_pos(World.WASH.x, World.WASH.y - 0.5), "kind": "yer", "about": "Kirli arabanı yıka"})
	for id in World.SIGHTS:
		var q: Array = World.SIGHTS[id]
		spots.append({"id": id, "name": q[0], "pos": World.new_pos(q[1], q[2]), "kind": "semt", "about": q[3]})
	for c in Game.s.garage:
		if c.has("out"):
			spots.append({"id": "araba", "name": Data.MODELS[c.model].name, "pos": Vector3(c.out[0], 0, c.out[1]), "kind": "araba", "about": "Senin araban, burada duruyor" if not c.has("tamir") else ("Tamiri bitti, seni bekliyor" if c.tamir.done else "Tamirde, %s hazır" % Tamir.when(c.tamir.ready))})
	for c in Game.s.market:
		if c.loc and not c.gone:
			spots.append({"id": "satici", "name": Data.MODELS[c.model].name, "pos": City.spot(c.spot).pos, "kind": "satici", "about": "%s, %s. İstediği: %s" % [Satici.who(c), World.PARK[c.spot][4], Data.money(c.ask)]})

# --- Yer seçme ---
func choose(q: Dictionary, look := false) -> void:
	m.play("click")
	sel = q
	m.outside.set_goal(q.pos, q.name)
	route = plan.route(me(), q.pos)
	if look:
		mid = (Vector2(me().x, me().z) + Vector2(q.pos.x, q.pos.z)) / 2
		var d := (Vector2(me().x, me().z) - Vector2(q.pos.x, q.pos.z)).abs()
		zoom = clampf(minf((area().x - 260) / maxf(d.x, 60), (area().y - 260) / maxf(d.y, 60)), LOW, 3.4)
	_side()
	_move(Vector2.ZERO)

func forget() -> void:
	sel = {}
	route = []
	m.outside.set_goal(null)
	spots = spots.filter(func(q): return q.kind != "bayrak")
	_side()
	top.queue_redraw()

static func length(r: Array) -> float:
	var d := 0.0
	for i in r.size() - 1:
		d += r[i].distance_to(r[i + 1])
	return d

func far(q: Dictionary) -> int:
	return int(round(length(plan.route(me(), q.pos)) / 10) * 10)

## Yola çık: kapıdaysan sokağa çıkar, sürüyorsan yola devam edersin.
func go() -> void:
	close()
	if driving() or m.screen == "walk":
		m.draw_screen()
	elif m.where == "in":
		m.outside.at_door()
	else:
		m.home()

func taxi() -> void:
	if Game.s.cash < Game.taxi_cost(Game.far_of(m.outside.here(), sel.pos)):
		_side("Taksiye paran yetmiyor.")
		return
	var q := sel
	close()
	m.outside.taxi(q.pos, q.name)

func _side(warn := "") -> void:
	for n in side.get_children():
		side.remove_child(n)
		n.queue_free()
	var x: Button = m.button("Kapat", close, m.PETROL)
	x.size_flags_horizontal = Control.SIZE_SHRINK_END
	x.custom_minimum_size = Vector2(170, 84)
	x.add_theme_font_size_override("font_size", 30)
	side.add_child(m.row([m.label("Harita", 50, m.INK, true), x]))
	if sel.is_empty():
		side.add_child(m.label("Gideceğin yere dokun, yolunu çizelim.", 31, m.MUTED))
	else:
		var items := [m.label(sel.name, 42, m.INK, true)]
		if sel.about != "":
			items.append(m.label(sel.about, 28, m.MUTED))
		items.append(m.label("Yol çizildi: %d metre" % far(sel), 32, Color("2f6fd0"), true))
		if warn != "":
			items.append(m.label(warn, 29, m.RED))
		var go_b: Button = m.button("Yola çık", go, m.YELLOW)
		var b := [go_b]
		var no: Button = m.button("Yolu kapat", forget, Color("e6d9b8"))
		no.add_theme_font_size_override("font_size", 30)
		b.append(no)
		items.append(m.row(b))
		if not driving() and not Bonds.with_me():
			var t: Button = m.button("Taksiyle git: %s, %d dk" % [Data.money(Game.taxi_cost(Game.far_of(m.outside.here(), sel.pos))), Game.ride_min(Game.far_of(m.outside.here(), sel.pos))], taxi, m.PETROL)
			t.custom_minimum_size.y = 84
			t.add_theme_font_size_override("font_size", 31)
			items.append(t)
		side.add_child(m.card(items, Color.WHITE))
	var tabs := []
	for i in TABS.size():
		var b: Button = m.button("", _pick.bind(i), m.YELLOW if i == tab else Color("fffdf7"))
		b.custom_minimum_size = Vector2(0, 92)
		b.set_meta("tag", "harita " + TABS[i][1])
		var k := Ikon.make(TABS[i][0], 50)
		k.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		k.offset_left = -25
		k.offset_right = 25
		k.offset_top = 6
		k.offset_bottom = 56
		b.add_child(k)
		var w: Label = m.label(TABS[i][1], 21, m.INK, true)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		w.autowrap_mode = TextServer.AUTOWRAP_OFF
		w.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		w.offset_top = -36
		w.offset_bottom = -4
		b.add_child(w)
		tabs.append(b)
	side.add_child(m.row(tabs, 8))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.scroll_deadzone = 14
	side.add_child(sc)
	var l := VBoxContainer.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("separation", 10)
	sc.add_child(l)
	var any := false
	for g in [["Görevlerin", ["hikaye"]], ["Garajın ve arabaların", ["ev", "araba"]], ["Satıcılar", ["satici"]], ["Dükkânlar", ["yer", "kapali"]], ["Gezilecek yerler", ["semt"]]]:
		var some := spots.filter(func(q): return q.kind in g[1] and seen(q))
		some.sort_custom(func(a, b): return Game.far_of(me(), a.pos) < Game.far_of(me(), b.pos))
		if some.is_empty():
			continue
		any = true
		l.add_child(m.label(g[0], 30, m.MUTED, true))
		for q in some:
			var b: Button = m.button(q.name, choose.bind(q, true), INKS[q.kind] if is_same(q, sel) else Color("fffdf7"))
			b.custom_minimum_size.y = 78
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_font_size_override("font_size", 29)
			for k in ["normal", "hover", "pressed"]:
				b.get_theme_stylebox(k).content_margin_left = 84
				b.get_theme_stylebox(k).content_margin_right = 120
			var k := Ikon.make(icon(q), 54)
			k.modulate = Color(1, 1, 1, 0.45 if q.kind == "kapali" else 1.0)
			k.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
			k.offset_left = 16
			k.offset_right = 70
			k.offset_top = -27
			k.offset_bottom = 27
			b.add_child(k)
			var d: Label = m.label("%d m" % (roundi(Game.far_of(me(), q.pos) / 10) * 10), 25, m.MUTED if not is_same(q, sel) else m.INK)
			d.autowrap_mode = TextServer.AUTOWRAP_OFF
			d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			d.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
			d.offset_left = -130
			d.offset_right = -18
			b.add_child(d)
			l.add_child(b)
	if not any:
		l.add_child(m.label({"hikaye": "Şu an gidilecek görev yok. Yeni haber gelince burada çıkar.", "satici": "Konumunu aldığın satıcı yok. İlanlardan birine mesaj at, konumunu iste."}.get((TABS[tab][2] + [""])[0], "Burada bir şey yok."), 28, m.MUTED))

func _pick(i: int) -> void:
	m.play("click")
	tab = i
	_side()
	top.queue_redraw()

# --- Kaydırma, yakınlaştırma ---
func area() -> Vector2:
	return Vector2(size.x - PANEL - m.edge, size.y)

func at(p: Vector3) -> Vector2:
	return area() / 2 + (Vector2(p.x, p.z) - mid) * zoom

func _move(px: Vector2) -> void:
	mid -= px / zoom
	var a := Vector2(World.ORIGIN) * -World.T - Vector2.ONE * 7
	var b := a + Vector2(World.COLS, World.ROWS) * World.T + Vector2(530, 0) # köprü ve test pisti
	a.x -= 590 # yayla
	var h := area() / 2 / zoom
	for k in 2:
		mid[k] = (a[k] + b[k]) / 2 if h[k] * 2 > b[k] - a[k] + 160 else clampf(mid[k], a[k] + h[k] - 80, b[k] - h[k] + 80)
	ground.position = area() / 2 - mid * zoom
	ground.scale = Vector2.ONE * zoom
	for i in 2:
		get_node("zoom%d" % i).position = Vector2(m.edge + 6, size.y - 226 + i * 108)
	top.queue_redraw()

func _zoom_by(k: float, keep := Vector2.INF) -> void:
	var p := area() / 2 if keep == Vector2.INF else keep
	var was := mid + (p - area() / 2) / zoom
	zoom = clampf(zoom * k, LOW, HIGH)
	mid = was - (p - area() / 2) / zoom
	_move(Vector2.ZERO)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and visible and m:
		_move(Vector2.ZERO)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			fingers[e.index] = e.position
			moved = fingers.size() > 1
			press = e.position
		else:
			fingers.erase(e.index)
			if fingers.is_empty() and not moved:
				tap(e.position)
	elif e is InputEventScreenDrag and fingers.has(e.index):
		if fingers.size() == 1:
			if moved or press.distance_to(e.position) > 20:
				moved = true
				_move(e.position - fingers[e.index])
				fingers[e.index] = e.position
		else:
			moved = true
			var o: Vector2 = fingers.values()[0] if fingers.keys()[1] == e.index else fingers.values()[1]
			_zoom_by(e.position.distance_to(o) / maxf(20, fingers[e.index].distance_to(o)), (o + e.position) / 2)
			fingers[e.index] = e.position
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom_by(1.15 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.15, e.position)

func tap(p: Vector2) -> void:
	if p.x > area().x:
		return
	var best := {}
	var bd := 62.0
	for q in spots:
		if not seen(q):
			continue
		# Yazısına dokunmak da olur.
		var d: float = 0.0 if q.has("box") and q.box.has_point(p) else (at(q.pos) - Vector2(0, 34)).distance_to(p)
		if d < bd:
			bd = d
			best = q
	if best.is_empty():
		var w := mid + (p - area() / 2) / zoom
		var at3 := Vector3(w.x, 0, w.y)
		if not plan.inside(at3):
			return
		if at3.x > 905 and not Dag.here(at3):
			at3 = Vector3(893, 0, Dogu.ZA if at3.z < -56 else Dogu.ZB)
		var up := Dag.here(at3)
		if up:
			at3 = Dag.alan(at3).road[Dag.at(at3)]
		# Boş bir yere dokunursa en yakın yola bayrak diker.
		if not up:
			at3 = plan.road_mid(plan._road_near(at3))
		spots = spots.filter(func(q): return q.kind != "bayrak")
		best = {"id": "bayrak", "name": "İşaretlediğin yer", "pos": at3, "kind": "bayrak", "about": ""}
		spots.append(best)
	choose(best)

# --- Çizim ---
## Büyük haritanın renkleri: açık zemin, üstünde simgeler kolay seçilir.
const PAPER := {"~": Color("9ccfe8"), "s": Color("f3e6bd"), "h": Color("bfd3a4"), "f": Color("e6dba6"), "a": Color("dcd6c8"), "b": Color("dcd6c8"), "c": Color("dcd6c8"), "d": Color("dcd6c8"), "O": Color("c3d3df"), "V": Color("e4d4c0"), "C": Color("cfe3d8"), "I": Color("cfcfca"), "L": Color("ffe09a"), "p": Color("e2e0d8"), "P": Color("eadfc8"), "Z": Color("93d08f"),
	"G": Color("f6b9a6"), "S": Color("c8dcec"), "W": Color("c8dcec"), "M": Color("c8dcec"), "X": Color("c8dcec"), "H": Color("dcc3a8"), "R": Color("e6d3ca"), "D": Color("dcd6c8"), "Y": Color("c8dcec"), "B": Color("c8dcec"), "F": Color("eadfc8"),
	"K": Color("eadfc8"), "Q": Color("93d08f"), "E": Color("f4cccc"), "A": Color("f2d9bf"), "J": Color("e8b6b6"), "U": Color("dbd8cd")}

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("cfdcbc"))

func _draw_ground() -> void:
	var h := World.T / 2
	var a := Vector2(World.ORIGIN) * -World.T - Vector2.ONE * h
	ground.draw_rect(Rect2(a - Vector2(900, 900), Vector2(World.COLS * World.T + 1800, World.ROWS * World.T + 900)), Color("d3e0c0"))
	ground.draw_rect(Rect2(a.x - 900, a.y + World.ROWS * World.T, World.COLS * World.T + 1800, 900), Color("9ccfe8"))
	for row in World.ROWS:
		var col := 0
		while col < World.COLS:
			var k: String = World.TOWN[row][col]
			var n := 1
			while col + n < World.COLS and World.TOWN[row][col + n] == k:
				n += 1
			if PAPER.has(k) and k != "#":
				var gap := 0.0 if k in "hfspPQU" else 0.9
				for i in (1 if gap == 0 else n):
					ground.draw_rect(Rect2(a.x + (col + i) * World.T + gap, a.y + row * World.T + gap, World.T * (n if gap == 0 else 1) - gap * 2 + 0.1, World.T - gap * 2 + 0.1), PAPER[k])
			col += n
	for wide in [[13.0, 10.6, Color("b9b3a3")], [10.6, 8.2, Color("ffd773")]]:
		for row in World.ROWS:
			for col in World.COLS:
				var q := Vector2i(col, row)
				if not plan.is_road(q):
					continue
				var main: bool = World.TOWN[row][col] == "="
				var c := plan.road_mid(q)
				var w: float = wide[0] if main else wide[1]
				var tone: Color = wide[2] if main or wide[0] > 12 else Color("ffffff")
				ground.draw_circle(Vector2(c.x, c.z), w / 2, tone)
				for d in plan.arms(q):
					var e := plan.edge_mid(q, d)
					ground.draw_line(Vector2(c.x, c.z), Vector2(e.x, e.z), tone, w)

	# Batı: dağ, orman, yayla yolu
	ground.draw_rect(Rect2(DagData.X0, DagData.Z0 + 20, DagData.W, DagData.H - 20), Color("bfd3a4"))
	Dag.at(Vector3.ZERO)
	for q in [[170.0, Vector2(-560, -170), Color("b2c996")], [110.0, Vector2(-600, -190), Color("a5bf8a")], [44.0, DagData.VILLAGE, Color("e3dcc0")]]:
		ground.draw_circle(q[1], q[0], q[2])
	var bends := PackedVector2Array([Vector2(-250, Dag.ZA)])
	for q in Dag.road:
		bends.append(Vector2(q.x, q.z))
	for w in [[12.0, Color("b9b3a3")], [8.6, Color("ffffff")]]:
		ground.draw_polyline(bends, w[1], w[0])
	# Kuzeydoğu: Doruk
	ground.draw_rect(Rect2(DorukData.X0, DorukData.Z0, DorukData.W, DorukData.H), Color("bccfae"))
	for q in [[200.0, Vector2(900, -640), Color("c6d2c0")], [130.0, Vector2(960, -690), Color("dbe2dd")], [72.0, Vector2(1024, -760), Color("f4f7f9")], [34.0, DorukData.VILLAGE, Color("ece6d4")]]:
		ground.draw_circle(q[1], q[0], q[2])
	bends = PackedVector2Array([Vector2(Dag.AX, -182)])
	for q in Dag.alan(Vector3(900, 0, 0)).road:
		bends.append(Vector2(q.x, q.z))
	for w in [[12.0, Color("b9b3a3")], [8.6, Color("ffffff")]]:
		ground.draw_polyline(bends, w[1], w[0])
	# Doğu: çim, köprü yolu, test pisti
	ground.draw_rect(Rect2(945, -110, 530, 260), Color("cfe0b4"))
	ground.draw_rect(Rect2(945, 105, 55, 46), Color("9ccfe8"))
	for w in [[13.0, Color("b9b3a3")], [10.6, Color("ffffff")]]:
		ground.draw_line(Vector2(897, Dogu.ZB), Vector2(1034, Dogu.ZB), w[1], w[0])
		ground.draw_polyline(Dogu.loop(), Color("ffffff") if w[0] > 12 else Color("7d8388"), w[0] + 2.0)
		ground.draw_polyline(Dogu.bridge(), w[1], w[0])
	ground.draw_line(Vector2(Dogu.BX, Dogu.BLOCK), Vector2(Dogu.BX, 420), Color("d8d4c6"), 10.6)
	ground.draw_line(Vector2(Dogu.BX - 8, Dogu.BLOCK), Vector2(Dogu.BX + 8, Dogu.BLOCK), Color("d8431a"), 5.0)

func _draw_top() -> void:
	var f: Font = m.bold
	for i in route.size() - 1:
		for w in [[18.0, Color("12407f")], [11.0, Color("4d9bff")]]:
			top.draw_line(at(route[i]), at(route[i + 1]), w[1], w[0])
			top.draw_circle(at(route[i]), w[0] / 2, w[1])
	# Otobüs durakları: yakınlaşınca küçük mavi D levhası.
	if zoom > 2.2 and m.town:
		for z in m.town.city.durak.list:
			var o := at(z.pos + z.sag * 6.0)
			top.draw_style_box(m.style(Color("1d5fa8"), 5, 0), Rect2(o - Vector2(12, 12), Vector2(24, 24)))
			top.draw_string(f, o + Vector2(-7, 7), "D", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	var used: Array[Rect2] = []
	for q in [["ESKİ MAHALLE", Vector3(-110, 0, -128)], ["YENİ ŞEHİR", Vector3(480, 0, -215)], ["DENİZ", Vector3(300, 0, 150)], ["YAYLA", Vector3(-560, 0, -330)], ["DORUK", Vector3(860, 0, -800)]]:
		q[0] = Dil.c(q[0])
		var s := f.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 40)
		top.draw_string_outline(f, at(q[1]) - Vector2(s.x / 2, 0), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 10, Color(m.INK, 0.35))
		top.draw_string(f, at(q[1]) - Vector2(s.x / 2, 0), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(1, 1, 1, 0.62))
	var order := spots.filter(seen)
	var rank := func(q): return ["hikaye", "ev", "bayrak", "araba", "yer", "satici", "kapali", "semt"].find(q.kind) - (20 if is_same(q, sel) else 0)
	order.sort_custom(func(a, b): return rank.call(a) < rank.call(b))
	var mine := at(me())
	used.append(Rect2(mine - Vector2(24, 24), Vector2(48, 48)))
	var big := remap(clampf(zoom, LOW, 3.2), LOW, 3.2, 0.74, 1.0)
	for q in order:
		q.erase("box")
		q["_p"] = at(q.pos)
		if _out(q._p):
			continue
		var r := (44.0 if is_same(q, sel) else 35.0) * big
		used.append(Rect2(q._p - Vector2(r, r * 2.5), Vector2(r * 2, r * 2.5)))
	for i in range(order.size() - 1, -1, -1):
		var q: Dictionary = order[i]
		if not _out(q._p):
			_pin(q._p, (44.0 if is_same(q, sel) else 35.0) * big, INKS[q.kind], icon(q), q.kind == "kapali")
	# Yazılar üst üste binmez; sığmayan yaklaşınca çıkar.
	for q in order:
		var on: bool = is_same(q, sel)
		var p: Vector2 = q._p
		if p.x > area().x or p.x < 0 or p.y < 0 or p.y > size.y:
			continue
		var fs := 29 if on else 23
		var up := (44.0 if on else 35.0) * big * 1.45
		var named := Dil.c(q.name)
		var s := f.get_string_size(named, HORIZONTAL_ALIGNMENT_LEFT, -1, fs) + Vector2(14, -8)
		for d in [Vector2(-s.x / 2, 5), Vector2(up * 0.72, -up - s.y / 2), Vector2(-s.x - up * 0.72, -up - s.y / 2)]:
			var b := Rect2(p + d, s)
			if on or not used.any(func(u): return u.grow(1).intersects(b)):
				used.append(b)
				q["box"] = b
				var o := b.position + Vector2(7, s.y * 0.5 + fs * 0.34)
				if on:
					top.draw_style_box(m.style(INKS[q.kind], 12, 0), b.grow(3))
				else:
					top.draw_string_outline(f, o, named, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Color(1, 1, 1, 0.92))
				top.draw_string(f, o, named, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, m.INK if not on or INKS[q.kind].get_luminance() > 0.5 else Color.WHITE)
				break
	var a := _face()
	var v := Vector2(sin(a), cos(a)) if m.where == "out" else Vector2(0, 1)
	var o := v.orthogonal()
	for k in [[1.35, Color.WHITE], [1.0, Color("c4402c")]]:
		top.draw_colored_polygon(PackedVector2Array([mine + v * 28 * k[0], mine - v * 18 * k[0] + o * 19 * k[0], mine - v * 8 * k[0], mine - v * 18 * k[0] - o * 19 * k[0]]), k[1])

func _out(p: Vector2) -> bool:
	return p.x > area().x + 40 or p.x < -40 or p.y < -10 or p.y > size.y + 90

## Ucu yere değen iğne: renkli çerçeve, beyaz göbek, ortasında yerin simgesi.
func _pin(p: Vector2, r: float, c: Color, k: String, dim: bool) -> void:
	var o := p - Vector2(0, r * 1.5)
	top.draw_set_transform(p, 0, Vector2(1, 0.4))
	top.draw_circle(Vector2.ZERO, r * 0.5, Color(0, 0, 0, 0.28))
	top.draw_set_transform(Vector2.ZERO)
	for q in [[r + 3.0, Color.WHITE, 3.0], [r, c, 0.0]]:
		top.draw_circle(o, q[0], q[1], true, -1, true)
		top.draw_colored_polygon(PackedVector2Array([o + Vector2(-q[0] * 0.78, q[0] * 0.6), o + Vector2(q[0] * 0.78, q[0] * 0.6), p + Vector2(0, q[2])]), q[1])
	top.draw_circle(o, r * 0.82, Color.WHITE, true, -1, true)
	var a := r * 1.24
	Ikon.put(top, k, Rect2(o - Vector2(a, a) / 2, Vector2(a, a)), Color(1, 1, 1, 0.5 if dim else 1.0))
