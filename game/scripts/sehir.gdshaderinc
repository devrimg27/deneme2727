// Mahallenin ortak ışığı: pişmiş gök ışığı + güneş gölgesi + gök yansıması.
global uniform float night;
global uniform sampler2D lamp_map : filter_linear, repeat_disable;
uniform sampler2D sky : filter_linear_mipmap, repeat_enable;
uniform float sky_turn = 2.894;
uniform float amb = 1.75;
varying vec3 wp;
varying vec3 wn;
varying float sun;

// Sokak lambalarının ışığı (tools/make_lamps.py): kuş bakışı harita, yukarı çıktıkça söner.
vec3 lamps(vec3 p) {
	vec3 l = textureLod(lamp_map, (p.xz + vec2(91.0, 105.0)) / vec2(182.0, 210.0), 0.0).rgb;
	return l * l * 3.4 * exp(-max(p.y - 1.5, 0.0) * 0.33);
}

vec3 baked(vec3 c) {
	// Gölge gök mavisine çalar, simsiyah kalmaz.
	vec3 day = (max(c * c / 0.6, vec3(0.05)) + vec3(0.03, 0.036, 0.05)) * amb;
	return night < 0.01 ? day : mix(day, day * vec3(0.12, 0.15, 0.24) + lamps(wp), night);
}

vec3 mirror(vec3 eye, vec3 n, float lod) {
	vec3 d = reflect(normalize(wp - eye), n);
	vec3 s = min(textureLod(sky, vec2((atan(d.x, -d.z) + sky_turn) / TAU + 0.5, acos(clamp(d.y, -1.0, 1.0)) / PI), lod).rgb, vec3(3.0));
	// Ufka yakın yansımalarda karşı binalar görünür.
	float g = smoothstep(0.02, 0.34, d.y + 0.05 * sin(d.x * 23.0) + 0.04 * sin(d.z * 41.0));
	return mix(vec3(0.17, 0.15, 0.13), s, g) * mix(vec3(1.0), vec3(0.035, 0.05, 0.1), night);
}
