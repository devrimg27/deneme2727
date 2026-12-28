shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled;
// Garajın önü: fotoğraf kaplama, pişmiş gök ışığı ve güneş gölgesi (tools/make_cephe.py).
#include "sehir.gdshaderinc"
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D isik : repeat_disable, filter_linear; // r gök, g güneş, b kir
uniform sampler2D shade : filter_linear, hint_default_white; // karşı binaların, ağaçların gölgesi
uniform sampler2D glow : filter_linear, hint_default_white;
uniform bool esya = false;
varying float islak;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sis = fog_at(wp, CAMERA_POSITION_WORLD);
}

void fragment() {
	FOG = sis;
	vec3 c = texture(tex, UV).rgb;
	vec3 n = normalize(wn);
	vec3 l = esya ? vec3(COLOR.rg, 1.0) : texture(isik, UV2).rgb;
	if (esya) c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.72) * 0.62; // atlasın renkleri kapalı yere göre açıktı
	if (!esya) c *= COLOR.rgb * l.b;
	sun = l.g;
	float gokten = l.r * l.r;
	islak = 0.0;
	if (n.y > 0.7 && wp.y < 0.3) {
		vec2 g = mapuv(wp.xz);
		sun = min(sun, textureLod(shade, g, 0.0).r);
		// Yağlı yer güneşte parlar.
		islak = (1.0 - l.b) * 0.5;
	}
	c = vivid(c);
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = c * baked(vec3(sqrt(gokten * 0.62)) * vec3(0.97, 1.0, 1.04));
	ROUGHNESS = 1.0;
}

void light() {
	float a = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0);
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * a * LIGHT_COLOR / PI;
	if (islak > 0.0 && LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 40.0) * islak * a * LIGHT_COLOR;
	}
}
