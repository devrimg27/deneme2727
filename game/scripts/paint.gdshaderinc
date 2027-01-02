// paint.gdshader ve paint_kabin.gdshader buradan türer (neden iki tane: metal.gdshaderinc).
#include "araba.gdshaderinc"
global uniform sampler2D desen : filter_linear, repeat_enable;
// Araba boyası: kir, çürük ve parlaklık tek yerde.
uniform vec3 base : source_color = vec3(0.7, 0.2, 0.15);
uniform float dirt : hint_range(0, 1) = 0.0;
uniform float rust : hint_range(0, 1) = 0.0;
uniform float matte = 0.0;
uniform float inside = 0.0;
// Kabinden bakınca: x aynaların en az yüksekliği, y en az ileri yeri; z > 0 ise bu yükseklikle altındaki eski konsol parçası silinir.
uniform vec3 kabin = vec3(9.0, 9.0, 0.0);
uniform vec2 goz = vec2(1.2, 0.06); // sürücünün göz yüksekliği, iç ayna camının ortası

// Tavan, direk ve ayna gövdesinin bez kaplaması: ışık camlardan gelir, dokusu ancak yakında seçilir.
vec3 kumas(vec3 at, vec3 n, float bez) {
	return vec3(0.2, 0.192, 0.176) * (0.94 + 0.12 * bez) * (0.72 + 0.3 * max(-n.x, 0.0) + 0.22 * abs(n.z) + 0.25 * max(n.y, 0.0) + 0.45 * max(-n.y, 0.0)) * mix(0.8, 1.0, smoothstep(0.7, 1.3, at.y));
}
// Elle yıkama ve boyama: r temizlenen, g köpüklü, b yeni boya atılan yer.
uniform sampler2D mask : filter_linear, repeat_disable, hint_default_black;
uniform vec3 extent = vec3(2.45, 1.4, 0.8);
uniform vec3 coat : source_color = vec3(0.5);
uniform mat4 to_car = mat4(1.0);
// r: gölge, g: boyalı yer maskesi, b: boyasız yerin grisi
uniform sampler2D tex : hint_default_white, repeat_enable, filter_linear_mipmap;
// Ezikler: xyz yer, w yarıçap. Boyası çizilir, altından sac görünür.
uniform vec4 dents[8];
uniform int dent_n = 0;
// Arabanın üstünde kar tutma payı: giden arabadan uçar (Car.pose).
uniform float kar_tut = 1.0;
// Sticker (tools/make_stickers.py): r ve g iki renk, b yazı. num: kapı numarası (0: yok).
uniform bool skin_on = false;
uniform sampler2D skin : repeat_disable, filter_linear_mipmap_anisotropic, hint_default_black;
uniform bool skin_left = false; // sol yüzün yazısı alfa kanalında
uniform vec3 skin1 : source_color = vec3(1.0);
uniform vec3 skin2 : source_color = vec3(0.0);
uniform int num = 0;
uniform sampler2D digits : repeat_disable, filter_linear_mipmap;
uniform vec3 num_at = vec3(0.0, 0.6, 0.24);
// İki renkli boya ve dövme (scripts/boya.gd). iki_yer: bel y, ön cam x, arka cam x, burun x.
uniform int iki = 0;
uniform vec3 iki_renk : source_color = vec3(0.0);
uniform vec4 iki_yer = vec4(0.9, 1.0, -1.5, 2.0);
uniform int iki_kaput = 2; // 1: bu parça kaput, 0: kaput ayrı parça, 2: gövdeyle bir
uniform int dov = -1;
uniform sampler2D dov_tex : repeat_disable, filter_linear_mipmap_anisotropic, hint_default_black;
uniform vec3 dov_renk : source_color = vec3(0.0);
uniform vec4 dov_yan = vec4(0.0); // x, y, yarıçap, var mı
uniform vec4 dov_ust = vec4(0.0); // x, yarıçap, en az yükseklik, var mı
// 0 parlak/saten/mat, 2 metalik, 3 sedef, 4 krom, 5 candy, 6 altın, 7 bukalemun, 8 karbon fiber, 9 kristal pul
uniform int finish = 0;
varying vec3 p;
varying vec3 pn;

