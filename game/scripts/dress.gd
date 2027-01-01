class_name Dress
extends RefCounted
## Oyuncunun kıyafeti: kumaş rengi, desen, sırt yazısı, şapka ve gözlük.

const PLAIN := {"ust": "Orijinal", "ust2": "Beyaz", "desen": "duz", "alt": "Orijinal", "ayak": "Orijinal", "bas": "yok", "bas_renk": "Siyah", "goz": "yok", "sirt": false, "esarp": "Orijinal"}
static var _print := {} # yazı -> doku
static var _skull := {}
## Oyuncu kim olabilir: "" erkek, "kadin", "ortulu" (başörtülü). Kıyafet dokularının yerleşimi ve karanlığı farklıdır.
## ton: dokunun kendi açıklığı [üst, alt, ayakkabı]; sirt: sırt yazısının yeri [sağ, alt, en, boy]; kol: desende kol sayılan kenar.
const WHO := {"": {"model": "oyuncu", "ton": Vector3(0.0225, 0.0195, 0.016), "sirt": Vector4(0.595, 0.275, 0.19, 0.095), "kol": 0.31, "bel": 0.765, "serit": Vector2(0.545, 0.2), "kolserit": 0.56},
	"kadin": {"model": "kadin", "ton": Vector3(0.017, 0.076, 0.0107), "sirt": Vector4(0.60, 0.39, 0.20, 0.10), "kol": 0.345, "bel": 2.0, "serit": Vector2(0.60, 0.30), "kolserit": 0.39},
	"ortulu": {"model": "ortulu", "ton": Vector3(0.101, 0.064, 0.01), "sirt": Vector4(0.595, 0.245, 0.19, 0.095), "kol": 0.32, "bel": 2.0, "serit": Vector2(0.70, 0.20), "kolserit": 0.50}}

## Oyuncunun kendisi, üstündekilerle. prayer: camide kadın başörtülüdür, şapka çıkar.
static func me(prayer := false) -> Human:
	var kim: String = Game.s.me.get("kim", "")
	var on := now()
	if prayer and kim == "kadin":
		kim = "ortulu"
		on = {} # camide kendi sade elbisesi
	return wear(Human.new().build(WHO[kim].model), PLAIN if on.is_empty() else on, prayer)

## Başörtüsünün rengi: komşu kadınlar ve oyuncu.
static func scarf(h: Human, c: Color) -> void:
	for x: MeshInstance3D in h.sk.find_children("*", "MeshInstance3D", true, false):
		for i in x.mesh.get_surface_count():
			var src: BaseMaterial3D = x.mesh.surface_get_material(i)
			if src and src.resource_name == "bas":
				var head := Human._deri(src, h.who, true).duplicate()
				head.set_shader_parameter("esarp", preload("res://models/insan/ortulu_esarp.png"))
				head.set_shader_parameter("boya", c)
				x.set_surface_override_material(i, head)
			elif src and src.resource_name.begins_with("sac") and c.a > 0.0:
				# Şalın püskülü de aynı renktedir.
				var fringe: BaseMaterial3D = src.duplicate()
				fringe.albedo_color = Color(c, 1.0).lightened(0.12)
				x.set_surface_override_material(i, fringe)

static func plan(h: Human) -> Dictionary:
	return WHO[h.who if h.who != "oyuncu" else ""]

static func now() -> Dictionary:
	return Game.s.me.on

## h oyuncunun insanı olmalı. bare: camide şapka takke ile değişir.
static func wear(h: Human, q := {}, bare := false) -> Human:
	if q.is_empty():
		q = now()
	q = PLAIN.merged(q, true)
	var w := plan(h)
	if h.who == "ortulu":
		bare = true
	for x: MeshInstance3D in h.sk.find_children("*", "MeshInstance3D", true, false):
		if x.skin == null:
			continue
		for i in x.mesh.get_surface_count():
			var src: BaseMaterial3D = x.mesh.surface_get_material(i)
			if src.resource_name != "govde":
				continue
			var mt := ShaderMaterial.new()
			mt.shader = preload("res://scripts/kiyafet.gdshader")
			mt.set_shader_parameter("tex", src.albedo_texture)
			mt.set_shader_parameter("nrm", src.normal_texture)
			mt.set_shader_parameter("mask", load("res://models/insan/%s_maske.png" % h.who))
			for k in ["ton", "sirt", "kol", "bel", "serit", "kolserit"]:
				mt.set_shader_parameter(k, w[k])
			mt.set_shader_parameter("etek", float(h.who == "ortulu"))
			mt.set_shader_parameter("on", Vector3(float(q.ust != "Orijinal" or q.desen != "duz"), float(q.alt != "Orijinal"), float(q.ayak != "Orijinal")))
			for k in [["top", "ust"], ["top2", "ust2"], ["legs", "alt"], ["shoes", "ayak"]]:
				mt.set_shader_parameter(k[0], tone(q[k[1]]) if k[0] != "top" or q.ust != "Orijinal" else Color("4a3326"))
			mt.set_shader_parameter("kind", Data.PATTERNS[q.desen].kind)
			x.set_surface_override_material(i, mt)
			if q.sirt:
				_back(mt, q.get("yazi", Game.place_name()), Color("16181a") if tone(q.ust).get_luminance() > 0.35 and q.ust != "Orijinal" else Color("f6f1e4"))
	if h.who == "ortulu":
		scarf(h, Color(tone(q.esarp), 1.0 if q.esarp != "Orijinal" else 0.0))
	for n in h.get_meta("extras", []):
		if is_instance_valid(n):
			n.queue_free()
	var add := []
	if not bare and q.bas != "yok":
		add.append(_hat(h, q.bas, tone(q.bas_renk)))
	if q.goz != "yok":
		add.append(_glasses(h, q.goz))
	h.set_meta("extras", add)
	return h

