shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Arabanın altındaki yumuşak temas gölgesi.
uniform vec2 half_size = vec2(2.1, 0.8);
varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	vec2 q = abs(p) - half_size + 0.35;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.35;
	ALBEDO = vec3(0.012, 0.012, 0.016);
	ALPHA = 0.9 * pow(1.0 - smoothstep(-0.45, 0.75, d), 1.6);
}
