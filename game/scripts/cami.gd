class_name Cami
extends Node
## Mahalle camii: şadırvanda abdest, içeride namaz, sadaka kutusu. Tamamen isteğe bağlı.
## Burada reklam, satış ve mesaj olmaz; saat durur.

var m: Node
var me: Human
var row := []
var phase := ""
var t := 0.0
var done := Callable()
var drip: AudioStreamPlayer
var water: MeshInstance3D

## Caminin ortası, kapısı ve şadırvanı (sokakta).
static func center() -> Vector3:
	return World.new_pos(28, 14)

static func door() -> Vector3:
	return center() + Vector3(0, 0, 8.0)

static func fountain() -> Vector3:
	return center() + Vector3(0, 0, 13.5)

## Abdest alınan tabure: iki sütunun arası, güneydoğu.
static func stool(i := 1) -> Vector3:
	var a := (i + 0.5) * TAU / 8
	return fountain() + Vector3(cos(a), 0, sin(a)) * 2.45

static func tap_near(p: Vector3) -> bool:
	return Vector2(p.x - fountain().x, p.z - fountain().z).length() < 4.0

# --- Duruşlar ---
## p: kalça yeri, b: gövde eğimi, s: sırt ek eğimi, h: baş eğimi, y: baş dönüşü, f: ayak eğimi, w: sol bilek (sağ aynasıdır; r varsa ayrı), d: parmak yönü, u: başparmak yönü.
const POSE := {
	"dur": {"p": Vector3(0, 0.9, 0), "b": 0.0, "s": 0.0, "h": 0.12, "y": 0.0, "f": 0.0, "w": Vector3(0.23, 0.87, 0.03), "r": Vector3(-0.23, 0.87, 0.03), "d": Vector3(0, -1, 0.1), "u": Vector3(0, 0, 1)},
	"tekbir": {"p": Vector3(0, 0.9, 0), "b": 0.0, "s": 0.0, "h": 0.05, "y": 0.0, "f": 0.0, "w": Vector3(0.21, 1.52, 0.1), "r": Vector3(-0.21, 1.52, 0.1), "d": Vector3(0, 1, 0.05), "u": Vector3(-1, 0, 0)},
	"kiyam": {"p": Vector3(0, 0.9, 0), "b": 0.0, "s": 0.0, "h": 0.4, "y": 0.0, "f": 0.0, "w": Vector3(0.1, 0.99, 0.17), "r": Vector3(-0.08, 1.02, 0.205), "d": Vector3(-1, 0.05, 0.12), "u": Vector3(0, 1, 0.2)},
	"ruku": {"p": Vector3(0, 0.88, -0.12), "b": 1.25, "s": 0.12, "h": -0.1, "y": 0.0, "f": 0.0, "w": Vector3(0.14, 0.58, 0.07), "r": Vector3(-0.14, 0.58, 0.07), "d": Vector3(0.1, -1, 0.1), "u": Vector3(-1, 0, 0.3)},
	"secde": {"p": Vector3(0, 0.46, 0.27), "b": 1.78, "s": 0.18, "h": -0.12, "y": 0.0, "f": 0.75, "w": Vector3(0.19, 0.05, 0.78), "r": Vector3(-0.19, 0.05, 0.78), "d": Vector3(0, -0.05, 1), "u": Vector3(-1, 0, 0)},
	"otur": {"p": Vector3(0, 0.25, 0.04), "b": 0.06, "s": 0.04, "h": 0.38, "y": 0.0, "f": 0.9, "w": Vector3(0.13, 0.31, 0.25), "r": Vector3(-0.13, 0.31, 0.25), "d": Vector3(0, -0.12, 1), "u": Vector3(-1, 0, 0)},
	"sag": {"y": -1.05, "h": 0.12}, "sol": {"y": 1.05, "h": 0.12},
	"dua": {"h": 0.3, "w": Vector3(0.1, 0.66, 0.27), "r": Vector3(-0.1, 0.66, 0.27), "d": Vector3(-0.1, 0.8, 0.55), "u": Vector3(1, 0.1, 0)},
	"tabure": {"z": 0.3, "p": Vector3(0, 0.44, 0), "b": 0.45, "s": 0.2, "h": 0.25, "y": 0.0, "f": 0.0, "w": Vector3(0.07, 0.62, 0.56), "r": Vector3(-0.07, 0.62, 0.56), "d": Vector3(-0.35, -0.1, 1), "u": Vector3(-0.3, 1, 0)},
	"yuz": {"z": 0.3, "p": Vector3(0, 0.44, 0), "b": 0.4, "s": 0.2, "h": 0.45, "y": 0.0, "f": 0.0, "w": Vector3(0.08, 1.0, 0.42), "r": Vector3(-0.08, 1.0, 0.42), "d": Vector3(-0.1, 1, -0.1), "u": Vector3(1, 0, 0)},
	"kol": {"z": 0.3, "p": Vector3(0, 0.44, 0), "b": 0.42, "s": 0.2, "h": 0.4, "y": 0.2, "f": 0.0, "w": Vector3(0.1, 0.66, 0.5), "r": Vector3(0.06, 0.78, 0.34), "d": Vector3(-0.2, 0, 1), "u": Vector3(-0.3, 1, 0)},
	"bas": {"z": 0.3, "p": Vector3(0, 0.44, 0), "b": 0.3, "s": 0.1, "h": 0.3, "y": 0.0, "f": 0.0, "w": Vector3(0.15, 1.1, 0.33), "r": Vector3(-0.15, 1.1, 0.33), "d": Vector3(-0.55, 0.75, -0.25), "u": Vector3(0, -0.2, -1)},
	"ayak": {"z": 0.3, "p": Vector3(0, 0.44, 0), "b": 0.85, "s": 0.35, "h": 0.2, "y": 0.0, "f": 0.0, "w": Vector3(0.14, 0.26, 0.42), "r": Vector3(-0.14, 0.26, 0.42), "d": Vector3(-0.2, -1, 0.3), "u": Vector3(-1, 0, 0)}}
