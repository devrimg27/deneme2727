// Sokak lambasının hareketli şeylere (araba, insan) düşen ışığı. "lamba": mahallede gece 1, başka yerde 0.
global uniform float lamba;
global uniform sampler2D lamp_map : filter_linear, repeat_disable;
// sehir.gdshaderinc'teki mapuv ve lamps ile aynı harita.
vec3 sokak_isigi(vec3 p, vec3 n) {
	if (lamba < 0.01) {
		return vec3(0.0);
	}
	vec2 u = (p.xz + vec2(287.0, 301.0)) / vec2(1232.0, 406.0);
	float e = step(0.5, u.x);
	const vec2 q = vec2(0.0004, 0.0003);
	vec3 l = textureLod(lamp_map, vec2(clamp(u.x * 2.0 - e, q.x, 1.0 - q.x), (clamp(u.y, q.y * 2.0, 1.0 - q.y * 2.0) + e) * 0.5), 0.0).rgb;
	return (l * l * vec3(6.0, 4.35, 2.65) + vec3(0.09, 0.085, 0.09)) * (0.6 + 0.4 * n.y) * lamba;
}
