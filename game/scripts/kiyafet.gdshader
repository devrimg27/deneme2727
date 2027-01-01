shader_type spatial;
// Oyuncunun kıyafeti: maske.r üst, .g alt, .b ayakkabı. Kumaşın kırışığı kalır, rengi değişir. low: camide çorap (corap.gdshader ile aynı).
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap;
uniform sampler2D mask : filter_linear_mipmap;
uniform sampler2D print_ : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform vec3 top : source_color;
uniform vec3 top2 : source_color;
uniform vec3 legs : source_color;
uniform vec3 shoes : source_color;
uniform vec3 on = vec3(0.0); // hangileri boyanır
uniform int kind = 0;        // 0 düz, 1 enine çizgi, 2 kollar farklı, 3 ekose, 4 kamuflaj, 5 göğüs şeridi
uniform float low = 0.0;
// Dokunun yerleşimi (Dress.WHO)
uniform vec3 ton = vec3(0.0225, 0.0195, 0.016);
uniform vec4 sirt = vec4(0.595, 0.275, 0.19, 0.095);
uniform float kol = 0.31;
uniform float bel = 0.765;
uniform vec2 serit = vec2(0.545, 0.2);
uniform float kolserit = 0.56;
uniform float etek = 0.0; // uzun elbise: çorap yalnız ayakta
uniform vec3 sock : source_color = vec3(0.7);

float blob(vec2 p) {
	return sin(p.x * 31.0 + sin(p.y * 23.0) * 1.7) + sin(p.y * 37.0 + sin(p.x * 19.0 + 1.3) * 2.1) + 0.7 * sin((p.x + p.y) * 53.0);
}

#include "lamba.gdshaderinc"
varying vec3 lam;
void vertex() {
	lam = sokak_isigi((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * NORMAL));
}

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	vec3 m = texture(mask, UV).rgb;
	float l = dot(c, vec3(0.33));
	bool arm = UV.x < kol || UV.x > 1.0 - kol;
	vec3 t = top;
	if (kind == 1) t = mix(top, top2, step(0.5, fract(UV.y * 17.0)));
	else if (kind == 2) t = arm || UV.y > bel ? top2 : top;
	else if (kind == 3) t = mix(top, top2, 0.5 * step(0.55, fract(UV.x * 24.0)) + 0.5 * step(0.55, fract(UV.y * 24.0)));
	else if (kind == 4) { float b = blob(UV); t = b > 0.75 ? top2 : (b < -0.9 ? top * 0.35 : top); }
	else if (kind == 5) t = (!arm && (abs(UV.y - serit.x) < 0.03 || abs(UV.y - serit.y) < 0.03)) || (arm && abs(UV.y - kolserit) < 0.02) ? top2 : top;
	float f = pow(clamp(l / ton.x, 0.05, 4.0), 0.55);
	vec3 up = mix(c, t * f * 0.55, on.x);
	vec4 p = texture(print_, (sirt.xy - UV) / sirt.zw);
	if (UV.y < sirt.y && !arm) up = mix(up, p.rgb * min(f, 1.15) * 0.6, p.a);
	vec3 dn = mix(c, legs * 0.5 * pow(clamp(l / ton.y, 0.05, 6.0), 0.6), on.y);
	vec3 sh = mix(c, mix(shoes * 0.6 * pow(clamp(l / ton.z, 0.1, 4.0), 0.5), c, smoothstep(0.09, 0.2, l)), on.z);
	c = mix(mix(mix(c, up, m.r), dn, m.g), sh, m.b);
	float k = low * smoothstep(0.096, 0.088, COLOR.r * 0.25) * (1.0 - etek * max(m.r, m.g));
	ALBEDO = mix(c, sock, k);
	NORMAL_MAP = mix(texture(nrm, UV).xyz, vec3(0.5, 0.5, 1.0), k);
	EMISSION = ALBEDO * lam * 0.6;
	ROUGHNESS = 0.9;
	SPECULAR = 0.35;
}