## Kadının kılışı: eller omuz hizasına kalkar ve göğüste bağlanır, rükûda az eğilinir, secdede kol ve karın bacağa yapışır, otururken iki ayak sağa çıkarılır (yan).
const HER := {
	"dur": {}, "sag": {}, "sol": {},
	"tekbir": {"w": Vector3(0.19, 1.37, 0.13), "r": Vector3(-0.19, 1.37, 0.13)},
	"kiyam": {"h": 0.36, "w": Vector3(0.12, 1.17, 0.145), "r": Vector3(-0.09, 1.2, 0.175), "d": Vector3(-1, 0.1, -0.08)},
	"ruku": {"p": Vector3(0, 0.89, -0.08), "b": 0.92, "s": 0.16, "h": 0.05, "w": Vector3(0.12, 0.66, 0.17), "r": Vector3(-0.12, 0.66, 0.17)},
	"secde": {"p": Vector3(0, 0.33, 0.2), "b": 1.62, "s": 0.34, "h": -0.1, "yan": 0.1, "w": Vector3(0.17, 0.05, 0.66), "r": Vector3(-0.17, 0.05, 0.66)},
	"otur": {"p": Vector3(0.05, 0.17, 0.04), "b": 0.05, "s": 0.05, "yan": 0.3, "w": Vector3(0.15, 0.29, 0.24), "r": Vector3(-0.07, 0.29, 0.24)},
	"dua": {"w": Vector3(0.09, 0.66, 0.24), "r": Vector3(-0.07, 0.66, 0.24)}}
## [duruş, geçiş süresi, bekleme]
const PRAYER := [["dur", 0.1, 7.6], ["tekbir", 1.0, 0.8], ["kiyam", 1.0, 4.0], ["ruku", 1.4, 1.8], ["dur", 1.3, 3.2], ["secde", 2.0, 1.8], ["otur", 1.2, 0.7], ["secde", 1.1, 1.8], ["otur", 1.2, 3.0], ["sag", 1.0, 1.9], ["sol", 1.6, 1.4], ["dua", 1.2, 2.6], ["otur", 0.9, 0.2], ["dur", 1.8, 0.4]]
const WASH := [["tabure", 0.1, 5.4], ["yuz", 0.8, 1.7], ["tabure", 0.6, 0.6], ["kol", 0.6, 1.9], ["bas", 0.7, 1.2], ["ayak", 0.9, 1.9], ["tabure", 0.6, 0.3]]

## Hangi harekette ne denir. Cemaatte imam, yalnızken oyuncu söyler.
const WORDS := {1: "Allahu ekber", 3: "Allahu ekber", 4: "Semiallahu limen hamideh. Rabbena lekel hamd.", 5: "Allahu ekber", 6: "Allahu ekber", 7: "Allahu ekber", 8: "Allahu ekber", 9: "Esselamu aleykum ve rahmetullah", 10: "Esselamu aleykum ve rahmetullah"}
var said := -1
var shades := []

