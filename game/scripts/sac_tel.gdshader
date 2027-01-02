shader_type spatial;
render_mode cull_disabled;
// Kısa saç: kafanın üstüne örülen katmanlar (sac_tel.gd). Her katmanda yalnız tellerin kesiti çizilir, yukarı çıktıkça incelir.
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying float kat;
varying vec3 renk;

void vertex() {
	kat = UV2.x;
}

float zar(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }

void fragment() {
	// Tutamlar kafa resmindeki gerçek saçtan gelir: parlak tutam yüksek, arası alçaktır. Üstüne tel tel ayrıntı biner.
	vec3 c = texture(tex, UV, -0.7).rgb;
	vec3 genis = textureLod(tex, UV, 4.5).rgb;
	float ton = dot(c, vec3(1.0)) / max(dot(genis, vec3(1.0)), 0.02);
	vec2 g = floor(UV * vec2(820.0, 560.0));
	float z = zar(g);
	float boy = 0.52 + (ton - 1.0) * 0.75 + (z - 0.5) * 0.45;
	boy *= smoothstep(0.5, 0.95, UV2.y);
	if (kat > boy) discard;
	renk = mix(c, genis, 0.25) * mix(0.62, 1.22, kat) * (0.88 + 0.24 * z);
	renk = mix(vec3(dot(renk, vec3(0.33))), renk, 0.86);
	ALBEDO = renk;
	ROUGHNESS = 0.7;
	SPECULAR = 0.1;
	EMISSION = vec3(0.0);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += clamp(nl * 0.75 + 0.25, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 tel = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	tel = normalize(tel - NORMAL * dot(tel, NORMAL) * 0.8 + NORMAL * 0.15);
	float b = dot(tel, normalize(LIGHT + VIEW));
	SPECULAR_LIGHT += pow(sqrt(max(1.0 - b * b, 0.0)), 30.0) * (renk * 0.16 + 0.006) * clamp(nl + 0.25, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR;
}
