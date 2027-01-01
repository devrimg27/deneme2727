class_name Ic
extends Node3D
## Dükkânların pişmiş içi: tools/make_mekan.py ile kurulup ışığı pişirilen oda. Oyun üstüne insan, yazı, cam ve pencere koyar.

## yarı en, yükseklik, yarı boy (tools/make_mekan.py ile aynı); parlaklık; insana vuran ışık [yer, menzil, güç, renk]
const ODA := {
	"parca": [Vector3(5.2, 3.4, 4.5), 1.35, [[Vector3(-1.6, 2.9, 0.6), 8.0, 1.0, "fff0dc"], [Vector3(2.2, 2.9, -0.4), 7.0, 1.0, "fff0dc"]]],
	"banka": [Vector3(5.6, 3.5, 4.6), 1.3, [[Vector3(-1.4, 3.0, 0.2), 8.0, 0.8, "fff4e8"], [Vector3(1.6, 3.0, -0.4), 8.0, 0.9, "fff4e8"]]],
	"kafe": [Vector3(5.0, 3.3, 3.7), 0.85, [[Vector3(-0.9, 2.3, -1.2), 4.6, 0.8, "ffd09a"], [Vector3(3.1, 2.3, -1.0), 4.6, 0.8, "ffd09a"], [Vector3(-2.3, 2.3, 1.6), 4.6, 1.0, "ffdcae"], [Vector3(3.3, 2.4, 1.6), 4.0, 0.7, "ffdcae"]]],
	"hurda": [Vector3(7.5, 5.0, 7.5), 1.3, [[Vector3(-2.2, 3.4, 1.0), 8.5, 1.0, "ffdcb0"], [Vector3(2.6, 3.4, -1.6), 8.5, 1.0, "ffdcb0"]]],
	"kuafor": [Vector3(4.5, 3.1, 3.2), 1.35, [[Vector3(-2.2, 2.6, 0.2), 5.5, 0.8, "fff0e0"], [Vector3(1.4, 2.6, 0.2), 5.5, 0.8, "fff0e0"], [Vector3(-1.1, 1.8, -2.6), 3.0, 0.5, "ffe6c8"]]],
	"dugun": [Vector3(9.0, 4.8, 8.0), 0.62, [[Vector3(-2.6, 3.6, -3.4), 9.0, 0.9, "ffe6c4"], [Vector3(2.6, 3.6, -3.4), 9.0, 0.9, "ffe6c4"], [Vector3(0, 3.7, 1.4), 9.0, 1.2, "ffe2bc"], [Vector3(0, 2.6, -7.2), 4.0, 0.5, "ffc8b8"]]],
	"ev": [Vector3(5.3, 2.75, 4.0), 0.82, [[Vector3(-2.35, 2.1, 0.75), 6.0, 1.0, "ffd9a8"], [Vector3(2.5, 1.9, -1.2), 4.6, 0.8, "ffd9a8"], [Vector3(2.6, 2.4, 1.6), 5.0, 0.7, "ffe4c4"]]],
}

## Sokaktaki binanın içine oturan odalar: [oda, yer, yön]
const STREET := [["galeri", Vector3(168, 0.05, -3.5), PI], ["galeri", Vector3(686, 0.05, -3.5), PI], ["tamir", Vector3(-28, 0.04, 39.46), 0.0], ["eksper", Vector3(266, 0.04, -44.45), 0.0], ["yikama", Vector3(266, 0.035, -13.66), PI], ["market", Vector3(-28, 0.055, 33.15), PI]]
const SIZE := {"galeri": [Vector3(18.4, 5.1, 8.95), 1.3], "tamir": [Vector3(6.7, 3.8, 3.0), 0.9], "eksper": [Vector3(6.7, 3.6, 2.88), 0.75], "yikama": [Vector3(6.64, 2.98, 3.8), 0.85], "market": [Vector3(5.1, 3.08, 1.65), 1.0]}
const LAMP := {"galeri": [[Vector3(-12, 4.6, 1.5), 10.0, 3.0], [Vector3(-4, 4.6, 1.5), 10.0, 3.0], [Vector3(4, 4.6, 1.5), 10.0, 3.0], [Vector3(12, 4.6, 1.5), 10.0, 3.0]], "yikama": [[Vector3(-4.5, 2.8, 0), 5.0, 1.6], [Vector3(0, 2.8, 0), 5.0, 1.6], [Vector3(4.5, 2.8, 0), 5.0, 1.6]]}
const USTA := ["tamir", "eksper", "hurda"] # garajın eşya resmini kullanır

var skins: Array[ShaderMaterial] = []
var stage := 1 # yansımayı scripts/mercek.gd buna bakarak açar

