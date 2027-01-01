// Mahallenin ortak ışığı: pişmiş gök ışığı + güneş gölgesi + gök yansıması.
global uniform float night;
global uniform sampler2D lamp_map : filter_linear, repeat_disable;
uniform sampler2D sky : filter_linear_mipmap, repeat_enable;
uniform float sky_turn = 2.894;
uniform float amb = 2.1;
// Sis köşelerde hesaplanır (World.daylight doldurur): nokta nokta hesaptan çok ucuz, görünümü aynı.
global uniform vec4 sis_renk; // renk, yoğunluk
global uniform vec4 sis_gunes; // güneşe bakınca parlayan renk; w: sisin bittiği uzaklığın tersi
// Hava (scripts/hava.gd): x ıslaklık, y kar, z bulut, w yağmur
global uniform vec4 hava;
// Zayıf telefonun hızlı renk tonu biraz soluktur; canlılığı burada geri gelir (1: değişmez).
global uniform float canli;
varying vec4 sis;
varying vec3 wp;
varying vec3 wn;
varying float sun;
// Haritanın kuzeybatı köşesi ve boyu (scripts/world.gd ORIGIN, COLS, ROWS)
const vec2 MAP0 = vec2(287.0, 301.0);
const vec2 MAPS = vec2(1232.0, 406.0);

vec4 fog_at(vec3 p, vec3 eye) {
	vec3 d = p - eye;
	float l = length(d);
	float s = max(dot(d / max(l, 0.01), vec3(-0.5199, 0.7198, 0.4599)), 0.0);
	s *= s;
	s *= s;
	return vec4(sis_renk.rgb + sis_gunes.rgb * s * s, smoothstep(0.044, 1.0, l * sis_gunes.w) * sis_renk.a);
}

vec3 vivid(vec3 c) {
	return max(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, canli), 0.0);
}

// Işık haritaları iki kattır: üstte batı yarısı, altta doğu yarısı.
vec2 mapuv(vec2 p) {
	vec2 u = (p + MAP0) / MAPS;
	float e = step(0.5, u.x);
	const vec2 q = vec2(0.0004, 0.0003); // iki kat birbirine bulaşmasın
	return vec2(clamp(u.x * 2.0 - e, q.x, 1.0 - q.x), (clamp(u.y, q.y * 2.0, 1.0 - q.y * 2.0) + e) * 0.5);
}

// Sokak lambalarının ışığı (tools/make_lamps.py): kuş bakışı harita, yukarı çıktıkça söner.
vec3 lamps(vec3 p) {
	vec3 l = textureLod(lamp_map, mapuv(p.xz), 0.0).rgb;
	return l * l * vec3(6.0, 4.35, 2.65) * exp(-max(p.y - 2.5, 0.0) * 0.2);
}

vec3 baked(vec3 c) {
	// Gölge gök mavisine çalar, simsiyah kalmaz.
	// Güneş alan yerle gölge arasındaki fark gerçek öğlen gibi: gök ışığı güneşin yanında zayıftır.
	vec3 day = (c * (0.4 + c * 0.9) + vec3(0.158, 0.174, 0.2)) * amb * 0.9;
	day = mix(day, vec3(dot(day, vec3(0.3, 0.5, 0.2))) * vec3(1.16, 1.2, 1.24), hava.z * 0.85) * (1.0 + 0.4 * hava.z); // bulut altında ışık her yandan gelir, gri
	return night < 0.01 ? day : mix(day, day * vec3(0.25, 0.245, 0.27) + vec3(0.05, 0.045, 0.043) + lamps(wp), night);
}

vec3 mirror(vec3 eye, vec3 n, float lod) {
	vec3 d = reflect(normalize(wp - eye), n);
	vec3 s = min(textureLod(sky, vec2((atan(d.x, -d.z) + sky_turn) / TAU + 0.5, acos(clamp(d.y, -1.0, 1.0)) / PI), lod).rgb, vec3(3.0));
	// Ufka yakın yansımalarda karşı binalar görünür.
	float g = smoothstep(0.02, 0.34, d.y + 0.05 * sin(d.x * 23.0) + 0.04 * sin(d.z * 41.0));
	s = mix(s, vec3(0.62, 0.67, 0.72), hava.z * 0.9);
	return mix(vec3(0.17, 0.15, 0.13), s, g) * mix(vec3(1.0), vec3(0.02, 0.022, 0.032), night);
}
