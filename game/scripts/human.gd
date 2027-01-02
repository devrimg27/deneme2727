class_name Human
extends Node3D
## İskeletli insan (Microsoft Rocketbox). Hareketler gerçek hareket kayıtlarıdır; +z yöne bakar.

const WOMEN := ["nurten", "ece", "sultan", "y1", "y2", "y3", "y9", "kadin", "ortulu", "gelin_elif", "gelin_kadin", "gelin_ortulu", "kiz"]
## Çocukların kalça yüksekliği büyüklerinkine göre: hareket kaydı bu oranda alçalır.
const KIDS := {"kiz": 0.757 / 0.923, "oglan": 0.707 / 0.895}
## Yürüyüş kaydının kendi hızı (m/sn): ayak kaymasın diye oynatma hızı buna göre ayarlanır.
const PACE := {"yuru": [1.01, 1.21], "yuru2": [1.35, 1.32], "gez": [0.69, 1.21], "kos": [2.88, 2.77]}
static var libs := {}

var sk: Skeleton3D
var ap: AnimationPlayer
var girl := false
var t := 0.0
var speed := 0.0
var talking := 0.0
var look_at_me: Node3D
var phone := false
## Dururken oynayan hareket: dur, bekle, dusun, comel, ara, sinir...
var pose := ""
var once := ""
var head := -1
var jaw := -1
var lids := []
var yaw := 0.0
var idle := "dur"
var walk := "yuru"
var talk_as := "konus"

static var _deriler := {}
## Ten ve kumaş malzemesi: aynı kişinin bütün kopyaları paylaşır.
static func _deri(src: BaseMaterial3D, who: String, ten: bool) -> ShaderMaterial:
	var k := [src.albedo_texture, ten]
	if not _deriler.has(k):
		var n := ShaderMaterial.new()
		n.shader = preload("res://scripts/insan.gdshader")
		n.set_shader_parameter("tex", src.albedo_texture)
		n.set_shader_parameter("nrm", src.normal_texture)
		n.set_shader_parameter("ten", ten)
		if ten:
			n.set_shader_parameter("isil", load("res://models/insan/%s_isil.jpg" % who))
		_deriler[k] = n
	return _deriler[k]

## Saç iki kat çizilir: önce dolu yeri, sonra ince uçları.
static func _sac(src: BaseMaterial3D) -> ShaderMaterial:
	if not _deriler.has(src.albedo_texture):
		var n := ShaderMaterial.new()
		n.shader = preload("res://scripts/sac.gdshader")
		n.set_shader_parameter("tex", src.albedo_texture)
		var u := ShaderMaterial.new()
		u.shader = preload("res://scripts/sac_uc.gdshader")
		u.set_shader_parameter("tex", src.albedo_texture)
		n.next_pass = u
		_deriler[src.albedo_texture] = n
	return _deriler[src.albedo_texture]

## Düğün hareketleri (alkış, sevinç, oyun) yalnız gerekince yüklenir.
static func party() -> void:
	if libs.has("sen"):
		return
	libs["sen"] = true
	for sex in ["erkek", "kadin"]:
		var n: Node = Kit.scene("res://models/insan/hareket_sen_%s.glb" % sex).instantiate()
		_clips(n, _lib(sex))
		n.free()
	for k in KIDS:
		if libs.has(k):
			_shrink(k, _lib("kadin" if k in WOMEN else "erkek"), libs[k])

static func _shrink(sex: String, big: AnimationLibrary, kid: AnimationLibrary) -> void:
	for k in big.get_animation_list():
		if kid.has_animation(k):
			continue
		var an: Animation = big.get_animation(k).duplicate()
		for i in an.get_track_count():
			if an.track_get_type(i) == Animation.TYPE_POSITION_3D:
				for j in an.track_get_key_count(i):
					an.track_set_key_value(i, j, an.track_get_key_value(i, j) * KIDS[sex])
		kid.add_animation(k, an)

static func _clips(n: Node, l: AnimationLibrary) -> void:
	var a: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	for k in a.get_animation_list():
		if l.has_animation(k):
			continue
		var an: Animation = a.get_animation(k).duplicate()
		an.loop_mode = Animation.LOOP_NONE if k in ["hayir", "evet", "omuz"] else Animation.LOOP_LINEAR
		for i in an.get_track_count():
			an.track_set_path(i, NodePath("Skeleton3D:" + String(an.track_get_path(i).get_concatenated_subnames())))
		l.add_animation(k, an)

