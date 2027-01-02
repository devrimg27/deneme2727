class_name Dress
extends RefCounted
## Oyuncunun kıyafeti: kumaş rengi, desen, sırt yazısı, şapka ve gözlük.

const PLAIN := {"ust": "Orijinal", "ust2": "Beyaz", "desen": "duz", "alt": "Orijinal", "ayak": "Orijinal", "bas": "yok", "bas_renk": "Siyah", "goz": "yok", "sirt": false, "esarp": "Orijinal", "kalip": "", "kalip_alt": "", "alt_desen": "duz", "alt2": "Beyaz", "esarp_tip": "sal", "esarp_desen": "duz", "pelerin": "yok"}
## Tek parça giysiler: eteği üstüyle aynı kumaştan. Rengi seçilmediyse bu renk.
const SUITS := {"elbise": "Turkuaz", "pardosu": "Bej", "ferace": "Siyah"}
## Ayrı giysiler (tools/make_kiyafet.py): kumaşın kendi açıklığı [üst, alt, ayakkabı], malzeme başına.
const TONS := {"tisort": {"govde": Vector3(0.205, 0.261, 0.037)}, "vyaka": {"govde": Vector3(0.260, 0.382, 0.049)}, "askili": {"govde": Vector3(0.170, 0.008, 0.032)}, "ceket": {"govde": Vector3(0.015, 0.045, 0.004)}, "kazak": {"govde": Vector3(0.462, 0.024, 0.005)}, "kapson": {"govde": Vector3(0.010, 0.012, 0.141)}, "hirka": {"govde": Vector3(0.071, 0.004, 0.056)}, "gomlek": {"govde": Vector3(0.097, 0.003, 0.005)}, "bermuda": {"govde": Vector3(0.010, 0.012, 0.141)}, "kot": {"govde": Vector3(0.205, 0.261, 0.037)}, "cizme": {"govde": Vector3(0.015, 0.045, 0.004)}, "kumas": {"govde": Vector3(0.170, 0.008, 0.032)}, "etek": {"govde": Vector3(0.462, 0.024, 0.005)}, "sort": {"govde": Vector3(0.021, 0.003, 0.006)}, "mini": {"govde": Vector3(0.021, 0.003, 0.006), "etek": Vector3(0.020, 0.063, 0.020)}, "uzun": {"govde": Vector3(0.462, 0.024, 0.005), "etek": Vector3(0.020, 0.059, 0.020)}, "elbise": {"govde": Vector3(0.021, 0.003, 0.006), "etek": Vector3(0.020, 0.059, 0.020)}, "salvar": {"govde": Vector3(0.170, 0.008, 0.032)}, "pardosu": {"govde": Vector3(0.097, 0.003, 0.005), "etek": Vector3(0.020, 0.059, 0.020)}, "ferace": {"govde": Vector3(0.462, 0.024, 0.005), "etek": Vector3(0.020, 0.059, 0.020)}}
const CUT := {"sirt": Vector4(0.60, 0.215, 0.20, 0.10), "kol": 0.33, "bel": 2.0, "serit": Vector2(0.64, 0.14), "kolserit": 0.5}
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
	if Aile.dressed() and not prayer:
		return Human.new().build(Yuva.mine())
	var on := now()
	if prayer and kim == "kadin":
		kim = "ortulu"
		on = {} # camide kendi sade elbisesi
	if prayer and not on.is_empty():
		on = on.merged({"kalip": "", "kalip_alt": "", "esarp_tip": "sal"}, true)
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
	if not WHO.has(h.who if h.who != "oyuncu" else ""):
		return h # damatlık, gelinlik
	if q.is_empty():
		q = now()
	q = PLAIN.merged(q, true)
	var w := plan(h)
	if h.who == "ortulu":
		bare = true
	var cuts := cut_of(h.who, q)
	var tie: String = q.esarp_tip if h.who == "ortulu" and q.esarp_tip != "sal" else ""
	swap(h, cuts, tie, q)
	for x: MeshInstance3D in h.sk.find_children("*", "MeshInstance3D", true, false):
		if x.skin == null or x.has_meta("giysi") or not cuts.is_empty():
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
	if h.who == "ortulu" and tie == "":
		scarf(h, Color(tone(q.esarp), 1.0 if q.esarp != "Orijinal" else 0.0))
	for n in h.get_meta("extras", []):
		if is_instance_valid(n):
			n.queue_free()
	var add := []
	SacTel.under(h, not bare and q.bas != "yok")
	if not bare and q.bas != "yok":
		add.append(_hat(h, q.bas, tone(q.bas_renk)))
	if q.pelerin != "yok":
		add.append(_cape(h, tone(Data.CAPES[q.pelerin].renk)))
	if q.goz != "yok":
		add.append(_glasses(h, q.goz))
	h.set_meta("extras", add)
	return h

