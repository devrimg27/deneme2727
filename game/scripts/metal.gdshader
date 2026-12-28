shader_type spatial;
render_mode cull_back;
// Döşeme, krom, plastik, lastik: renk + metal/pürüz haritası + çevre yansıması.
#include "araba.gdshaderinc"
uniform sampler2D col : source_color, repeat_enable, filter_linear_mipmap, hint_default_white;
// g: pürüz, b: metal
uniform sampler2D mr : repeat_enable, filter_linear_mipmap, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform float rough = 1.0;
uniform float metal = 1.0;
uniform float shine = 1.0;
uniform float lift = 1.0;
uniform float fill = 0.0;
uniform vec3 glow = vec3(0.0);
uniform vec3 glow_back = vec3(0.0);
varying float ox;
uniform bool vcol = false;
uniform float dull = 0.0;
// Far camı: arkada aynalı yuva, önde parlak kapak.
uniform float lens = 0.0;
varying float cov;
// Işıklı jantın yalnız mavi çizgileri parlar.
uniform float neon = 0.0;
varying float ro;
varying vec3 f0;

void vertex() { ox = VERTEX.x; WORLD_VARYINGS }

void fragment() {
	vec3 c = vcol && UV.y < -5.0 ? vec3(1.0) : texture(col, UV).rgb * tint.rgb * lift;
	vec3 q = texture(mr, UV).rgb;
	ro = clamp(q.g * rough, 0.04, 1.0);
	float m = q.b * metal;
	if (vcol) {
		c *= COLOR.rgb;
		m = COLOR.a;
		ro = mix(ro, 0.16, m);
	}
	// Bakımsız jant: fren tozu ve oksit.
	if (dull > 0.0) {
		float dirt = clamp(dull * (0.65 + 0.6 * fract(sin(dot(floor(UV * 90.0), vec2(12.9, 78.2))) * 437.5)) * m, 0.0, 1.0);
		c = mix(c, vec3(0.21, 0.15, 0.1), dirt * 0.8);
		m *= 1.0 - dirt * 0.9;
		ro = mix(ro, 0.95, dirt);
	}
	vec3 nn = normalize(wn);
	vec3 gn = nn;
	cov = 0.0;
	if (lens > 0.0) {
		cov = lens * (1.0 - smoothstep(0.1, 0.8, ro));
		float lum = dot(c, vec3(0.33));
		// Dokudaki ışık ve gölge çizgileri yuvanın girinti çıkıntısı sayılır.
		vec3 px = dFdx(wp);
		vec3 py = dFdy(wp);
		vec3 bump = (px * dFdx(lum) / max(dot(px, px), 1e-9) + py * dFdy(lum) / max(dot(py, py), 1e-9)) * 0.012;
		gn = normalize(nn - bump * min(1.0, 1.2 / max(length(bump), 1e-4)));
		m = smoothstep(0.35, 0.75, lum) * (1.0 - smoothstep(0.12, 0.3, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)))) * 0.85 * cov;
		c *= mix(1.0, 0.45 + 0.7 * lum, cov);
	}
	f0 = mix(vec3(0.04), max(c, vec3(0.35)), m);
	float nv = clamp(dot(nn, normalize(CAMERA_POSITION_WORLD - wp)), 0.0, 1.0);
	float k = pow(1.0 - nv, 5.0) * (1.0 - ro);
	vec3 f = f0 + (vec3(1.0) - f0) * k;
	ALBEDO = c * (1.0 - m * (vcol ? 0.45 : 0.85));
	METALLIC = 0.0;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = env_ref(CAMERA_POSITION_WORLD, gn, max(ro * 0.8, 0.35 * cov)) * f * shine * mix(1.0, 0.35, ro * (1.0 - m)) + c * fill * (0.7 + 0.3 * nn.y) + c * (ox > 0.0 || glow.r > 0.0 && glow_back.r == 0.0 ? glow : glow_back) + c * neon * step(0.3, c.b - c.r);
	if (cov > 0.0) EMISSION += env_ref(CAMERA_POSITION_WORLD, nn, 0.0) * schlick(nv, 0.06) * cov;
}

void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float nh = clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0);
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += min(ggx(nh, max(ro * ro, 0.03)), 40.0) * 0.25 * f0 * shine * nl * ATTENUATION * LIGHT_COLOR;
}