## Halıya düşen yumuşak gölgeler: herkesin kalçasının ve başının altında.
func _shade() -> void:
	var list := [me] + row
	while shades.size() < list.size() * 2:
		shades.append(Decor.spot(m.world, Vector2(0.95, 0.95), Vector3.ZERO, Vector3(-PI / 2, 0, 0), Color(0.03, 0.0, 0.0, 0.62)))
	for i in list.size():
		var h: Human = list[i]
		if not h.has_meta("bones"):
			continue
		var hip: Vector3 = h.sk.global_transform * h.sk.get_bone_global_pose(h.get_meta("bones").Pelvis).origin
		var top: Vector3 = h.sk.global_transform * h.sk.get_bone_global_pose(h.head).origin
		shades[i * 2].position = Vector3(hip.x, 0.006 + i * 0.0004, hip.z)
		shades[i * 2 + 1].position = Vector3(top.x, 0.009 + i * 0.0004, top.z)
		shades[i * 2 + 1].transparency = clampf(top.y - 0.35, 0.0, 1.0)

static func niyet(i: int) -> String:
	if i < 0:
		return "Niyet ettim Allah rızası için iki rekât nafile namaz kılmaya."
	return "Niyet ettim Allah rızası için bugünkü %s namazının farzını kılmaya, uydum imama." % Game.vakit_name(i).to_lower().replace("i̇", "i")

static func index_at(list: Array, at: float) -> int:
	var x := at
	for i in list.size():
		x -= list[i][1] + list[i][2]
		if x < 0:
			return i
	return list.size() - 1

## Sözü duyurur ve ekrana yazar.
func utter(s: String, who: String) -> void:
	m.toast(s, Konus.say(s, who, m.screen) + 0.4)

static func length(list: Array) -> float:
	var x := 0.0
	for q in list:
		x += q[1] + q[2]
	return x

static func _full(list: Array, i: int, her := false) -> Dictionary:
	var a: Dictionary = POSE[list[i][0]]
	if her:
		a = {"yan": 0.0}.merged(a).merged(HER.get(list[i][0], {}), true) if a.has("p") else a.merged(HER.get(list[i][0], {}), true)
	if a.has("p"):
		return a
	return (_full([["otur"]], 0, true) if her else POSE.otur).merged(a, true)

static func pose_at(list: Array, at: float, her := false) -> Dictionary:
	var x := maxf(at, 0)
	for i in list.size():
		if x < list[i][1] + list[i][2] or i == list.size() - 1:
			var to := _full(list, i, her)
			var from := _full(list, maxi(i - 1, 0), her)
			var k := smoothstep(0.0, 1.0, clampf(x / list[i][1], 0, 1))
			var out := {}
			for q in to:
				out[q] = lerp(from[q], to[q], k)
			return out
		x -= list[i][1] + list[i][2]
	return POSE.dur

static func _turn(sk: Skeleton3D, b: int, q: Quaternion) -> void:
	var g := Quaternion(sk.get_bone_global_pose(b).basis.orthonormalized())
	var up := sk.get_bone_parent(b)
	var pg := Quaternion(sk.get_bone_global_pose(up).basis.orthonormalized()) if up >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(b, (pg.inverse() * q * g).normalized())

## İki kemikli kol ya da bacak: uç, hedefe gider; dirsek ya da diz hint yönüne bakar.
static func _reach(sk: Skeleton3D, a: int, b: int, c: int, to: Vector3, hint: Vector3) -> void:
	var pa := sk.get_bone_global_pose(a).origin
	var pb := sk.get_bone_global_pose(b).origin
	var pc := sk.get_bone_global_pose(c).origin
	var l1 := pa.distance_to(pb)
	var l2 := pb.distance_to(pc)
	var d := clampf(pa.distance_to(to), 0.05, (l1 + l2) * 0.998)
	var dir := (to - pa).normalized()
	var side := (hint - dir * hint.dot(dir)).normalized()
	var x := (l1 * l1 + d * d - l2 * l2) / (2 * d)
	var mid := pa + dir * x + side * sqrt(maxf(0, l1 * l1 - x * x))
	_turn(sk, a, Quaternion((pb - pa).normalized(), (mid - pa).normalized()))
	pb = sk.get_bone_global_pose(b).origin
	pc = sk.get_bone_global_pose(c).origin
	_turn(sk, b, Quaternion((pc - pb).normalized(), (pa + dir * d - pb).normalized()))

