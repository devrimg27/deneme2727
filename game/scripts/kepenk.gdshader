shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// Sarmal kepenk: alt ucu yukarı kalkar, saclar kutunun içine sarılır.
#include "sehir.gdshaderinc"
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 boya : source_color = vec3(1.0);
uniform float boy = 3.36;
uniform float acik = 0.0; // metre
uniform vec3 ic = vec3(0.5); // içerinin ışığı
uniform float renk = 1.0; // boyanın canlılığı
uniform float kuvvet = 1.0;
uniform bool sokak = false;
varying float y;

void vertex() {
	float k = VERTEX.y / boy;
	VERTEX.y = mix(acik, boy, k);
	y = VERTEX.y;
	UV = vec2(VERTEX.x, -(VERTEX.y - acik)) * 0.5;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * vec3(0.0, 0.0, 1.0));
	sis = vec4(0.0);
}

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	c = mix(vec3(dot(c, vec3(0.3, 0.5, 0.2))), c, renk) * boya;
	// Lamalar arası gölge ve dibin kiri
	float l = fract((y - acik) / 0.095);
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.16, l)) * mix(1.0, 0.86, smoothstep(0.7, 1.0, l)) * mix(0.72, 1.0, smoothstep(0.0, 0.5, y - acik));
	sun = 0.0;
	vec3 e = ic * kuvvet;
	if (sokak && dot(CAMERA_POSITION_WORLD - wp, wn) > 0.0) {
		e = baked(vec3(0.62));
		sun = smoothstep(0.0, 0.25, boy - y);
		NORMAL = (VIEW_MATRIX * vec4(wn, 0.0)).xyz;
		ALBEDO = c;
	} else {
		ALBEDO = vec3(0.0);
	}
	EMISSION = c * e;
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 0.0) * LIGHT_COLOR / PI;
}
