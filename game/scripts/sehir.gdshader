shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled;
// Duvar, çatı ve zemin: fotoğraf katmanları + boya rengi + pişmiş ışık.
#include "sehir.gdshaderinc"
uniform sampler2DArray col : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray nor : repeat_enable, filter_linear_mipmap;
uniform sampler2D glow : source_color, filter_linear;
uniform sampler2D shade : filter_linear;
uniform sampler2D yollar : filter_nearest, hint_default_black; // karo başına: doğu-batı yolu, kuzey-güney yolu, tuzlanan yol
uniform bool ground = false;
// Işık haritasının dışındaki açık alan (köprü, test pisti): ışığı köşelerindedir, gece projektör vurur.
uniform bool acik = false;
// Kir: kırmızı saçaktan inen, yeşil duvar dibinden çıkan, mavi pencere denizliğinden süzülen (tools/mahalle_import.gd _drip).
uniform sampler2D leke : repeat_enable, filter_linear_mipmap;
// 1: taşın ve sıvanın kabartması çizilir, 0: zayıf telefon için sade yüzey.
global uniform float ince;
varying float gloss;
const vec3 PAL[31] = {vec3(1.000, 1.000, 1.000), vec3(0.852, 0.755, 0.547), vec3(0.774, 0.646, 0.442), vec3(0.718, 0.547, 0.349), vec3(0.681, 0.442, 0.313), vec3(0.563, 0.325, 0.247), vec3(0.612, 0.681, 0.612), vec3(0.401, 0.516, 0.456), vec3(0.500, 0.560, 0.610), vec3(0.279, 0.375, 0.456), vec3(0.832, 0.793, 0.718), vec3(0.547, 0.516, 0.456), vec3(0.755, 0.579, 0.516), vec3(0.349, 0.302, 0.237), vec3(0.893, 0.832, 0.456), vec3(0.218, 0.237, 0.218), vec3(0.056, 0.061, 0.066), vec3(0.112, 0.119, 0.126), vec3(0.349, 0.029, 0.020), vec3(0.023, 0.119, 0.218), vec3(0.029, 0.119, 0.056), vec3(0.531, 0.237, 0.006), vec3(0.893, 0.893, 0.852), vec3(0.106, 0.036, 0.011), vec3(0.319, 0.349, 0.367), vec3(0.130, 0.290, 0.310), vec3(0.560, 0.320, 0.150), vec3(0.560, 0.360, 0.330), vec3(0.680, 0.520, 0.270), vec3(0.230, 0.370, 0.480), vec3(0.600, 0.590, 0.565)};
varying flat vec2 k;
varying vec2 akar;
varying flat vec3 pal;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sis = fog_at(wp, CAMERA_POSITION_WORLD);
	k = floor(UV2 + 0.5);
	akar = UV2 - k;
	pal = PAL[int(k.y)];
	if (!ground && abs(wn.y) < 0.5) {
		// Yıllanmış boya: renk güneşte solar, beyaz sararıp grileşir.
		float l = dot(pal, vec3(0.3, 0.59, 0.11));
		float m = max(pal.r, max(pal.g, pal.b));
		float sat = (m - min(pal.r, min(pal.g, pal.b))) / max(m, 0.01);
		pal = mix(vec3(l), pal, 1.0 - 0.68 * smoothstep(0.12, 0.5, sat) * step(0.12, m));
		pal *= mix(vec3(1.0), vec3(0.62, 0.6, 0.565), smoothstep(0.55, 0.85, l) * step(3.5, k.x) * step(k.x, 5.5)); // yalnız sıva ve beton: taşın, tuğlanın rengi fotoğrafındadır
		pal = max(pal, vec3(0.135, 0.13, 0.125) * (abs(k.x - 5.0) > 0.5 ? 2.4 : 1.0)); // güneşte kara taş bile bozarır; ince doğramalar koyu kalır
	}
}

