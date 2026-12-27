class_name Skid
extends MultiMeshInstance3D
## Asfaltta kalan teker izleri. Tek çizim; en eski iz yerini yenisine bırakır.

const MAX := 1400
var at := 0
var last := {}

func _init() -> void:
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = Vector2.ONE
	var mt := ShaderMaterial.new()
	mt.shader = Shader.new()
	mt.shader.code = "shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
void fragment() {
	float e = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.82, UV.y);
	float g = 0.72 + 0.28 * step(0.5, fract(UV.y * 4.0));
	ALBEDO = vec3(0.012);
	ALPHA = e * g * COLOR.a;
}"
	q.material = mt
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = q
	multimesh.instance_count = MAX
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-500, -5, -500), Vector3(1000, 20, 1000))

## key: hangi teker. power 0 ise iz kesilir.
func mark(key, p: Vector3, wide: float, power: float) -> void:
	if power < 0.05:
		last.erase(key)
		return
	if not last.has(key) or last[key].distance_to(p) > 1.5:
		last[key] = p
		return
	var d: Vector3 = p - last[key]
	var l := d.length()
	if l < 0.16:
		return
	var x := d / l
	var z := x.cross(Vector3.UP).normalized()
	multimesh.set_instance_transform(at, Transform3D(Basis(x * (l + 0.05), z.cross(x), z * wide), last[key] + d / 2 + Vector3(0, 0.017 + 0.00001 * (at % 300), 0)))
	multimesh.set_instance_color(at, Color(1, 1, 1, clampf(power, 0, 1) * 0.62))
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, at + 1)
	at = (at + 1) % MAX
	last[key] = p
