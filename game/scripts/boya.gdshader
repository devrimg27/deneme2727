shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled, depth_draw_never;
// Aşınmış yol çizgisi.
#include "sehir.gdshaderinc"
uniform sampler2DArray col : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D glow : filter_linear;
uniform sampler2D shade : filter_linear;
uniform bool acik = false; // ışık haritasının dışı

varying flat float tone;

void vertex() {
	tone = step(7.0, UV2.y);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sis = fog_at(wp, CAMERA_POSITION_WORLD);
}

void fragment() {
	FOG = sis;
	vec2 g = mapuv(wp.xz);
	sun = acik ? COLOR.a : textureLod(shade, g, 0.0).r;
	float w = texture(col, vec3(wp.xz / 3.1, 1.0)).g + texture(col, vec3(wp.xz / 13.0, 4.0)).g * 0.5;
	// Üstünden geçile geçile kararmış, yer yer dökülmüş boya.
	float kir = texture(col, vec3(wp.xz / 5.3 + 0.21, 4.0)).g;
	ALBEDO = mix(vec3(0.37, 0.362, 0.34), vec3(0.5, 0.31, 0.05), tone) * mix(0.55, 1.0, smoothstep(0.12, 0.6, kir));
	EMISSION = ALBEDO * (acik ? baked(COLOR.rgb) + vec3(0.8, 0.78, 0.72) * night * step(1002.0, wp.x) : baked(textureLod(glow, g, 0.0).rgb));
	// İnce çatlaklar: asfaltın iri tanesi boyanın altından görünür.
	float tane = texture(col, vec3(wp.xz / 0.9, 1.0)).g;
	ALBEDO *= 1.0 - 0.35 * hava.x;
	EMISSION *= 1.0 - 0.35 * hava.x;
	ALPHA = (1.0 - 0.9 * smoothstep(0.1, 0.45, hava.y)) * smoothstep(0.24, 0.52, w * 0.72 + tane * 0.3) * mix(0.2, 0.84, smoothstep(0.2, 0.55, kir));
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0) * LIGHT_COLOR / PI;
}
