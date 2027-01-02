shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Araba camı: düz bakınca içerisi, yandan bakınca sokak görünür.
#include "araba.gdshaderinc"
uniform vec4 tint : source_color = vec4(0.03, 0.045, 0.05, 0.42);
uniform sampler2D col : source_color, hint_default_black;
uniform float clear_ = 1.0;
varying float a;
// Kaza çatlağı: xyz arabanın içinde vurulan nokta, w açık mı.
uniform vec4 crack = vec4(0.0);
varying vec3 lp;
varying float front; // yan camlar çatlamaz
uniform float damla = 1.0;
global uniform sampler2D desen : filter_linear_mipmap, repeat_enable;

float shatter() {
	vec2 p = vec2(lp.z - crack.z, (lp.y - crack.y) * 1.35);
	float r = length(p);
	float far = 1.0 - smoothstep(0.35, 0.95, r);
	if (far <= 0.0) return 0.0;
	float n = 15.0;
	float spin = atan(p.y, p.x) / TAU * n + sin(r * 21.0) * 0.16 + sin(r * 47.0) * 0.06;
	float id = floor(spin);
	float h = fract(sin(mod(id, n) * 91.7) * 437.5);
	float spoke = (0.5 - abs(fract(spin) - 0.5)) * r * TAU / n;
	float ring = abs(fract(r * (7.0 + h * 2.0) + h) - 0.5) / 8.0;
	float w = 0.0022 + fwidth(r) * 0.4;
	float l = 1.0 - smoothstep(w * 0.5, w * 1.6, spoke);
	l = max(l, (1.0 - smoothstep(w * 0.4, w * 1.4, ring)) * step(r, 0.2 + h * 0.4));
	l = max(l, 0.85 * (1.0 - smoothstep(0.02, 0.07, r)));
	return l * far;
}

void vertex() {
	VERTEX -= NORMAL * 0.003; // direklerle aynı düzlemde beneklenmesin
	WORLD_VARYINGS
	lp = VERTEX;
	front = abs(NORMAL.z); }

void fragment() {
	vec3 nn = normalize(wn);
	float nv = dot(nn, normalize(CAMERA_POSITION_WORLD - wp));
	if (!FRONT_FACING) {
		// İçeriden: ince toz, parmak izi; ön camda torpidonun soluk yansıması.
		ALBEDO = tint.rgb;
		ALPHA = tint.a * 0.15;
		vec2 tz = (front < 0.8 ? lp.zy : lp.xy);
		float kir = textureLod(desen, tz * 0.11, 1.5).r * textureLod(desen, tz * vec2(0.31, 0.19) + 0.37, 1.0).r;
		float on_ = front < 0.8 && lp.x > 0.0 ? 1.0 : 0.0;
		float bak = normalize(wp - CAMERA_POSITION_WORLD).y;
		float yans = on_ * (1.0 - smoothstep(-0.22, 0.1, bak));
		float tul = (kir * 0.05 + yans * 0.045) * smoothstep(0.02, 0.3, car_env_gain);
		EMISSION = vec3(1.5, 1.45, 1.36) * car_env_gain * tul / max(ALPHA + tul, 0.02);
		ALPHA += tul;
		SPECULAR = 0.0;
		a = 0.0;
	} else {
		float f = schlick(nv, 0.09);
		vec3 e = env_ref(CAMERA_POSITION_WORLD, nn, 0.0);
		a = clamp(tint.a + f * 0.9, 0.0, 0.98);
		ALBEDO = tint.rgb;
		SPECULAR = 0.0;
		ROUGHNESS = 1.0;
		EMISSION = e * f / max(a, 0.05);
		ALPHA = a;
	}
	// Yağmur damlaları: cam ıslanır, silecek geçtiği yayı temizler (damla: son geçişten beri biriken).
	float yag = max(hava.w, hava.x * 0.3) * (front < 0.8 ? damla : 1.0);
	if (!FRONT_FACING && hava.w > 0.01 && yag > 0.02) {
		vec2 q = (front < 0.8 ? lp.zy : lp.xy) * vec2(46.0, 34.0);
		q.y += TIME * (front < 0.8 ? 0.05 : 0.25) * (0.4 + fract(sin(floor(q.x) * 12.9) * 437.5));
		vec2 g = floor(q);
		float h = fract(sin(dot(g, vec2(12.99, 78.23))) * 43758.5);
		vec2 f = fract(q) - 0.5 - (vec2(fract(h * 17.0), fract(h * 53.0)) - 0.5) * 0.5;
		float r = 0.12 + 0.2 * fract(h * 91.0);
		float l = length(f * vec2(1.0, 0.8));
		float ic = smoothstep(r, r * 0.6, l) * step(h, yag);
		ALBEDO = mix(ALBEDO, mix(vec3(0.1, 0.12, 0.13), vec3(0.75, 0.8, 0.84) * (car_env_gain + 0.05), smoothstep(-r, r, -f.y)), ic);
		ALPHA = max(ALPHA, ic * 0.55);
		ALPHA = max(ALPHA, yag * 0.1);
	}
	if (crack.w > 0.5 && front < 0.8 && lp.x > crack.x - 1.0) {
		float s = shatter();
		ALBEDO = mix(ALBEDO, vec3(0.86, 0.92, 0.94), s);
		ALPHA = max(ALPHA, s * 0.9);
	}
}

void light() {
	float nh = clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0);
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += min(ggx(nh, 0.03), 40.0) * 0.06 * step(0.01, a) * ATTENUATION * LIGHT_COLOR;
}