static func _lib(sex: String) -> AnimationLibrary:
	if not libs.has(sex):
		if KIDS.has(sex):
			var kid := AnimationLibrary.new()
			var big := _lib("kadin" if sex in WOMEN else "erkek")
			_shrink(sex, big, kid)
			libs[sex] = kid
			return kid
		var n: Node = Kit.scene("res://models/insan/hareket_%s.glb" % sex).instantiate()
		var l := AnimationLibrary.new()
		_clips(n, l)
		n.free()
		libs[sex] = l
	return libs[sex]

## Ayağın basacağı yükseklik: World.ground gibi bir işlev. Boşsa düz zemin.
var floor_at := Callable()
var legs := []
var feet := [0.0, 0.0]
var debt := 0.0
## Ayak yere değince çağrılır (hangi ayak).
var foot := Callable()
var reach := [0.0, 0.0]
var ahead := [false, false]

## Modelin adı.
var who := ""

func build(name_: String) -> Human:
	_build(name_)
	if who == "y1": # başörtülü komşular oyuncunun başörtülü hâline benzemesin
		var t: Array = [["Beyaz", "Lacivert"], ["Mavi", "Siyah"], ["Pembe", "Gri"], ["Bej", "Haki"], ["Yeşil", "Siyah"]][randi() % 5]
		Dress.swap(self, ["gomlek", "uzun"], "", Dress.PLAIN.merged({"ust": t[0], "alt": t[1]}, true))
		Dress.scarf(self, Color(["5b6f8c", "8a5a6b", "6e7f5a", "b59a72", "7a5c86"][randi() % 5]))
	return self

func _build(name_: String) -> Human:
	who = name_
	var n: Node3D = Kit.scene("res://models/insan/%s.glb" % who).instantiate()
	add_child(n)
	girl = who in WOMEN
	sk = n.find_children("*", "Skeleton3D", true, false)[0]
	head = sk.find_bone("Bip01 Head")
	jaw = sk.find_bone("Bip01 MJaw")
	belly = sk.find_bone("Bip01 Spine1")
	stoop = randf_range(-0.035, 0.07)
	for b in ["Bip01 REyeBlinkTop", "Bip01 LEyeBlinkTop", "Bip01 REye", "Bip01 LEye"]:
		lids.append(sk.find_bone(b))
	for s in ["L", "R"]:
		legs.append(["Thigh", "Calf", "Foot"].map(func(b): return sk.find_bone("Bip01 %s %s" % [s, b])))
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		# Godot 4.6'dan beri gövde iskelete kendiliğinden bağlanmaz: bağlanmazsa kollar açık donar, yürümeden kayar.
		if m.skin != null:
			m.skeleton = m.get_path_to(sk)
		m.custom_aabb = AABB(Vector3(-0.9, -0.2, -0.9), Vector3(1.8, 2.3, 1.8))
		for s in m.mesh.get_surface_count():
			var mt: BaseMaterial3D = m.mesh.surface_get_material(s)
			mt.metallic_specular = 0.35
			if mt.resource_name.begins_with("sac"):
				mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mt.alpha_scissor_threshold = 0.4
				mt.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
				mt.cull_mode = BaseMaterial3D.CULL_DISABLED
				mt.roughness = 0.52
				if not World.lite:
					m.set_surface_override_material(s, _sac(mt))
			elif mt.resource_name == "duvak":
				mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mt.cull_mode = BaseMaterial3D.CULL_DISABLED
			elif mt.resource_name == "etek":
				mt.cull_mode = BaseMaterial3D.CULL_DISABLED
			elif mt.resource_name == "bas" or not World.lite:
				m.set_surface_override_material(s, _deri(mt, who, mt.resource_name == "bas"))
				if mt.resource_name == "bas" and not World.lite and SacTel.has(who):
					SacTel.add(m, s, who)
	ap = AnimationPlayer.new()
	sk.get_parent().add_child(ap)
	ap.root_node = NodePath("..")
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ap.add_animation_library("", _lib(who if KIDS.has(who) else "kadin" if girl else "erkek"))
	t = randf() * 10
	idle = ["dur", "dur2", "bak" if girl else "dur3"].pick_random()
	walk = ["yuru", "yuru2"].pick_random()
	talk_as = ["konus", "konus2"].pick_random()
	_play(idle)
	ap.advance(randf() * 6)
	step(0)
	return self

