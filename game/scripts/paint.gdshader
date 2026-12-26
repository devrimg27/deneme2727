shader_type spatial;
// Araba boyası: kir, çürük ve parlaklık tek yerde.
uniform vec3 base : source_color = vec3(0.7, 0.2, 0.15);
uniform float dirt : hint_range(0, 1) = 0.0;
uniform float rust : hint_range(0, 1) = 0.0;
uniform mat4 to_car = mat4(1.0);
varying vec3 p;

float hash(vec3 q) { q = fract(q * 0.3183099 + 0.1); q *= 17.0; return fract(q.x * q.y * q.z * (q.x + q.y + q.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { p = (to_car * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = noise(p * 4.0) * 0.6 + noise(p * 13.0) * 0.4;
	float d = dirt * smoothstep(0.25, 0.75, n + 0.45 - p.y * 0.35);
	float r = rust * smoothstep(0.62, 0.72, noise(p * 7.0) * 0.5 + (0.75 - p.y) * 0.9);
	vec3 c = mix(base, vec3(0.42, 0.33, 0.22), d * 0.8);
	ALBEDO = mix(c, mix(vec3(0.32, 0.13, 0.05), vec3(0.5, 0.25, 0.1), noise(p * 30.0)), r);
	METALLIC = 0.25 * (1.0 - d) * (1.0 - r);
	ROUGHNESS = mix(0.22, 0.95, max(d, r));
	SPECULAR = 0.6 * (1.0 - d);
}
