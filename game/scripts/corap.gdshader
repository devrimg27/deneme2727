shader_type spatial;
// Bileğin altı (dinlenme yüksekliği COLOR.r * 0.25 m) çorap ya da ten rengi olur: camide ayakkabı yok.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap;
uniform sampler2D mask : filter_linear_mipmap, hint_default_black; // uzun elbisenin yeri: çorap onu boyamaz
uniform vec3 sock : source_color = vec3(0.7);
#include "lamba.gdshaderinc"
varying vec3 lam;
void vertex() {
	lam = sokak_isigi((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * NORMAL));
}

void fragment() {
	float k = smoothstep(0.096, 0.088, COLOR.r * 0.25) * (1.0 - max(texture(mask, UV).r, texture(mask, UV).g));
	vec3 n = texture(nrm, UV).xyz;
	ALBEDO = mix(texture(tex, UV).rgb, sock, k);
	NORMAL_MAP = mix(n, vec3(0.5, 0.5, 1.0), k);
	EMISSION = ALBEDO * lam * 0.6;
	ROUGHNESS = 0.9;
	SPECULAR = 0.35;
}
