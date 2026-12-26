shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled;
// Pencere, tabela ve raf resimleri. Alfası düşük yerler camdır.
#include "sehir.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float lit = 0.0;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec4 c = texture(tex, UV);
	float glass = 1.0 - smoothstep(0.4, 0.7, c.a);
	vec3 n = normalize(wn);
	sun = COLOR.a * (1.0 - glass * 0.6);
	ALBEDO = c.rgb;
	EMISSION = c.rgb * (baked(COLOR.rgb) + lit);
	if (glass > 0.01) {
		float f = 0.10 + 0.75 * pow(1.0 - clamp(dot(normalize(CAMERA_POSITION_WORLD - wp), n), 0.0, 1.0), 3.0);
		// Her cam biraz başka açıda durur
		vec3 w = normalize(n + 0.03 * sin(floor(wp / 1.7) * 12.9));
		EMISSION = mix(EMISSION, mirror(CAMERA_POSITION_WORLD, w, 1.0), f * glass);
		ALBEDO *= 1.0 - f * glass;
	}
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * sun * LIGHT_COLOR / PI;
}
