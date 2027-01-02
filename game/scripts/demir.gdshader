shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled, depth_draw_never;
// Korkuluk ve pencere demiri: çubuklar metre ölçüsünde çizilir.
#include "sehir.gdshaderinc"

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sis = fog_at(wp, CAMERA_POSITION_WORLD);
}

float bar(float x, float step_, float w) {
	float d = abs(fract(x / step_ + 0.5) - 0.5) * step_;
	float a = fwidth(x) * 0.7 + 0.0005;
	return clamp((w - d) / a + 0.5, 0.0, 1.0) * min(1.0, w * 2.0 / a + 0.15);
}

void fragment() {
	FOG = sis;
	float v = max(bar(UV.x, 0.125, 0.0085), max(1.0 - smoothstep(0.028, 0.036, UV.y), smoothstep(0.96, 0.968, UV.y)));
	sun = COLOR.a;
	ALBEDO = UV2.y > 1.5 ? vec3(0.55) : vec3(0.02);
	EMISSION = ALBEDO * baked(COLOR.rgb);
	ALPHA = v;
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0) * LIGHT_COLOR / PI;
}
