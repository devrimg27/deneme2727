shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Son dokunuş: basamaklı kenarları yumuşatır (FXAA), kenarları azıcık karartır, ince film greni ekler.
uniform sampler2D ekran : hint_screen_texture, filter_linear, repeat_disable;
uniform float gren = 0.028;
uniform float kenar = 0.15;

float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

void fragment() {
	vec2 p = SCREEN_PIXEL_SIZE;
	vec2 u = SCREEN_UV;
	vec3 m = textureLod(ekran, u, 0.0).rgb;
	float a = lum(textureLod(ekran, u + vec2(-p.x, -p.y), 0.0).rgb);
	float b = lum(textureLod(ekran, u + vec2(p.x, -p.y), 0.0).rgb);
	float c = lum(textureLod(ekran, u + vec2(-p.x, p.y), 0.0).rgb);
	float d = lum(textureLod(ekran, u + p, 0.0).rgb);
	float e = lum(m);
	float lo = min(e, min(min(a, b), min(c, d)));
	float hi = max(e, max(max(a, b), max(c, d)));
	if (hi - lo > max(0.03, hi * 0.09)) {
		vec2 dir = vec2(-((a + b) - (c + d)), (a + c) - (b + d));
		float r = max((a + b + c + d) * 0.03125, 0.0078);
		dir = clamp(dir / (min(abs(dir.x), abs(dir.y)) + r), -8.0, 8.0) * p;
		vec3 x = 0.5 * (textureLod(ekran, u - dir * 0.16667, 0.0).rgb + textureLod(ekran, u + dir * 0.16667, 0.0).rgb);
		vec3 y = x * 0.5 + 0.25 * (textureLod(ekran, u - dir * 0.5, 0.0).rgb + textureLod(ekran, u + dir * 0.5, 0.0).rgb);
		float l = lum(y);
		m = l < lo || l > hi ? x : y;
	}
	vec2 v = u - 0.5;
	float g = fract(sin(dot(floor(FRAGCOORD.xy * 0.75) + fract(TIME) * 61.0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	COLOR = vec4(m * (1.0 - kenar * smoothstep(0.12, 0.55, dot(v, v) * 1.25)) + g * gren * (1.0 - lum(m) * 0.6), 1.0);
}
