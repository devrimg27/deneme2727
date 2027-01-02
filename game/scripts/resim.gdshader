shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled;
// Pencere, tabela ve raf resimleri. Alfası düşük yerler camdır.
#include "sehir.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float lit = 0.0;
// Gece kendi ışığı: tabela, vitrin. home: pencerelerin bir kısmında ışık yanar.
uniform float lit_night = 0.0;
uniform float home = 0.0;
// Dükkân içi gündüz dışarıdan loş görünür.
uniform float dim = 1.0;
// Dükkân içi: ışığı resmin içindedir, dışarının güneşi ona karışmaz (0: kapalı).
uniform float inside = 0.0;
global uniform float ince;

float zar(vec2 p, float k) { return fract(sin(dot(p, vec2(12.99, 78.23)) + k * 37.72) * 43758.5); }

// Camın arkası: her pencerenin kendi perdesi, perde açıksa arkasında derinliği olan bir oda.
vec3 oda(vec2 uv, vec3 goz, vec3 n, vec3 isik, float kivrim) {
	vec2 u = fract(uv * vec2(8.0, 2.0));
	vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n));
	// Pencerenin eni, boyu ve ortası: yer ile resim koordinatının oranından.
	float s = dot(wp, t);
	vec2 a = vec2(dFdx(uv.x), dFdy(uv.x)) * 8.0;
	vec2 b = vec2(dFdx(uv.y), dFdy(uv.y)) * 2.0;
	float en = dot(vec2(dFdx(s), dFdy(s)), a) / max(dot(a, a), 1e-9);
	float boy = dot(vec2(dFdx(wp.y), dFdy(wp.y)), b) / max(dot(b, b), 1e-9);
	vec2 id = floor(vec2(s - en * (u.x - 0.5) + dot(wp, n) * 3.0, wp.y - boy * (u.y - 0.5)) * 2.0 + 0.27);
	float h = zar(id, 0.0);
	float h2 = zar(id, 1.0);
	float h3 = zar(id, 2.0);
	// Oda: bakış ışını yan duvara, tavana, yere ya da arka duvara çarpar.
	vec3 ic = vec3(0.1);
	if (ince > 0.5) {
		vec3 v = normalize(wp - goz);
		vec3 d = vec3(dot(v, t) * sign(en), v.y, max(-dot(v, n), 0.05));
		vec3 p = vec3((u.x - 0.5) * abs(en), (0.5 - u.y) * abs(boy), 0.0);
		vec3 yari = vec3(1.5 + h2, 1.35, 2.2 + 1.6 * h3);
		vec3 w = vec3((sign(d.x) * yari.x - p.x) / (abs(d.x) < 1e-4 ? 1e-4 : d.x), (sign(d.y) * yari.y - p.y) / (abs(d.y) < 1e-4 ? 1e-4 : d.y), yari.z / d.z);
		float k = min(w.x, min(w.y, w.z));
		vec3 q = p + d * k;
		vec3 boya = mix(mix(vec3(0.62, 0.56, 0.45), vec3(0.45, 0.52, 0.5), step(0.5, h2)), vec3(0.6, 0.45, 0.4), step(0.8, h3));
		ic = k == w.y ? (d.y > 0.0 ? vec3(0.66) : vec3(0.2, 0.13, 0.08)) : boya;
		// Arka duvarda dolap ya da koltuk karaltısı
		if (k == w.z) ic *= mix(1.0, 0.3, step(q.y, -0.25 + 0.9 * step(0.5, h)) * step(abs(q.x - (h3 - 0.5)), 0.55));
		ic *= 0.34 * exp(-q.z * 0.55) + 0.05;
	} else {
		ic *= 0.5;
	}
	// Perde: tül boydan boya, iki yana toplanmış, kalın düz perde ya da hiç yok.
	float x = abs(u.x - 0.5) * 2.0;
	float acik = h < 0.42 ? 0.0 : h < 0.72 ? 0.3 + 0.45 * h2 : h < 0.86 ? 2.0 : 0.0;
	float dalga = 0.8 + 0.2 * sin(u.x * (46.0 + 30.0 * h3) + 2.0 * sin(u.x * 11.0 + h * 40.0)) * (1.0 - smoothstep(0.02, 0.09, fwidth(u.x)));
	float ort = smoothstep(acik - 0.02, acik + 0.02, x + 0.03 * sin(u.y * 5.0 + h * 9.0)) * step(acik, 1.5);
	vec3 kumas = h < 0.72 ? vec3(0.66, 0.65, 0.61) : mix(vec3(0.5, 0.42, 0.3), vec3(0.3, 0.14, 0.1), step(0.5, h2));
	float sik = h < 0.72 ? 0.6 + 0.25 * h3 : 0.97; // tülün arkası biraz seçilir
	return mix(ic, kumas * dalga * (0.72 + 0.28 * kivrim), ort * sik) * isik;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sis = fog_at(wp, CAMERA_POSITION_WORLD);
}