static func build(w: World, id: String) -> Ic:
	var n := Ic.new()
	w.add_child(n)
	var q: Array = ODA[id]
	var half: Vector3 = q[0]
	w.photo = "mekan_" + id
	w.glow = 0.9
	w.lo = Vector3(-half.x, 0, -half.z)
	w.hi = half
	w.ic = n
	n._fit(id, w.lo, w.hi, q[1])
	for l in q[2]:
		w._lamp(l[0], l[1], l[2] * 1.5, Color(l[3]))
	return n

## Sokaktaki dükkânların içi. Karanlıkta içerideki lambalar parlar, gündüz camdan gün girer (tone).
static func street(w: World) -> void:
	for q in STREET:
		var n := Ic.new()
		w.add_child(n)
		n.position = q[1]
		n.rotation.y = q[2]
		n.add_to_group("ic_sokak")
		var half: Vector3 = SIZE[q[0]][0]
		n.set_meta("k", SIZE[q[0]][1])
		n._fit(q[0], Vector3(-half.x, 0, -half.z), half, SIZE[q[0]][1])
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			m.visibility_range_end = 75.0 if m.name == "esya" else 240.0
		# Tavan lambaları yalnız içerideki arabayla insanı aydınlatır; odanın kendi ışığı pişmiştir.
		for l in LAMP.get(q[0], []):
			var o := OmniLight3D.new()
			n.add_child(o)
			o.position = l[0]
			o.omni_range = l[1]
			o.light_energy = l[2]
			o.light_color = Color("fff4e6")
			o.light_specular = 0.6
			o.distance_fade_enabled = true
			o.distance_fade_begin = 38.0
			o.distance_fade_length = 10.0
		if q[0] == "galeri":
			var t := w._text(n, "TAYFUN MOTORS", Vector3(0, 2.6, -half.z + 0.14), 0.0125, Color("ffe9c4"))
			if q[1].x < 400:
				t.add_to_group("galeri_adi")
				_named(t)
			t.visibility_range_end = 110.0

## Senin galerinin tabelası: uzun ad küçülerek sığar.
static func _named(t: Label3D) -> void:
	t.text = Game.caps(Game.gallery_name())
	t.pixel_size = 0.0125 * minf(1.0, 14.0 / maxf(1.0, t.text.length()))

static func rename(tree: SceneTree) -> void:
	for t in tree.get_nodes_in_group("galeri_adi"):
		_named(t)

static func tone(tree: SceneTree, env: Environment) -> void:
	var dark := Game.night()
	for n: Ic in tree.get_nodes_in_group("ic_sokak"):
		for s in n.skins:
			s.set_shader_parameter("kuvvet", n.get_meta("k") * 1.15 / env.tonemap_exposure * lerpf(1.0, 1.75, dark))
			s.set_shader_parameter("gun", lerpf(1.1, 0.05, dark))

func _fit(id: String, lo: Vector3, hi: Vector3, k: float) -> void:
	var n := self
	var room: Node3D = load("res://models/ic/%s.glb" % id).instantiate()
	n.add_child(room)
	for m: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var kind := m.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			if kind == "isik":
				var g := StandardMaterial3D.new()
				g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				g.vertex_color_use_as_albedo = true
				g.albedo_color = Color(2.6, 2.6, 2.6)
				m.set_surface_override_material(i, g)
				continue
			var s := ShaderMaterial.new()
			s.shader = preload("res://scripts/salon.gdshader")
			s.set_shader_parameter("isik", load("res://models/ic/%s.png" % id))
			s.set_shader_parameter("ayna", load("res://env/yansima_mekan_%s.jpg" % id))
			s.set_shader_parameter("lo", lo)
			s.set_shader_parameter("hi", hi)
			s.set_shader_parameter("orta", Vector3(0, 1.5, 0.4))
			s.set_shader_parameter("esya", kind == "esya")
			s.set_shader_parameter("her_yon", true)
			s.set_shader_parameter("kuvvet", k)
			s.set_shader_parameter("gun", lerpf(0.55, 0.03, Game.night()))
			if kind == "esya":
				s.set_shader_parameter("tex", load("res://models/%s/esya.jpg" % ("garaj" if id in USTA else "ic") if not id in ["dugun", "ev"] else "res://models/ic/esya_aile.jpg"))
			elif kind != "duz":
				s.set_shader_parameter("tex", load("res://models/garaj/kap_%s.jpg" % kind))
			m.set_surface_override_material(i, s)
			n.skins.append(s)

static func glass(w: World, size: Vector3, at: Vector3, a := 0.1) -> void:
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color = Color(0.8, 0.92, 0.95, a)
	g.roughness = 0.04
	Car.box(w, size, at, g).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