func _play(k: String, rate := 1.0) -> void:
	if not ap.has_animation(k):
		k = {"bekle": "bak", "ara": "mesaj", "sinir": "kiz", "calis": "dusun"}.get(k, "dur")
	if ap.current_animation != k:
		ap.play(k, 0.28)
	ap.speed_scale = rate

## Bir kerelik jest: evet, hayir, omuz.
func gesture(k: String) -> void:
	if ap.has_animation(k):
		once = k
		ap.play(k, 0.2)

## Araba çarptı: kemikleri Savrul yönetir, hareket kaydı durur.
var limp := false

func step(dt: float) -> void:
	if limp:
		return
	t += dt
	if once != "" and (ap.current_animation != once or speed > 0.1):
		once = ""
	if once != "":
		ap.speed_scale = 1.0
	elif speed > 2.1:
		_play("kos", speed / PACE.kos[int(girl)])
	elif speed > 0.12:
		_play(walk, clampf(speed / PACE[walk][int(girl)], 0.6, 1.7))
	elif talking > 0.4 and not pose.ends_with("otur"):
		_play("kiz" if pose == "sinir" else talk_as)
	elif phone:
		_play("mesaj")
	else:
		_play(pose if pose != "" else idle)
	ap.advance(dt)
	if pose == "tavan" and speed < 0.1 and talking < 0.4:
		_overhead()
	_brolly()
	if foot.is_valid():
		_steps()
	var hold := ap.current_animation in ["mesaj", "ara"]
	if hold and handset == null:
		_handset()
	if handset:
		handset.visible = hold
	# Baş, konuştuğu kişiye döner; ağız ve göz kapakları oynar.
	var to := 0.0
	if look_at_me and is_instance_valid(look_at_me) and not phone:
		var d := to_local(look_at_me.global_position)
		to = clampf(atan2(d.x, d.z), -1.0, 1.0)
		if absf(atan2(d.x, d.z)) > 2.0:
			to = 0.0
	yaw = lerpf(yaw, to, minf(1, dt * 4))
	if absf(yaw) > 0.01:
		var g := sk.get_bone_global_pose(head)
		var up := g.basis.inverse() * Vector3.UP
		sk.set_bone_pose_rotation(head, sk.get_bone_pose_rotation(head) * Quaternion(up.normalized(), yaw * 0.8))
	_eyes(dt)
	# Herkesin duruşu kendine: kimi hafif kambur, kimi dik; dönerken gövde içe yatar.
	if belly >= 0:
		var turn := wrapf(global_rotation.y - heading, -PI, PI) / maxf(dt, 0.001) if dt > 0.0 and is_inside_tree() else 0.0
		heading = global_rotation.y if is_inside_tree() else 0.0
		lean = lerpf(lean, clampf(turn, -2.0, 2.0) * minf(speed, 3.0) * 0.022, minf(1.0, dt * 5.0))
		var pb := sk.get_bone_global_pose(sk.get_bone_parent(belly)).basis.orthonormalized().inverse()
		sk.set_bone_pose_rotation(belly, Quaternion((pb * Vector3.RIGHT).normalized(), stoop) * Quaternion((pb * Vector3.BACK).normalized(), -lean) * sk.get_bone_pose_rotation(belly))
	if floor_at.is_valid():
		_ground(dt)
	if jaw >= 0:
		var o := talking * (0.035 + 0.04 * sin(t * 13) + 0.03 * sin(t * 7.3))
		sk.set_bone_pose_rotation(jaw, sk.get_bone_rest(jaw).basis.get_rotation_quaternion() * Quaternion(AX, maxf(0, o)))