vec2 cell(vec3 q, vec3 n) {
	vec3 a = abs(n);
	float u = clamp(q.x / extent.x * 0.5 + 0.5, 0.006, 0.994);
	float v = clamp(q.y / extent.y, 0.02, 0.98);
	float w = clamp(q.z / extent.z * 0.5 + 0.5, 0.02, 0.98);
	if (a.y >= a.x && a.y >= a.z) return vec2(u, (w + 2.0) * 0.25);
	if (a.z >= a.x) return vec2(u, (v + (n.z > 0.0 ? 0.0 : 1.0)) * 0.25);
	return vec2((w + (n.x > 0.0 ? 0.0 : 1.0)) * 0.5, (v + 3.0) * 0.25);
}

float lum_(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
float hash(vec3 q) { q = fract(q * 0.3183099 + 0.1); q *= 17.0; return fract(q.x * q.y * q.z * (q.x + q.y + q.z)); }
// Üç boyutlu desen tek okumada: env/desen.png'nin yeşili, kırmızısının bir üst katıdır (tools/make_desen.py).
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	vec2 rg = textureLod(desen, (i.xy + vec2(37.0, 17.0) * i.z + f.xy + 0.5) / 256.0, 0.0).rg;
	return mix(rg.x, rg.y, f.z);
}

vec3 wrap(vec3 c, vec3 n) {
	vec3 a = abs(n);
	bool side = a.z >= a.y * 0.9 && a.z >= a.x;
	vec2 uv = vec2(p.x / extent.x * 0.49 + 0.5, 0.0);
	uv.y = side ? 0.495 * (1.0 - clamp(p.y / extent.y, 0.01, 0.99)) : 0.505 + 0.49 * (1.0 - clamp(p.z / extent.z * 0.5 + 0.5, 0.01, 0.99));
	vec4 s = texture(skin, uv);
	if (side && n.z < 0.0) s.b = skin_left ? 1.0 - s.a : texture(skin, vec2(1.0 - uv.x, uv.y)).b;
	c = mix(c, skin1, s.r);
	c = mix(c, skin2, max(s.g, s.b));
	return c;
}

vec3 number(vec3 c, vec3 n) {
	if (abs(n.z) < 0.55) return c;
	vec2 q = vec2((p.x - num_at.x) * sign(n.z), p.y - num_at.y) / num_at.z;
	float r = length(q);
	if (r > 1.1) return c;
	c = mix(c, skin1, 1.0 - smoothstep(0.97, 1.0, r));
	c = mix(c, skin2, smoothstep(0.86, 0.88, r) * (1.0 - smoothstep(0.92, 0.94, r)));
	int d = num;
	float x = q.x / 0.56;
	if (num > 9) {
		x = q.x / 0.52 + (q.x < 0.0 ? 1.0 : -1.0) * 0.98;
		d = q.x < 0.0 ? num / 10 : num % 10;
	}
	float y = q.y / 0.66;
	if (abs(x) < 1.0 && abs(y) < 1.0)
		c = mix(c, skin2, textureLod(digits, vec2((float(d) + 0.5 + x * 0.49) / 10.0, 0.5 - y * 0.49), 1.0).r);
	return c;
}
// Kenarı bir piksel yumuşatılmış eşik.
float kes(float v) { return clamp(v / max(fwidth(v), 1e-4) + 0.5, 0.0, 1.0); }

