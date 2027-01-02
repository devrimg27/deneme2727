class_name Zincir
extends Control
## Kar zinciri: zincirciden alınır, oyuncu çekişli tekerlere kendi eliyle takar. Gevşek takılan, hızlı giden ya da kuru yolda kalan zincir kopar.

const PRICE := [14500, 26000] # küçük teker, büyük teker
const LIMIT := 50.0
const SAY := ["Hoş geldin! Bu havada zincirsiz yukarı çıkamazsın. Tekerine göre vereyim.", "Hayırlı olsun! İyi ger, boşluk kalmasın. Elliyi de geçme, kopar."]

static func shop() -> Vector3:
	var p := Vector3(DagData.SHOP.x, 0, DagData.SHOP.y) + Vector3(0, 0, 4.6).rotated(Vector3.UP, DagData.SHOP.z)
	p.y = Dag.height(p)
	return p

static func big(c: Dictionary) -> int:
	return int(CarMeta.M[c.model].tyre[0] > 0.345)

static func sets(c: Dictionary) -> Array:
	return Yayla.data().zincir.filter(func(q): return int(q.b) == big(c))

static func buy(b: int) -> bool:
	if not Game.pay(PRICE[b], "parca"):
		return false
	Yayla.data().zincir.append({"b": b, "y": 0.0})
	Game.commit()
	return true

## Çekişli tekerler: 4x4'te arka iki teker yeter, fabrikası da öyle söyler.
static func driven(c: Dictionary) -> Array:
	var front: bool = Data.MODELS[c.model].get("drive", "F") == "F"
	var out := []
	var l: Array = CarMeta.M[c.model].wheels
	for i in l.size():
		if (l[i][0] > 0) == front:
			out.append(i)
	return out

## Yanında durduğun çekişli teker; yoksa -1. put: takılacak mı sökülecek mi?
static func wheel_near(car: Car, c: Dictionary, p: Vector3) -> int:
	var best := -1
	var bd := 1.25
	for i in driven(c):
		var w: Vector3 = car.to_global(car.wheels[i].position)
		var d := Vector2(w.x - p.x, w.z - p.z).length()
		if d < bd:
			bd = d
			best = i
	return best

static func job(car: Car, c: Dictionary, p: Vector3) -> Array:
	var g: Dictionary = c.get("gergi", {})
	if g.is_empty() and (sets(c).is_empty() or Hava.snow_at(p) < 0.08):
		return []
	var i := wheel_near(car, c, p)
	return [] if i < 0 else [i, not g.has(str(i))]

static func side_name(c: Dictionary, i: int) -> String:
	var w: Array = CarMeta.M[c.model].wheels[i]
	return ("ön " if w[0] > 0 else "arka ") + ("sağ" if w[2] > 0 else "sol")

static func put(c: Dictionary, i: int, tight: float) -> void:
	var g: Dictionary = c.get_or_add("gergi", {})
	if g.is_empty():
		var l: Array = Yayla.data().zincir
		for q in l:
			if int(q.b) == big(c):
				c["zincir_y"] = float(q.y)
				l.erase(q)
				break
	g[str(i)] = tight
	c["zincir"] = int(g.size() >= driven(c).size())
	Game.tick(6)
	Game.commit()

static func take(c: Dictionary, i: int) -> void:
	var g: Dictionary = c.get("gergi", {})
	g.erase(str(i))
	c["zincir"] = 0
	if g.is_empty():
		Yayla.data().zincir.append({"b": big(c), "y": float(c.get("zincir_y", 0.0))})
		drop(c)
	Game.tick(3)
	Game.commit()

static func drop(c: Dictionary) -> void:
	for k in ["gergi", "zincir_y"]:
		c.erase(k)
	c["zincir"] = 0

## Yolda aşınma. Dönen: "" ya da "hizli", "gevsek", "kuru", "koptu".
static func drive(c: Dictionary, kmh: float, snow: float, dt: float) -> String:
	var g: Dictionary = c.get("gergi", {})
	if g.is_empty() or kmh < 3.0:
		return ""
	var loose: bool = g.size() < driven(c).size() or g.values().min() < 0.8
	var w := 0.000025 * kmh
	var say := ""
	if snow < 0.08:
		w += 0.0001 * kmh
		say = "kuru"
	if loose:
		w *= 6.0
		say = "gevsek"
	if kmh > LIMIT:
		w += (kmh - LIMIT) * 0.003
		say = "hizli"
	c["zincir_y"] = float(c.get("zincir_y", 0.0)) + w * dt
	if c.zincir_y < 1.0:
		return say
	drop(c)
	Game.commit()
	return "koptu"

# --- Tekerdeki zincir ---
static var _mesh: ArrayMesh

