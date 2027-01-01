class_name Skid
extends MultiMeshInstance3D
## Asfaltta kalan teker izleri. Tek çizim; izler bir süre sonra solar, en eskisi yerini yenisine bırakır.

const MAX := 1400
## İz bu kadar saniye koyu kalır, sonra bu kadar saniyede silinir.
const KEEP := 18.0
const FADE := 20.0
var at := 0
var last := {}
var now := 0.0
var born := -1.0
var mt := ShaderMaterial.new()
static var prog: Shader # bir kere hazırlanır
const CODE := "shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
uniform float now = 0.0;
varying flat float left;
void vertex() {
	left = clamp((%.1f - (now - INSTANCE_CUSTOM.x)) / %.1f, 0.0, 1.0);
}
void fragment() {
	float e = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.82, UV.y);
	float g = 0.72 + 0.28 * step(0.5, fract(UV.y * 4.0));
	ALBEDO = COLOR.rgb;
	ALPHA = e * g * COLOR.a * left;
}"

func _init() -> void:
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = Vector2.ONE
	if prog == null:
		prog = Shader.new()
		prog.code = CODE % [KEEP + FADE, FADE]
	mt.shader = prog
	q.material = mt
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = q
	multimesh.instance_count = MAX
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-500, -5, -500), Vector3(1000, 20, 1000))

func _process(dt: float) -> void:
	if multimesh.visible_instance_count == 0:
		return
	now += dt
	# Son iz de silindiyse hepsi atılır, sayaç başa döner.
	if now - born > KEEP + FADE:
		multimesh.visible_instance_count = 0
		at = 0
		now = 0.0
	mt.set_shader_parameter("now", now)

## key: hangi teker. power 0 ise iz kesilir.
func mark(key, p: Vector3, wide: float, power: float, dirt := false) -> void:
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
	multimesh.set_instance_color(at, Color(0.07, 0.045, 0.025, clampf(power, 0, 1) * 0.75) if dirt else Color(0.012, 0.012, 0.012, clampf(power, 0, 1) * 0.62))
	multimesh.set_instance_custom_data(at, Color(now, 0, 0))
	born = now
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, at + 1)
	at = (at + 1) % MAX
	last[key] = p