vec3 ikinci(vec3 c, vec3 n) {
	float b = p.y - iki_yer.x;
	float m = 0.0;
	float cizgi = 0.0;
	if (iki == 1 || iki == 3) m = kes(b - 0.015) * kes(iki_yer.y + 0.04 - p.x) * step(iki_yer.z - 0.06 - 0.5 * step(0.2, b), p.x);
	if (iki == 2 || iki == 3) {
		float k = iki_kaput == 1 ? 1.0 : iki_kaput == 2 ? kes(n.y - 0.6) * kes(p.x - iki_yer.y + 0.1) * kes(iki_yer.w - 0.16 - p.x) * kes(extent.z * 0.84 - abs(p.z)) * step(-0.5, b) : 0.0;
		m = max(m, k);
	}
	if (iki == 4) {
		float v = -b - iki_yer.x * 0.36;
		m = kes(v);
		cizgi = kes(v + 0.032) * kes(-v - 0.018);
	}
	if (iki == 5) {
		float v = b + 0.07;
		m = kes(v);
		cizgi = kes(v + 0.032) * kes(-v - 0.018);
	}
	if (iki == 6) {
		// Öne doğru incelen kuşak.
		float yari = mix(0.1, 0.035, smoothstep(-iki_yer.w, iki_yer.w, p.x));
		float v = yari - abs(b + 0.2);
		m = kes(v) * step(0.4, abs(n.z));
		cizgi = kes(-v - 0.016) * kes(v + 0.028) * step(0.4, abs(n.z));
	}
	return mix(c, iki_renk, max(m, cizgi));
}

