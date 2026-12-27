shader_type spatial;
render_mode cull_disabled;
#include "araba.gdshaderinc"
// Araba boyası: kir, çürük ve parlaklık tek yerde.
uniform vec3 base : source_color = vec3(0.7, 0.2, 0.15);
uniform float dirt : hint_range(0, 1) = 0.0;
uniform float rust : hint_range(0, 1) = 0.0;
uniform float matte = 0.0;
uniform float inside = 0.0;
// Elle yıkama ve boyama: r temizlenen, g köpüklü, b yeni boya atılan yer.
uniform sampler2D mask : filter_linear, repeat_disable, hint_default_black;
uniform vec3 extent = vec3(2.45, 1.4, 0.8);
uniform vec3 coat : source_color = vec3(0.5);
uniform mat4 to_car = mat4(1.0);
// r: gölge, g: boyalı yer maskesi, b: boyasız yerin grisi
uniform sampler2D tex : hint_default_white, repeat_enable, filter_linear_mipmap;
// Ezikler: xyz yer, w yarıçap. Boyası çizilir, altından sac görünür.
uniform vec4 dents[8];
uniform int dent_n = 0;
varying vec3 p;
varying vec3 pn;

vec2 cell(vec3 q, vec3 n) {
	vec3 a = abs(n);
	float u = clamp(q.x / extent.x * 0.5 + 0.5, 0.006, 0.994);
	float v = clamp(q.y / extent.y, 0.02, 0.98);
	float w = clamp(q.z / extent.z * 0.5 + 0.5, 0.02, 0.98);
	if (a.y >= a.x && a.y >= a.z) return vec2(u, (w + 2.0) * 0.25);
	if (a.z >= a.x) return vec2(u, (v + (n.z > 0.0 ? 0.0 : 1.0)) * 0.25);
	return vec2((w + (n.x > 0.0 ? 0.0 : 1.0)) * 0.5, (v + 3.0) * 0.25);
}

float hash(vec3 q) { q = fract(q * 0.3183099 + 0.1); q *= 17.0; return fract(q.x * q.y * q.z * (q.x + q.y + q.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
varying float gloss;
varying float flake;
void vertex() {
	p = (to_car * vec4(VERTEX, 1.0)).xyz;
	pn = mat3(to_car) * NORMAL;
	WORLD_VARYINGS
}
void fragment() {
	float n = noise(p * 4.0) * 0.6 + noise(p * 13.0) * 0.4;
	vec3 mk = texture(mask, cell(p, pn)).rgb;
	float d = dirt * smoothstep(0.25, 0.75, n + 0.45 - p.y * 0.35) * (1.0 - smoothstep(0.25, 0.6, mk.r + n * 0.1));
	float r = rust * smoothstep(0.62, 0.72, noise(p * 7.0) * 0.5 + (0.75 - p.y) * 0.9);
	vec3 t = texture(tex, UV).rgb;
	vec3 k = mix(vec3(t.b * t.b), mix(base, coat, smoothstep(0.15, 0.55, mk.b + (n - 0.5) * 0.15)) * t.r, t.g);
	vec3 c = mix(k, vec3(0.42, 0.33, 0.22), d * 0.8);
	ALBEDO = mix(c, mix(vec3(0.32, 0.13, 0.05), vec3(0.5, 0.25, 0.1), noise(p * 30.0)), r);
	float sc = 0.0;
	for (int i = 0; i < dent_n; i++) {
		float q = distance(p, dents[i].xyz) / dents[i].w;
		if (q < 1.0) sc = max(sc, (1.0 - q) * (noise(vec3(p.x * 9.0, p.y * 70.0, p.z * 9.0)) * 0.75 + noise(p * 24.0) * 0.55));
	}
	float worn = smoothstep(0.34, 0.42, sc);
	ALBEDO = mix(ALBEDO, mix(vec3(0.5), vec3(0.16, 0.15, 0.15), smoothstep(0.5, 0.62, sc)), worn * 0.9);
	r = max(r, worn * 0.8);
	float clean = (1.0 - d) * (1.0 - r) * t.g;
	float fm = smoothstep(0.3, 0.7, mk.g + (noise(p * 9.0) - 0.5) * 0.5);
	ALBEDO = mix(ALBEDO, vec3(0.86, 0.9, 0.93) * (0.8 + 0.2 * noise(p * 60.0)), fm * 0.94);
	clean *= 1.0 - fm;
	// Boyasız siyah plastik de hafif parlar.
	gloss = max(clean, 0.25 * (1.0 - t.g) * (1.0 - d) * (1.0 - fm));
	METALLIC = 0.0;
	ROUGHNESS = 0.8;
	SPECULAR = 0.0;
	if (inside > 0.5 && t.g < 0.5) {
		ALBEDO = vec3(0.16);
		EMISSION = vec3(0.09);
		gloss = 0.0;
	} else if (!FRONT_FACING) {
		ALBEDO = mix(vec3(0.02), vec3(0.2, 0.19, 0.18), inside);
		EMISSION = vec3(0.10, 0.098, 0.092) * inside;
		gloss = 0.0;
	} else {
		vec3 nn = normalize(wn);
		float nv = dot(nn, normalize(CAMERA_POSITION_WORLD - wp));
		// Alttaki metalik kat rengi taşır, üstteki vernik çevreyi ayna gibi gösterir.
		vec3 deep = env_ref(CAMERA_POSITION_WORLD, nn, 0.55) * ALBEDO * 0.75;
		vec3 coat_ = env_ref(CAMERA_POSITION_WORLD, nn, mix(0.0, 0.5, matte)) * schlick(nv, 0.05) * mix(1.0, 0.45, matte);
		float ao = clamp(t.r * 1.15, 0.0, 1.0);
		EMISSION = (deep * clean + coat_ * gloss) * ao * smoothstep(-0.35, 0.25, nn.y + 0.35);
		ALBEDO *= mix(1.0, 0.72, clean);
	}
	flake = clean * (1.0 - matte);
}

void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float nh = clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0);
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += (min(ggx(nh, mix(0.035, 0.3, matte)), 60.0) * 0.045 * gloss + ggx(nh, 0.42) * 0.16 * flake * ALBEDO) * nl * ATTENUATION * LIGHT_COLOR;
}
