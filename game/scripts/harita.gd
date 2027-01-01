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
	for g in [["Hikâyede sırada", ["hikaye"]], ["Garajın ve arabaların", ["ev", "araba"]], ["Satıcılar", ["satici"]], ["Dükkânlar", ["yer", "kapali"]], ["Gezilecek yerler", ["semt"]]]:
		var some := spots.filter(func(q): return q.kind in g[1])
		if some.is_empty():
			continue
		l.add_child(m.label(g[0], 30, m.MUTED, true))
		for q in some:
			var b: Button = m.button(q.name, choose.bind(q, true), INKS[q.kind] if is_same(q, sel) else Color("fffdf7"))
			b.custom_minimum_size.y = 78
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_font_size_override("font_size", 31)
			l.add_child(b)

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
		# Yazısına dokunmak da olur.
		var d: float = 0.0 if q.has("box") and q.box.has_point(p) else at(q.pos).distance_to(p)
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
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("55704a"))

func _draw_ground() -> void:
	var h := World.T / 2
	var a := Vector2(World.ORIGIN) * -World.T - Vector2.ONE * h
	ground.draw_rect(Rect2(a - Vector2(900, 900), Vector2(World.COLS * World.T + 1800, World.ROWS * World.T + 900)), Color("5f7a4a"))
	ground.draw_rect(Rect2(a.x - 900, a.y + World.ROWS * World.T, World.COLS * World.T + 1800, 900), Color("4d86a8"))
	for row in World.ROWS:
		var col := 0
		while col < World.COLS:
			var k: String = World.TOWN[row][col]
			var n := 1
			while col + n < World.COLS and World.TOWN[row][col + n] == k:
				n += 1
			if MiniMap.INK.has(k) and k != "#":
				var gap := 0.0 if k in "hfspPQU" else 0.9
				for i in (1 if gap == 0 else n):
					ground.draw_rect(Rect2(a.x + (col + i) * World.T + gap, a.y + row * World.T + gap, World.T * (n if gap == 0 else 1) - gap * 2 + 0.1, World.T - gap * 2 + 0.1), MiniMap.INK[k])
			col += n
	for wide in [[13.0, 10.6, Color("40463f")], [10.6, 8.2, Color("f2e3a6")]]:
		for row in World.ROWS:
			for col in World.COLS:
				var q := Vector2i(col, row)
				if not plan.is_road(q):
					continue
				var main: bool = World.TOWN[row][col] == "="
				var c := plan.road_mid(q)
				var w: float = wide[0] if main else wide[1]
				var tone: Color = wide[2] if main or wide[0] > 12 else Color("fbf8ee")
				ground.draw_circle(Vector2(c.x, c.z), w / 2, tone)
				for d in plan.arms(q):
					var e := plan.edge_mid(q, d)
					ground.draw_line(Vector2(c.x, c.z), Vector2(e.x, e.z), tone, w)

	# Batı: dağ, orman, yayla yolu
	ground.draw_rect(Rect2(DagData.X0, DagData.Z0 + 20, DagData.W, DagData.H - 20), Color("4c6b3e"))
	Dag.at(Vector3.ZERO)
	for q in [[170.0, Vector2(-560, -170), Color("57764a")], [110.0, Vector2(-600, -190), Color("648253")], [44.0, DagData.VILLAGE, Color("8a9a62")]]:
		ground.draw_circle(q[1], q[0], q[2])
	var bends := PackedVector2Array([Vector2(-250, Dag.ZA)])
	for q in Dag.road:
		bends.append(Vector2(q.x, q.z))
	for w in [[12.0, Color("40463f")], [8.6, Color("fbf8ee")]]:
		ground.draw_polyline(bends, w[1], w[0])
	# Kuzeydoğu: Doruk
	ground.draw_rect(Rect2(DorukData.X0, DorukData.Z0, DorukData.W, DorukData.H), Color("4f6a48"))
	for q in [[200.0, Vector2(900, -640), Color("6b8068")], [130.0, Vector2(960, -690), Color("93a096")], [72.0, Vector2(1024, -760), Color("dfe6ea")], [34.0, DorukData.VILLAGE, Color("c9d2d4")]]:
		ground.draw_circle(q[1], q[0], q[2])
	bends = PackedVector2Array([Vector2(Dag.AX, -182)])
	for q in Dag.alan(Vector3(900, 0, 0)).road:
		bends.append(Vector2(q.x, q.z))
	for w in [[12.0, Color("40463f")], [8.6, Color("fbf8ee")]]:
		ground.draw_polyline(bends, w[1], w[0])
	# Doğu: çim, köprü yolu, test pisti
	ground.draw_rect(Rect2(945, -110, 530, 260), Color("6f8f52"))
	ground.draw_rect(Rect2(945, 105, 55, 46), Color("4d86a8"))
	for w in [[13.0, Color("40463f")], [10.6, Color("e9e6da")]]:
		ground.draw_line(Vector2(897, Dogu.ZB), Vector2(1034, Dogu.ZB), w[1], w[0])
		ground.draw_polyline(Dogu.loop(), Color("fbf8ee") if w[0] > 12 else Color("4a4e52"), w[0] + 2.0)
		ground.draw_polyline(Dogu.bridge(), w[1], w[0])
	ground.draw_line(Vector2(Dogu.BX, Dogu.BLOCK), Vector2(Dogu.BX, 420), Color("b9bcae"), 10.6)
	ground.draw_line(Vector2(Dogu.BX - 8, Dogu.BLOCK), Vector2(Dogu.BX + 8, Dogu.BLOCK), Color("d8431a"), 5.0)