vec3 dovme(vec3 c, vec3 n) {
	vec2 q = vec2(9.0);
	if (dov_yan.w > 0.5 && abs(n.z) > 0.45) q = vec2(p.x - dov_yan.x, p.y - dov_yan.y) / dov_yan.z;
	else if (dov_ust.w > 0.5 && n.y > 0.55 && p.y > dov_ust.z) q = vec2(-p.z, dov_ust.x - p.x) / dov_ust.y;
	if (max(abs(q.x), abs(q.y)) > 0.99) return c;
	vec2 uv = (vec2(float(dov % 6), float(dov / 6)) + 0.5 + vec2(q.x, -q.y) * 0.5) / vec2(6.0, 4.0);
	float s = texture(dov_tex, uv).r - 0.5;
	return mix(c, dov_renk, clamp(s / max(fwidth(s), 0.02) + 0.5, 0.0, 1.0));
}
varying float gloss;
varying float flake;
void vertex() {
	p = (to_car * vec4(VERTEX, 1.0)).xyz;
	pn = mat3(to_car) * NORMAL;
	WORLD_VARYINGS
}
void fragment() {
	float n = noise(p * 4.0) * 0.6 + noise(p * 13.0) * 0.4;
	vec3 mk = texture(mask, cell(p, pn)).rgb;
	// Kir ince bir toz tabakasıdır: etekte koyulaşır, yağmurla aşağı süzülüp iz bırakır.
	float film = 0.0;
	if (dirt > 0.0) {
		float dik = 1.0 - smoothstep(0.25, 0.75, abs(pn.y)); // süzülme izi yalnız yanlarda olur, üstte toz eşit durur
		float akinti = noise(vec3(p.x * 34.0, p.y * 1.1, p.z * 34.0)) * 0.6 + noise(vec3(p.x * 75.0, p.y * 2.0, p.z * 75.0)) * 0.4;
		film = clamp(0.42 + 0.85 * smoothstep(0.8, 0.15, p.y + (n - 0.5) * 0.22) + (noise(p * 1.7) - 0.5) * 0.3 - 0.2 * dik * smoothstep(0.35, 0.85, akinti) + (noise(p * 160.0) - 0.5) * 0.08, 0.1, 1.0);
	}
	float d = dirt * film * (1.0 - smoothstep(0.25, 0.6, mk.r + n * 0.1));
	float r = 0.0;
	float boya_ucu = 0.0;
	if (rust > 0.0) {
		// Pas eteklerden yukarı yürür: ortası koyu kahve, kenarında kabarıp soyulmuş boya.
		float f = noise(p * 7.0) * 0.42 + noise(p * 21.0) * 0.16 + (0.75 - p.y) * 0.86 + (noise(p * 70.0) - 0.5) * 0.07;
		r = rust * smoothstep(0.665, 0.69, f);
		boya_ucu = rust * smoothstep(0.625, 0.645, f) * (1.0 - r);
	}
	vec3 t = texture(tex, UV).rgb;
	vec3 body = base;
	if (finish == 5) {
		// Candy: gümüş astarın üstünde renkli cam gibi boya; rengi doygunlaşır.
		float en = max(body.r, max(body.g, body.b));
		body = max(mix(vec3(en), body, 1.45), 0.0);
	}
	if (iki > 0) body = ikinci(body, pn);
	float orgu = 0.0;
	if (finish == 8) {
		// Karbon fiber: 2x2 çapraz dokuma, boyanın rengini hafifçe taşır.
		vec3 a = abs(pn);
		vec2 q = (a.y > a.x && a.y > a.z ? p.xz : a.z > a.x ? p.xy : p.zy) * 46.0;
		float yakin_ = clamp(1.3 - length(fwidth(q)) * 1.6, 0.0, 1.0);
		float enine = step(mod(floor(q.x) + floor(q.y), 4.0), 1.5);
		float tel = enine > 0.5 ? fract(q.y) : fract(q.x);
		orgu = mix(0.5, mix(0.25, 0.9, enine) * (0.55 + 0.45 * sin(tel * 3.1416)), yakin_);
		body = (body * 0.16 + vec3(0.02)) * (0.35 + 1.3 * orgu);
	}
	if (skin_on) body = wrap(body, pn);
	if (dov >= 0) body = dovme(body, pn);
	if (num > 0) body = number(body, pn);
	// Boyasız plastik: zifiri değil, güneşte ağarmış koyu gri.
	vec3 k = mix(vec3(max(t.b * t.b, 0.03 + 0.012 * n)), mix(body, coat, smoothstep(0.15, 0.55, mk.b + (n - 0.5) * 0.15)) * t.r, t.g);
	// Yıkanmış arabanın bile eteğinde ince yol tozu durur.
	float road = 0.22 * (1.0 - smoothstep(0.18, 0.5, p.y + (n - 0.5) * 0.25)) * (1.0 - mk.b);
	vec3 c = mix(k, vec3(0.315, 0.285, 0.235), max(d * 0.7, road));
	c = max(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, mix(1.0, canli, 0.35)), 0.0);
	ALBEDO = c;
	if (rust > 0.0) {
		float ince_ = noise(p * 34.0) * 0.6 + noise(p * 90.0) * 0.4;
		ALBEDO = mix(c, mix(vec3(0.42, 0.36, 0.29), vec3(0.36, 0.17, 0.07), ince_), boya_ucu * 0.75);
		ALBEDO = mix(ALBEDO, mix(vec3(0.045, 0.024, 0.016), vec3(0.23, 0.095, 0.04), smoothstep(0.25, 0.75, ince_)), r);
	}
	float sc = 0.0;
	for (int i = 0; i < dent_n; i++) {
		float q = distance(p, dents[i].xyz) / dents[i].w;
		if (q < 1.0) sc = max(sc, (1.0 - q) * (noise(vec3(p.x * 9.0, p.y * 70.0, p.z * 9.0)) * 0.75 + noise(p * 24.0) * 0.55));
	}
	float worn = smoothstep(0.34, 0.42, sc);
	ALBEDO = mix(ALBEDO, mix(vec3(0.5), vec3(0.16, 0.15, 0.15), smoothstep(0.5, 0.62, sc)), worn * 0.9);
	r = max(r, worn * 0.8);
	// Kar duran arabanın tavanında, kaputunda birikir.
	float kr = 0.0;
	if (hava.y > 0.02 && kar_tut > 0.0) {
		kr = smoothstep(0.55, 0.8, pn.y + (n - 0.5) * 0.25) * smoothstep(0.05, 0.3, hava.y * kar_tut - 0.1 * n);
		ALBEDO = mix(ALBEDO, vec3(0.8, 0.83, 0.87) * (0.92 + 0.12 * n), kr);
	}
	float clean = (1.0 - d) * (1.0 - r) * t.g * (1.0 - kr);
	float fm = 0.0;
	if (mk.g > 0.02) {
		fm = smoothstep(0.3, 0.7, mk.g + (noise(p * 9.0) - 0.5) * 0.5);
		ALBEDO = mix(ALBEDO, vec3(0.86, 0.9, 0.93) * (0.8 + 0.2 * noise(p * 60.0)), fm * 0.94);
	}
	clean *= 1.0 - fm;
	// Boyasız siyah plastik de hafif parlar.
	float pl = (1.0 - t.g) * (1.0 - d) * (1.0 - fm);
	clean *= 1.0 - road * 1.6;
	gloss = max(clean, 0.6 * pl);
	METALLIC = 0.0;
	ROUGHNESS = 0.8;
	SPECULAR = 0.0;