static func _frame(f: Vector3, u: Vector3) -> Basis:
	var z := f.normalized()
	var x := u.cross(z).normalized()
	return Basis(x, z.cross(x), z)

static func apply(h: Human, q: Dictionary) -> void:
	var sk := h.sk
	if not h.has_meta("bones"):
		var n := {}
		for k in ["Pelvis", "Spine1", "Spine2", "Neck", "Head", "L Thigh", "L Calf", "L Foot", "R Thigh", "R Calf", "R Foot", "L UpperArm", "L Forearm", "L Hand", "R UpperArm", "R Forearm", "R Hand", "L Finger2", "R Finger2", "L Finger0", "R Finger0"]:
			n[k] = sk.find_bone("Bip01 " + k)
		h.set_meta("bones", n)
	var n: Dictionary = h.get_meta("bones")
	sk.reset_bone_poses()
	sk.position = Vector3.ZERO
	sk.set_bone_pose_position(n.Pelvis, q.p)
	_turn(sk, n.Pelvis, Quaternion(Vector3.RIGHT, q.b))
	for k in ["Spine1", "Spine2"]:
		_turn(sk, n[k], Quaternion(Vector3.RIGHT, q.s / 2))
	# Baş gövdeye göre: boyun ve kafa eğimi paylaşır, sağa sola selam verir.
	var up := sk.get_bone_global_pose(n.Neck).basis * sk.get_bone_global_rest(n.Neck).basis.inverse() * Vector3.UP
	for k in ["Neck", "Head"]:
		_turn(sk, n[k], Quaternion(up.normalized(), q.y / 2) * Quaternion(Vector3.RIGHT, q.h / 2))
	for s in ["L", "R"]:
		var x := 1.0 if s == "L" else -1.0
		var lift: float = 0.1 + 0.035 * minf(1, q.f)
		_reach(sk, n[s + " Thigh"], n[s + " Calf"], n[s + " Foot"], Vector3(0.115 * x - q.get("yan", 0.0), lift, q.get("z", 0.0)), Vector3(0, -0.25, 1))
		var foot := sk.get_bone_global_rest(n[s + " Foot"]).basis
		_turn(sk, n[s + " Foot"], Quaternion(Vector3.RIGHT, q.f) * Quaternion((foot * sk.get_bone_global_pose(n[s + " Foot"]).basis.inverse()).orthonormalized()))
		var to: Vector3 = q.w if s == "L" else q.r
		_reach(sk, n[s + " UpperArm"], n[s + " Forearm"], n[s + " Hand"], to, Vector3(0.5 * x, -0.45, -0.5 + 0.35 * minf(1.0, q.b)))
		# El: parmakların ve başparmağın yönü.
		var hr := sk.get_bone_global_pose(n[s + " Hand"])
		var tip := (sk.get_bone_global_pose(n[s + " Finger2"]).origin - hr.origin).normalized()
		var th := (sk.get_bone_global_pose(n[s + " Finger0"]).origin - hr.origin).normalized()
		var want := _frame(Vector3(q.d.x * x, q.d.y, q.d.z), Vector3(q.u.x * x, q.u.y, q.u.z))
		_turn(sk, n[s + " Hand"], Quaternion((want * _frame(tip, th).inverse()).orthonormalized()))

## Camide ayakkabı olmaz: ayaklar çorap ya da ten rengine boyanır. Hazırlanan şekil saklanır.
static var ready_ := {}

