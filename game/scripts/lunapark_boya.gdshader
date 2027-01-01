shader_type spatial;
// Lunaparkın boyalı demiri: gece kendi ampullerinin sıcak ışığıyla aydınlanır.
uniform float acik = 1.0;
global uniform float night;
varying float yakin;
void vertex() {
	float y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	yakin = mix(0.55, 1.0, smoothstep(0.0, 2.6, y)) * mix(1.0, 0.45, smoothstep(6.0, 24.0, y));
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.42;
	SPECULAR = 0.45;
	EMISSION = COLOR.rgb * vec3(1.0, 0.76, 0.5) * 0.42 * yakin * night * acik;
}