static var _gone: ShaderMaterial
## Çizilmeyen yüzey.
static func gone() -> ShaderMaterial:
	if _gone == null:
		_gone = ShaderMaterial.new()
		_gone.shader = Shader.new()
		_gone.shader.code = "shader_type spatial;\nvoid vertex() { VERTEX = vec3(0.0); }\nvoid fragment() { discard; }"
	return _gone
static var _flat := {}

static func _solid(c: Color) -> ImageTexture:
	if not _flat.has(c):
		var im := Image.create(4, 4, false, Image.FORMAT_RGB8)
		im.fill(c)
		_flat[c] = ImageTexture.create_from_image(im)
	return _flat[c]

## Gövdenin ya da başın yerine başka giysi takar; boş ad kendi giysisine döner.
static func cut_of(who: String, q: Dictionary) -> Array:
	var set_: Dictionary = Data.OUTFITS.get(who, {})
	if set_.is_empty():
		return []
	var a: String = q.kalip if set_.ust.has(q.kalip) else ""
	var b: String = q.kalip_alt if set_.alt.has(q.kalip_alt) else ""
	if who == "ortulu" and a == "" and q.esarp_tip == "sal": # uzun tunik tek parçadır, yakasını şal kapatır
		return []
	if b in SUITS:
		return ["vyaka" if b == "elbise" else "gomlek", b]
	if a == "" and b == "":
		return [] if who == "kadin" else ["hirka", "kumas"]
	return [a if a != "" else "ceket" if who == "kadin" else "hirka", b if b != "" else "cizme" if who == "kadin" else "kumas"]

static func swap(h: Human, cuts: Array, tie := "", q := PLAIN) -> void:
	var suit := q.duplicate()
	for k in cuts:
		if k in SUITS:
			if q.ust == "Orijinal":
				suit.ust = SUITS[k]
			suit.merge({"alt": suit.ust, "alt2": q.ust2, "alt_desen": q.desen}, true)
	if tie == "" and h.who != "kadin":
		suit["ince"] = 0.022
	gone()
	for x: MeshInstance3D in h.sk.find_children("*", "MeshInstance3D", true, false):
		if x.has_meta("giysi"):
			if x.get_meta("giysi") in cuts + [tie]:
				continue
			x.get_parent().remove_child(x)
			x.queue_free()
		elif x.skin != null:
			for i in x.mesh.get_surface_count():
				var nm: String = x.mesh.surface_get_material(i).resource_name
				var off := not cuts.is_empty() if nm == "govde" else tie != ""
				if off and x.get_surface_override_material(i) != _gone:
					x.set_meta("once%d" % i, x.get_surface_override_material(i))
					x.set_surface_override_material(i, _gone)
				elif not off and x.get_surface_override_material(i) == _gone:
					x.set_surface_override_material(i, x.get_meta("once%d" % i))
	for id in cuts + [tie]:
		if id == "":
			continue
		var g: MeshInstance3D = null
		for x: MeshInstance3D in h.sk.find_children("*", "MeshInstance3D", true, false):
			if x.get_meta("giysi", "") == id:
				g = x
		if g == null:
			var n: Node = Kit.scene("res://models/insan/giysi_%s.glb" % id).instantiate()
			g = n.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x.skin != null)[0]
			g.owner = null
			g.get_parent().remove_child(g)
			n.free()
			g.set_meta("giysi", id)
			h.sk.add_child(g)
			g.transform = Transform3D.IDENTITY
			g.skeleton = NodePath("..")
			g.custom_aabb = AABB(Vector3(-0.9, -0.2, -0.9), Vector3(1.8, 2.3, 1.8))
		for i in g.mesh.get_surface_count():
			g.set_surface_override_material(i, _sew(g.mesh.surface_get_material(i), id, suit))

