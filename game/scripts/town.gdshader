shader_type spatial;
render_mode cull_back;
// Mahalle parçalarının düz renklerine gerçek yüzey fotoğrafı işler: asfalt, tuğla, sıva, çim, beton.
uniform sampler2D colors : source_color, filter_nearest;
uniform sampler2D asphalt : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D brick : source_color, filter_linear_mipmap;
uniform sampler2D plaster : source_color, filter_linear_mipmap;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete : source_color, filter_linear_mipmap;
uniform float house = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 c = texture(colors, UV).rgb;
	vec3 a = abs(wn);
	vec2 uv = a.y > 0.6 ? wp.xz : (a.x > a.z ? wp.zy : wp.xy);
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	float green = c.g - max(c.r, c.b);
	float warm = c.r - c.b;
	vec3 col;
	float rough = 0.95;
	if (green > 0.015 && house > 0.5) {
		// Yeşil bina yerine hardal sıva: mahalleye daha uygun.
		col = vec3(0.36, 0.27, 0.15) * clamp(texture(plaster, uv * 0.2).g / 0.38, 0.45, 1.3);
	} else if (green > 0.015) {
		vec3 g = texture(grass, uv * 0.22).rgb;
		col = a.y > 0.95 && wp.y < 1.5 ? vec3(0.085, 0.115, 0.045) * (0.35 + g.g * 4.5) : vec3(0.055, 0.095, 0.035) * (0.4 + g.g * 4.0);
	} else if (lum < 0.075 && a.y > 0.6 && wp.y < 0.6) {
		col = texture(asphalt, uv * 0.2).rgb * (0.75 + 0.5 * texture(asphalt, uv * 0.021).g / 0.12 * 0.5);
		rough = 0.88;
	} else if (warm > 0.2 && a.y < 0.6 && house > 0.5) {
		col = texture(brick, uv * 0.42).rgb * mix(vec3(1.0), c / max(lum, 0.05), 0.25) * 0.95;
	} else {
		// Mavimsi grileri sıcak griye çek, beyazı patlatma.
		c = mix(c, vec3(lum) * vec3(1.03, 1.0, 0.94), clamp(-warm * 9.0, 0.0, 0.85));
		float d = (a.y > 0.6 ? texture(concrete, uv * 0.25).g / 0.32 : texture(plaster, uv * 0.2).g / 0.38);
		col = min(c, vec3(house > 0.5 || a.y > 0.6 ? 0.36 : 0.42)) * clamp(d, 0.45, 1.25);
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