static func unshod(h: Human, who: String, cap: bool, c := Color("b9b4aa")) -> void:
	var list: Array = h.sk.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x.skin != null and x.name != &"SacTel")
	if not ready_.has(who):
		ready_[who] = {"mesh": list.map(func(x): return _tall(x)), "cap": _skull(h.sk, list)}
	for i in list.size():
		var worn := {}
		for k in list[i].mesh.get_surface_count():
			worn[k] = list[i].get_surface_override_material(k)
		list[i].mesh = ready_[who].mesh[i][0]
		for k in ready_[who].mesh[i][1]:
			if worn[k] is ShaderMaterial and worn[k].get_shader_parameter("mask") != null:
				# Oyuncunun kendi kıyafeti: rengi kalır, ayakkabısı çıkar.
				worn[k].set_shader_parameter("low", 1.0)
				worn[k].set_shader_parameter("sock", c)
				list[i].set_surface_override_material(k, worn[k])
				continue
			var old: BaseMaterial3D = list[i].mesh.surface_get_material(k)
			var sock := ShaderMaterial.new()
			sock.shader = preload("res://scripts/corap.gdshader")
			sock.set_shader_parameter("tex", old.albedo_texture)
			sock.set_shader_parameter("nrm", old.normal_texture)
			sock.set_shader_parameter("sock", c)
			if who == "y1":
				sock.set_shader_parameter("mask", preload("res://models/insan/ortulu_maske.png"))
			list[i].set_surface_override_material(k, sock)
	if not cap:
		return
	SacTel.under(h, true)
	var at := BoneAttachment3D.new()
	at.bone_name = "Bip01 Head"
	h.sk.add_child(at)
	var n := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 1.0
	sp.height = 1.0
	sp.is_hemisphere = true
	sp.radial_segments = 24
	sp.rings = 7
	n.mesh = sp
	n.material_override = Car.mat(Color("f4f1ea"), 1.0)
	at.add_child(n)
	var box: AABB = ready_[who].cap
	var mid := box.get_center()
	n.transform = h.sk.get_bone_global_rest(h.head).affine_inverse() * Transform3D(Basis.from_scale(Vector3(box.size.x * 0.5 + 0.008, 0.07, box.size.z * 0.5 + 0.008)), Vector3(mid.x, box.end.y - 0.058, mid.z))

## Başın tepesi: saç dahil en üst yedi santimin genişliği.
static func _skull(sk: Skeleton3D, list: Array) -> AABB:
	var head := sk.find_bone("Bip01 Head")
	var pts := []
	var top := 0.0
	for mi: MeshInstance3D in list:
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
				if p.y > sk.get_bone_global_rest(head).origin.y + 0.06:
					pts.append(p)
					top = maxf(top, p.y)
	var box := AABB(Vector3(0, top, 0), Vector3.ZERO)
	var first := true
	for p: Vector3 in pts:
		if p.y > top - 0.06:
			box = AABB(p, Vector3.ZERO) if first else box.expand(p)
			first = false
	return box

## Her köşeye dinlenme yüksekliği yazılır; corap.gdshader bileğin altını boyar.
static func _tall(mi: MeshInstance3D) -> Array:
	var out := ArrayMesh.new()
	var low := []
	for s in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c := PackedColorArray()
		c.resize(v.size())
		var least := 1.0
		for i in v.size():
			c[i] = Color(clampf(v[i].y * 4.0, 0, 1), 0, 0)
			least = minf(least, v[i].y)
		if least < 0.09:
			a[Mesh.ARRAY_COLOR] = c
			low.append(s)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if a[Mesh.ARRAY_BONES].size() == v.size() * 8 else 0)
		out.surface_set_material(s, mi.mesh.surface_get_material(s))
	return [out, low]

# --- Şadırvan ve kapı (sokak) ---
static func street(w: World) -> void:
	var n := Node3D.new()
	w.add_child(n)
	var c := center()
	var wood := Car.mat(Color("3f220f"), 0.55)
	var gold := Car.mat(Color("c9a35a"), 0.3, 0.8)
	var d := c + Vector3(0, 0.15, 6.62)
	Car.box(n, Vector3(2.2, 0.03, 1.3), d + Vector3(0, 0.02, 0.95), Car.mat(Color("7c2d2a"), 1.0))
	# Ayakkabılık ve sadaka kutusu.
	for y in [0.25, 0.65, 1.05]:
		Car.box(n, Vector3(1.8, 0.05, 0.4), d + Vector3(3.9, y, 0.3), wood)
	for x in [3.0, 4.8]:
		Car.box(n, Vector3(0.05, 1.2, 0.42), d + Vector3(x, 0.6, 0.3), wood)
	for i in 7:
		for s in [-0.05, 0.05]:
			Car.box(n, Vector3(0.08, 0.08, 0.26), d + Vector3(3.2 + (i % 4) * 0.42 + s, 0.32 + (i / 4) * 0.4, 0.32), Car.mat([Color("2a2320"), Color("5a3a22"), Color("3b4145")][i % 3], 0.6))
	charity_box(w, n, d + Vector3(-2.7, 0, 0.45))
	# Musluklar ve tabureler.
	var f := fountain() + Vector3(0, 0.15, 0)
	for i in 8:
		var a := (i + 0.5) * TAU / 8
		var out := Vector3(cos(a), 0, sin(a))
		var pipe := Car.cyl(n, 0.022, 0.2, f + out * 1.68 + Vector3(0, 0.82, 0), gold)
		pipe.basis = Basis(Quaternion(Vector3.UP, out))
		Car.cyl(n, 0.02, 0.07, f + out * 1.77 + Vector3(0, 0.79, 0), gold)
		var st := stool(i) + Vector3(0, 0.15, 0)
		Car.cyl(n, 0.2, 0.05, st + Vector3(0, 0.37, 0), wood)
		Car.cyl(n, 0.14, 0.35, st + Vector3(0, 0.18, 0), Car.mat(Color("b9b2a2"), 0.8), 0.1)
	# Akşam avluyu aydınlatan lambalar.
	for p in [Vector3(0, 4.0, 9.4), Vector3(0, 3.4, 13.5)]:
		var l := OmniLight3D.new()
		l.omni_range = 8.0
		l.omni_attenuation = 0.7
		l.light_color = Color("ffd9a0")
		l.position = c + p
		l.visible = false
		l.add_to_group("cami_lamba")
		w.add_child(l)
	Venue._pack(n)

