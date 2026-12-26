// Mahallenin ortak ışığı: pişmiş gök ışığı + güneş gölgesi + gök yansıması.
uniform sampler2D sky : filter_linear_mipmap, repeat_enable;
uniform float sky_turn = 2.894;
uniform float amb = 1.25;
varying vec3 wp;
varying vec3 wn;
varying float sun;

vec3 baked(vec3 c) { return max(c * c / 0.6, vec3(0.05)) * amb; }

vec3 mirror(vec3 eye, vec3 n, float lod) {
	vec3 d = reflect(normalize(wp - eye), n);
	vec3 s = min(textureLod(sky, vec2((atan(d.x, -d.z) + sky_turn) / TAU + 0.5, acos(clamp(d.y, -1.0, 1.0)) / PI), lod).rgb, vec3(3.0));
	// Ufka yakın yansımalarda karşı binalar görünür.
	float g = smoothstep(0.02, 0.34, d.y + 0.05 * sin(d.x * 23.0) + 0.04 * sin(d.z * 41.0));
	return mix(vec3(0.17, 0.15, 0.13), s, g);
}
