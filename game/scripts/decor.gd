class_name Decor
extends RefCounted
## Garajın içi ve dış yüzü. Basamak 0: eski, loş, dar dükkân. Basamak 5: parlak zeminli, neonlu büyük garaj.

## Sağ duvarın yeri ve tavan yüksekliği (tools/make_garaj.py ile aynı).
const WIDE := [2.0, 2.0, 5.2, 6.8, 9.8, 12.0]
const HIGH := [3.9, 3.9, 4.4, 4.6, 4.8, 5.0]
const LEFT := -12.0
const FRONT := 7.2
const DOOR := -0.2 # insan kapısı

static func _flat(c: Color, rough := 1.0) -> StandardMaterial3D:
	return Car.mat(c, rough)

## Fotoğraf kaplama; kutunun her yüzüne kendi ölçüsünde yayılır. m: resmin eni kaç metre.
static func clad(id: String, tint: Color, m := 2.0, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var k := StandardMaterial3D.new()
	k.albedo_texture = load("res://models/garaj/kap_%s.jpg" % id)
	k.albedo_color = tint
	k.uv1_triplanar = true
	k.uv1_scale = Vector3.ONE / m
	k.roughness = rough
	k.metallic = metal
	return k

static func glow(c: Color) -> StandardMaterial3D:
	var m := Car.mat(c, 1.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

## Ortası koyu, kenarı silik leke: yağ, rutubet. add: ışık hâlesi.
static func spot(w: Node3D, size: Vector2, pos: Vector3, rot: Vector3, c: Color, add := false) -> MeshInstance3D:
	var g := Gradient.new()
	g.colors = [c, Color(c, 0)]
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	q.mesh.size = size
	q.material_override = m
	q.position = pos
	q.rotation = rot
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(q)
	return q

static func poster(w: World, pos: Vector3, ry: float, size: Vector2, cell: int) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(World.SKIN + "levha.jpg")
	m.uv1_scale = Vector3(0.5, 0.0625, 1)
	m.uv1_offset = Vector3((cell % 2) * 0.5, (cell / 2) * 0.0625, 0)
	m.roughness = 0.6
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	q.mesh.size = size
	q.material_override = m
	q.position = pos
	q.rotation.y = ry
	w.add_child(q)
	Car.box(q, Vector3(size.x + 0.08, size.y + 0.08, 0.02), Vector3(0, 0, -0.015), _flat(Color("1b1f22"), 0.5))

static func neon(p: Node3D, t: String, pos: Vector3, px: float, c: Color, halo: Vector2) -> void:
	spot(p, halo, pos - Vector3(0, 0, 0.05), Vector3.ZERO, Color(c, 0.55), true)
	for q in [[c, 16, 0.0], [c.lerp(Color.WHITE, 0.75), 0, 0.02]]:
		var l := Label3D.new()
		l.text = t
		l.font = preload("res://fonts/Baloo2.ttf")
		l.font_size = 96
		l.pixel_size = px
		l.outline_size = q[1]
		l.outline_modulate = Color(c, 0.9)
		l.modulate = q[0]
		l.position = pos + Vector3(0, 0, q[2])
		p.add_child(l)

## Garajın içi: duvarlar, eşya ve ışık salonla gelir; burada yalnız oyuna göre değişenler konur.
static func room(w: World, p: int) -> void:
	w.lo = Vector3(LEFT, 0, -7.2 if p < 2 else -11.6)
	w.hi = Vector3(WIDE[p], HIGH[p], FRONT)
	w.photo = "salon_%d" % p
	w.glow = 1.0
	w.salon = Salon.new().setup(p)
	w.add_child(w.salon)
	w.solid = SalonData.SOLID[p].duplicate()
	# Lambalar yalnız arabaya ve insana vurur; duvarların ışığı pişmiştir.
	var c: Color = Salon.LAMP[p][0]
	for x: float in [-9.6, -4.0, 1.6] + ([7.4] if p > 3 else []):
		if x < w.hi.x:
			w._lamp(Vector3(x, w.hi.y - 1.1, -1.0 if x != -4.0 else 1.2), 9.5, Salon.LAMP[p][1], c)
	for i in 7:
		w.bays.append(Vector3((i - 3) * 3.15, 0, -3.6))
	w.board = w._text(w, "", Vector3(LEFT + 0.06, 2.1, 2.34), 0.002, Color("f7f3e6"))
	w.board.rotation.y = PI / 2
	w.board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Satın alınan aletler tezgâhın üstünde ve yanında durur.
	var j := 0
	for id in Data.ITEMS:
		if Game.has(id):
			var it := Node3D.new()
			w.add_child(it)
			Shop.item(it, id)
			it.position = Vector3(w.hi.x - 0.45, 0.94, 1.45 + (j % 4) * 0.6) if j < 4 else Vector3(w.hi.x - 0.9, 0, -0.2 - (j - 4) * 0.8)
			it.rotation.y = -PI / 2
			j += 1
	# Lunaparkta kazanılan ayılar duvardaki rafta oturur.
	if int(Lunapark.data().ayi) > 0:
		Car.box(w, Vector3(0.34, 0.035, 1.55), Vector3(w.hi.x - 0.19, 1.5, 4.8), clad("ahsap", Color("d8b184"), 1.2))
		for z in [4.25, 5.35]:
			Car.box(w, Vector3(0.28, 0.04, 0.03), Vector3(w.hi.x - 0.16, 1.465, z), _flat(Color("2b2f31"), 0.5))
	for i in mini(int(Lunapark.data().ayi), 3):
		var bear := MeshInstance3D.new()
		bear.mesh = Lunapark.meshes().ayi
		for k in bear.mesh.get_surface_count():
			var m := _flat(Color(["ffffff", "fff0d8", "ffc8d8"][i]) * 1.6, 0.95)
			m.vertex_color_use_as_albedo = true
			bear.set_surface_override_material(k, m)
		w.add_child(bear)
		bear.position = Vector3(w.hi.x - 0.2, 1.52, 4.8 + [0.0, -0.5, 0.5][i])
		bear.rotation.y = -PI / 2 + [0.1, -0.15, 0.25][i]
	if p >= 3:
		poster(w, Vector3(-2.0, 2.7, w.lo.z + 0.03), 0, Vector2(1.5, 0.9), 2)
		poster(w, Vector3(LEFT + 0.03, 2.3, 5.3), PI / 2, Vector2(1.5, 0.9), 4)
	if p == 5:
		neon(w, title(), Vector3(1.6, 3.9, w.lo.z + 0.12), 0.0105 * fit(), Color("ff3b30") if Game.s.sign.yazi in ["stok", "siyah"] else Color(String(Data.SIGN_INKS[Game.s.sign.yazi].hex)), Vector2(8, 2.6))

## Tabelada yazan ad ve uzun adlar için küçültme payı.
static func title() -> String:
	return Game.caps(Game.place_name())

static func fit() -> float:
	var wide := preload("res://fonts/Baloo2.ttf").get_string_size(title(), HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	return minf(1.0, 640.0 / maxf(wide, 1.0))

## Kapının yanındaki AÇIK/KAPALI levhası.
static func _door_state(w: World, n: Node3D, p: int) -> void:
	var on := not Game.shut()
	var c := Color("1f9d55") if on else Color("c8372d")
	Car.box(n, Vector3(1.24, 0.46, 0.05), Vector3(4.8, 2.72, 0.13), _flat(Color("f4f1ea"), 0.5))
	Car.box(n, Vector3(1.16, 0.38, 0.03), Vector3(4.8, 2.72, 0.155), glow(c))
	w._text(n, "AÇIK" if on else "KAPALI", Vector3(4.8, 2.72, 0.18), 0.0032, Color.WHITE)

# --- Dış yüz ---
## n: dükkânın ön duvarının ortası. Kepenkler -6..-2 ve -1..3, kapı 4.2..5.4 arasındadır; tabelanın yeri 3.75..4.75.
static func front(w: World, n: Node3D, p: int, look := {}) -> void:
	if look.is_empty():
		look = Game.s.sign
	_door_state(w, n, p)
	var board := func(c: Color) -> Color: return Color(String(Data.SIGN_COLORS[look.zemin].hex)) if look.zemin != "stok" else c
	var ink := func(c: Color) -> Color: return Color(String(Data.SIGN_INKS[look.yazi].hex)) if look.yazi != "stok" else c
	# Yazı: düz boya ya da ışıklı tüp.
	var write := func(at: Node3D, t: String, pos: Vector3, px: float, c: Color, halo: Vector2):
		if look.neon:
			neon(at, t, pos + Vector3(0, 0, 0.03), px, c, halo)
		else:
			w._text(at, t, pos, px, c)
	if look.slogan != "" and p <= 3:
		Car.box(n, Vector3(6.4, 0.38, 0.05), Vector3(0, [3.5, 3.5, 3.52, 3.58][p], 0.42), _flat(board.call(Color("12343b")), 0.5))
		w._text(n, look.slogan, Vector3(0, [3.5, 3.5, 3.52, 3.58][p], 0.46), 0.0036, ink.call(Color("f5e9c9")))
	var piers := [[-7.0, -6.05], [-1.95, -1.05], [3.05, 4.15], [5.45, 7.0]]
	if p <= 1:
		# Elle yazılmış eski tahta tabela.
		var s := Node3D.new()
		s.position = Vector3(-0.1, 4.26, 0.3)
		s.rotation.z = 0.03 if p == 0 else 0.0
		n.add_child(s)
		for i in 4 if look.zemin != "stok" else 0:
			Car.box(s, Vector3(9.3 - (i % 2) * 0.12 * (1 - p), 0.27, 0.05), Vector3((i % 2) * 0.05, -0.42 + i * 0.28, 0), _flat([Color("5f4a34"), Color("6b543b"), Color("57432f"), Color("66503a")][i].lightened(0.12 * p) if look.zemin == "stok" else board.call(Color.WHITE).darkened([0.1, 0.0, 0.16, 0.05][i])))
		write.call(s, Game.place_name() if p == 0 else title(), Vector3(0, 0, 0.05), 0.0095 * fit(), ink.call(Color("d9cbaa") if p == 0 else Color("fff0c9")), Vector2(9, 1.7))
		return
	if p == 2:
		Car.box(n, Vector3(9.2, 1.0, 0.06), Vector3(0, 4.25, 0.24), _flat(board.call(Color("12343b")), 0.4))
		write.call(n, title(), Vector3(0, 4.25, 0.28), 0.0088 * fit(), ink.call(Color("f5b81c")), Vector2(9, 1.7))
		for x in [-5.0, 0.0, 5.0]:
			Car.cyl(n, 0.12, 0.14, Vector3(x, 4.95, 0.42), _flat(Color("22262a")), 0.05)
			Car.box(n, Vector3(0.04, 0.04, 0.4), Vector3(x, 5.03, 0.22), _flat(Color("22262a")))
		return
	var skin := clad(["siva", "beton", "sac"][p - 3], [Color("fff6e4"), Color("8d969c"), Color("3a4148")][p - 3], [2.4, 3.0, 2.0][p - 3], [0.85, 0.6, 0.35][p - 3], [0.0, 0.0, 0.5][p - 3])
	for q in piers:
		Car.box(n, Vector3(q[1] - q[0], 3.45, 0.08), Vector3((q[0] + q[1]) / 2, 1.73, 0.04), skin)
	Car.box(n, Vector3(1.3, 1.1, 0.08), Vector3(4.8, 2.9, 0.04), skin)
	var top: float = [5.1, 6.1, 6.7][p - 3]
	Car.box(n, Vector3(14, top - 3.42, 0.3), Vector3(0, (top + 3.42) / 2, 0.12), skin)
	if p == 3:
		Car.box(n, Vector3(14, 0.14, 0.34), Vector3(0, 3.5, 0.13), _flat(Color("d2402c"), 0.5))
		Car.box(n, Vector3(9.2, 1.0, 0.14), Vector3(0, 4.3, 0.32), glow(board.call(Color("b9291f"))))
		write.call(n, title(), Vector3(0, 4.3, 0.41), 0.0092 * fit(), ink.call(Color.WHITE), Vector2(9, 1.7))
	elif p == 4:
		Car.box(n, Vector3(14, 0.07, 0.34), Vector3(0, 3.5, 0.13), glow(Color("ffe2a8")))
		if look.zemin != "stok":
			Car.box(n, Vector3(13.2, 2.1, 0.06), Vector3(0, 4.85, 0.28), _flat(board.call(Color.WHITE), 0.4))
		write.call(n, title(), Vector3(0, 5.1, 0.33), 0.0135 * fit(), ink.call(Color("ffffff")), Vector2(12, 3.0))
		w._text(n, "ALIM  SATIM  TAMİR  MODİFİYE" if look.slogan == "" else look.slogan, Vector3(0, 4.05, 0.33), 0.0036, ink.call(Color("f5b81c")))
	else:
		for y in [3.5, top - 0.1]:
			Car.box(n, Vector3(14, 0.08, 0.36), Vector3(0, y, 0.13), glow(Color("35c9ff")))
		for x in [-6.96, 6.96]:
			Car.box(n, Vector3(0.08, top, 0.36), Vector3(x, top / 2, 0.13), glow(Color("35c9ff")))
		if look.zemin != "stok":
			Car.box(n, Vector3(13.4, 2.7, 0.06), Vector3(0, 5.1, 0.28), _flat(board.call(Color.WHITE), 0.35))
		neon(n, title(), Vector3(0, 5.45, 0.36), 0.0145 * fit(), ink.call(Color("ff3b30")), Vector2(13, 3.4))
		for x in [-4.0, 1.0, 4.8]:
			spot(n, Vector2(3.4, 2.6), Vector3(x, 2.5, 0.1), Vector3.ZERO, Color(1.0, 0.85, 0.6, 0.4), true)
		w._text(n, "BÜYÜK GARAJ" if look.slogan == "" else look.slogan, Vector3(0, 4.15, 0.34), 0.0052, ink.call(Color("ffd45a")))
