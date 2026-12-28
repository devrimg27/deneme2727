shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled;
// Cam kuleler: doğramalar, göğü yansıtan camlar, gece yanan ofisler. UV metre cinsindendir.
#include "sehir.gdshaderinc"
varying flat float tint;
const vec3 GLASS[6] = {vec3(0.05, 0.10, 0.15), vec3(0.04, 0.09, 0.09), vec3(0.09, 0.09, 0.10), vec3(0.13, 0.09, 0.05), vec3(0.03, 0.06, 0.14), vec3(0.12, 0.14, 0.15)};

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sis = fog_at(wp, CAMERA_POSITION_WORLD);
	tint = floor(UV2.x + 0.5);
}

void fragment() {
	FOG = sis;
	// glTF dışa aktarımı dikey ekseni çevirir.
	vec2 m = vec2(UV.x, UV.y);
	vec2 cell = vec2(1.6, 3.6);
	vec2 g = m / cell;
	vec2 id = floor(g);
	vec2 f = fract(g);
	vec2 w = fwidth(g);
	// Uzakta doğrama çizgileri titremesin, ortalamaya kaysın.
	float far = clamp(max(w.x, w.y) * 1.6, 0.0, 1.0);
	float bar = max(smoothstep(0.05 + w.x, 0.05, min(f.x, 1.0 - f.x)), smoothstep(0.02 + w.y, 0.02, min(f.y, 1.0 - f.y)));
	bar = mix(bar, 0.16, far);
	float slab = mix(step(f.y, 0.2), 0.2, far);
	float r = fract(sin(dot(id + tint * 7.0, vec2(12.99, 78.23))) * 43758.5);
	vec3 n = normalize(wn);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - wp);
	float fr = 0.34 + 0.6 * pow(1.0 - clamp(dot(eye, n), 0.0, 1.0), 3.0);
	vec3 tilt = normalize(n + (vec3(r, fract(r * 7.3), fract(r * 3.7)) - 0.5) * 0.035 * (1.0 - far));
	vec3 base = GLASS[int(tint)] * (0.75 + 0.5 * r) * (1.0 - 0.35 * slab);
	vec3 e = baked(COLOR.rgb);
	sun = COLOR.a;
	vec3 frame = vec3(0.32, 0.33, 0.35);
	ALBEDO = mix(base, frame, bar);
	vec3 c = mix(base * e, mirror(CAMERA_POSITION_WORLD, tilt, 1.0) * mix(vec3(1.0), GLASS[int(tint)] * 5.0, 0.35), fr);
	c = mix(c, frame * e, bar);
	float on = step(0.66, fract(r * 13.7)) * (1.0 - slab) * (1.0 - bar);
	c += mix(vec3(1.0, 0.8, 0.52), vec3(0.8, 0.9, 1.0), step(0.5, fract(r * 5.1))) * on * night * (0.35 + 0.5 * r);
	EMISSION = vivid(c);
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0) * LIGHT_COLOR / PI;
}
