shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled;
// Duvar, çatı ve zemin: fotoğraf katmanları + boya rengi + pişmiş ışık.
#include "sehir.gdshaderinc"
uniform sampler2DArray col : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray nor : repeat_enable, filter_linear_mipmap;
uniform sampler2D glow : source_color, filter_linear;
uniform sampler2D shade : filter_linear;
uniform bool ground = false;
// 1: taşın ve sıvanın kabartması çizilir, 0: zayıf telefon için sade yüzey.
global uniform float ince;
varying float gloss;
const vec3 PAL[30] = {vec3(1.000, 1.000, 1.000), vec3(0.852, 0.755, 0.547), vec3(0.774, 0.646, 0.442), vec3(0.718, 0.547, 0.349), vec3(0.681, 0.442, 0.313), vec3(0.563, 0.325, 0.247), vec3(0.612, 0.681, 0.612), vec3(0.401, 0.516, 0.456), vec3(0.456, 0.579, 0.681), vec3(0.279, 0.375, 0.456), vec3(0.832, 0.793, 0.718), vec3(0.547, 0.516, 0.456), vec3(0.755, 0.579, 0.516), vec3(0.349, 0.302, 0.237), vec3(0.893, 0.832, 0.456), vec3(0.218, 0.237, 0.218), vec3(0.056, 0.061, 0.066), vec3(0.112, 0.119, 0.126), vec3(0.349, 0.029, 0.020), vec3(0.023, 0.119, 0.218), vec3(0.029, 0.119, 0.056), vec3(0.531, 0.237, 0.006), vec3(0.893, 0.893, 0.852), vec3(0.106, 0.036, 0.011), vec3(0.319, 0.349, 0.367), vec3(0.130, 0.290, 0.310), vec3(0.560, 0.320, 0.150), vec3(0.560, 0.360, 0.330), vec3(0.680, 0.520, 0.270), vec3(0.230, 0.370, 0.480)};
varying flat vec2 k;
varying flat vec3 pal;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sis = fog_at(wp, CAMERA_POSITION_WORLD);
	k = floor(UV2 + 0.5);
	pal = PAL[int(k.y)];
	if (!ground && abs(wn.y) < 0.5) {
		// Yıllanmış boya: renk güneşte solar, beyaz sararıp grileşir.
		float l = dot(pal, vec3(0.3, 0.59, 0.11));
		float m = max(pal.r, max(pal.g, pal.b));
		float sat = (m - min(pal.r, min(pal.g, pal.b))) / max(m, 0.01);
		pal = mix(vec3(l), pal, 1.0 - 0.58 * smoothstep(0.22, 0.6, sat) * step(0.12, m));
		pal *= mix(vec3(1.0), vec3(0.62, 0.6, 0.565), smoothstep(0.55, 0.85, l) * step(3.5, k.x) * step(k.x, 5.5)); // yalnız sıva ve beton: taşın, tuğlanın rengi fotoğrafındadır
		pal = max(pal, vec3(0.135, 0.13, 0.125) * (abs(k.x - 5.0) > 0.5 ? 2.4 : 1.0)); // güneşte kara taş bile bozarır; ince doğramalar koyu kalır
	}
}

