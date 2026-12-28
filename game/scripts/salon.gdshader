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
uniform sampler2D canli_ayna : filter_linear, repeat_disable, hint_default_black; // güçlü telefonda gerçek yansıma (scripts/mercek.gd)
uniform bool canli_var = false;
uniform float sinir = 100.0; // sokaktan bakınca sağ duvar binanın içinde kalır
varying vec3 p;
varying vec3 goz;
varying vec3 yon;
uniform bool her_yon = false; // dükkânlarda duvar, tezgâh ve ayna da parlar

void vertex() {
	if (VERTEX.x > sinir) {
		VERTEX = esya ? vec3(sinir, 0.0, hi.z) : vec3(sinir, VERTEX.yz);
	}
	p = VERTEX;
	yon = NORMAL;
	goz = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	vec4 l = esya ? COLOR : texture(isik, UV2);
	l *= l * 4.0;
	if (!her_yon && p.y < 0.02 && p.z > 7.2) l = vec4(vec3(0.16), 0.5); // kepenk eşiği: pişirilirken kepengin altında karanlık kalmıştı
	if (!esya) {
		c *= COLOR.rgb;
	}
	vec3 e = l.rgb + l.a * gun * vec3(0.96, 1.0, 1.08);
	if (!esya && !her_yon && p.y > 0.003 && p.y < 0.005 && p.z > 6.3 && p.z < 6.6) {
		// Su giderinin döküm ızgarası: çubuklar, aralarında karanlık oluk.
		float w = fwidth(p.x) * 30.0;
		float bar = mix(smoothstep(0.42, 0.42 + max(w, 0.05), abs(fract(p.x * 30.0) - 0.5) * 2.0), 0.55, clamp(w * 1.4 - 0.3, 0.0, 1.0));
		bar = max(bar, smoothstep(0.07, 0.085, abs(p.z - 6.45)));
		c = mix(vec3(0.012), vec3(0.17, 0.165, 0.16), bar);
	}
	vec3 o = c * e;
	float cila = esya ? 0.0 : COLOR.a;
	bool yer = p.y < 0.05;
	if (cila > 0.02 && (yer || her_yon)) {
		// Cilalı zemin: odanın resmi kutuya oturtulup yerden yansıtılır.
		vec3 v = normalize(p - goz);
		vec3 n = yer ? vec3(0.0, 1.0, 0.0) : normalize(yon);
		vec3 r = reflect(v, n);
		float dik = clamp(-dot(v, n), 0.0, 1.0);
		bool cam = cila > 0.98 && !yer; // ayna
		vec3 t = (mix(lo, hi, step(vec3(0.0), r)) - p) / (r + vec3(1e-5));
		vec3 d = normalize(p + r * min(t.x, min(t.y, t.z)) - orta);
		float g = dot(c, vec3(0.4));
		float lod = mix(6.0, 1.2, cila * cila) + (0.3 - g) * 2.0;
		vec3 q = textureLod(ayna, vec2(atan(d.x, -d.z) / TAU + 0.5, acos(clamp(d.y, -1.0, 1.0)) / PI), cam ? 0.0 : max(lod, 0.0)).rgb;
		q = pow(q, vec3(2.2)) * 4.0;
		float f = 0.035 + 0.75 * pow(1.0 - dik, 4.0);
		if (cam) f = 0.9;
		if (canli_var && yer) {
			// Zeminin dalgası yansımayı titretir; mat yerde dağıtır, uzadıkça yayılır.
			vec2 u = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
			float rough = mix(0.022, 0.0035, cila) * (1.3 - g);
			vec3 s = vec3(0.0);
			vec2 dort = mod(floor(FRAGCOORD.xy), 2.0);
			float turn = (dort.x * 2.0 + dort.y) * 0.6;
			for (int i = 0; i < 8; i++) {
				float a = turn + float(i) * 2.4;
				float r2 = sqrt((float(i) + 0.5) / 8.0);
				s += textureLod(canli_ayna, u + vec2(cos(a) * 0.6, sin(a) * 1.9) * r2 * rough, 0.0).rgb;
			}
			s /= 8.0;
			s += dFdx(s) * (0.5 - dort.x);
			s += dFdy(s) * (0.5 - dort.y);
			q = pow(max(s, 0.0), vec3(2.2)) * 2.5 / kuvvet;
			f = 0.12 + 0.88 * pow(1.0 - clamp(-v.y, 0.0, 1.0), 2.1);
			f *= 0.8 + 0.4 * g;
		}
		o = mix(o, q, clamp(f * cila, 0.0, 1.0));
	}
	ALBEDO = o * kuvvet;
}