static func _sew(src: BaseMaterial3D, id: String, q: Dictionary) -> Material:
	var nm := src.resource_name
	if nm == "bas": # baş hep oyuncunun kendi başıdır
		var own: Node = Kit.scene("res://models/insan/kadin.glb").instantiate()
		var out: Material
		for x: MeshInstance3D in own.find_children("*", "MeshInstance3D", true, false):
			for i in x.mesh.get_surface_count():
				if x.mesh.surface_get_material(i).resource_name == "bas":
					out = Human._deri(x.mesh.surface_get_material(i), "kadin", true)
		own.free()
		return out
	var mt := ShaderMaterial.new()
	mt.shader = preload("res://scripts/kiyafet.gdshader")
	mt.set_shader_parameter("tex", src.albedo_texture)
	mt.set_shader_parameter("nrm", src.normal_texture)
	if nm == "esarp":
		mt.set_shader_parameter("mask", _solid(Color.RED))
		mt.set_shader_parameter("ton", Vector3(0.84, 0.02, 0.02))
		mt.set_shader_parameter("kol", -1.0)
		mt.set_shader_parameter("sirt", Vector4(0, -9, 1, 1))
		mt.set_shader_parameter("on", Vector3(1, 0, 0))
		mt.set_shader_parameter("top", Color("e9e1d2") if q.esarp == "Orijinal" else tone(q.esarp))
		mt.set_shader_parameter("top2", tone(q.ust2))
		mt.set_shader_parameter("kind", Data.PATTERNS[q.esarp_desen].kind)
		return mt
	for k in CUT:
		mt.set_shader_parameter(k, CUT[k])
	mt.set_shader_parameter("mask", _solid(Color.GREEN) if nm == "etek" else load("res://models/insan/giysi_%s_maske%s.png" % [id, nm.trim_prefix("govde")]))
	mt.set_shader_parameter("ton", TONS[id][nm])
	mt.set_shader_parameter("on", Vector3(float(q.ust != "Orijinal" or q.desen != "duz"), float(q.alt != "Orijinal" or q.alt_desen != "duz"), float(q.ayak != "Orijinal")))
	for k in [["top", "ust"], ["top2", "ust2"], ["legs", "alt"], ["shoes", "ayak"]]:
		mt.set_shader_parameter(k[0], tone(q[k[1]]))
	var low: bool = nm == "etek" or Data.OUTFITS.kadin.alt.has(id) or Data.OUTFITS.ortulu.alt.has(id) or id == "cizme"
	mt.set_shader_parameter("kind", 0 if low else Data.PATTERNS[q.desen].kind)
	mt.set_shader_parameter("kind_alt", Data.PATTERNS[q.alt_desen].kind if nm == "etek" or not id in SUITS else 0)
	mt.set_shader_parameter("legs2", tone(q.alt2))
	mt.set_shader_parameter("ince", q.get("ince", 0.0))
	mt.set_shader_parameter("sik", 0.4 if nm == "etek" else 1.0)
	if q.sirt and not low:
		_back(mt, q.get("yazi", Game.place_name()), Color("16181a") if tone(q.ust).get_luminance() > 0.35 and q.ust != "Orijinal" else Color("f6f1e4"))
	return mt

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
		_skull[h.who] = {"b": Cami._skull(h.sk, h.sk.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x.skin != null and x.name != &"SacTel"))}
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
		"hasir":
			var straw := _cloth(Color("d8b878"))
			_lathe(p, [[1.0, top - 0.066], [1.0, top - 0.02], [0.95, top + 0.03], [0.78, top + 0.052], [0.0, top + 0.058]], rx, rz, mid, straw)
			_lathe(p, [[1.014, top - 0.062], [1.012, top - 0.03]], rx, rz, mid, _cloth(c, 0.6))
			_lathe(p, [[0.98, top - 0.062], [1.5, top - 0.064], [2.05, top - 0.078], [2.12, top - 0.088]], rx, rz, mid, straw)
			_lathe(p, [[2.12, top - 0.089], [2.05, top - 0.082], [1.5, top - 0.068], [0.98, top - 0.066]], rx, rz, mid, _cloth(Color("b8955a")))
		"cadi":
			_lathe(p, [[1.0, top - 0.066], [0.98, top - 0.02], [0.72, top + 0.07], [0.50, top + 0.15], [0.33, top + 0.21], [0.16, top + 0.27], [0.0, top + 0.30]], rx, rz, mid, m)
			_lathe(p, [[1.016, top - 0.062], [1.006, top - 0.026]], rx, rz, mid, _cloth(Color("6a2c9a"), 0.5))
			_lathe(p, [[0.98, top - 0.062], [1.6, top - 0.070], [2.1, top - 0.056], [2.16, top - 0.046]], rx, rz, mid, m)
			_lathe(p, [[2.16, top - 0.047], [2.1, top - 0.060], [1.6, top - 0.074], [0.98, top - 0.066]], rx, rz, mid, dark)
			Car.box(p, Vector3(0.034, 0.03, 0.006), mid + Vector3(0, top - 0.044, rz * 1.02), Car.mat(Color("d9b04a"), 0.3, 0.9))
			Car.box(p, Vector3(0.018, 0.014, 0.007), mid + Vector3(0, top - 0.044, rz * 1.02 + 0.001), _cloth(Color("17121c")))
		"korsan":
			_lathe(p, [[1.0, top - 0.068], [1.02, top - 0.03], [0.9, top + 0.02], [0.6, top + 0.045], [0.0, top + 0.05]], rx, rz, mid, m)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_smooth_group(0)
			for i in 48: # üç köşeli kalkık kenar
				var q := []
				for a in [TAU * i / 48, TAU * (i + 1) / 48]:
					var w3: float = pow(0.5 + 0.5 * cos(3 * a + PI), 1.6) # köşeler dışa, araları yukarı
					var d3 := Vector3(sin(a), 0, cos(a))
					q.append(mid + Vector3(d3.x * rx, top - 0.066, d3.z * rz))
					q.append(mid + Vector3(d3.x * rx, 0, d3.z * rz) * lerpf(1.24, 1.75, w3) + Vector3(0, top + lerpf(0.045, -0.02, w3), 0))
				for t in [q[0], q[1], q[2], q[2], q[1], q[3]]:
					st.add_vertex(t)
			st.generate_normals()
			var brim := MeshInstance3D.new()
			brim.mesh = st.commit()
			brim.material_override = m.duplicate()
			brim.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
			p.add_child(brim)
		"tac":
			var gold := Car.mat(Color("e2b53f"), 0.3, 0.55)
			_lathe(p, [[1.03, top - 0.062], [1.05, top - 0.058], [1.05, top - 0.026], [1.03, top - 0.022]], rx, rz, mid, gold)
			for i in 10:
				var a := TAU * i / 10
				var e := mid + Vector3(sin(a) * rx * 1.04, top - 0.004, cos(a) * rz * 1.04)
				var tip := MeshInstance3D.new()
				var pr := CylinderMesh.new()
				pr.top_radius = 0.001
				pr.bottom_radius = 0.017
				pr.height = 0.05
				pr.radial_segments = 8
				tip.mesh = pr
				tip.material_override = gold
				tip.position = e
				p.add_child(tip)
				Car.cyl(p, 0.005, 0.008, e + Vector3(0, 0.026, 0), gold)
				var gem := Car.cyl(p, 0.007, 0.006, e + Vector3(sin(a) * 0.004, -0.036, cos(a) * 0.004), Car.mat([Color("b0122a"), Color("1746b8")][i % 2], 0.08, 0.2))
				gem.basis = Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI / 2)
		"kedi":
			for s in [-1.0, 1.0]:
				for k2 in [[1.0, m, 0.0], [0.6, _cloth(Color("e59ab0")), 0.007]]:
					var ear := MeshInstance3D.new()
					var em := CylinderMesh.new()
					em.top_radius = 0.001
					em.bottom_radius = 0.03 * k2[0]
					em.height = 0.06 * k2[0]
					em.radial_segments = 16
					ear.mesh = em
					ear.material_override = k2[1]
					ear.basis = Basis(Vector3.BACK, -s * 0.35) * Basis.from_scale(Vector3(1, 1, 0.35))
					ear.position = mid + Vector3(s * rx * 0.62, top + 0.012, 0.012 + k2[2])
					p.add_child(ear)
			var band := MeshInstance3D.new()
			var bt := TorusMesh.new()
			bt.inner_radius = 0.97
			bt.outer_radius = 1.03
			band.mesh = bt
			band.material_override = m
			band.basis = Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(rx * 0.99, 0.2, 0.125))
			band.position = mid + Vector3(0, top - 0.118, 0.006)
			p.add_child(band)
	return at

