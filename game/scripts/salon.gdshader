shader_type spatial;
render_mode cull_back, unshaded, shadows_disabled;
// Garajın içi: fotoğraf kaplama x pişmiş ışık (tools/make_garaj.py). Telefonda ışık hesabı yoktur.
// Işık haritası: rgb lambalar, a kapıdan giren gün. Değer: (karekök) x 4.
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D isik : repeat_disable, filter_linear;
uniform sampler2D ayna : repeat_enable, filter_linear_mipmap;
uniform vec3 lo = vec3(-12.0, 0.0, -7.2);
uniform vec3 hi = vec3(2.0, 3.9, 7.2);
uniform vec3 orta = vec3(-5.0, 1.5, 0.8); // yansıma resminin çekildiği yer
uniform float gun = 0.0;
uniform float kuvvet = 1.0;
uniform bool esya = false; // eşya: ışığı köşe renginde
uniform float sinir = 100.0; // sokaktan bakınca sağ duvar binanın içinde kalır
varying vec3 p;
varying vec3 goz;

void vertex() {
	if (VERTEX.x > sinir) {
		VERTEX = esya ? vec3(sinir, 0.0, hi.z) : vec3(sinir, VERTEX.yz);
	}
	p = VERTEX;
	goz = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	vec4 l = esya ? COLOR : texture(isik, UV2);
	l *= l * 4.0;
	if (!esya) {
		c *= COLOR.rgb;
	}
	vec3 e = l.rgb + l.a * gun * vec3(0.96, 1.0, 1.08);
	vec3 o = c * e;
	float cila = esya ? 0.0 : COLOR.a;
	if (cila > 0.02 && p.y < 0.05) {
		// Cilalı zemin: odanın resmi kutuya oturtulup yerden yansıtılır.
		vec3 v = normalize(p - goz);
		vec3 r = vec3(v.x, -v.y, v.z);
		vec3 t = (mix(lo, hi, step(vec3(0.0), r)) - p) / (r + vec3(1e-5));
		vec3 d = normalize(p + r * min(t.x, min(t.y, t.z)) - orta);
		float g = dot(c, vec3(0.4));
		float lod = mix(6.0, 1.2, cila * cila) + (0.3 - g) * 2.0;
		vec3 q = textureLod(ayna, vec2(atan(d.x, -d.z) / TAU + 0.5, acos(clamp(d.y, -1.0, 1.0)) / PI), max(lod, 0.0)).rgb;
		q = pow(q, vec3(2.2)) * 4.0;
		float f = 0.035 + 0.75 * pow(1.0 - clamp(-v.y, 0.0, 1.0), 4.0);
		o = mix(o, q, f * cila);
	}
	ALBEDO = o * kuvvet;
}
