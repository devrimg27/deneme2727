shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled;
// Yayla dağı: arazi (çim, toprak, kaya eğime göre karışır), yol, taş ve ahşap köy evleri, kaya, korkuluk. Işığı köşelerinde pişmiştir (tools/make_dag.py).
#include "sehir.gdshaderinc"
uniform sampler2DArray col : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray nor : repeat_enable, filter_linear_mipmap;
global uniform float ince;
uniform float arazi = 0.0;
uniform float zirve = 0.0; // kışın yükseklerde hiç kalkmayan kar
uniform vec2 ust = vec2(25.0, 95.0); // onun başladığı ve tam tuttuğu yükseklik
const vec3 PAL[9] = {vec3(1.0), vec3(0.42, 0.44, 0.45), vec3(0.2, 0.21, 0.215), vec3(0.72, 0.1, 0.06), vec3(0.78, 0.78, 0.76), vec3(0.66, 0.65, 0.6), vec3(0.72, 0.5, 0.36), vec3(1.5, 1.35, 0.9), vec3(1.15, 1.13, 1.1)};
// Fotoğrafların parlaklığı gerçek yansıtmaya indirilir.
const vec3 CIM = vec3(0.27, 0.285, 0.29);
const vec3 TOP = vec3(0.36, 0.42, 0.5);
const vec3 KAYA = vec3(0.34, 0.335, 0.33);
varying flat vec2 k;
varying flat vec3 pal;
varying float gloss;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sis = fog_at(wp, CAMERA_POSITION_WORLD);
	k = floor(UV2 + 0.5);
	pal = PAL[int(k.y)];
}

