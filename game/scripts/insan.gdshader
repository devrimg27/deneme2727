shader_type spatial;
// İnsan teni ve kumaşı. Tende ışık derinin içinden kızararak sızar, yağlı yerler ve göz parlar; kumaşın kenarında tüy ışır.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap;
uniform sampler2D isil : filter_linear_mipmap, hint_default_black; // ten parlaklığı (Rocketbox specular)
uniform bool ten = true;
uniform vec4 boya : source_color = vec4(0.0); // kumaşın yeni rengi (eller dokunun altında, iki köşededir)
uniform sampler2D esarp : filter_linear_mipmap, hint_default_black; // başörtüsünün yeri: beyazsa boya yalnız orayı boyar
global uniform sampler2D desen : filter_linear, repeat_enable;
varying float yag;
varying float deri;
varying vec3 renk;

#include "lamba.gdshaderinc"
varying vec3 lam;
void vertex() {
	lam = sokak_isigi((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * NORMAL));
	// Kendi ellerin: kabine sokak lambası az girer.
	lam *= mix(0.25, 1.0, smoothstep(0.75, 1.15, distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD)));
}

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	if (ten) c = mix(c, boya.rgb * (0.25 + 1.05 * dot(c, vec3(0.3, 0.5, 0.2))), boya.a * texture(esarp, UV).r);
	else if (boya.a > 0.0 && !(UV.y > 0.832 && abs(UV.x - 0.505) > 0.262)) c = boya.rgb * (0.7 + 0.9 * dot(c, vec3(0.3, 0.5, 0.2)));
	vec3 n = texture(nrm, UV).xyz;
	yag = ten ? texture(isil, UV).r : 0.0;
	// Baş dokusunda saç ve kaş da var: ten sıcak ve açık olandır.
	deri = ten ? smoothstep(0.05, 0.15, c.r - c.b) * smoothstep(0.08, 0.2, c.r) : 0.0;
	float yakin = clamp(1.7 - length(VERTEX) * 0.55, 0.0, 1.0);
	if (yakin > 0.0) {
		vec2 q = UV * (ten ? 1100.0 : 1500.0) / 256.0;
		float h = textureLod(desen, q, 0.0).r;
		vec2 e = vec2(textureLod(desen, q + vec2(0.0026, 0.0), 0.0).r, textureLod(desen, q + vec2(0.0, 0.0026), 0.0).r) - h;
		n.xy += e * yakin * (ten ? 0.10 * deri : 0.16);
		c *= 1.0 + (h - 0.5) * yakin * (ten ? 0.10 * deri : 0.18);
	}
	// Ten güneşte turuncuya kaçmasın: rengi biraz durulur; saç ten sanılıp kızarmaz.
	if (ten) c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(1.1, 0.99, 0.9), 0.12) * mix(vec3(1.0), vec3(1.05, 0.985, 0.9), deri);
	renk = c;
	ALBEDO = c;
	NORMAL_MAP = n;
	ROUGHNESS = ten ? mix(0.62, 0.34, clamp(yag * 1.6, 0.0, 1.0)) : 0.88;
	SPECULAR = ten ? 0.28 + 0.5 * yag : 0.2;
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	RIM = 0.0;
	// Kenarda ince tüy ve derinin altından gelen sıcaklık.
	EMISSION = c * pow(1.0 - nv, 3.0) * (ten ? vec3(0.05, 0.034, 0.026) * deri : vec3(0.05)) + c * lam * 0.6;
}

float ggx(float nh, float a) {
	float a2 = a * a;
	float d = nh * nh * (a2 - 1.0) + 1.0;
	return a2 / (PI * d * d);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	vec3 w = vec3(0.19, 0.11, 0.08) * deri;
	vec3 d = clamp((vec3(nl) + w) / ((1.0 + w) * (1.0 + w)), 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float f = 0.03 + 0.97 * pow(1.0 - clamp(dot(VIEW, h), 0.0, 1.0), 5.0);
	float r = ROUGHNESS * ROUGHNESS;
	float s = ten ? ggx(nh, r) * 0.65 + ggx(nh, r * 0.45) * 0.35 * yag * 2.0 : ggx(nh, r) * 0.6;
	SPECULAR_LIGHT += min(s, 24.0) * f * 0.5 * (ten ? 0.45 + 1.6 * yag : 0.6) * clamp(nl, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR;
	// Kumaş tüyü: ışığa yandan bakınca açılır.
	if (!ten) DIFFUSE_LIGHT += vec3(pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * 0.25) * clamp(nl + 0.3, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