// Yerdeki ufaklar: basılıp kararmış sakızlar, tek tük kuru yaprak, izmarit. Uzakta kaybolur.
vec3 serpinti(vec3 c, vec2 q) {
	float w = fwidth(q.x) + fwidth(q.y);
	float yakin = 1.0 - smoothstep(0.02, 0.07, w);
	if (yakin <= 0.0) return c;
	vec2 g = floor(q / 0.62);
	vec4 h = fract(sin(vec4(dot(g, vec2(12.99, 78.23)), dot(g, vec2(39.35, 11.14)), dot(g, vec2(73.16, 52.24)), dot(g, vec2(9.71, 33.77)))) * 43758.5);
	vec2 f = q - (g + 0.15 + 0.7 * h.xy) * 0.62;
	float r = 0.013 + 0.016 * h.w;
	c *= 1.0 - 0.62 * yakin * step(h.z, 0.42) * (1.0 - smoothstep(r, r + 0.006 + w, length(f * vec2(1.0, 0.8 + 0.5 * h.x))));
	g = floor(q / 1.45);
	h = fract(sin(vec4(dot(g, vec2(26.65, 41.89)), dot(g, vec2(91.7, 17.3)), dot(g, vec2(57.21, 83.1)), dot(g, vec2(13.37, 64.9)))) * 24634.6);
	f = q - (g + 0.1 + 0.8 * h.xy) * 1.45;
	float a = h.z * 6.2832;
	f = vec2(f.x * cos(a) + f.y * sin(a), f.y * cos(a) - f.x * sin(a));
	if (h.w < 0.34) {
		// yaprak: iki ucu sivri, ortası damarlı
		float en = 0.026 * (1.0 - pow(abs(f.x) / 0.052, 1.7));
		float ic = (1.0 - smoothstep(en, en + 0.004 + w, abs(f.y))) * step(abs(f.x), 0.052);
		vec3 y = mix(vec3(0.2, 0.09, 0.025), vec3(0.32, 0.22, 0.05), h.x) * (0.75 + 0.25 * smoothstep(0.0, 0.004, abs(f.y)));
		c = mix(c, y, ic * yakin);
	} else if (h.w > 0.86) {
		// izmarit
		float ic = (1.0 - smoothstep(0.004, 0.006 + w, abs(f.y))) * (1.0 - smoothstep(0.016, 0.018 + w, abs(f.x)));
		c = mix(c, f.x > 0.004 ? vec3(0.42, 0.2, 0.07) : vec3(0.6), ic * yakin);
	}
	return c;
}

// Doğu yakasının lambaları: pistte projektör, köprüde sıra sıra direk.
vec3 lamba(vec3 p) {
	float ara = abs(mod(p.z - 154.0 + 16.0, 32.0) - 16.0);
	float isik = exp(-ara * ara / 70.0) * step(19.5, p.y) * step(abs(p.x - 979.0), 9.0) * step(140.0, p.z);
	return vec3(1.0, 0.98, 0.92) * step(1002.0, p.x) * smoothstep(1445.0, 1400.0, p.x) + vec3(1.15, 0.92, 0.6) * isik;
}