void fragment() {
	FOG = sis;
	vec4 c = texture(tex, UV);
	c.rgb = vivid(c.rgb) * mix(dim, 1.0, night);
	float glass = 1.0 - smoothstep(0.4, 0.7, c.a);
	vec3 n = normalize(wn);
	sun = COLOR.a * (1.0 - glass * 0.6);
	float gok = 0.0; // perdeye gökten ve karşı cepheden vuran ışık
	if (home > 0.5 && glass > 0.01 && floor(UV.x * 8.0) + 8.0 * floor(UV.y * 2.0) < 14.5) {
		c.rgb = mix(c.rgb, oda(UV, CAMERA_POSITION_WORLD, n, vec3(0.9), clamp(dot(c.rgb, vec3(3.0)), 0.0, 1.0)), glass);
		gok = glass * (1.0 - night) * (1.0 - 0.35 * hava.z) * (0.75 + 0.6 * COLOR.g);
	}
	ALBEDO = c.rgb;
	EMISSION = c.rgb * (baked(COLOR.rgb) + mix(lit, lit_night, night) + gok * vec3(0.95, 1.0, 1.06));
	if (inside > 0.0) {
		ALBEDO = vec3(0.0);
		EMISSION = c.rgb * (0.12 + pow(dot(c.rgb, vec3(0.3, 0.59, 0.11)), 0.7)) * inside * mix(0.62, 1.0, night); // gündüz dükkânın içi sokaktan loştur
	}
	if (glass > 0.01) {
		float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
		float f = mix(0.26, 0.16, step(0.5, home)) + 0.7 * pow(1.0 - clamp(dot(normalize(CAMERA_POSITION_WORLD - wp), n), 0.0, 1.0), 3.0);
		// Her cam biraz başka açıda durur
		vec3 w = normalize(n + 0.03 * sin(floor(wp / 1.7) * 12.9));
		EMISSION = mix(EMISSION, mirror(CAMERA_POSITION_WORLD, w, 1.0), f * glass);
		ALBEDO *= 1.0 - f * glass;
		if (home * night > 0.01) {
			vec3 q = floor((wp - n * 0.4) / vec3(2.6, 2.95, 2.6));
			float r = fract(sin(dot(q, vec3(12.99, 78.23, 37.72))) * 43758.5);
			// Işık tavandan vurur: camın üstü parlak, altı loştur; perdenin kıvrımları seçilir, kimi perde kapalıdır.
			float s = fract(r * 57.3);
			float up = 1.0 - fract(UV.y * 2.0);
			float room = mix(0.25, 1.0, smoothstep(0.05, 0.95, up)) * mix(0.5, 1.5, smoothstep(0.02, 0.3, lum));
			// Perde aralığı: ortası açık evin içi koyu görünür
			float gap = smoothstep(0.1 + s * 0.12, 0.05 + s * 0.1, abs(fract(UV.x * 8.0) - 0.3 - s * 0.4)) * step(0.45, s);
			room *= 1.0 - 0.7 * gap * smoothstep(0.95, 0.5, up);
			vec3 warm = mix(vec3(1.0, 0.5, 0.17), vec3(1.0, 0.7, 0.4), s);
			EMISSION += mix(warm, vec3(0.45, 0.6, 1.0), step(0.95, r)) * step(0.66, r) * glass * (0.12 + s * 0.34) * room * night * home;
		}
	}
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0) * LIGHT_COLOR / PI;
}