#ifdef KABIN
	if (inside > 0.5 && p.y < kabin.z && p.y > kabin.z - 0.4 && p.x > kabin.y - 0.1 && p.x < kabin.y + 0.4 && abs(p.z) < 0.72 && (t.g < 0.5 || !FRONT_FACING)) discard;
#endif
	if (inside > 0.5 && t.g < 0.5) {
		ALBEDO = vec3(0.16);
		EMISSION = kumas(p, pn, noise(p * 420.0));
		if (pn.x < -0.5 && abs(p.z) < 0.35 && p.y > goz.x - 0.03 && p.x > kabin.y - 0.7) { // ayna camı
			ALBEDO = vec3(0.0);
			EMISSION = ayna(normalize(mat3(MODEL_MATRIX) * vec3(1.0, 0.0, 0.0)), vec2(p.z, p.y - goz.x - goz.y + 0.03));
		}
		gloss = 0.0;
	} else if (!FRONT_FACING) {
		ALBEDO = mix(vec3(0.02), vec3(0.2, 0.19, 0.18), inside);
		EMISSION = kumas(p, -pn, noise(p * 420.0)) * inside; // tavan döşemesi
		gloss = 0.0;
	} else {
		vec3 nn = normalize(wn);
		// Vernik camı kusursuz değildir: yansıma hafif dalgalanır.
		float yakin = clamp(1.4 - distance(CAMERA_POSITION_WORLD, wp) * 0.16, 0.0, 1.0);
		if (yakin > 0.0) nn = normalize(nn + (vec3(noise(p * 95.0), noise(p.zxy * 95.0 + 9.0), noise(p.yzx * 95.0 + 5.0)) - 0.5) * 0.005 * yakin);
		float nv = dot(nn, normalize(CAMERA_POSITION_WORLD - wp));
		// Alttaki metalik kat rengi taşır, üstteki vernik çevreyi ayna gibi gösterir.
		vec2 eq = env_uv(reflect(normalize(wp - CAMERA_POSITION_WORLD), nn));
		vec3 deep = env_lod(eq, 3.85) * ALBEDO * 0.75;
		vec3 coat_ = env_lod(eq, max(3.5 * matte, 4.0 * pl)) * schlick(nv, 0.075) * mix(mix(3.0, 1.25, smoothstep(0.03, 0.45, lum_(ALBEDO))), 0.45, matte); // koyu boyada sokak ayna gibi okunur
		// Gümüş ve griler fabrikadan metaliktir: karşıdan parlak, yana dönünce koyulaşır.
		float en_ = max(ALBEDO.r, max(ALBEDO.g, ALBEDO.b));
		float az_ = min(ALBEDO.r, min(ALBEDO.g, ALBEDO.b));
		float metal_ = finish == 0 ? smoothstep(0.1, 0.2, en_) * (1.0 - smoothstep(0.56, 0.68, en_)) * (1.0 - smoothstep(0.18, 0.4, (en_ - az_) / max(en_, 0.01))) * clean * (1.0 - matte) : 0.0;
		deep *= 1.0 + 1.5 * metal_;
		// Yere yakın ve aşağı bakan sac daha az gök görür: araba asfalta oturur.
		float yerlik = mix(0.5, 1.0, smoothstep(0.05, 0.95, p.y + 0.35 * nn.y)) * (0.84 + 0.16 * nn.y);
		ALBEDO *= mix(1.0, yerlik, t.g) * (1.0 - 0.38 * metal_) * (1.0 - 0.14 * smoothstep(0.55, 0.8, az_));
		deep *= yerlik;
		float ao = clamp(t.r * 1.15, 0.0, 1.0);
		if (finish == 2) {
			ALBEDO *= 1.0 + 0.45 * (hash(floor(p * 240.0)) - 0.35) * clean * clamp(1.0 - length(fwidth(p)) * 110.0, 0.12, 1.0);
		} else if (finish == 3) {
			ALBEDO = mix(ALBEDO, ALBEDO.gbr * 1.25 + vec3(0.06), pow(1.0 - clamp(nv, 0.0, 1.0), 1.4) * clean * 0.9);
			deep *= 1.5;
		} else if (finish == 9) {
			// Kristal pul: iri cam pullar güneşte tek tek parlar, uzaktan ince bir ışıltı kalır.
			vec3 g = floor(p * 85.0);
			float st = hash(g + floor(vec3(dot(normalize(CAMERA_POSITION_WORLD - wp), vec3(9.0, 7.0, 5.0)))));
			float dot_ = 1.0 - smoothstep(0.1, 0.5, length(fract(p * 85.0) - 0.5));
			float ya = clamp(1.3 - length(fwidth(p)) * 60.0, 0.0, 1.0);
			deep = deep * 1.5 + mix(vec3(1.0), ALBEDO * 2.0, 0.5) * mix(0.05, step(0.86, st) * dot_ * 1.5, ya) * (0.3 + lum_(deep));
			coat_ *= 1.25;
		} else if (finish == 7) {
			// Bukalemun: karşıdan kendi rengi, yandan bakınca komşu renge döner (gerçek boyada da iki renk arasında gider gelir).
			float en = max(ALBEDO.r, max(ALBEDO.g, ALBEDO.b));
			vec3 kendi = en > 0.12 ? ALBEDO : vec3(0.05, 0.09, 0.2);
			vec3 obur = max(mix(vec3(dot(kendi, vec3(0.33))), kendi.brg, 1.3), 0.0);
			ALBEDO = mix(ALBEDO, mix(kendi, obur, smoothstep(0.15, 0.85, 1.0 - clamp(nv, 0.0, 1.0) + 0.25 * nn.x)), clean);
			deep *= 1.8;
		} else if (finish == 5) {
			// Yatay bakışta ışık boyanın içinde uzun yol alır: kenarlar koyulur, orta parlar.
			ALBEDO *= mix(0.3, 1.0, clamp(nv * 1.3, 0.0, 1.0));
			deep = env_lod(eq, 2.4) * ALBEDO * 1.7;
			coat_ *= 1.35;
		} else if (finish == 8) {
			// Teller iki yöne yatar: ışığı biri tutarken öteki koyu kalır.
			deep = env_lod(eq, 2.8) * (ALBEDO + 0.02) * (0.6 + 2.2 * orgu);
			coat_ *= 1.4;
		} else if (finish == 4 || finish == 6) {
			vec3 metal = finish == 6 ? vec3(1.0, 0.72, 0.28) : vec3(1.0);
			metal = mix(metal, metal * (ALBEDO + 0.25), finish == 6 ? 0.25 : 0.7);
			coat_ = mix(coat_, env_lod(eq, 0.42) * metal * 1.15, clean);
			ALBEDO = mix(ALBEDO, finish == 6 ? vec3(0.42, 0.28, 0.07) : ALBEDO * 0.25, clean);
			deep *= 0.2;
		}
		EMISSION = (deep * clean + coat_ * gloss) * ao * smoothstep(-0.35, 0.25, nn.y + 0.35);
		ALBEDO *= mix(1.0, 0.6, clean);
	}
	EMISSION += ALBEDO * lam * 0.8 * (FRONT_FACING ? 1.0 : 0.25);
	flake = clean * (1.0 - matte);
}

void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float nh = clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0);
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += (min(ggx(nh, mix(0.3, mix(0.035, 0.3, matte), step(0.01, flake))), 60.0) * 0.045 * gloss + ggx(nh, 0.42) * 0.16 * flake * ALBEDO) * nl * ATTENUATION * LIGHT_COLOR;
}