static func mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bar := func(a: Vector3, b: Vector3, r: float) -> void:
		# Baklalar: her parça dört köşe, sırayla yan yatar.
		var n := maxi(1, int(a.distance_to(b) / 0.1))
		for i in n:
			var p := a.lerp(b, (i + 0.5) / n)
			var f := (b - a) / n * 0.62
			var u := f.cross(Vector3(0.3, 1, 0.2)).normalized() * r * (0.95 if i % 2 else 0.4)
			var v := f.cross(u).normalized() * r * (0.4 if i % 2 else 0.95)
			for q in [[u, v], [v, -u], [-u, -v], [-v, u]]:
				st.set_normal((q[0] + q[1]).normalized())
				for w in [p - f + q[0] + q[1], p - f + q[0] - q[1], p + f + q[0] - q[1], p - f + q[0] + q[1], p + f + q[0] - q[1], p + f + q[0] + q[1]]:
					st.add_vertex(w)
	var N := 12
	for i in N:
		var a := i * TAU / N
		var b := (i + 1) * TAU / N
		var mid := (a + b) / 2
		for z in [-0.53, 0.53]:
			bar.call(Vector3(cos(a) * 0.8, sin(a) * 0.8, z), Vector3(cos(b) * 0.8, sin(b) * 0.8, z), 0.018)
			bar.call(Vector3(cos(a) * 0.8, sin(a) * 0.8, z), Vector3(cos(mid) * 1.03, sin(mid) * 1.03, z * 0.86), 0.02)
			bar.call(Vector3(cos(b) * 0.8, sin(b) * 0.8, z), Vector3(cos(mid) * 1.03, sin(mid) * 1.03, z * 0.86), 0.02)
		bar.call(Vector3(cos(mid) * 1.03, sin(mid) * 1.03, -0.46), Vector3(cos(mid) * 1.03, sin(mid) * 1.03, 0.46), 0.024)
	_mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("8d9196")
	mat.metallic = 0.55
	mat.roughness = 0.42
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh.surface_set_material(0, mat)
	return _mesh

static func show_on(car: Car, c: Dictionary) -> void:
	var g: Dictionary = c.get("gergi", {})
	for i in car.wheels.size():
		var w: Node3D = car.wheels[i]
		var n: MeshInstance3D = w.get_node_or_null("zincir")
		if g.has(str(i)) and n == null:
			n = MeshInstance3D.new()
			n.name = "zincir"
			n.mesh = mesh()
			w.add_child(n)
		elif not g.has(str(i)) and n:
			w.remove_child(n)
			n.queue_free()

# --- Elle takma ---
const STEPS := [["Zinciri tekerin üstüne ser", "Parmağını yukarıdan aşağı çek"], ["Arkaya uzan, kancayı geçir", "İbre yeşile gelince dokun"], ["Zinciri tekere oturt", "Parmağını bir sağa bir sola çek"], ["Zinciri ger", "Hızlı hızlı dokun! Bırakırsan geri gevşer"]]
var m: Node
var c := {}
var car: Car
var wheel := 0
var putting := true
var step := 0
var prog := 0.0
var t := 0.0
var from := Vector2.INF
var way := 0
var title: Label
var hint: Label
var lock: Button
var n: MeshInstance3D
var tak := AudioStreamPlayer.new()

