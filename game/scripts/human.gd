class_name Human
extends Node3D
## İskeletli insan. Yürüme, bekleme ve konuşma kemik döndürülerek yapılır; +z yöne bakar.

var sk: Skeleton3D
var bone := {}
var t := 0.0
var speed := 0.0
var talking := 0.0
var look_at_me: Node3D
var phone := false

func build(who: String) -> Human:
	var n: Node3D = load("res://models/insan/%s.glb" % who).instantiate()
	add_child(n)
	sk = n.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count():
		bone[sk.get_bone_name(i)] = i
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.custom_aabb = AABB(Vector3(-0.7, -0.2, -0.8), Vector3(1.4, 2.3, 1.6))
		for s in m.mesh.get_surface_count():
			var mt: BaseMaterial3D = m.mesh.surface_get_material(s)
			if mt.resource_name in ["kumas", "goz"]:
				mt.vertex_color_use_as_albedo = true
				mt.vertex_color_is_srgb = true
			if mt.resource_name == "ten":
				mt.rim_enabled = true
				mt.rim = 0.12
	t = randf() * 10
	step(0)
	return self

func _r(b: String, e: Vector3) -> void:
	sk.set_bone_pose_rotation(bone[b], Quaternion.from_euler(e))

## Kemiklerin durağan yönü dünya eksenleridir: x öne arkaya, z yana.
func step(dt: float) -> void:
	t += dt
	var k := clampf(speed / 1.4, 0, 1)
	var run := clampf((speed - 2.0) / 2.5, 0, 1)
	var ph := fmod(get_meta("ph", 0.0) + dt * speed * lerpf(4.4, 3.0, run), TAU)
	set_meta("ph", ph)
	var br := sin(t * 1.7) * 0.015
	var a := lerpf(0.45, 0.8, run) * k
	for s in ["L", "R"]:
		var p := ph + (0.0 if s == "L" else PI)
		_r("leg" + s, Vector3(-sin(p) * a - 0.05 * k - run * 0.15, 0, 0.0))
		_r("shin" + s, Vector3(maxf(0, sin(p - 1.9)) * lerpf(0.95, 1.5, run) * k + 0.06, 0, 0))
		_r("foot" + s, Vector3(sin(p - 0.5) * 0.22 * k - 0.02, 0, 0))
		var sg := 1.0 if s == "L" else -1.0
		var arm := Vector3(sin(p) * a * 0.75, 0, sg * 0.05)
		var fore := Vector3(-0.22 - 0.25 * k - run * 1.1 - maxf(0, -sin(p)) * 0.3 * k, 0, 0)
		if talking > 0:
			var g := sin(t * 2.6 + sg) * 0.5 + 0.5
			arm = arm.lerp(Vector3(-0.1 - g * 0.2, 0, sg * 0.15), talking)
			fore = fore.lerp(Vector3(-0.95 - g * 0.5, sg * -0.35, 0), talking)
		if phone and s == "R":
			arm = Vector3(-0.65, 0, -0.1)
			fore = Vector3(-1.45, 0.45, 0)
		_r("arm" + s, arm)
		_r("fore" + s, fore)
	_r("hips", Vector3(0, sin(ph) * 0.09 * k, sin(t * 0.6) * 0.012 * (1 - k)))
	_r("spine", Vector3(br + 0.03 * k + run * 0.14, -sin(ph) * 0.07 * k, 0))
	_r("chest", Vector3(br, -sin(ph) * 0.09 * k, 0))
	var h := Vector3(0.05 if phone else 0.0, sin(t * 0.43) * 0.12 * (1 - talking), 0)
	h.x += (0.32 if phone else 0.0) + sin(t * 3.1) * 0.05 * talking
	if look_at_me and is_instance_valid(look_at_me):
		var d := to_local(look_at_me.global_position)
		h.y = clampf(atan2(d.x, d.z), -0.9, 0.9)
	_r("head", h * Vector3(1, 0.65, 1))
	_r("neck", h * Vector3(0.2, 0.35, 0.3))
	sk.position.y = -absf(sin(ph)) * 0.035 * k
