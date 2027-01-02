shader_type spatial;
render_mode cull_back, unshaded;
#include "sehir.gdshaderinc"
uniform sampler2D dalga : hint_normal, repeat_enable, filter_linear_mipmap;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sis = fog_at(wp, CAMERA_POSITION_WORLD);
}

void fragment() {
	FOG = fog_at(wp, CAMERA_POSITION_WORLD); // üçgenleri çok büyük: köşeden hesap tutmaz
	vec2 a = texture(dalga, wp.xz / 7.0 + TIME * vec2(0.03, 0.02)).rg + texture(dalga, wp.xz / 19.0 - TIME * vec2(0.012, 0.016)).rg - 1.0;
	vec3 n = normalize(vec3(a.x * 0.35, 1.0, a.y * 0.35));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float f = 0.03 + 0.97 * pow(1.0 - clamp(dot(v, n), 0.0, 1.0), 5.0);
	vec3 r = reflect(-v, n);
	r.y = abs(r.y);
	vec3 s = min(textureLod(sky, vec2((atan(r.x, -r.z) + sky_turn) / TAU + 0.5, acos(r.y) / PI), 1.0).rgb, vec3(4.0));
	ALBEDO = mix(vec3(0.012, 0.075, 0.10), s, f) * mix(vec3(1.0), vec3(0.03, 0.045, 0.09), night);
}