func _draw_top() -> void:
	var f: Font = m.bold
	for i in route.size() - 1:
		for w in [[18.0, Color("12407f")], [11.0, Color("4d9bff")]]:
			top.draw_line(at(route[i]), at(route[i + 1]), w[1], w[0])
			top.draw_circle(at(route[i]), w[0] / 2, w[1])
	var used: Array[Rect2] = []
	for q in [["ESKİ MAHALLE", Vector3(-20, 0, -118)], ["YENİ ŞEHİR", Vector3(620, 0, -250)], ["DENİZ", Vector3(300, 0, 150)], ["YAYLA", Vector3(-560, 0, -330)], ["DORUK", Vector3(860, 0, -800)]]:
		var s := f.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 40)
		top.draw_string_outline(f, at(q[1]) - Vector2(s.x / 2, 0), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 10, Color(m.INK, 0.35))
		top.draw_string(f, at(q[1]) - Vector2(s.x / 2, 0), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(1, 1, 1, 0.62))
	var order := spots.duplicate()
	var rank := func(q): return ["hikaye", "ev", "bayrak", "araba", "yer", "satici", "kapali", "semt"].find(q.kind) - (20 if is_same(q, sel) else 0)
	order.sort_custom(func(a, b): return rank.call(a) < rank.call(b))
	var mine := at(me())
	used.append(Rect2(mine - Vector2(24, 24), Vector2(48, 48)))
	for q in order:
		var on: bool = is_same(q, sel)
		var p := at(q.pos)
		var r := 21.0 if on else 15.0
		q.erase("box")
		q["_p"] = p
		if p.x > area().x + 20 or p.x < -20 or p.y < -20 or p.y > size.y + 20:
			continue
		used.append(Rect2(p - Vector2(r, r), Vector2(r, r) * 2))
	for i in range(order.size() - 1, -1, -1):
		var q: Dictionary = order[i]
		var on: bool = is_same(q, sel)
		var r := 21.0 if on else 15.0
		top.draw_circle(q._p, r + 4, Color.WHITE)
		top.draw_circle(q._p, r, INKS[q.kind])
		if on:
			top.draw_circle(q._p, 8, Color.WHITE)
	# Yazılar üst üste binmez; sığmayan yaklaşınca çıkar.
	for q in order:
		var on: bool = is_same(q, sel)
		var p: Vector2 = q._p
		if p.x > area().x or p.x < 0 or p.y < 0 or p.y > size.y:
			continue
		var fs := 30 if on else 25
		var s := f.get_string_size(q.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs) + Vector2(22, -6)
		for d in [Vector2(-s.x / 2, 24), Vector2(-s.x / 2, -s.y - 24), Vector2(25, -s.y / 2), Vector2(-s.x - 25, -s.y / 2)]:
			var b := Rect2(p + d, s)
			if on or not used.any(func(u): return u.grow(3).intersects(b)):
				used.append(b)
				q["box"] = b
				top.draw_style_box(m.style(INKS[q.kind] if on else Color(m.INK, 0.86), 12, 0), b)
				top.draw_string(f, b.position + Vector2(11, s.y * 0.5 + fs * 0.34), q.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, m.INK if on and INKS[q.kind].get_luminance() > 0.5 else Color.WHITE)
				break
	var a := _face()
	var v := Vector2(sin(a), cos(a)) if m.where == "out" else Vector2(0, 1)
	var o := v.orthogonal()
	for k in [[1.35, Color.WHITE], [1.0, Color("c4402c")]]:
		top.draw_colored_polygon(PackedVector2Array([mine + v * 28 * k[0], mine - v * 18 * k[0] + o * 19 * k[0], mine - v * 8 * k[0], mine - v * 18 * k[0] - o * 19 * k[0]]), k[1])
