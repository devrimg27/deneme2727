shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// 360 derece fotoğrafı zemine oturtur: araba fotoğrafın içinde duruyormuş gibi görünür.
uniform sampler2D photo : source_color, repeat_enable, filter_linear;
uniform float height = 1.6;
uniform float radius = 40.0;
uniform float turn = 0.0;
uniform float gain = 1.0;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = CAMERA_POSITION_WORLD;
	vec3 d = normalize(w - c);
	float b = dot(c, d);
	float t = -b + sqrt(max(b * b - dot(c, c) + radius * radius, 0.0));
	if (d.y < 0.0) t = min(t, -c.y / d.y);
	vec3 v = normalize(c + d * t - vec3(0.0, height, 0.0));
	vec2 uv = vec2(atan(v.x, -v.z) / TAU + turn, acos(clamp(v.y, -1.0, 1.0)) / PI);
	ALBEDO = textureLod(photo, uv, 0.0).rgb * gain;
}
