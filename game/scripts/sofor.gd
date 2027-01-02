class_name Sofor
extends Node3D
## Direksiyondaki insanlar. Trafikte donuk, ucuz kopya (tools/make_oturan.gd); oyuncununki canlıdır, elleri simidi tutar ve çevirir.

const SURUCU := ["y5", "y6", "y7", "cengiz", "y4", "y10", "y1"]
const YANDAKI := ["y4", "y7", "y1", "y10", "y5"]
## Oturan kopyanın gözü: ayak hizasından yükseklik ve öne uzaklık.
const GOZ := Vector3(0, 1.27, 0.09)

static func _eye(model: String) -> Vector3:
	var d: Dictionary = CarMeta.M[model]
	# Gözü güneşliğin altında kalır; dar arabada dirseği kapıdan çıkmasın diye biraz ortaya oturur.
	return Vector3(d.steer[0] - 0.58, minf(d.steer[1] + 0.3, d.top - 0.31), signf(d.steer[2]) * minf(absf(d.steer[2]), d.side - 0.41))

static func _doll(pose: String, who: String) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = load("res://models/lunapark/oturan_%s_%s.res" % [pose, who])
	var c := Lunapark._clothes(who)
	for k in n.mesh.get_surface_count():
		n.set_surface_override_material(k, c.get(n.mesh.surface_get_name(k)))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 30.0
	return n

## Trafikteki arabaya sürücü, kimine yolcu.
static func seat(car: Car, c: Dictionary) -> void:
	var model: String = c.model
	var at := _eye(model)
	var n := absi(int(c.id))
	_put(car, "sur", SURUCU[(n * 3 + 1) % SURUCU.size()], at)
	if n % 5 < 2 and absf(at.z) > 0.2 and not c.has("body"):
		_put(car, "yol", YANDAKI[n % YANDAKI.size()], Vector3(at.x - 0.06, at.y - 0.02, -at.z))

static func _put(car: Car, pose: String, who: String, at: Vector3) -> void:
	var d := _doll(pose, who)
	car.chassis.add_child(d)
	d.name = "sofor"
	# Alçak arabada insan biraz küçülmez, koltuğa gömülür; çok alçakta hafifçe ufalır.
	var k := clampf(at.y / 1.1, 0.85, 1.0)
	d.basis = Basis(Vector3.UP, PI / 2).scaled(Vector3.ONE * k)
	d.position = at - d.basis * GOZ

# --- Oyuncunun kendisi ---
var h: Human
var car: Car
var grip := [] # [omuz kemiği, dirsek, el, yan, üst kol boyu, ön kol boyu]
var hub := Vector3.ZERO
var ring := 0.18
var tilt := Vector3.RIGHT
var inside := false

static func drive(c: Car, steer: float, cabin: bool) -> void:
	var n: Sofor = c.chassis.get_node_or_null("surucu")
	if n == null:
		n = Sofor.new()
		n.name = "surucu"
		c.chassis.add_child(n)
		n._sit(c)
	n._hold(steer, cabin)

static func leave(c: Car) -> void:
	if c and is_instance_valid(c) and c.chassis and c.chassis.has_node("surucu"):
		var n := c.chassis.get_node("surucu")
		c.chassis.remove_child(n)
		n.queue_free()