var belly := -1
var stoop := 0.0
var lean := 0.0
var heading := 0.0
var blink := 0.0
var glance := Vector2.ZERO
var gaze := Vector2.ZERO
var gaze_for := 0.0
## Göz kırpma ve kaçamak bakışlar: göz bebekleri bir noktaya takılı kalmaz.
func _eyes(dt: float) -> void:
	blink -= dt
	if blink < -0.16:
		blink = randf_range(1.6, 5.5) if randf() > 0.12 else 0.1
	var shut := maxf(0.0, 1.0 - absf(blink + 0.08) / 0.08) if blink < 0.0 else 0.0
	gaze_for -= dt
	if gaze_for < 0.0:
		gaze_for = randf_range(0.5, 2.6)
		glance = Vector2(randf_range(-0.2, 0.2), randf_range(-0.09, 0.07)) * (0.35 if look_at_me or talking > 0.0 else 1.0)
	gaze = gaze.lerp(glance, minf(1.0, dt * 22.0))
	for i in 4:
		var b: int = lids[i]
		if b < 0:
			continue
		var pr := sk.get_bone_global_rest(sk.get_bone_parent(b)).basis.orthonormalized().inverse()
		if i < 2:
			# Kapağın kemiği kirpiğin üstündedir: göz yuvarının önünden aşağı iner; bakış inince biraz da o iner.
			sk.set_bone_pose_position(b, sk.get_bone_rest(b).origin + pr * Vector3(0, -0.0145, 0.0042) * clampf(shut + maxf(gaze.y, 0.0) * 1.5, 0.0, 1.0))
			continue
		var q := Quaternion((pr * Vector3.UP).normalized(), gaze.x) * Quaternion((pr * Vector3.RIGHT).normalized(), gaze.y)
		sk.set_bone_pose_rotation(b, q * sk.get_bone_rest(b).basis.get_rotation_quaternion())

## Öne uzanan ayak geri dönmeye başladığı an yere basmış demektir.
func _steps() -> void:
	for i in 2:
		var z: float = sk.get_bone_global_pose(legs[i][2]).origin.z
		var fwd: bool = z > reach[i] + 0.002 or (ahead[i] and z > reach[i] - 0.002)
		if ahead[i] and not fwd and speed > 0.3 and z > sk.get_bone_global_pose(legs[1 - i][2]).origin.z:
			foot.call(i)
		ahead[i] = fwd
		reach[i] = z

## Uzaktakiler daha seyrek oynatılır; arada geçen süre birikir. Kameranın arkasındakiler hiç oynatılmaz.
func tick(dt: float, far: float, seen := true) -> void:
	debt += dt
	if debt >= (0.0 if far < 11 else (0.034 if far < 20 else (0.067 if far < 32 else 0.12))) and (seen or debt > 1.0):
		step(minf(debt, 0.25))
		debt = 0.0

## Her ayak kendi altındaki zemine basar: bordürde bir ayak yukarıda, öbürü aşağıda durur.
func _ground(dt: float) -> void:
	var base := global_position.y
	var want := [0.0, 0.0]
	for i in 2:
		var p := global_transform * (sk.transform * sk.get_bone_global_pose(legs[i][2]).origin)
		want[i] = clampf(floor_at.call(p) - base, -0.22, 0.22)
	var k := minf(1, dt * 14)
	for i in 2:
		feet[i] = lerpf(feet[i], want[i], k)
	var low: float = minf(feet[0], feet[1])
	if absf(low) < 0.004 and absf(feet[0] - feet[1]) < 0.008:
		sk.position.y = 0
		return
	sk.position.y = low
	for i in 2:
		if feet[i] - low > 0.008:
			_leg(legs[i], feet[i] - low)

## İki kemikli bacak: bileği up kadar kaldırır, dizi büker.
func _leg(l: Array, up: float) -> void:
	var t0 := sk.get_bone_global_pose(l[0])
	var t1 := sk.get_bone_global_pose(l[1])
	var t2 := sk.get_bone_global_pose(l[2])
	var h := t0.origin
	var a := h.distance_to(t1.origin)
	var b := t1.origin.distance_to(t2.origin)
	var to := t2.origin + Vector3(0, up, 0)
	var d := clampf(h.distance_to(to), 0.05, (a + b) * 0.999)
	var dir := (to - h).normalized()
	var knee := t1.origin - h
	var side := knee - dir * knee.dot(dir)
	if side.length() < 0.01:
		side = Vector3(0, 0, 1)
	var c := clampf((a * a + d * d - b * b) / (2 * a * d), -1, 1)
	var k := h + dir * a * c + side.normalized() * a * sqrt(1 - c * c)
	var b0 := Basis(Quaternion(knee.normalized(), (k - h).normalized())) * t0.basis
	var b1 := Basis(Quaternion((t2.origin - t1.origin).normalized(), (to - k).normalized())) * t1.basis
	var pel := sk.get_bone_global_pose(sk.get_bone_parent(l[0])).basis
	sk.set_bone_pose_rotation(l[0], (pel.inverse() * b0).get_rotation_quaternion())
	sk.set_bone_pose_rotation(l[1], (b0.inverse() * b1).get_rotation_quaternion())
	sk.set_bone_pose_rotation(l[2], (b1.inverse() * t2.basis).get_rotation_quaternion())

