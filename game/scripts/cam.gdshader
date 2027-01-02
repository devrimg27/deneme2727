shader_type spatial;
render_mode cull_back, unshaded, depth_draw_never;
// Vitrin camı.
#include "sehir.gdshaderinc"

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sis = fog_at(wp, CAMERA_POSITION_WORLD);
}

void fragment() {
	FOG = sis;
	float f = mix(0.3, 0.2, night) + 0.65 * pow(1.0 - clamp(dot(normalize(CAMERA_POSITION_WORLD - wp), wn), 0.0, 1.0), 3.0);
	ALBEDO = mirror(CAMERA_POSITION_WORLD, wn, 0.0);
	ALPHA = f;
}