void fragment() {
	FOG = arazi > 0.5 ? fog_at(wp, CAMERA_POSITION_WORLD) : sis;
	vec3 n = normalize(wn);
	vec3 c;
	vec3 m = vec3(0.0, 0.0, 1.0);
	vec3 shine = vec3(0.0);
	gloss = 0.0;
	sun = COLOR.a;
	float yakin = 1.0 - smoothstep(25.0, 90.0, distance(wp, CAMERA_POSITION_WORLD));
	float macro = texture(col, vec3(wp.xz / 61.0, 2.0)).g * 0.6 + texture(col, vec3(wp.zx / 23.0, 0.0)).g * 0.4;
	bool yol = false;
	if (arazi > 0.5) {
		vec3 cim = texture(col, vec3(wp.xz / 3.1, 0.0)).rgb;
		// Yakın doku ile geniş doku karışır: tekrar eden desen göze batmaz.
		cim = mix(cim, texture(col, vec3(wp.zx / 13.0, 0.0)).rgb, 0.45) * (0.5 + 1.1 * macro) * CIM;
		vec3 top = texture(col, vec3(wp.xz / 4.3, 2.0)).rgb * TOP;
		vec3 ab = abs(n);
		vec2 yq = ab.x > ab.z ? wp.zy : wp.xy;
		vec3 kq = vec3(yq / 7.0, 1.0);
		vec3 kaya = mix(texture(col, vec3(yq / 37.0, 1.0)).rgb, texture(col, kq).rgb, 0.25 + 0.6 * yakin) * (0.65 + 0.9 * texture(col, vec3(yq / 29.0, 1.0)).g) * KAYA;
		float dik = 1.0 - n.y + (macro - 0.35) * 0.16;
		float kt = smoothstep(0.23, 0.36, dik + 0.12 * (kaya.g - 0.3));
		float tt = smoothstep(0.07, 0.2, dik + 0.2 * (top.g - 0.25)) * 0.85;
		c = mix(mix(cim, top, tt), kaya, kt);
		if (ince > 0.5 && yakin > 0.0) m = mix(texture(nor, vec3(wp.xz / 3.1, tt > 0.5 ? 2.0 : 0.0)).rgb, texture(nor, kq).rgb, kt) * 2.0 - 1.0;
	} else if (k.x > 19.5) {
		c = pal * 0.9;
		if (k.x < 20.5) {
			// Pencere ve su: göğü yansıtır, gece içeride ışık yanar.
			c = vec3(0.03, 0.036, 0.04);
			vec3 eye = normalize(CAMERA_POSITION_WORLD - wp);
			float f = 0.06 + 0.9 * pow(1.0 - clamp(dot(eye, n), 0.0, 1.0), 4.0);
			shine = mirror(CAMERA_POSITION_WORLD, n, 2.0) * f * 1.4;
			float oda = fract(sin(dot(floor(wp / 2.1), vec3(12.9, 78.2, 37.7))) * 43758.5);
			if (n.y < 0.5) shine += vec3(1.5, 0.92, 0.42) * night * step(0.35, oda) * (0.5 + 0.5 * smoothstep(0.0, 1.0, fract(wp.y * 0.7)));
		}
	} else {
		c = texture(col, vec3(UV, k.x)).rgb * pal * (k.x < 1.5 ? 0.4 : 0.62);
		if (k.x > 6.5 && k.x < 7.5) {
			yol = true;
			c = texture(col, vec3(wp.xz / 5.0, 7.0)).rgb;
			float p = texture(col, vec3(wp.xz / 17.0, 2.0)).g;
			c = mix(c, vec3(0.19, 0.187, 0.182), 0.3) * mix(0.26, 0.46, smoothstep(0.1, 0.5, p));
			float u = UV.x;
			// Kenar çizgileri, kesik orta çizgi; sert virajda ve dik yerde düz.
			float gen = fwidth(u);
			float cz = (1.0 - smoothstep(0.05, 0.06 + gen, abs(abs(u) - 3.5))) + (1.0 - smoothstep(0.05, 0.06 + gen, abs(u))) * step(fract(UV.y / 9.0), 0.5);
			c = mix(c, vec3(0.62, 0.61, 0.57) * (0.7 + 0.6 * p), clamp(cz, 0.0, 1.0) * 0.85 * step(24.0, UV.y));
			c = mix(c, texture(col, vec3(wp.xz / 4.3, 2.0)).rgb * TOP, smoothstep(3.55, 3.95, abs(u) + 0.5 * (p - 0.3)));
		} else {
			c *= 0.75 + 0.7 * macro;
			if (k.x < 1.5 && k.y < 7.5) c = mix(c, texture(col, vec3(wp.xz / 3.1, 0.0)).rgb * vec3(0.7, 0.85, 0.5), smoothstep(0.55, 0.95, n.y) * 0.55); // kayanın üstü yosunlu
			if (ince > 0.5) m = texture(nor, vec3(UV, k.x)).rgb * 2.0 - 1.0;
		}
	}
	if (ince > 0.5) {
		vec3 t = abs(n.y) > 0.7 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n));
		vec3 b = cross(n, t);
		NORMAL = normalize((VIEW_MATRIX * vec4(t * m.x + b * m.y + n * max(m.z, 0.25), 0.0)).xyz);
	} else {
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	}
	float kat = clamp(hava.y * (1.0 + wp.y * 0.012) + zirve * smoothstep(ust.x, ust.y, wp.y), 0.0, 1.3);
	float islak = hava.x * smoothstep(0.3, 0.8, n.y);
	if (islak > 0.01) {
		c *= mix(1.0, yol ? 0.56 : 0.78, islak);
		if (yol) {
			vec3 eye = normalize(CAMERA_POSITION_WORLD - wp);
			float fr = 0.08 + 0.9 * pow(1.0 - clamp(dot(eye, n), 0.0, 1.0), 4.0);
			shine += mirror(CAMERA_POSITION_WORLD, normalize(n + vec3(m.x, 0.0, m.y) * 0.08), 2.6) * fr * islak * 0.8;
			gloss = 3.0 * islak * (1.0 - hava.z);
		}
	}
	if (kat > 0.01) {
		float doku = texture(col, vec3(wp.xz / 2.3, 2.0)).g;
		float ort = smoothstep(0.0, 0.45, kat * 1.5 - 0.5 * (1.0 - doku) - 0.3 * (1.0 - macro)) * smoothstep(0.35, 0.72, n.y + 0.12 * (doku - 0.3));
		// Rüzgârın dizdiği dalgalar ve geniş yığıntılar: kar düz beyaz bir örtü değildir.
		float yel = texture(col, vec3(wp.x / 9.0 + wp.z / 31.0, wp.z / 2.6, 2.0)).g;
		float yig = texture(col, vec3(wp.xz / 83.0, 2.0)).g;
		vec3 kar = vec3(0.47, 0.5, 0.55) * (0.62 + 0.32 * doku + 0.3 * yel + 0.55 * yig);
		if (yol) {
			// Dağ yolu tuzlanmaz: iki sıra teker izi.
			float iz = abs(abs(abs(UV.x) - 1.75) - 0.72);
			ort *= 1.0 - 0.5 * (1.0 - smoothstep(0.1, 0.42, iz + 0.3 * (doku - 0.3)));
			kar *= 0.86;
		}
		if (k.x > 19.5 && k.x < 20.5 && arazi < 0.5) ort *= 0.0;
		c = mix(c, kar, ort);
		shine *= 1.0 - ort;
		gloss *= 1.0 - ort;
	}
	c = vivid(c);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * baked(COLOR.rgb) * (0.8 + 0.2 * m.y) + shine;
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0) * LIGHT_COLOR / PI;
	if (gloss > 0.0 && LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 28.0) * gloss * sun * ATTENUATION * LIGHT_COLOR;
	}
}
