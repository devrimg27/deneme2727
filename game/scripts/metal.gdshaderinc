// metal.gdshader ve metal_kabin.gdshader buradan türer. "discard" yazan programda ekran kartı arkada kalanı önceden eleyemez,
// o yüzden eski konsolu silen satır yalnız kabin programında vardır.
// Döşeme, krom, plastik, lastik: renk + metal/pürüz haritası + çevre yansıması.
#include "araba.gdshaderinc"
#if defined(KONSOL)
#define KGOK 4.6
#elif defined(KABIN)
#define KGOK 3.0
#else
#define KGOK 1.55
#endif
uniform sampler2D col : source_color, repeat_enable, filter_linear_mipmap, hint_default_white;
// g: pürüz, b: metal
uniform sampler2D mr : repeat_enable, filter_linear_mipmap, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform float rough = 1.0;
uniform float metal = 1.0;
uniform float shine = 1.0;
uniform float lift = 1.0;
uniform float fill = 0.0;
uniform vec3 glow = vec3(0.0);
uniform vec3 glow_back = vec3(0.0);
varying float ox;
uniform bool vcol = false;
uniform float dull = 0.0;
// Far camı: arkada aynalı yuva, önde parlak kapak.
uniform float lens = 0.0;
varying float cov;
// Işıklı jantın yalnız mavi çizgileri parlar.
uniform float neon = 0.0;
// Yakından bakınca deri ve plastik grenajı; kapalı: 0, dış plastik: 1, kabin: 2.
uniform float gren = 0.0;
// Kabin döşemesinin rengi (Car.DOSEME).
uniform vec3 doseme = vec3(1.0);
global uniform sampler2D desen : filter_linear, repeat_enable;
// Kabine ayrıntılı konsol takılınca eskisi bu kutudan silinir: x, y en az; z yarı en. w: açık.
uniform vec4 kes = vec4(0.0);
// Kabinden bakınca sürücüye bakan ayna yüzleri parlar. x: açık, y: ayna en az yükseklik, z: en az ileri.
uniform vec4 icten = vec4(0.0); // ayna camı: 1 iç orta + 2 yan, göz x, göz y, parçanın yana kaçıklığı
uniform vec3 cam = vec3(0.06, -0.22, 0.85); // cam ortaları (car.gd AYNA)
// Konsolun önü cama uzar: x çarpan, y yükselme.
uniform vec2 uzat = vec2(1.0, 0.0);
varying vec3 op;
varying vec3 on;
varying float ro;
varying vec3 f0;
varying float los; // kabinin loşluğu
// 0: zayıf telefon. Kabin ekranın yarısını kaplar; bulanık çevre ışığı orada köşede okunur, noktada okuma yapılmaz.
global uniform float ince;
varying vec3 cevre;
varying vec3 parilti;

void vertex() {
	if (uzat.x != 1.0 && VERTEX.x > 0.09) {
		VERTEX.y += uzat.y * smoothstep(0.09, 0.36, VERTEX.x);
		VERTEX.x = 0.09 + (VERTEX.x - 0.09) * uzat.x;
	}
	ox = VERTEX.x; op = VERTEX; on = NORMAL; WORLD_VARYINGS
	if (ince < 0.5 && gren > 0.0) {
		vec3 n = normalize(wn);
		cevre = env_at(gren < 2.5 && on.y < -0.5 && op.y > 1.03 ? normalize(vec3(n.x, 0.8, n.z)) : normalize(n + vec3(0.0, 0.35, 0.0)), 6.3);
		parilti = env_ref(CAMERA_POSITION_WORLD, n, 0.6);
	}
}

// Yüzeye en yakın düzlemden okunan pütür: iki komşu okuma eğimi verir.
vec3 putur(vec3 n, float sik, float guc) {
	vec3 a = abs(on);
	vec2 q = (a.y > a.x && a.y > a.z ? op.xz : (a.x > a.z ? op.zy : op.xy)) * sik;
	float gor = clamp(1.35 - length(fwidth(q)) * 1.35, 0.0, 1.0);
	if (gor <= 0.0) return n;
	float h = textureLod(desen, q / 256.0, 0.0).r;
	float hx = textureLod(desen, (q + vec2(0.6, 0.0)) / 256.0, 0.0).r;
	float hy = textureLod(desen, (q + vec2(0.0, 0.6)) / 256.0, 0.0).r;
	vec3 t = normalize(cross(n, vec3(0.31, 0.89, 0.33)));
	return normalize(n + (t * (hx - h) + cross(n, t) * (hy - h)) * guc * gor);
}

