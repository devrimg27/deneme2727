shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// Ağaç yaprakları: hafif rüzgâr, ışığı arkadan da geçirir.
#include "sehir.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying vec2 k;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	VERTEX.x += sin(TIME * 1.3 + wp.x * 0.7 + wp.y) * 0.04 * COLOR.r;
	VERTEX.y += sin(TIME * 1.9 + wp.z * 0.9 + wp.x) * 0.03 * COLOR.r;
	k = COLOR.rg;
}

void fragment() {
	vec4 c = texture(tex, UV);
	sun = 1.0;
	// Her ağaç biraz başka yeşil.
	c.rgb *= mix(vec3(0.6, 0.66, 0.5), vec3(0.78, 0.7, 0.5), k.y);
	ALBEDO = c.rgb * mix(vec3(0.62, 0.74, 0.78), vec3(1.0), smoothstep(0.55, 0.85, k.y)) * mix(vec3(1.0), vec3(1.12, 1.0, 0.8), clamp((k.y - 0.88) * 3.0, -0.3, 1.0)) * (0.45 + 0.55 * k.x);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	EMISSION = ALBEDO * vec3(0.72, 0.85, 1.0) * amb * k.x * (0.55 + 0.3 * wn.y) * mix(1.0, 0.1, night) + ALBEDO * lamps(wp) * 0.8 * night;
	ALPHA = c.a * (1.0 + 0.012 * length(CAMERA_POSITION_WORLD - wp));
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += (clamp(d * 0.75 + 0.25, 0.0, 1.0) + clamp(-d, 0.0, 1.0) * 0.32) * ATTENUATION * LIGHT_COLOR / PI;
}
