shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;
// Caminin içi: pişmiş ışık (gündüz, gece) x süsleme resmi + pencerelerin yumuşak yansıması.
global uniform float night;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D day : filter_linear, repeat_disable;
uniform sampler2D dark : filter_linear, repeat_disable;
uniform sampler2D wool : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
// Parlaklık: çini, mermer, yaldız
uniform float gloss = 0.0;
uniform float metal = 0.0;
// Açık renkli duvarlar gündüz patlamasın: parlak ışık yumuşakça kısılır, loş yer açılır.
uniform float soft = 0.0;
uniform bool carpet = false;
// Kendi ışığı: vitray, kandil
uniform float glow_day = 0.0;
uniform float glow_night = 0.0;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = mat3(MODEL_MATRIX) * NORMAL;
}

// Yansıyan yönde oda: duvarda pencere sırası, yukarıda avize.
vec3 room(vec3 d) {
	vec3 t = (sign(d) * 9.2 - wp) / (d + vec3(1e-4));
	float side = min(t.x, t.z);
	vec3 h = wp + d * side;
	float u = t.x < t.z ? h.z : h.x;
	float w = smoothstep(0.95, 0.45, abs(mod(u + 1.65, 3.3) - 1.65)) * smoothstep(3.4, 3.9, h.y) * smoothstep(6.7, 6.2, h.y);
	vec3 base = mix(vec3(0.30, 0.25, 0.19), vec3(0.20, 0.13, 0.07), night) * (0.55 + 0.45 * smoothstep(0.0, 4.0, h.y));
	float s = (4.1 - wp.y) / max(d.y, 0.001);
	vec2 q = wp.xz + d.xz * s;
	float ring = d.y > 0.0 ? smoothstep(0.5, 0.0, abs(length(q) - 2.7)) : 0.0;
	return base + vec3(0.9, 0.95, 1.0) * w * mix(1.5, 0.05, night) + vec3(1.0, 0.72, 0.4) * ring * mix(0.35, 1.3, night);
}

void fragment() {
	vec3 c = texture(tex, UV).rgb * tint;
	vec3 a = textureLod(day, UV2, 0.0).rgb;
	vec3 b = textureLod(dark, UV2, 0.0).rgb;
	vec3 l = mix(a * a * vec3(1.0, 1.06, 1.16), b * b * vec3(1.0, 1.12, 1.3), night) * 4.0 * mix(0.62, 0.95, night) + vec3(0.03, 0.028, 0.026);
	l = mix(l, l * 1.0 / (0.55 + max(l.r, max(l.g, l.b))), soft);
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	if (carpet) {
		// Yün: ince tüy dokusu, yandan bakınca kadife gibi açılır.
		float y = texture(wool, wp.xz * 1.3).r;
		c *= 0.55 + y * 1.25;
		c += c * pow(1.0 - clamp(v.y, 0.0, 1.0), 3.0) * 0.5;
	}
	vec3 e = c * l + c * mix(glow_day, glow_night, night);
	if (gloss + metal > 0.0) {
		vec3 r = room(reflect(-v, n));
		float f = 0.05 + 0.95 * pow(1.0 - clamp(dot(v, n), 0.0, 1.0), 5.0);
		e = mix(e, r, clamp(f * gloss, 0.0, 0.8));
		e = mix(e, c * (r * 2.2 + l * 0.35), metal);
	}
	ALBEDO = e;
}