void fragment() {
#ifdef KABIN
	if (kes.w > 0.5 && op.x > kes.x && op.y > kes.y && abs(op.z) < kes.z) discard;
#endif
	vec3 c = vcol && UV.y < -5.0 ? vec3(1.0) : texture(col, UV).rgb * tint.rgb * lift;
	vec3 q = texture(mr, UV).rgb;
	ro = clamp(q.g * rough, 0.04, 1.0);
	float m = q.b * metal;
	if (vcol) {
		c *= COLOR.rgb;
		m = COLOR.a;
		ro = mix(ro, m > 0.97 ? 0.16 : 0.4, m); // krom ayna gibi, gümüş plastik mat
	}
	// Bakımsız jant: fren tozu ve oksit.
	if (dull > 0.0) {
		float dirt = clamp(dull * (0.65 + 0.6 * fract(sin(dot(floor(UV * 90.0), vec2(12.9, 78.2))) * 437.5)) * m, 0.0, 1.0);
		c = mix(c, vec3(0.21, 0.15, 0.1), dirt * 0.8);
		m *= 1.0 - dirt * 0.9;
		ro = mix(ro, 0.95, dirt);
	}
	vec3 nn = normalize(wn);
	vec3 gn = nn;
	cov = 0.0;
	if (lens > 0.0) {
		cov = lens * (1.0 - smoothstep(0.1, 0.8, ro));
		float lum = dot(c, vec3(0.33));
		// Dokudaki ışık ve gölge çizgileri yuvanın girinti çıkıntısı sayılır.
		vec3 px = dFdx(wp);
		vec3 py = dFdy(wp);
		vec3 bump = (px * dFdx(lum) / max(dot(px, px), 1e-9) + py * dFdy(lum) / max(dot(py, py), 1e-9)) * 0.012;
		gn = normalize(nn - bump * min(1.0, 1.2 / max(length(bump), 1e-4)));
		m = smoothstep(0.35, 0.75, lum) * (1.0 - smoothstep(0.12, 0.3, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)))) * 0.85 * cov;
		c *= mix(1.0, 0.45 + 0.7 * lum, cov);
	}
	if (gren > 1.5 && m < 0.5) {
		// Ahşap, bej, kırmızı gibi renkli parçalar döşemenin rengine bulanmaz.
		float hi = max(COLOR.r, max(COLOR.g, COLOR.b));
		float renkli = vcol ? smoothstep(0.12, 0.3, (hi - min(COLOR.r, min(COLOR.g, COLOR.b))) / max(hi, 1e-4)) : 0.0;
		c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, gren > 2.5 ? 0.9 : 0.3) * mix(doseme, vec3(1.0), renkli);
	}
	// Tavan döşemesi: kabinin üstünde aşağı bakan yüzler açık bez rengidir.
	float tavan = gren > 0.5 && gren < 2.5 ? (1.0 - smoothstep(-0.75, -0.35, on.y)) * smoothstep(0.98, 1.08, op.y) : 0.0;
	c = mix(c, vec3(0.34, 0.33, 0.30), tavan * 0.75);
	los = 1.0;
	float ort = 0.0; // çevreden yumuşak ışık
	if (gren > 0.0 && m < 0.5) {
		// Göze çok yakın yüzde (direk, tavan, ayna) pütür kum gibi görünmesin.
		if (ince > 0.5) {
			float yakin = mix(0.25, 1.0, smoothstep(0.7, 1.8, distance(CAMERA_POSITION_WORLD, wp)));
			gn = putur(nn, gren > 1.5 ? 420.0 : 520.0, (gren > 1.5 ? 0.4 : 0.35) * yakin);
		}
		NORMAL = normalize(mat3(VIEW_MATRIX) * gn);
		// Kabinde ışık camlardan girer: tabana indikçe söner, yukarı bakan yüz çok alır.
		ort = gren > 1.5 ? (gren > 2.5 ? 2.2 : mix(0.3, 1.0, smoothstep(0.35, 1.05, op.y))) * (0.55 + 0.45 * nn.y + 0.45 * max(-nn.y, 0.0)) : 0.75 + 0.25 * nn.y + tavan * 0.2;
	}
	f0 = mix(vec3(0.04), max(c, vec3(0.35)), m);
	float nv = clamp(dot(nn, normalize(CAMERA_POSITION_WORLD - wp)), 0.0, 1.0);
	float k = pow(1.0 - nv, 5.0) * (1.0 - ro);
	vec3 f = f0 + (vec3(1.0) - f0) * k;
	ALBEDO = c * (1.0 - m * (vcol ? 0.45 : 0.85));
	METALLIC = 0.0;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	bool ucuz = ince < 0.5 && gren > 0.0;
	vec3 ic = vec3(0.0);
	if (ucuz) ic = cevre;
	else if (gren > 0.0) ic = env_at(tavan > 0.5 ? normalize(vec3(gn.x, 0.8, gn.z)) : normalize(gn + vec3(0.0, 0.35, 0.0)), 6.3);
	// Kabine giren gök ışığı döşemeden, camdan, yoldan seke seke ısınır: masmavi kalmaz.
	if (gren > 1.5 || tavan > 0.5) ic = mix(ic, vec3(dot(ic, vec3(0.3, 0.55, 0.15))) * vec3(1.03, 1.0, 0.95), 0.78) * KGOK + 0.02 * ic;
	if (gren > 1.5) {
		// Gerçek kabin sokaktan çok loştur: ışık yalnız camdan girer, aşağı ve geriye indikçe söner; ön camın dibi aydınlık kalır.
		float derin = smoothstep(gren > 2.5 ? -0.42 : 0.45, gren > 2.5 ? 0.06 : 1.0, op.y);
		float ustte = smoothstep(0.2, 0.95, nn.y);
		los = mix(0.24, 0.5, derin) * mix(0.72, 1.2, ustte);
		ic *= los;
		// Dokunun kendi kiri: plastik her yerde aynı tonda olmaz.
		float leke = textureLod(desen, op.xz * 0.021 + op.y * 0.013, 2.0).r;
		c *= 0.86 + 0.28 * leke;
		// Torpidonun üstü güneş camda parlamasın diye koyu, mat plastiktir; cama yakın kısmı hafif tozludur.
		float gri = 1.0 - smoothstep(0.1, 0.35, (max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b))) / max(max(c.r, c.g), 1e-3));
		float ust = ustte * (1.0 - m) * (gren > 2.5 ? smoothstep(-0.25, -0.1, op.y) : smoothstep(0.55, 0.7, op.y));
		c *= mix(1.0, mix(0.6, 0.36, gri), ust);
		c = mix(c, vec3(0.16, 0.15, 0.135), ust * 0.16 * smoothstep(0.45, 0.7, leke));
		ALBEDO = c * (1.0 - m * (vcol ? 0.45 : 0.85));
	}
	vec3 yan = parilti;
	if (!ucuz || ro < 0.45 || cov > 0.0) yan = env_ref(CAMERA_POSITION_WORLD, gn, max(ro * 0.8, 0.35 * cov));
	if (gren > 1.5) {
		// Parlak yerler camdan gelen göğü tutar ama patlamaz.
		yan = mix(yan, vec3(dot(yan, vec3(0.3, 0.55, 0.15))) * vec3(1.05, 1.0, 0.93), 0.6);
		yan = min(yan, vec3(1.1)) * mix(0.55, 0.8, clamp(los * 2.0, 0.0, 1.0)) * mix(1.0, 0.5, m);
		ALBEDO *= 1.0 - 0.75 * m;
		f = mix(f, f + vec3(0.05) * pow(1.0 - nv, 3.0), 1.0 - m);
	}
	EMISSION = yan * f * shine * mix(1.0, 0.35, ro * (1.0 - m)) + (gren > 0.0 ? c * ic * ort * (gren > 1.5 ? 1.3 : 0.55) + c * fill * 0.25 : c * fill * (0.7 + 0.3 * nn.y)) + c * (ox > 0.0 || glow.r > 0.0 && glow_back.r == 0.0 ? glow : glow_back) + c * neon * step(0.3, c.b - c.r);
	EMISSION += ALBEDO * lam * 0.7;
	// Gece kabin loştur: sokak lambasının ışığı tavanın altına az girer, göstergeler öne çıkar.
	if (gren > 1.5) EMISSION *= mix(1.0, 0.68, lamba);
