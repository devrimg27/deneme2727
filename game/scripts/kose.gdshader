shader_type spatial;
render_mode unshaded, shadows_disabled, depth_test_disabled, depth_draw_never, fog_disabled, cull_disabled;
// Köşe gölgesi: ışığın zor girdiği dipler, saçak altları, eşya diplerinin kararması derinlikten bulunur.
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D ekran : hint_screen_texture, filter_linear, repeat_disable;
uniform float guc = 1.0;
uniform float yaricap = 0.55; // metre

void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }

// Motor derinlik resmini yalnız fragment içinde tanır; bu yüzden okuma dışarıda değil, makroda.
vec3 yer(vec2 uv, float d, mat4 inv) {
	vec4 v = inv * vec4(vec3(uv, d) * 2.0 - 1.0, 1.0);
	return v.xyz / v.w;
}
#define AT(q) yer(q, textureLod(depth, q, 0.0).r, INV_PROJECTION_MATRIX)

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec3 p = AT((SCREEN_UV));
	float far = -p.z;
	float o = 0.0;
	if (far < 70.0) {
		// Yüzeyin yönü: iki yandan yakın olanla, kenarlarda bozulmasın.
		vec3 r = AT((SCREEN_UV + vec2(px.x, 0.0))) - p;
		vec3 l = p - AT((SCREEN_UV - vec2(px.x, 0.0)));
		vec3 u = AT((SCREEN_UV + vec2(0.0, px.y))) - p;
		vec3 d = p - AT((SCREEN_UV - vec2(0.0, px.y)));
		vec3 n = cross(abs(r.z) < abs(l.z) ? r : l, abs(u.z) < abs(d.z) ? u : d);
		n /= max(length(n), 1e-9); // sıfıra bölünürse parlama bütün ekranı karartır
		if (dot(n, p) > 0.0) n = -n;
		float reach = yaricap * (1.0 + far * 0.035);
		vec2 k = reach * vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]) * 0.5 / max(far, 0.05);
		k *= min(1.0, 0.16 / max(k.x, k.y));
		// Yan yana dört nokta düzeni dört ayrı yöne bakar; aşağıda ortalamaları alınır, desen kalmaz.
		vec2 yer4 = mod(floor(FRAGCOORD.xy), 2.0);
		float turn = (yer4.x * 2.0 + yer4.y) * 0.6;
		const int N = 12;
		for (int i = 0; i < N; i++) {
			float s = (float(i) + 0.35 + 0.17 * (yer4.x + yer4.y * 2.0)) / float(N);
			float a = turn + float(i) * 2.39996;
			vec3 v = AT((SCREEN_UV + vec2(cos(a), sin(a)) * k * s)) - p;
			float q = dot(v, v);
			float w = max(0.0, 1.0 - q / (reach * reach));
			o += max(0.0, dot(v, n) / sqrt(q + 1e-4) - 0.12 - 0.002 * far) * w;
		}
		o = clamp(o * 2.4 / float(N), 0.0, 1.0) * (1.0 - smoothstep(38.0, 70.0, far));
	}
	vec2 orta = 0.5 - mod(floor(FRAGCOORD.xy), 2.0);
	float ox = o + dFdx(o) * orta.x;
	ox += dFdy(ox) * orta.y;
	o = mix(clamp(ox, 0.0, 1.0), o, step(0.04, fwidth(far) / far));
	// Ekran resmi yalnız adıyla gerekir: motor renk kopyasını da ayırır, yoksa ardından gelen film katmanı siyah okur.
	ALBEDO = min(textureLod(ekran, vec2(0.5), 0.0).rgb, vec3(0.0));
	ALPHA = o * guc * 0.82;
}
