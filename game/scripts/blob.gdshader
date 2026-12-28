shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
// Arabanın altındaki temas gölgesi: her modelin kendi altı pişirilmiştir (tools/make_golge.py), resim karekökle saklanır.
uniform sampler2D golge : filter_linear, repeat_disable;
uniform vec2 at = vec2(0.0); // atlastaki göz
uniform vec2 pay = vec2(0.25, 0.142857);
void fragment() {
	float v = textureLod(golge, (at + clamp(vec2(UV.x, UV.y), 0.004, 0.996)) * pay, 0.0).r;
	ALBEDO = vec3(0.0);
	ALPHA = 1.0 - v * v;
}