#ifdef KABIN
	// Sürücü koltuğundan bakınca ayna camları: yanlarda ve ortada arkadaki yol görünür.
	vec2 ay = vec2(op.x - icten.y, op.y - icten.z);
	float oz = op.z + icten.w;
	float az = abs(oz);
	if (icten.x > 0.5 && on.x < -0.55 && ay.x > 0.15 && ay.x < 0.95 && (icten.x > 1.5 && az > 0.72 ? ay.y > -0.32 && ay.y < 0.15 : az < 0.35 && ay.y > 0.0)) {
		ALBEDO = vec3(0.0);
		f0 = vec3(0.0); // tavan lambası camı soldurmasın
		EMISSION = ayna(normalize(mat3(MODEL_MATRIX) * vec3(1.0, 0.0, 0.0)), az > 0.72 ? vec2((az - cam.z + 0.05) * sign(oz), ay.y - cam.y) : vec2(oz, ay.y - cam.x));
	}
#endif
	if (cov > 0.0) EMISSION += env_ref(CAMERA_POSITION_WORLD, nn, 0.0) * schlick(nv, 0.06) * cov;
}

void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * (gren > 1.5 ? 0.55 : 1.0);
	float nh = clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0);
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += min(ggx(nh, max(ro * ro, 0.03)), 40.0) * 0.25 * f0 * shine * nl * ATTENUATION * LIGHT_COLOR;
}