static func charity_box(w: World, n: Node3D, at: Vector3) -> void:
	var green := Car.mat(Color("1f5b3a"), 0.5)
	Car.box(n, Vector3(0.09, 0.8, 0.09), at + Vector3(0, 0.4, 0), Car.mat(Color("3b2a1a"), 0.7))
	Car.box(n, Vector3(0.44, 0.5, 0.3), at + Vector3(0, 1.02, 0), green)
	Car.box(n, Vector3(0.48, 0.05, 0.34), at + Vector3(0, 1.28, 0), Car.mat(Color("c9a35a"), 0.35, 0.7))
	Car.box(n, Vector3(0.18, 0.012, 0.03), at + Vector3(0, 1.307, 0), Car.mat(Color("0c0c0c"), 1.0))
	w._text(n, "SADAKA", at + Vector3(0, 1.05, 0.155), 0.00115, Color("fff3d0"))

static func glow(tree: SceneTree, night: float) -> void:
	for l: OmniLight3D in tree.get_nodes_in_group("cami_lamba"):
		l.visible = night > 0.25
		l.light_energy = 0.55 * night

# --- İçerisi ---
## Safın kıbleden uzaklığı.
const SAF := -1.2
const IN := "res://models/cami/"
## Malzeme: [resim, renk, parlaklık, yaldız]
const SKIN := {"cini": ["cini", "ffffff", 0.55, 0.0], "bordur": ["bordur", "ffffff", 0.55, 0.0], "kusak": ["kusak", "ffffff", 0.4, 0.0], "ayet": ["ayet", "ffffff", 0.3, 0.0], "hali": ["hali", "ffffff", 0.0, 0.0],
	"kubbe": ["kubbe", "ffffff", 0.0, 0.0], "serit": ["serit", "ffffff", 0.0, 0.0], "vitray": ["vitray", "ffffff", 0.0, 0.0], "hat": ["hat", "ffffff", 0.25, 0.0], "ahsap": ["ahsap", "ffffff", 0.25, 0.0], "mermer": ["mermer", "fff8ea", 0.45, 0.0],
	"altin": ["", "e8bd62", 0.0, 0.85], "ahsap2": ["", "8a5a34", 0.25, 0.0], "kulah": ["", "2f7f63", 0.3, 0.0], "hali2": ["", "a33842", 0.0, 0.0], "mum": ["", "f7f2e0", 0.1, 0.0], "kitap": ["", "9c3330", 0.1, 0.0], "kitap2": ["", "33538f", 0.1, 0.0], "tas": ["mermer", "d98a70", 0.35, 0.0], "siva": ["", "f1e8d5", 0.0, 0.0], "isik": ["", "ffe2ad", 0.0, 0.0]}