void fragment() {
	FOG = ground ? fog_at(wp, CAMERA_POSITION_WORLD) : sis; // zeminin üçgenleri büyük: köşeden hesap tutmaz
	vec3 uv = vec3(UV, k.x);
	vec3 c = texture(col, uv).rgb * pal;
	vec3 n = normalize(wn);
	// Duvarda leke yukarıdan aşağı akar, yağmur izi gibi; dibi topraktan kirlenir.
	bool upright = abs(n.y) < 0.5;
	float macro = texture(col, vec3(upright ? vec2((wp.x + wp.z) / 9.0, wp.y / 47.0) : wp.xz / 41.0 + wp.y / 29.0, 4.0)).g;
	if (!ground && abs(k.x - 10.0) < 0.5) {
		c = c * 1.5 + 0.035; // cilalı granit kapkara kalmaz, göğü biraz tutar
	}
	c *= 0.72 + macro * 0.85;
	if (upright) {
		c *= mix(vec3(0.62, 0.58, 0.53), vec3(1.0), smoothstep(0.0, 1.5, wp.y + macro * 0.7));
		// Yağmurun duvardan indirdiği is: ince uzun akıntılar, yer yer koyulaşır.
		float run = texture(col, vec3((wp.x + wp.z) / 2.3, wp.y / 21.0, 4.0)).g;
		float wet = smoothstep(0.5, 0.18, run) * smoothstep(0.62, 0.3, macro);
		c *= mix(vec3(1.0), vec3(0.6, 0.575, 0.54), wet * 0.8);
		if (!ground && k.x > 3.5 && k.x < 5.5) {
			// Sıva yaması: sonradan sürülmüş, tonu tutmayan parçalar; altından gri sıva çıkan dökükler.
			float yama = smoothstep(0.03, 0.05, macro - run * 0.62);
			c *= mix(vec3(1.0), vec3(0.86, 0.875, 0.89), yama);
			float dok = smoothstep(0.13, 0.1, run * 0.6 + macro * 0.4) * smoothstep(0.02, 0.3, wp.y);
			c = mix(c, vec3(0.3, 0.285, 0.265) * (0.6 + run), dok * 0.75);
		}
	}
	vec3 m = vec3(0.0, 0.0, 1.0);
	if (ince > 0.5) {
		m = texture(nor, uv).rgb * 2.0 - 1.0;
		vec3 t = abs(n.y) > 0.7 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n));
		vec3 b = cross(n, t);
		NORMAL = normalize((VIEW_MATRIX * vec4(t * m.x + b * m.y + n * max(m.z, 0.2), 0.0)).xyz);
	} else {
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	}
	vec3 e;
	vec3 shine = vec3(0.0);
	gloss = 0.0;
	if (ground) {
		vec2 g = mapuv(wp.xz);
		vec3 q = textureLod(glow, g, 0.0).rgb;
		e = baked(q);
		sun = textureLod(shade, g, 0.0).r;
		if (k.x < 0.5 || k.x > 15.5) {
			// Asfalt: yamalar, lekeler, tekerlek izi
			float p = texture(col, vec3(wp.xz / 17.0, 1.0)).g;
			c = mix(c, vec3(0.19, 0.187, 0.182), 0.3) * mix(0.3, 0.56, smoothstep(0.1, 0.5, p));
			// Yağ damlaları ve eski su izleri: gelişigüzel, koyu ve yumuşak.
			float o = texture(col, vec3(wp.zx / 6.3 + 0.37, 4.0)).g * texture(col, vec3(wp.xz / 2.7, 4.0)).g;
			c *= mix(0.62, 1.0, smoothstep(0.06, 0.24, o));
			// Asfalt yandan bakınca göğü yansıtır; aşınmış yerler daha parlaktır.
			vec3 eye = normalize(CAMERA_POSITION_WORLD - wp);
			float f = pow(1.0 - clamp(eye.y, 0.0, 1.0), 5.0) * (0.3 + 0.7 * smoothstep(0.55, 0.15, p));
			vec3 up = ince > 0.5 ? mirror(CAMERA_POSITION_WORLD, normalize(vec3(m.x * 0.12, 1.0, m.y * 0.12)), 4.0) : mix(vec3(0.5, 0.58, 0.68), vec3(0.02, 0.03, 0.06), night);
			shine = up * f * (0.12 + 0.3 * sun);
			gloss = 2.2 * (1.0 - 0.75 * night);
		} else if (k.x > 1.5 && k.x < 3.5) {
			// Kaldırım taşı güneşte bembeyaz yanmasın.
			c *= vec3(0.66, 0.63, 0.6);
		}
	} else {
		e = baked(COLOR.rgb);
		sun = COLOR.a;
	}
	if (k.x > 8.5 && k.x < 9.5) {
		// Çimen: fosforlu değil; yer yer kurumuş, yer yer koyu öbekler.
		c *= mix(vec3(0.36, 0.48, 0.4), vec3(0.6, 0.58, 0.5), smoothstep(0.2, 0.62, macro)) * 0.95;
	}
	if (k.x > 13.5 && k.x < 14.5) {
		c *= vec3(0.62, 0.58, 0.5); // kum güneşte bembeyaz yanmasın
	}
	c = vivid(c);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * e * (0.8 + 0.2 * m.y) + shine;
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0) * LIGHT_COLOR / PI;
	if (gloss > 0.0 && LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 28.0) * gloss * sun * ATTENUATION * LIGHT_COLOR;
	}
}
