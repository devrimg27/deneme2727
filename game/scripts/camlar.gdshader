shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Araba camı: düz bakınca içerisi, yandan bakınca sokak görünür.
#include "araba.gdshaderinc"
uniform vec4 tint : source_color = vec4(0.03, 0.045, 0.05, 0.42);
uniform sampler2D col : source_color, hint_default_black;
uniform float clear_ = 1.0;
varying float a;

void vertex() { WORLD_VARYINGS }

void fragment() {
	vec3 nn = normalize(wn);
	float nv = dot(nn, normalize(CAMERA_POSITION_WORLD - wp));
	if (!FRONT_FACING) {
		// İçeriden: tertemiz cam.
		ALBEDO = tint.rgb;
		ALPHA = tint.a * 0.25;
		SPECULAR = 0.0;
		a = 0.0;
	} else {
		float f = schlick(nv, 0.09);
		vec3 e = env_ref(CAMERA_POSITION_WORLD, nn, 0.0);
		a = clamp(tint.a + f * 0.9, 0.0, 0.98);
		ALBEDO = tint.rgb;
		SPECULAR = 0.0;
		ROUGHNESS = 1.0;
		EMISSION = e * f / max(a, 0.05);
		ALPHA = a;
	}
}

void light() {
	float nh = clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0);
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += min(ggx(nh, 0.03), 40.0) * 0.06 * step(0.01, a) * ATTENUATION * LIGHT_COLOR;
}