## Liftteki arabanın altında çalışır: kollar yukarıda, baş arabaya bakar.
func _overhead() -> void:
	var w := sin(t * 2.6) * 0.5 + sin(t * 0.7)
	for s in [["R", -0.16 + 0.03 * w, 0.16 + 0.05 * w], ["L", 0.2, 0.3]]:
		_aim("Bip01 %s UpperArm" % s[0], "Bip01 %s Forearm" % s[0], Vector3(s[1] * 1.7, 0.75, 0.62))
		_aim("Bip01 %s Forearm" % s[0], "Bip01 %s Hand" % s[0], Vector3(-s[1] * 0.5, 1.0, s[2]))
	var g := sk.get_bone_global_pose(head)
	sk.set_bone_pose_rotation(head, sk.get_bone_pose_rotation(head) * Quaternion((g.basis.orthonormalized().inverse() * Vector3.LEFT).normalized(), 0.55))

## Kemiği, ucundaki kemik dir yönüne gelecek biçimde çevirir (iskelet uzayı).
func _aim(a: String, b: String, dir: Vector3) -> void:
	var i := sk.find_bone(a)
	var k := sk.find_bone(b)
	if i < 0 or k < 0:
		return
	var g := sk.get_bone_global_pose(i)
	var now := (sk.get_bone_global_pose(k).origin - g.origin).normalized()
	var to := Basis(Quaternion(now, dir.normalized())) * g.basis.orthonormalized()
	var par := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.orthonormalized()
	sk.set_bone_pose_rotation(i, (par.inverse() * to).get_rotation_quaternion())

## Yağmurda şemsiye: n kimin hangi renkle çıktığı, eksi ise şemsiyesi yoktur.
static var rain := false
var brolly := -1
var _umb: Node3D
func _brolly() -> void:
	var on := rain and brolly >= 0 and not pose.ends_with("otur") and not phone and once == ""
	if _umb:
		_umb.visible = on
	if not on:
		return
	if _umb == null:
		_umb = Yagis.umbrella(brolly)
		add_child(_umb)
	_aim("Bip01 R UpperArm", "Bip01 R Forearm", Vector3(-0.22, -0.9, 0.42))
	_aim("Bip01 R Forearm", "Bip01 R Hand", Vector3(0.2, 0.72, 0.55))
	var i := sk.find_bone("Bip01 R Hand")
	if i >= 0:
		_umb.position = to_local(sk.global_transform * sk.get_bone_global_pose(i).origin)
		_umb.rotation = Vector3(0.08, 0, -0.24 + 0.02 * sin(t * 2.0))

var handset: Node3D

## Sağ elin avucundaki telefon.
func _handset() -> void:
	handset = BoneAttachment3D.new()
	handset.bone_name = "Bip01 R Hand"
	sk.add_child(handset)
	var b := MeshInstance3D.new()
	var x := BoxMesh.new()
	x.size = Vector3(0.15, 0.075, 0.009)
	var k := StandardMaterial3D.new()
	k.albedo_color = Color("15181c")
	k.roughness = 0.2
	x.material = k
	b.mesh = x
	# Avuç, el kemiği ile orta parmağın arasındadır.
	var f := sk.find_bone("Bip01 R Finger2")
	var mid := sk.get_bone_rest(f).origin if f >= 0 else Vector3(0.09, 0, 0)
	b.position = mid * 0.95 + Vector3(0, 0.03, 0)
	handset.add_child(b)

static var AX := Vector3(0, 0, 1)
