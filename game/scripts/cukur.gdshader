shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled, depth_draw_never;
// Asfalttaki çukur: dökülmüş kenar, içinde kırık katman ve çakıl; derinlik bakış açısına göre kayar.
#include "sehir.gdshaderinc"
uniform sampler2DArray col : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D glow : source_color, filter_linear;
uniform sampler2D shade : filter_linear;
varying vec2 seed;
varying vec3 ek;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = vec3(0.0, 1.0, 0.0);
	sis = fog_at(wp, CAMERA_POSITION_WORLD);
	seed = UV2;
	ek = COLOR.rgb;
}

// Kenarı girintili çıkıntılı elips: 1'den küçükse çukurun içi.
float kenar(vec2 q, float s) {
	float a = atan(q.y, q.x);
	float r = 1.0 + 0.13 * sin(a * 3.0 + s) + 0.09 * sin(a * 5.0 + s * 2.3) + 0.05 * sin(a * 11.0 + s * 4.1) + 0.03 * sin(a * 19.0 + s * 7.7);
	return length(q) / r;
}

void fragment() {
	FOG = sis;
	vec3 eye = normalize(CAMERA_POSITION_WORLD - wp);
	vec2 m = fwidth(UV) / max(fwidth(wp.xz), vec2(0.0001)); // metreden elips ölçüsüne
	float ust = kenar(UV, seed.x);
	vec2 kay = -eye.xz / max(eye.y, 0.22) * seed.y;
	vec2 dip = wp.xz + kay;
	float alt = kenar(UV + kay * m, seed.x);
	float tane = texture(col, vec3(dip / 0.7, 13.0)).g;
	float iri = texture(col, vec3(dip / 1.9, 4.0)).g;
	float w = fwidth(ust);
	float ic = 1.0 - smoothstep(0.93 - w, 0.95 + w, ust);
	// Dip: toprak, mıcır; duvar: kesik asfaltın kara kesiti.
	vec3 c = texture(col, vec3(dip / 0.9, 13.0)).rgb * vec3(0.2, 0.19, 0.175) * mix(0.55, 1.15, iri);
	float duvar = smoothstep(0.82, 0.97, alt + (tane - 0.4) * 0.16);
	c = mix(c, vec3(0.032, 0.031, 0.03) * (0.6 + tane), duvar);
	// Çevresi: çatlamış, kararmış, içine mıcır saçılmış asfalt.
	float hale = 1.0 - smoothstep(0.95, 1.5, ust + (iri - 0.4) * 0.5);
	float a = atan(UV.y, UV.x);
	float cat = 1.0 - smoothstep(0.02, 0.07 + w * 2.0, abs(sin(a * 4.0 + seed.x + sin(ust * 9.0) * 0.5)) * ust);
	vec3 dis = mix(vec3(0.07, 0.068, 0.064), vec3(0.2, 0.19, 0.17), step(0.68, tane) * step(0.35, iri));
	c = mix(dis * mix(1.0, 0.4, cat), c, ic);
	c *= mix(1.0, 0.7, ic * smoothstep(0.6, 0.95, ust)); // kenarın gölgesi
	vec2 g = mapuv(wp.xz);
	vec3 e = baked(ek.g > 0.5 ? vec3(0.56) : textureLod(glow, g, 0.0).rgb);
	sun = ek.g > 0.5 ? 1.0 : textureLod(shade, g, 0.0).r;
	vec3 shine = vec3(0.0);
	if (ek.r > 0.5) {
		float su = ic * (1.0 - smoothstep(0.6, 0.72, alt + (iri - 0.4) * 0.3));
		float f = 0.06 + 0.9 * pow(1.0 - clamp(eye.y, 0.0, 1.0), 4.0);
		c = mix(c, vec3(0.05, 0.043, 0.032), su * 0.85);
		shine = mirror(CAMERA_POSITION_WORLD, vec3(0.0, 1.0, 0.0), 1.0) * f * su;
		sun *= 1.0 - su * 0.7;
	}
	c = vivid(c);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	EMISSION = c * e * mix(1.0, 0.9, ic) + shine;
	ALPHA = max(ic, hale * 0.72);
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0) * LIGHT_COLOR / PI;
}
