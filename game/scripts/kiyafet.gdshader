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
uniform int kind = 0;        // 6 puantiye, 7 çiçek, 0 düz, 1 enine çizgi, 2 kollar farklı, 3 ekose, 4 kamuflaj, 5 göğüs şeridi
uniform int kind_alt = 0;     // altın deseni
uniform vec3 legs2 : source_color;
uniform float sik = 1.0;      // eteğin dokusu daha sıktır
uniform float ince = 0.0;     // şalın altında göğüs ve omuz biraz incelir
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

vec3 desen(int k, vec2 uv, vec3 a, vec3 b, bool arm) {
	if (k == 1) return mix(a, b, step(0.5, fract(uv.y * 17.0)));
	if (k == 2) return arm || uv.y > bel ? b : a;
	if (k == 3) return mix(a, b, 0.5 * step(0.55, fract(uv.x * 24.0)) + 0.5 * step(0.55, fract(uv.y * 24.0)));
	if (k == 4) { float o = blob(uv); return o > 0.75 ? b : (o < -0.9 ? a * 0.35 : a); }
	if (k == 5) return (!arm && (abs(uv.y - serit.x) < 0.03 || abs(uv.y - serit.y) < 0.03)) || (arm && abs(uv.y - kolserit) < 0.02) ? b : a;
	if (k == 6) { vec2 g = uv * 34.0; g.x += 0.5 * mod(floor(g.y), 2.0); return length(fract(g) - 0.5) < 0.22 ? b : a; }
	if (k == 7) {
		vec2 g = uv * 17.0; g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 id = floor(g); vec2 o = fract(g) - 0.5 - 0.12 * sin(id.yx * vec2(5.1, 3.7)); float e = atan(o.y, o.x) + dot(id, vec2(1.7, 2.3)); float r = length(o) * (1.0 + 0.3 * sin(dot(id, vec2(4.3, 7.9))));
		if (r < 0.06) return vec3(0.75, 0.5, 0.08);
		if (r < 0.19 + 0.10 * cos(e * 5.0)) return b * (0.8 + r);
		return r > 0.33 && r < 0.40 && sin(e * 3.0) > 0.55 ? mix(a, vec3(0.06, 0.22, 0.07), 0.7) : a;
	}
	return a;
}

#include "lamba.gdshaderinc"
varying vec3 lam;
void vertex() {
	VERTEX -= NORMAL * ince * smoothstep(1.12, 1.24, VERTEX.y);
	lam = sokak_isigi((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * NORMAL));
	// Kendi ellerin: kabine sokak lambası az girer.
	lam *= mix(0.25, 1.0, smoothstep(0.75, 1.15, distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD)));
}

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	vec3 m = texture(mask, UV).rgb;
	float l = dot(c, vec3(0.33));
	bool arm = UV.x < kol || UV.x > 1.0 - kol;
	vec3 t = desen(kind, UV * sik, top, top2, arm);
	vec3 t2 = desen(kind_alt, UV * sik, legs, legs2, false);
	float f = pow(clamp(l / ton.x, 0.05, 4.0), 0.55);
	vec3 up = mix(c, t * f * 0.55, on.x);
	vec4 p = texture(print_, (sirt.xy - UV) / sirt.zw);
	if (UV.y < sirt.y && !arm) up = mix(up, p.rgb * min(f, 1.15) * 0.6, p.a);
	vec3 dn = mix(c, t2 * 0.5 * pow(clamp(l / ton.y, 0.05, 6.0), 0.6), on.y);
	vec3 sh = mix(c, mix(shoes * 0.6 * pow(clamp(l / ton.z, 0.1, 4.0), 0.5), c, smoothstep(0.09, 0.2, l)), on.z);
	c = mix(mix(mix(c, up, m.r), dn, m.g), sh, m.b);
	float k = low * smoothstep(0.096, 0.088, COLOR.r * 0.25) * (1.0 - etek * max(m.r, m.g));
	ALBEDO = mix(c, sock, k);
	NORMAL_MAP = mix(texture(nrm, UV).xyz, vec3(0.5, 0.5, 1.0), k);
	EMISSION = ALBEDO * lam * 0.6;
	ROUGHNESS = 0.9;
	SPECULAR = 0.35;
}