## tools/make_mosque.py ile hazırlanır; ışığı önceden pişmiştir.
static func build(w: World) -> void:
	w.photo = "garaj"
	w.glow = 0.95
	var all: Node3D = load(IN + "ic.glb").instantiate()
	w.add_child(all)
	var white := ImageTexture.create_from_image(Image.create_from_data(1, 1, false, Image.FORMAT_RGB8, PackedByteArray([255, 255, 255])))
	for m: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var id: String = m.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			var q: Array = SKIN[id]
			var k := ShaderMaterial.new()
			k.shader = preload("res://scripts/cami.gdshader")
			k.set_shader_parameter("tex", load(IN + q[0] + ".jpg") if q[0] != "" else white)
			k.set_shader_parameter("day", load(IN + "isik_gunduz.jpg"))
			k.set_shader_parameter("dark", load(IN + "isik_gece.jpg"))
			var c := Color(q[1]).srgb_to_linear()
			k.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
			k.set_shader_parameter("gloss", q[2])
			k.set_shader_parameter("metal", q[3])
			if id == "hali":
				k.set_shader_parameter("carpet", true)
				k.set_shader_parameter("wool", load(IN + "yun.jpg"))
			elif id == "vitray":
				k.set_shader_parameter("glow_day", 0.62)
				k.set_shader_parameter("tint", Vector3(0.5, 0.5, 0.5))
				k.set_shader_parameter("glow_night", 0.05)
			elif id == "isik":
				k.set_shader_parameter("glow_day", 1.6)
				k.set_shader_parameter("glow_night", 3.0)
			m.set_surface_override_material(i, k)
	for p in [Vector3(0, 3.6, 0), Vector3(-5, 3.6, -4.5), Vector3(5, 3.6, -4.5), Vector3(-5, 3.6, 5), Vector3(5, 3.6, 5)]:
		w._lamp(p, 10.0, 0.85, Color("ffe6bd"))
	charity_box(w, w, Vector3(-2.6, 0, 8.85))
	w.get_child(-1).rotation.y = PI

# --- Akış ---
func sound() -> void:
	if drip == null:
		drip = m._loop("water")
		drip.volume_db = -20

func quiet() -> void:
	if drip:
		drip.stop()
	phase = ""
	row = []
	if is_instance_valid(me):
		me.queue_free()
	me = null
	shades = []
	if is_instance_valid(water):
		water.queue_free()

func leave() -> void:
	quiet()
	m.outside.enter(door() + Vector3(0, 0, 0.8), 0.0)

## Şadırvanda abdest.
func wash() -> void:
	quiet()
	m.go("abdest")

func draw_wash() -> void:
	m.sheet.visible = false
	if phase != "":
		return
	phase = "abdest"
	t = 0
	me = Dress.me(true)
	m.world.add_child(me)
	unshod(me, me.who, false, Color("c08f6c"))
	me.position = stool() + Vector3(0, 0.15, 0)
	var d := fountain() - stool()
	me.rotation.y = atan2(d.x, d.z)
	d = d.normalized()
	water = Car.cyl(m.world, 0.011, 0.72, fountain() - d * 1.77 + Vector3(0, 0.55, 0), Car.mat(Color(0.75, 0.88, 0.95), 0.1), 0.007, 8)
	var l := OmniLight3D.new()
	l.omni_range = 5.0
	l.light_energy = 0.9
	l.light_color = Color("ffe9cc")
	me.add_child(l)
	l.position = Vector3(-1.4, 2.0, 0.3)
	sound()
	drip.play()
	utter("Bismillah. Niyet ettim Allah rızası için abdest almaya.", me.who)

func draw() -> void:
	if m.world_kind != "cami":
		quiet()
		m.show_car({})
		m.set_world("cami")
		me = Dress.me(true)
		m.world.add_child(me)
		unshod(me, me.who, not me.girl)
		me.position = Vector3(0, 0, SAF + 1.53 * 2)
		me.rotation.y = PI
		apply(me, POSE.dur)
	m.sheet.visible = phase == ""
	if phase != "":
		return
	var i := Game.vakit()
	var due := i >= 0 and not Game.prayed(i)
	m.body.add_child(m.label("Mahalle Camii", 46, m.INK, true))
	var text := ""
	if due:
		text = "%s namazının vakti. Cemaat saf tutuyor." % Game.vakit_name(i)
	elif i >= 0:
		text = "%s namazını kıldın. Allah kabul etsin." % Game.vakit_name(i)
	else:
		text = "Öğle namazı %s'te. Şimdi istersen iki rekât nafile kılabilirsin." % Game.clock(Game.VAKIT[0][1])
	m.body.add_child(m.label(text, 34))
	if not Game.washed():
		m.body.add_child(m.label("Namaz için önce avludaki şadırvanda abdest almalısın.", 32, m.MUTED))
	m.body.add_child(m.label("Sadaka kutusu kapının yanında. Verip vermemek sana kalmış.", 30, m.MUTED))
	var bs := []
	for n in [100, 500, 2000]:
		bs.append(m.button(Data.money(n), give.bind(n), Color("cfe3da")))
	m.body.add_child(m.row(bs, 10))
	m.foot.add_child(m.button("Çık", leave, m.PETROL))
	if Game.washed():
		m.foot.add_child(m.button("Namaza dur" if due else "Nafile kıl", start, m.GREEN))
	else:
		m.foot.add_child(m.button("Abdest al", wash_first, m.GREEN))

