shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled, depth_draw_never;
// Duvardaki afişler ve sprey yazılar: kenarı yırtık, ışığı duvarınkidir.
#include "sehir.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sis = fog_at(wp, CAMERA_POSITION_WORLD);
}

void fragment() {
	FOG = sis;
	vec4 c = texture(tex, UV);
	c.rgb = vivid(c.rgb) * 0.8;
	sun = COLOR.a;
	ALBEDO = c.rgb;
	EMISSION = c.rgb * baked(COLOR.rgb);
	ALPHA = c.a * UV2.x;
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0) * LIGHT_COLOR / PI;
}
