shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Saç: ince uçlar, yarı saydam. Yalnız yakındakilerde.
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying vec3 renk;

void fragment() {
	vec4 c = texture(tex, UV, -0.8);
	float d = length(VERTEX);
	ALPHA = smoothstep(0.14, 0.62, c.a) * (1.0 - smoothstep(9.0, 12.0, d)) * step(c.a, 0.64);
	// Tel tel ton farkı ve köklerin gölgesi.
	renk = c.rgb * 1.12;
	ALBEDO = renk;
	ROUGHNESS = 0.6;
	SPECULAR = 0.12;
	EMISSION = renk * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.1;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += clamp(nl * 0.72 + 0.28, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	// Saçın halkası: ışık telin boyuna değil enine dağılır (Kajiya-Kay); ilki beyaza, ikincisi saçın rengine çalar.
	vec3 tel = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	tel = normalize(tel - NORMAL * dot(tel, NORMAL) + NORMAL * (dot(renk, vec3(3.0)) - 0.25) * 0.35);
	vec3 h = normalize(LIGHT + VIEW);
	float a = dot(tel, h);
	float b = dot(normalize(tel + NORMAL * 0.18), h);
	float k = clamp(nl + 0.25, 0.0, 1.0) * ATTENUATION;
	SPECULAR_LIGHT += (pow(sqrt(max(1.0 - a * a, 0.0)), 90.0) * 0.012 + pow(sqrt(max(1.0 - b * b, 0.0)), 24.0) * renk * 0.13) * k * LIGHT_COLOR;
}