func wash_first() -> void:
	quiet()
	m.set_world("town")
	m.outside.enter(stool() + (stool() - fountain()).normalized() * 0.7, 0.0)
	wash()

func give(n: int) -> void:
	m.toast("Allah kabul etsin." if Game.charity(n) else "Paran yetmiyor.")

## Saf tutulur; vakit namazında cemaat de vardır.
func start() -> void:
	phase = "namaz"
	t = 0
	said = 0
	row = []
	var i := Game.vakit()
	# Kadınlar arka safta durur.
	me.position = Vector3(0, 0, SAF + 1.53 if me.girl else SAF)
	if i >= 0 and not Game.prayed(i):
		var list := [["riza", 0.0, SAF - 1.53 * 2], ["y6", -0.92, SAF], ["haydar", 0.92, SAF], ["kemal", 1.84, SAF], ["bekir", -1.84, SAF]]
		if me.girl:
			list = [list[0], ["y6", -0.46, SAF], ["haydar", 0.46, SAF], ["kemal", 1.38, SAF], ["bekir", -1.38, SAF], ["y1", 0.92, SAF + 1.53, Color("6b2f3a")], ["y1", -0.92, SAF + 1.53, Color("2f4a5c")]]
		for q in list:
			var h := Human.new().build(q[0])
			m.world.add_child(h)
			unshod(h, q[0], not h.girl)
			if q.size() > 3:
				Dress.scarf(h, q[3])
			h.position = Vector3(q[1], 0, q[2])
			h.rotation.y = PI
			h.set_meta("late", 0.0 if q[0] == "riza" else 0.35 + absf(q[1]) * 0.09)
			row.append(h)
	m.draw_screen()
	m.foot.add_child(m.button("Geç", finish, m.PETROL))
	utter(niyet(i if not row.is_empty() else -1), me.who)

func finish() -> void:
	if phase == "abdest":
		quiet()
		Game.wash_up()
		m.outside.enter(stool() + (stool() - fountain()).normalized() * 0.7, PI)
		m.toast("Abdestin var. Cami kapısı karşıda.")
	elif phase == "namaz":
		Game.pray()
		m.curtain("Allah kabul etsin", leave)
		phase = "bitti"

func step(dt: float) -> void:
	t += dt
	var cam: Camera3D = m.cam
	cam.near = 0.05
	cam.fov = 50
	if phase == "abdest":
		if not is_instance_valid(me):
			return
		var q := pose_at(WASH, t)
		# Eller suyun altında hafifçe oynar.
		var wob := Vector3(sin(t * 7) * 0.012, cos(t * 5) * 0.012, sin(t * 6) * 0.015)
		q.w += wob
		q.r -= wob
		apply(me, q)
		m.world.city.step(dt, me.position)
		var d := (fountain() - stool()).normalized()
		var side := d.cross(Vector3.UP)
		var a := me.position + Vector3(0, 0.75, 0) + d * 0.3
		cam.look_at_from_position(a - d * (0.9 - t * 0.02) + side * (2.3 - t * 0.03) + Vector3(0, 0.55, 0), a)
		m.frame(0)
		if t > length(WASH):
			finish()
		return
	if not is_instance_valid(me):
		return
	_shade()
	var all := length(PRAYER)
	if phase == "namaz":
		apply(me, pose_at(PRAYER, t - 0.35, me.girl))
		for h in row:
			apply(h, pose_at(PRAYER, t - h.get_meta("late"), h.girl))
		var now := index_at(PRAYER, t)
		if now != said:
			said = now
			if WORDS.has(now):
				utter(WORDS[now], "imam" if not row.is_empty() else me.who)
		var k := smoothstep(0.0, 1.0, clampf(t / all, 0, 1))
		var ang := lerpf(0.95, -0.55, k)
		var a := Vector3(0, 0.95, me.position.z - 0.5)
		cam.look_at_from_position(a + Vector3(sin(ang) * 4.6, 0.9 + k * 0.5, cos(ang) * 4.6), a)
		m.frame(0)
		if t > all + 0.4:
			finish()
	elif phase == "":
		var a := Vector3(0, 2.1, -4)
		cam.look_at_from_position(Vector3(-1.4, 1.9, 6.6), a)
		m.frame(4.0)