func open(main: Node, q: Dictionary, i: int, put_on: bool) -> void:
	m = main
	c = q.c
	car = q.car
	wheel = i
	putting = put_on
	step = 0 if put_on else 3
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	title = m.label("", 46, m.YELLOW, true)
	hint = m.label("", 32, m.CREAM)
	for l: Label in [title, hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.add_theme_constant_override("outline_size", 12)
		l.add_theme_color_override("font_outline_color", Color(m.INK, 0.8))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
	tak.volume_db = -4
	add_child(tak)
	var x: Button = m.button("Vazgeç", close, m.PETROL)
	x.size = Vector2(220, 84)
	x.position = Vector2(m.edge, 150)
	add_child(x)
	lock = m.button("Kilitle", _lock, m.RED)
	lock.size = Vector2(300, 110)
	lock.visible = false
	add_child(lock)
	m.ui.add_child(self)
	_say()

func _say() -> void:
	title.text = STEPS[step][0] if putting else "Zinciri sök"
	hint.text = STEPS[step][1] if putting else "Kilidi gevşetmek için hızlı hızlı dokun"
	prog = 0.0
	way = 0
	lock.visible = putting and step == 3

func _hit(pitch := 1.0) -> void:
	if Game.s.sound:
		tak.stream = City.TAK[randi() % City.TAK.size()]
		tak.pitch_scale = pitch * randf_range(0.92, 1.1)
		tak.play()

func _process(dt: float) -> void:
	if not is_instance_valid(car):
		close()
		return
	t += dt
	if step == 3:
		prog = maxf(0.0, prog - dt * (0.16 + 0.22 * prog))
		lock.disabled = prog < 0.4
	_pose()
	title.position = Vector2(0, size.y - 300)
	title.size.x = size.x
	hint.position = Vector2(0, size.y - 236)
	hint.size.x = size.x
	lock.position = Vector2(size.x / 2 + 420, size.y - 190)
	queue_redraw()

## Zincir adım adım tekere yerleşir: önce üstüne serilir, sonra oturur, sonunda gerilir.
func _pose() -> void:
	var w: Node3D = car.wheels[wheel]
	if n == null:
		n = w.get_node_or_null("zincir")
		if n == null:
			n = MeshInstance3D.new()
			n.name = "zincir"
			n.mesh = mesh()
			w.add_child(n)
	var k: float = [0.0, 0.45, 0.45, 0.82][step] + [0.45, 0.0, 0.37, 0.18][step] * prog if putting else 1.0 - 0.3 * prog
	n.visible = k > 0.02
	var up := w.global_basis.inverse() * Vector3.UP
	n.position = up.normalized() * (1.0 - k) * 0.55
	n.scale = Vector3.ONE * (1.0 + 0.12 * (1.0 - k)) * Vector3(1, 1, 1.0 + 0.3 * (1.0 - k))

func _draw() -> void:
	var a := Vector2(size.x / 2 - 360, size.y - 170)
	var b := Vector2(720, 40)
	draw_style_box(m.style(Color(m.INK, 0.75), 20, 0), Rect2(a - Vector2(8, 8), b + Vector2(16, 16)))
	if step == 1:
		var z := _zone()
		draw_style_box(m.style(Color("3f8f5c"), 10, 0), Rect2(a + Vector2(z.x * b.x, 0), Vector2((z.y - z.x) * b.x, b.y)))
		draw_rect(Rect2(a + Vector2(_needle() * b.x - 5, -14), Vector2(10, b.y + 28)), Color("f5b81c"))
		for i in 3:
			draw_circle(Vector2(size.x / 2 - 40 + i * 40, a.y - 170), 12, Color("6fbf73") if i < roundi(prog * 3) else Color(1, 1, 1, 0.35))
		return
	if prog > 0.02:
		draw_style_box(m.style(Color("6fbf73") if step < 3 or prog > 0.8 or not putting else Color("f5b81c"), 16, 0), Rect2(a, Vector2(b.x * minf(prog, 1.0), b.y)))
	if step == 3 and putting:
		draw_rect(Rect2(a + Vector2(b.x * 0.8 - 3, -10), Vector2(6, b.y + 20)), Color.WHITE)

func _needle() -> float:
	return 0.5 + 0.5 * sin(t * 2.6)

func _zone() -> Vector2:
	var k := roundi(prog * 3)
	var mid: float = [0.66, 0.3, 0.82][mini(k, 2)]
	return Vector2(mid - 0.085 + k * 0.012, mid + 0.085 - k * 0.012)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		from = e.position if e.pressed else Vector2.INF
		if e.pressed:
			tap()
	elif e is InputEventMouseMotion and from != Vector2.INF:
		var d: Vector2 = e.position - from
		if step == 0 and d.y > 150:
			from = Vector2.INF # her serişte parmak yeniden kalkar
			stroke(0)
		elif step == 2 and absf(d.x) > 130 and signi(int(d.x)) != way:
			from = e.position
			stroke(signi(int(d.x)))

func tap() -> void:
	if step == 1:
		var z := _zone()
		if _needle() > z.x and _needle() < z.y:
			_hit(1.1)
			prog += 1.0 / 3.0
			if prog > 0.99:
				_next()
		else:
			_hit(0.7)
			prog = maxf(0.0, prog - 1.0 / 3.0)
			hint.text = "Kanca kaydı, bir daha dene"
	elif step == 3:
		_hit(1.0 + prog * 0.4)
		prog += 0.085
		if prog >= 1.0:
			_lock()

func stroke(dir: int) -> void:
	way = dir
	_hit(0.85)
	prog += 0.25 if step == 0 else 1.0 / 7.0
	if prog > 0.98:
		_next()

func _next() -> void:
	step += 1
	_say()

func _lock() -> void:
	var tight := clampf(prog, 0.0, 1.0)
	if putting:
		put(c, wheel, tight)
		var left := driven(c).filter(func(i): return not c.gergi.has(str(i)))
		var said := "Tam gerildi, sağlam oturdu." if tight >= 0.8 else "Gevşek kaldı! Yolda kopabilir. İstersen söküp yeniden tak."
		m.toast(said + (" Şimdi %s teker." % side_name(c, left[0]) if not left.is_empty() else " Zincir hazır, 50'yi geçme."), 4)
		m.play("good" if tight >= 0.8 else "bad")
	else:
		take(c, wheel)
		m.toast("Zincir söküldü." + (" Öbür teker kaldı." if not c.get("gergi", {}).is_empty() else " Bagaja koydun."), 3)
		m.play("good")
	close()

func close() -> void:
	if is_instance_valid(car):
		if is_instance_valid(n):
			n.free() # el işi yarım kaldıysa iz kalmasın; takılıysa aşağıda yeniden konur
		show_on(car, c)
	queue_free()
	if m.screen == "zincir":
		m.go("walk")