static func tone(k: String) -> Color:
	return Color(Data.CLOTH.get(k, "7a6a58"))

static func _back(mt: ShaderMaterial, text: String, c: Color) -> void:
	printed(Game.caps(text), c, Vector2i(512, 256), 84 if text.length() < 12 else 70, func(t): mt.set_shader_parameter("print_", t), true)

## Yazı bir kere çizilir, sonra doku olarak durur. Hazır olunca done çağrılır.
static func printed(text: String, c: Color, size: Vector2i, fs: int, done: Callable, wrap := false) -> void:
	var key := "%s %s %s" % [text, c.to_html(), size]
	if not _print.has(key):
		var vp := SubViewport.new()
		vp.size = size
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var l := Label.new()
		l.text = text
		l.size = size
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if wrap:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", c)
		l.add_theme_font_override("font", preload("res://fonts/Baloo2.ttf"))
		l.add_theme_font_size_override("font_size", fs)
		l.add_theme_constant_override("line_spacing", -34)
		l.add_theme_color_override("font_color", c)
		vp.add_child(l)
		Game.add_child(vp)
		if not wrap:
			# Uzun harfli yazı tipinde satır kutudan yüksektir; ortaya alınır.
			l.size.y = l.get_minimum_size().y
			l.position.y = (size.y - l.size.y) / 2.0
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image()
		vp.queue_free()
		if im == null or im.is_empty():
			return
		im.generate_mipmaps()
		if _print.size() > 12:
			_print.clear()
		_print[key] = ImageTexture.create_from_image(im)
	if done.is_valid():
		done.call(_print[key])

static func _on_head(h: Human) -> Node3D:
	var at := BoneAttachment3D.new()
	at.bone_name = "Bip01 Head"
	h.sk.add_child(at)
	var n := Node3D.new()
	n.transform = h.sk.get_bone_global_rest(h.head).affine_inverse()
	at.add_child(n)
	at.set_meta("in", n)
	return at