## Yüze oturan maske ya da tek göz bandı: göz delikleri açık, yanlardan başa sarılır.
static func _mask(p: Node3D, k: String, x: float, y: float, z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var nx := 64
	var ny := 20
	var at := func(i: int, j: int) -> Vector3:
		var u: float = (float(i) / nx - 0.5) * 2.0
		var v: float = (float(j) / ny - 0.5) * 2.0
		var h := 0.031 - 0.010 * u * u - 0.012 * exp(-pow(u * 7.0, 2)) * (1.0 if v < 0 else 0.25)
		var px := u * 0.072
		return Vector3(px, y + v * h + 0.006 * u * u, z - 0.004 - 6.5 * px * px + 0.012 * exp(-pow(px / 0.012, 2)) * clampf(0.5 - v, 0.0, 1.2))
	for i in nx:
		for j in ny:
			var q := [at.call(i, j), at.call(i + 1, j), at.call(i, j + 1), at.call(i + 1, j + 1)]
			var c: Vector3 = (q[0] + q[3]) / 2
			if k == "maske" and pow((absf(c.x) - x) / 0.0175, 2) + pow((c.y - y) / 0.0095, 2) < 1.0:
				continue
			if k == "bant" and pow((c.x - x) / 0.023, 2) + pow((c.y - y + 0.002) / 0.022, 2) > 1.0:
				continue
			for t in [q[0], q[2], q[1], q[1], q[2], q[3]]:
				st.add_vertex(t)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _cloth(Color("0c0c0e"), 0.6).duplicate()
	m.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	p.add_child(m)

## Omuzdan dizin altına inen kıvrımlı pelerin.
static func _cape(h: Human, c: Color) -> Node3D:
	var at := BoneAttachment3D.new()
	at.bone_name = "Bip01 Spine2"
	h.sk.add_child(at)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var inv := h.sk.get_bone_global_rest(h.sk.find_bone("Bip01 Spine2")).affine_inverse()
	var up := h.sk.get_bone_global_rest(h.sk.find_bone("Bip01 Neck")).origin
	var pt := func(i: int, j: int) -> Vector3:
		var u: float = (float(i) / 40 - 0.5) * 2.0
		var v := float(j) / 24
		var a := u * lerpf(1.75, 1.15, minf(1.0, v * 1.6))
		var r := lerpf(0.085, 0.215, minf(1.0, pow(v * 5.0, 0.6))) + 0.10 * v + 0.012 * sin(u * 17.0) * minf(1.0, v * 2.5)
		return Vector3(sin(a) * r * 1.06, up.y + 0.015 - 1.02 * v - 0.05 * minf(1.0, v * 6.0) * absf(u), up.z - 0.005 - cos(a) * r * lerpf(0.85, 0.95, v))
	for i in 40:
		for j in 24:
			for t in [[0, 0], [1, 0], [0, 1], [0, 1], [1, 0], [1, 1]]:
				st.add_vertex(inv * pt.call(i + t[0], j + t[1]))
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _cloth(c, 0.75).duplicate()
	m.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	at.add_child(m)
	return at

static func _glasses(h: Human, k: String) -> Node3D:
	var at := _on_head(h)
	var p: Node3D = at.get_meta("in")
	var eye: Vector3 = h.sk.get_bone_global_rest(h.lids[0]).origin
	var y := eye.y - 0.006
	var z := eye.z + 0.026
	var x := absf(eye.x)
	if k in ["maske", "bant"]:
		_mask(p, k, x, y, z)
		return at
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