func _sit(c: Car) -> void:
	car = c
	h = Dress.me()
	add_child(h)
	h.stoop = 0.0
	if h.girl:
		if not h.ap.has_animation_library("e"):
			h.ap.add_animation_library("e", Human._lib("erkek")) # kadınların oturma kaydı yok
	h.pose = "e/otur" if h.girl else "otur"
	for i in 12:
		h.step(0.1)
	for s in [["R", -1.0], ["L", 1.0]]:
		h._aim("Bip01 %s Thigh" % s[0], "Bip01 %s Calf" % s[0], Vector3(s[1] * 0.16, 0.2, 1.0))
		h._aim("Bip01 %s Calf" % s[0], "Bip01 %s Foot" % s[0], Vector3(s[1] * 0.04, -0.6, 0.8))
		var bones := ["UpperArm", "Forearm", "Hand"].map(func(k): return h.sk.find_bone("Bip01 %s %s" % [s[0], k]))
		var o := bones.map(func(b): return h.sk.get_bone_global_pose(b).origin)
		grip.append(bones + [s[1], o[0].distance_to(o[1]), o[1].distance_to(o[2]), s[0]])
		# Parmaklar simidi kavrar.
		for f in 5:
			for j in 3:
				var b := h.sk.find_bone("Bip01 %s Finger%s" % [s[0], "%d" % f if j == 0 else "%d%d" % [f, j]])
				if b >= 0:
					h.sk.set_bone_pose_rotation(b, h.sk.get_bone_pose_rotation(b) * Quaternion(Vector3(0, 0, 1), (0.3 if f == 0 else 0.95 if j == 0 else 0.8)))
	var w: Node3D = c.parts.steer
	hub = w.get_meta("home")
	var box: AABB = w.get_meta("box")
	ring = clampf(box.size.z / 2 - 0.015, 0.14, 0.24)
	tilt = c.steer_axis
	if tilt.x > 0:
		tilt = -tilt # sürücüye bakar
	rotation.y = PI / 2
	var eye := c.eye()
	var hd: Vector3 = h.sk.get_bone_global_pose(h.head).origin
	position = eye - basis * (hd + Vector3(0, 0.1, 0.1))
	for m: MeshInstance3D in h.sk.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _hold(steer: float, cabin: bool) -> void:
	if cabin != inside:
		inside = cabin
		_head(not cabin)
	# Çok çevrilince el simidin üstünde kayar.
	var a := tanh(steer * 5.0) * signf(tilt.dot(car.steer_axis))
	var up := tilt.cross(Vector3(0, 0, 1)).normalized()
	if up.y < 0:
		up = -up
	var back := global_transform.affine_inverse() * car.chassis.global_transform
	for g in grip:
		# İnsanın solu arabanın soludur: -z
		var t: float = a - 0.2 * g[3]
		var side := Vector3(0, 0, -g[3])
		var turn := Basis(tilt, t)
		var out := turn * side
		var rim := hub + out * ring
		var wrist := rim + tilt * 0.045 + out * (0.03 if g[3] < 0 else 0.01) - turn * up * 0.05
		var s: Vector3 = h.sk.get_bone_global_pose(g[0]).origin
		var goal := back * wrist
		var d := goal - s
		var l := clampf(d.length(), 0.12, g[4] + g[5] - 0.01)
		d = d.normalized()
		var x: float = (g[4] * g[4] - g[5] * g[5] + l * l) / (2.0 * l)
		var y := sqrt(maxf(g[4] * g[4] - x * x, 0.0))
		var pole := Vector3(g[3] * 0.55, -1.0, -0.1)
		pole = (pole - d * pole.dot(d)).normalized()
		var elbow := s + d * x + pole * y
		h._aim("Bip01 %s UpperArm" % g[6], "Bip01 %s Forearm" % g[6], elbow - s)
		h._aim("Bip01 %s Forearm" % g[6], "Bip01 %s Hand" % g[6], s + d * l - elbow)
		h._aim("Bip01 %s Hand" % g[6], "Bip01 %s Finger2" % g[6], (back.basis * (turn * up * 0.8 - tilt * 0.55 - out * 0.3)).normalized())

## Kabinden bakınca kendi başın görünmez; kolların, gövden görünür.
func _head(on: bool) -> void:
	for m: MeshInstance3D in h.sk.find_children("*", "MeshInstance3D", true, false):
		if m.name == &"SacTel" or m.skin == null:
			m.visible = on
			continue
		for i in m.mesh.get_surface_count():
			var nm: String = m.mesh.surface_get_material(i).resource_name
			if nm == "bas" or nm.begins_with("sac"):
				if not on:
					m.set_meta("yuz%d" % i, m.get_surface_override_material(i))
					m.set_surface_override_material(i, Dress.gone())
				else:
					m.set_surface_override_material(i, m.get_meta("yuz%d" % i, null))
	for n in h.get_meta("extras", []):
		if is_instance_valid(n):
			n.visible = on