## Kesit çevrilerek yapılan kabuk: prof [(yarıçap oranı, yükseklik)], elips tabanlı.
static func _lathe(p: Node3D, prof: Array, rx: float, rz: float, c: Vector3, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 28
	for i in prof.size():
		for k in N + 1:
			var a := k * TAU / N
			st.set_uv(Vector2(float(k) / N, float(i) / prof.size()))
			st.add_vertex(c + Vector3(sin(a) * rx * prof[i][0], prof[i][1], cos(a) * rz * prof[i][0]))
	for i in prof.size() - 1:
		for k in N:
			var a := i * (N + 1) + k
			var b := a + N + 1
			for v in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(v)
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = m
	p.add_child(n)
	return n

static func _cloth(c: Color, rough := 0.95) -> StandardMaterial3D:
	var m := Car.mat(c, rough).duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## Siper: önde kavisli dil. dir 1 öne, -1 arkaya bakar.
static func _brim(p: Node3D, c: Vector3, rx: float, rz: float, long: float, dir: float, m: Material, drop := 0.028) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 16
	for i in N + 1:
		var a := lerpf(-1.15, 1.15, float(i) / N)
		var out := long * pow(cos(a / 1.15 * PI / 2), 0.6)
		var e := Vector3(sin(a) * rx, 0, cos(a) * rz * dir)
		for q in [[0.0, 0.0], [0.5, 0.3], [1.0, 1.0]]:
			st.add_vertex(c + e + Vector3(sin(a) * out * 0.12 * q[0], -drop * q[1] - 0.012 * absf(sin(a)) * q[0], out * q[0] * dir))
	for i in N:
		for j in 2:
			var a := i * 3 + j
			for v in [a, a + 3, a + 1, a + 1, a + 3, a + 4]:
				st.add_index(v)
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = m
	p.add_child(n)

static func _hat(h: Human, k: String, c: Color) -> Node3D:
	if not _skull.has(h.who):
		_skull[h.who] = {"b": Cami._skull(h.sk, h.sk.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x.skin != null))}
	var b: AABB = _skull[h.who].b
	var at := _on_head(h)
	var p: Node3D = at.get_meta("in")
	var top := b.end.y
	var mid := Vector3(b.get_center().x, 0, b.get_center().z)
	var rx := b.size.x / 2 + 0.017
	var rz := b.size.z / 2 + 0.016
	var m := _cloth(c)
	var dark := _cloth(c.darkened(0.35))
	match k:
		"sapka", "ters":
			var d := 1.0 if k == "sapka" else -1.0
			_lathe(p, [[1.0, top - 0.075], [1.01, top - 0.05], [0.97, top - 0.02], [0.82, top + 0.008], [0.5, top + 0.025], [0.0, top + 0.031]], rx, rz, mid, m)
			_brim(p, mid + Vector3(0, top - 0.07, 0), rx, rz, 0.085, d, dark)
			Car.cyl(p, 0.008, 0.008, mid + Vector3(0, top + 0.033, 0), dark)
		"bere":
			_lathe(p, [[1.0, top - 0.085], [1.04, top - 0.08], [1.05, top - 0.045], [1.0, top - 0.043], [0.98, top - 0.015], [0.8, top + 0.018], [0.42, top + 0.034], [0.0, top + 0.038]], rx, rz, mid, m)
			_lathe(p, [[1.035, top - 0.088], [1.07, top - 0.08], [1.07, top - 0.048], [1.03, top - 0.042]], rx, rz, mid, dark)
		"kasket":
			_lathe(p, [[1.0, top - 0.068], [1.03, top - 0.045], [1.16, top - 0.022], [1.13, top - 0.002], [0.8, top + 0.02], [0.0, top + 0.026]], rx, rz, mid + Vector3(0, 0, 0.012), m)
			_brim(p, mid + Vector3(0, top - 0.05, 0.004), rx, rz, 0.05, 1.0, dark, 0.02)
		"fotr":
			_lathe(p, [[1.0, top - 0.066], [0.99, top - 0.02], [0.93, top + 0.035], [0.8, top + 0.052], [0.4, top + 0.04], [0.0, top + 0.03]], rx, rz, mid, m)
			_lathe(p, [[1.012, top - 0.06], [1.008, top - 0.028]], rx, rz, mid, _cloth(Color("17181a"), 0.5))
			_lathe(p, [[0.98, top - 0.062], [1.25, top - 0.068], [1.5, top - 0.058], [1.56, top - 0.05]], rx, rz, mid, m)
	return at

static func _glasses(h: Human, k: String) -> Node3D:
	var at := _on_head(h)
	var p: Node3D = at.get_meta("in")
	var eye: Vector3 = h.sk.get_bone_global_rest(h.lids[0]).origin
	var y := eye.y - 0.006
	var z := eye.z + 0.026
	var x := absf(eye.x)
	var frame := Car.mat({"gunes": Color("101113"), "damla": Color("c9a35a"), "numara": Color("22262a"), "altin": Color("e0b04a")}[k], 0.3, 0.0 if k in ["gunes", "numara"] else 0.8)
	var lens := StandardMaterial3D.new()
	lens.albedo_color = {"gunes": Color("08090a", 0.95), "damla": Color("2a1c08", 0.86), "numara": Color(0.8, 0.9, 1.0, 0.13), "altin": Color("14202a", 0.9)}[k]
	lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lens.roughness = 0.08
	lens.metallic_specular = 0.9
	var w := 0.0265
	var tall := 0.0195 if k != "damla" else 0.0235
	for s in [-1.0, 1.0]:
		var c := Vector3(s * (x + 0.001), y - (0.004 if k == "damla" else 0.0), z)
		var g := Car.cyl(p, 1.0, 1.0, c, lens, -1.0, 20)
		# Mercek hafif yana döner, yüzün kavisine uyar.
		g.basis = Basis(Vector3.UP, s * 0.16) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(w, 0.002, tall))
		var ring := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.93
		t.outer_radius = 1.07 if k != "gunes" else 1.14
		t.rings = 24
		t.ring_segments = 6
		ring.mesh = t
		ring.material_override = frame
		ring.basis = Basis(Vector3.UP, s * 0.16) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(w, 0.03, tall))
		ring.position = c
		p.add_child(ring)
		Car.box(p, Vector3(0.003, 0.004, 0.1), Vector3(s * (x + w + 0.0105), y + 0.004, z - 0.056), frame).rotation.y = s * 0.05
	Car.box(p, Vector3(maxf(0.006, (x - w) * 2 + 0.004), 0.003, 0.003), Vector3(0, y + 0.004, z + 0.003), frame)
	return at