float kare_(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// Yıllanmış yol: tekerlerin geçtiği yerler cilalanıp koyulaşır, şeridin ortasına yağ damlar, kenarda toz toplanır;
// belediye boru için kazdığı yeri başka tonda asfaltla kapatır, etrafını katranlar.
vec3 eskime(vec3 c, vec2 w, float p, float o) {
	vec2 kq = (w + MAP0) / 14.0;
	vec3 kc = texelFetch(yollar, ivec2(kq), 0).rgb;
	vec2 kf = (fract(kq) - 0.5) * 14.0;
	float duz = 1.0 - step(1.5, kc.x + kc.y); // kavşakta izler dağılır
	bool db = kc.x > 0.5;
	float en = db ? kf.y : kf.x; // yolun ortasından uzaklık
	float boy = db ? w.x : w.y;
	float yal = 0.16 * sin(boy * 0.19) + 0.07 * sin(boy * 0.53);
	float ser = abs(en + yal) - 1.85;
	float iz = 1.0 - smoothstep(0.1, 0.48, abs(abs(ser) - 0.74));
	float yag = (1.0 - smoothstep(0.05, 0.38, abs(ser))) * (0.35 + 0.65 * smoothstep(0.5, 0.1, o));
	float g = mix(0.3, 1.0, duz);
	c *= 1.0 - 0.38 * iz * g * (0.6 + 0.4 * p);
	c *= 1.0 - 0.26 * yag * g;
	// Kenar tozu: bordüre doğru açılan, rüzgârın topladığı ince kum.
	float toz = smoothstep(3.3, 5.2, abs(en) + 0.9 * (p - 0.3)) * duz;
	c = mix(c, vec3(0.2, 0.182, 0.155), toz * 0.42);
	// Yamalar: karo başına en çok bir, uzun boru kazısı ya da kare yama.
	vec2 id = floor(kq);
	float h = kare_(id + 3.0);
	if (h < 0.42 && duz > 0.5) {
		float h2 = kare_(id + 17.0);
		float h3 = kare_(id + 41.0);
		vec2 q = db ? kf : kf.yx; // x: yol boyunca, y: enine
		vec2 yari = h < 0.16 ? vec2(0.42, 4.1) : vec2(0.9 + 1.5 * h2, 0.5 + 0.75 * h3);
		vec2 mer = h < 0.16 ? vec2((h2 - 0.5) * 8.0, 0.0) : vec2((h2 - 0.5) * 7.0, (h3 < 0.5 ? -1.0 : 1.0) * (1.2 + 1.3 * h2));
		vec2 d2 = abs(q - mer + 0.022 * vec2(sin(q.y * 3.1), sin(q.x * 2.3))) - yari;
		float d = max(d2.x, d2.y);
		float fw = max(fwidth(d), 0.01);
		float ic = 1.0 - smoothstep(-fw, fw, d);
		float ton = mix(0.58, 1.32, step(0.45, h3));
		c = mix(c, mix(vec3(dot(c, vec3(0.33))), c, 0.4) * ton, ic * 0.85);
		float katran = (1.0 - smoothstep(0.035, 0.05 + fw, abs(d + 0.02 * sin(q.x * 9.0 + q.y * 7.0)))) / (1.0 + fw * 12.0);
		c = mix(c, vec3(0.022), katran * 0.75);
	}
	return c;
}

void fragment() {
	FOG = ground ? fog_at(wp, CAMERA_POSITION_WORLD) : sis; // zeminin üçgenleri büyük: köşeden hesap tutmaz
	bool sac = k.x > 16.5 && k.x < 17.5;
	bool panel = k.x > 17.5 && k.x < 18.5;
	bool lata = k.x > 18.5;
	vec3 uv = vec3(UV, sac || lata ? 5.0 : panel ? 4.0 : k.x);
	vec3 c = texture(col, uv).rgb * pal;
	vec3 n = normalize(wn);
	// Duvarda leke yukarıdan aşağı akar, yağmur izi gibi; dibi topraktan kirlenir.
	bool upright = abs(n.y) < 0.5;
	float macro = texture(col, vec3(upright ? vec2((wp.x + wp.z) / 9.0, wp.y / 47.0) : wp.xz / 41.0 + wp.y / 29.0, 4.0)).g;
	if (!ground && abs(k.x - 10.0) < 0.5) {
		c = c * 1.5 + 0.035; // cilalı granit kapkara kalmaz, göğü biraz tutar
	}
	c *= 0.72 + macro * 0.85;
	if (upright && k.y < 29.5) {
		c *= mix(vec3(0.62, 0.58, 0.53), vec3(1.0), smoothstep(0.0, 1.5, wp.y + macro * 0.7));
		// Yağmurun duvardan indirdiği is: ince uzun akıntılar, yer yer koyulaşır.
		float run = texture(col, vec3((wp.x + wp.z) / 2.3, wp.y / 21.0, 4.0)).g;
		if (!ground) {
			float s = wp.x + wp.z;
			float bina = 0.35 + 0.65 * smoothstep(0.25, 0.6, macro);
			float in_ = (1.0 - akar.y / 0.45) * 30.0; // saçağın kaç metre altında
			// Bir noktaya en çok iki okuma: saçak akıntısı ile dip çamuru ya da denizlik akıntısı.
			vec2 ds = vec2(dFdx(s), dFdy(s));
			vec2 dy = vec2(dFdx(wp.y), dFdy(wp.y));
			if (akar.y > 0.001 && in_ < 4.6) {
				float kir = textureGrad(leke, vec2(s / 5.3, clamp(in_ / 4.6, 0.01, 0.99)), vec2(ds.x / 5.3, dy.x / 4.6), vec2(ds.y / 5.3, dy.y / 4.6)).r * bina;
				c *= mix(vec3(1.0), vec3(0.34, 0.325, 0.29), kir * 0.85);
			}
			if (wp.y < 1.7) {
				float dip = textureGrad(leke, vec2(s / 4.1, clamp(1.0 - wp.y / 1.7, 0.01, 0.99)), vec2(ds.x / 4.1, dy.x / 1.7), vec2(ds.y / 4.1, dy.y / 1.7)).g;
				c = mix(c, c * vec3(0.45, 0.42, 0.36) + vec3(0.012, 0.011, 0.007), dip * 1.1);
			} else if (akar.x > 0.001) {
				float alt = textureGrad(leke, vec2(s / 6.1, clamp(1.0 - akar.x / 0.4, 0.01, 0.99)), vec2(ds.x / 6.1, dy.x / 0.92), vec2(ds.y / 6.1, dy.y / 0.92)).b;
				c *= mix(vec3(1.0), vec3(0.36, 0.34, 0.3), alt * 0.9);
			}
		}
		if (!ground && k.x > 3.5 && k.x < 5.5) {
			// Sıva yaması: sonradan sürülmüş, tonu tutmayan parçalar; altından gri sıva çıkan dökükler.
			float yama = smoothstep(0.03, 0.05, macro - run * 0.62);
			c *= mix(vec3(1.0), vec3(0.86, 0.875, 0.89), yama);
			float dok = smoothstep(0.13, 0.1, run * 0.6 + macro * 0.4) * smoothstep(0.02, 0.3, wp.y);
			c = mix(c, vec3(0.3, 0.285, 0.265) * (0.6 + run), dok * 0.75);
		}
	}
	float oluk = 0.0;
	if (sac || panel) {
		float s = dot(wp, cross(vec3(0.0, 1.0, 0.0), n));
		if (sac) {
			// Oluklu sac: yirmi beş santimde bir sırt; levhaların tonu tutmaz, ek yerleri ve ayağı paslanır.
			float x = fract(s * 4.0);
			float yakin = 1.0 - smoothstep(0.15, 0.6, fwidth(s) * 4.0);
			float yan = smoothstep(0.0, 0.12, x) * (1.0 - smoothstep(0.12, 0.26, x)) - smoothstep(0.5, 0.64, x) * (1.0 - smoothstep(0.64, 0.78, x));
			oluk = yan * 0.75 * yakin;
			float lev = fract(sin(floor(s) * 12.99 + floor(wp.y / 2.9) * 78.2) * 43758.5);
			vec2 bina = floor(wp.xz / 42.0);
			c = mix(vec3(0.33, 0.35, 0.36), mix(vec3(0.2, 0.29, 0.36), vec3(0.42, 0.38, 0.3), fract(sin(dot(bina, vec2(3.1, 7.7))) * 91.3)), 0.75) * (0.55 + macro * 1.1) * mix(0.86, 1.06, lev);
			c *= 1.0 - 0.35 * yakin * step(x, 0.14) - 0.12 * yakin * smoothstep(0.5, 0.78, x);
			float ek = abs(fract(wp.y / 2.9 + 0.02) - 0.02) * 2.9;
			c *= mix(0.62, 1.0, smoothstep(0.0, 0.05, ek));
			float pas = texture(col, vec3(s / 3.1, wp.y / 7.0, 4.0)).g;
			pas = smoothstep(0.42, 0.2, pas) * (smoothstep(1.6, 0.1, wp.y) + smoothstep(0.9, 0.0, ek) * 0.75);
			c = mix(c, vec3(0.2, 0.075, 0.03) * (0.6 + macro), clamp(pas, 0.0, 0.85));
			// Tepedeki ışıklık şeridi: her altı metrede üç levha süttür.
			float isiklik = step(5.85, wp.y) * step(wp.y, 7.2) * step(fract(s / 6.0), 0.5);
			c = mix(c, vec3(0.42, 0.5, 0.52) * (0.7 + macro * 0.6), isiklik * 0.85);
		} else {
			// Beton panel: derzler, kalıp delikleri, paneller arası ton farkı.
			vec2 q = vec2(s / 2.3, wp.y / 1.47);
			vec2 f = fract(q);
			vec2 e2 = min(f, 1.0 - f) * vec2(2.3, 1.47);
			float d = min(e2.x, e2.y);
			c *= 0.62 * mix(0.86, 1.12, fract(sin(dot(floor(q), vec2(12.99, 78.2))) * 43758.5));
			c *= mix(0.38, 1.0, smoothstep(0.008, 0.022 + fwidth(s), d));
			c *= mix(0.5, 1.0, smoothstep(0.022, 0.032 + fwidth(s), length(e2 - vec2(0.42, 0.36))));
		}
	}
	float kat = 0.0;
	if (lata) {
		// Sarmal kepenk: on santimlik latalar, altta lastik, kenarda yağ kiri.
		float x = fract(wp.y * 10.0);
		float yakin = 1.0 - smoothstep(0.2, 0.7, fwidth(wp.y) * 10.0);
		kat = (0.5 - x) * 0.9 * yakin;
		c = vec3(0.36, 0.38, 0.39) * (0.5 + macro * 1.1) * mix(1.0, mix(0.4, 1.0, smoothstep(0.0, 0.16, x)), yakin);
		c = mix(c, vec3(0.03), step(wp.y, 0.09));
	}
	vec3 m = vec3(0.0, 0.0, 1.0);
	if (ince > 0.5) {
		m = texture(nor, uv).rgb * 2.0 - 1.0;
		m.x += oluk;
		m.y += kat;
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
		if (acik) {
			e = baked(COLOR.rgb);
			sun = COLOR.a;
		}
		if (k.x < 0.5 || k.x > 15.5) {
			// Asfalt: yamalar, lekeler, tekerlek izi
			float p = texture(col, vec3(wp.xz / 17.0, 1.0)).g;
			c = mix(c, vec3(0.19, 0.187, 0.182), 0.3) * mix(0.21, 0.4, smoothstep(0.1, 0.5, p));
			// Yağ damlaları ve eski su izleri: gelişigüzel, koyu ve yumuşak.
			float o = texture(col, vec3(wp.zx / 6.3 + 0.37, 4.0)).g * texture(col, vec3(wp.xz / 2.7, 4.0)).g;
			c *= mix(0.62, 1.0, smoothstep(0.06, 0.24, o));
			// Çatlaklara dökülmüş katran: kıvrıla kıvrıla giden, birbirine bağlanan ince kara şeritler.
			if (ince > 0.5) {
			vec2 ky = wp.xz + vec2(sin(wp.z * 0.43 + 1.7 * sin(wp.x * 0.11)) + 0.32 * sin(wp.z * 1.9 + wp.x * 0.3) + 0.09 * sin(wp.z * 5.3), sin(wp.x * 0.37 + 1.4 * sin(wp.z * 0.13)) + 0.3 * sin(wp.x * 1.7) + 0.08 * sin(wp.x * 6.1)) * vec2(0.9, 0.8);
			vec2 kh = abs(fract(ky / vec2(13.0, 19.0)) - 0.5) * vec2(13.0, 19.0);
			float kg = fwidth(ky.x) + fwidth(ky.y);
			float kw = 0.006 + 0.02 * p * p;
			float kat_ = max(1.0 - smoothstep(kw, kw + 0.012 + kg, kh.x), 1.0 - smoothstep(kw, kw + 0.012 + kg, kh.y)) * smoothstep(0.1, 0.5, sin(wp.x * 0.091 + 2.0) * sin(wp.z * 0.083)) * smoothstep(0.16, 0.4, o + 0.25 * p) * (1.0 - smoothstep(0.12, 0.6, kg));
			c = mix(c, vec3(0.04, 0.04, 0.042), kat_ * 0.34);
			if (!acik) c = eskime(c, wp.xz, p, o);
			}
			// Asfalt yandan bakınca göğü yansıtır; aşınmış yerler daha parlaktır.
			vec3 eye = normalize(CAMERA_POSITION_WORLD - wp);
			float f = pow(1.0 - clamp(eye.y, 0.0, 1.0), 5.0) * (0.3 + 0.7 * smoothstep(0.55, 0.15, p));
			vec3 up = ince > 0.5 ? mirror(CAMERA_POSITION_WORLD, normalize(vec3(m.x * 0.12, 1.0, m.y * 0.12)), 4.0) : mix(vec3(0.5, 0.58, 0.68), vec3(0.02, 0.03, 0.06), night);
			shine = up * f * (0.12 + 0.3 * sun);
			gloss = 2.2 * (1.0 - 0.75 * night);
		} else if (k.x > 1.5 && k.x < 3.5) {
			// Kaldırım taşı güneşte bembeyaz yanmasın.
			c *= vec3(0.66, 0.63, 0.6);
			// Ayak kiri: öbek öbek koyulaşan, yer yer dökülüp kurumuş lekeler.
			float ak = texture(col, vec3(wp.xz / 5.3 + 0.21, 4.0)).g * texture(col, vec3(wp.zx / 1.9, 4.0)).g;
			c *= mix(vec3(0.6, 0.585, 0.57), vec3(1.0), smoothstep(0.05, 0.3, ak));
			if (ince > 0.5) c = serpinti(c, wp.xz);
		}
	} else {
		e = baked(COLOR.rgb);
		sun = COLOR.a;
		// Güneşli yoldan seken sıcak ışık: gölgedeki cephe kapkara kalmaz, alt katlar daha çok alır.
		if (upright) e += vec3(0.52, 0.46, 0.38) * (1.0 - 0.85 * sun) * (0.35 + COLOR.g) * (0.45 + 0.55 * exp(-max(wp.y, 0.0) * 0.07)) * (1.0 - night) * (1.0 - 0.7 * hava.z);
		if (k.y > 29.5) { // bordürün yanı: ışığı önündeki asfaltınkidir
			vec2 g = mapuv(wp.xz + n.xz * 0.3);
			e = baked(textureLod(glow, g, 0.0).rgb);
			sun = textureLod(shade, g, 0.0).r;
		}
	}
	if (k.x > 8.5 && k.x < 9.5) {
		// Çimen: fosforlu değil; yer yer kurumuş, yer yer koyu öbekler.
		c *= mix(vec3(0.36, 0.48, 0.4), vec3(0.6, 0.58, 0.5), smoothstep(0.2, 0.62, macro)) * 0.95;
		c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(1.05, 1.0, 0.72), c, 0.55) * 0.82;
	}
	bool yol = ground && (k.x < 0.5 || k.x > 15.5);
	if (hava.x + hava.y > 0.01 && n.y > 0.3 && wp.y > -0.5) {
		float yassi = smoothstep(0.35, 0.8, n.y);
		// Su tutan yüzey koyulaşır; yol ve kaldırımda çukur yerlerde su birikir, göğü ayna gibi gösterir.
		float cukur = texture(col, vec3(wp.xz / 11.0 + 0.13, 4.0)).g * 0.65 + macro * 0.35;
		float gol = smoothstep(0.36 - 0.2 * hava.x, 0.27 - 0.2 * hava.x, cukur) * smoothstep(0.35, 0.8, hava.x) * step(ground ? 0.0 : 0.02, wp.y + 0.03);
		float islak = hava.x * yassi * (1.0 - hava.y * 0.6);
		c *= mix(1.0, k.x > 8.5 && k.x < 9.5 ? 0.78 : 0.56, islak);
		if (ground && !(k.x > 8.5 && k.x < 9.5)) {
			vec3 eye = normalize(CAMERA_POSITION_WORLD - wp);
			vec3 yn = vec3(m.x * 0.1 * (1.0 - gol), 1.0, m.y * 0.1 * (1.0 - gol));
			if (hava.w > 0.01 && ince > 0.5) {
				// Yağmur halkaları
				vec2 hq = wp.xz * 2.4;
				vec2 hc = floor(hq);
				float hr = fract(sin(dot(hc, vec2(12.99, 78.23))) * 43758.5);
				float ht = fract(TIME * 1.1 + hr);
				vec2 hf = fract(hq) - 0.5 - (fract(vec2(hr * 17.0, hr * 31.0)) - 0.5) * 0.4;
				float hl = length(hf);
				yn.xz += normalize(hf + 0.0001) * sin((hl - ht * 0.45) * 60.0) * smoothstep(0.07, 0.0, abs(hl - ht * 0.45)) * (1.0 - ht) * hava.w * 0.5 * (1.0 - smoothstep(0.02, 0.2, fwidth(hq.x)));
			}
			yn = normalize(yn);
			float fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(eye, yn), 0.0, 1.0), 4.0);
			vec3 up = ince > 0.5 ? mirror(CAMERA_POSITION_WORLD, yn, mix(2.6, 0.5, gol)) : mix(mix(vec3(0.5, 0.58, 0.68), vec3(0.55, 0.6, 0.65), hava.z), vec3(0.02, 0.03, 0.06), night);
			up += lamps(wp) * night * 0.35;
			shine += up * (fr + 0.05 * islak) * islak * mix(0.75, 1.0, gol);
			c *= 1.0 - 0.4 * gol * islak;
			gloss = max(gloss, 3.0 * islak * (1.0 - hava.z));
		}
		// Kar: düz yüzeylerde birikir. Yolda teker izleri açılır, tuzlu caddede kenara çekilir.
		float ince_kar = texture(col, vec3(wp.xz / 2.1, 4.0)).g;
		float ort = smoothstep(0.0, 0.5, hava.y * 1.5 - 0.55 * (1.0 - ince_kar) - 0.25 * (1.0 - macro));
		if (yol && !acik) {
			vec2 kq = (wp.xz + MAP0) / 14.0;
			vec3 kc = texelFetch(yollar, ivec2(kq), 0).rgb;
			vec2 kf = (fract(kq) - 0.5) * 14.0; // karonun ortası: yolun ortası
			vec2 iz = abs(abs(abs(kf.yx + 0.3 * sin(wp.xz * 0.21)) - 2.0) - 0.72);
			vec2 ac = (1.0 - smoothstep(0.1, 0.42, iz + 0.25 * (ince_kar - 0.5))) * step(0.5, kc.xy);
			// Kavşakta izler birbirine karışır, kar ezilip çamurlanır.
			float ezik = step(1.5, kc.x + kc.y) * 0.45;
			ort *= mix(1.0 - max(0.6 * max(ac.x, ac.y) * (1.0 - ezik), ezik), 0.16, kc.b);
		}
		ort *= yassi;
		if (ort > 0.001) {
			vec3 kar = vec3(0.62, 0.645, 0.68) * (0.86 + 0.2 * ince_kar);
			if (yol) kar *= 0.82;
			c = mix(c, kar, ort);
			shine *= 1.0 - ort;
			gloss *= 1.0 - ort;
		}
	}
	if (k.x > 13.5 && k.x < 14.5 && hava.y < 0.2) {
		c *= vec3(0.62, 0.58, 0.5); // kum güneşte bembeyaz yanmasın
	}
	if (k.y > 29.5) {
		// Bordür: birer metrelik beton taşlar, aralarında derz; tonları tutmaz, kenarı teker sürtmesinden kararır.
		float boy = ground ? UV.y : UV.x;
		float tas = fract(boy * 2.0);
		float gen = fwidth(boy) * 2.0;
		float no = fract(sin(dot(floor(wp.xz * 0.9), vec2(12.9, 78.2))) * 43758.5);
		c *= mix(0.86, 1.1, no) * (1.0 - 0.6 * (1.0 - smoothstep(0.012, 0.022 + gen, min(tas, 1.0 - tas))) * (1.0 - smoothstep(0.1, 0.5, gen)));
		if (!ground) c *= mix(0.55, 1.0, smoothstep(0.0, 0.1, wp.y + macro * 0.04 - 0.01));
	}
	if (acik) {
		e += lamba(wp) * night;
		// Yanan lamba başlıkları: köprüde direk uçları, pistte projektörler
		float on = max(step(abs(abs(wp.x - 979.0) - 4.1), 0.5) * step(28.79, wp.y) * step(wp.y, 28.97), step(17.9, wp.y) * step(wp.y, 19.5) * step(1098.0, wp.x) * step(wp.x, 1397.0));
		shine += vec3(2.4, 2.2, 1.8) * on * night;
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
