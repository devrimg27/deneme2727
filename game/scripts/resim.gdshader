shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled;
// Pencere, tabela ve raf resimleri. Alfası düşük yerler camdır.
#include "sehir.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float lit = 0.0;
// Gece kendi ışığı: tabela, vitrin. home: pencerelerin bir kısmında ışık yanar.
uniform float lit_night = 0.0;
uniform float home = 0.0;
// Dükkân içi gündüz dışarıdan loş görünür.
uniform float dim = 1.0;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sis = fog_at(wp, CAMERA_POSITION_WORLD);
}

void fragment() {
	FOG = sis;
	vec4 c = texture(tex, UV);
	c.rgb = vivid(c.rgb) * mix(dim, 1.0, night);
	float glass = 1.0 - smoothstep(0.4, 0.7, c.a);
	vec3 n = normalize(wn);
	sun = COLOR.a * (1.0 - glass * 0.6);
	ALBEDO = c.rgb;
	EMISSION = c.rgb * (baked(COLOR.rgb) + mix(lit, lit_night, night));
	if (glass > 0.01) {
		float f = mix(0.26, 0.1, step(0.5, home)) + 0.7 * pow(1.0 - clamp(dot(normalize(CAMERA_POSITION_WORLD - wp), n), 0.0, 1.0), 3.0);
		// Her cam biraz başka açıda durur
		vec3 w = normalize(n + 0.03 * sin(floor(wp / 1.7) * 12.9));
		EMISSION = mix(EMISSION, mirror(CAMERA_POSITION_WORLD, w, 1.0), f * glass);
		ALBEDO *= 1.0 - f * glass;
		if (home * night > 0.01) {
			vec3 q = floor((wp - n * 0.4) / vec3(2.6, 2.95, 2.6));
			float r = fract(sin(dot(q, vec3(12.99, 78.23, 37.72))) * 43758.5);
			EMISSION += mix(vec3(1.0, 0.62, 0.28), vec3(0.75, 0.85, 1.0), step(0.93, r)) * step(0.62, r) * glass * (0.35 + r * 0.5) * night * home;
		}
	}
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0) * LIGHT_COLOR / PI;
}
