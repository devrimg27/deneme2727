shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// Araba altı neonu: gövdenin çevresinden yere taşan ışık. mode: 0 sabit, 1 nefes, 2 gökkuşağı, 3 takip eden ışık.
uniform vec2 half_size = vec2(2.1, 0.8);
uniform vec3 color : source_color = vec3(1.0);
uniform int mode = 0;
uniform bool tube = false;
global uniform float night;
varying vec2 p;
void vertex() { p = VERTEX.xz; }
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
void fragment() {
	vec2 q = abs(p) - half_size + 0.25;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.25;
	float a = tube ? 1.0 : exp(-max(d, 0.0) * 3.4) * smoothstep(-0.75, -0.02, d);
	vec3 c = color;
	float turn = atan(p.y / half_size.y, p.x / half_size.x) / 6.2832;
	if (mode == 1) a *= 0.35 + 0.65 * (0.5 + 0.5 * sin(TIME * 2.2));
	else if (mode == 2) c = hue(tube ? TIME * 0.12 : turn + TIME * 0.12);
	else if (mode == 3) a *= tube ? 0.7 : 0.25 + 0.95 * pow(0.5 + 0.5 * cos((turn - TIME * 0.45) * 12.566), 3.0);
	float edge = tube ? 1.0 : (1.0 - smoothstep(0.75, 1.15, d));
	ALBEDO = c * a * edge * mix(0.8, 1.25, night) * (tube ? 1.6 : 1.0);
}
