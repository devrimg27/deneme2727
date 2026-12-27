shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Martı: INSTANCE_CUSTOM = başlangıç, dönüş yarıçapı, büyüklük, yön.
global uniform float night;
varying float tip;

void vertex() {
	float a = INSTANCE_CUSTOM.x * TAU + TIME * 5.5 / INSTANCE_CUSTOM.y * INSTANCE_CUSTOM.a;
	// Birkaç çırpış, sonra süzülüş.
	float flap = sin(TIME * 9.0 + INSTANCE_CUSTOM.x * 40.0) * smoothstep(-0.2, 0.5, sin(TIME * 0.7 + INSTANCE_CUSTOM.x * 30.0));
	float w = abs(VERTEX.x);
	tip = smoothstep(0.7, 0.95, w);
	vec3 p = VERTEX * INSTANCE_CUSTOM.z;
	p.y += w * (0.22 + flap * 0.42) * INSTANCE_CUSTOM.z;
	p.y += p.x * 0.3 * INSTANCE_CUSTOM.a;
	vec3 f = vec3(-sin(a), 0.0, cos(a)) * INSTANCE_CUSTOM.a;
	vec3 s = vec3(f.z, 0.0, -f.x);
	VERTEX = s * p.x + vec3(0.0, p.y, 0.0) + f * p.z + vec3(cos(a), 0.03 * sin(a * 3.0), sin(a)) * INSTANCE_CUSTOM.y;
}

void fragment() {
	ALBEDO = mix(vec3(0.72, 0.74, 0.78), vec3(0.07), tip) * (FRONT_FACING ? 1.0 : 0.72) * mix(1.0, 0.06, night);
}
