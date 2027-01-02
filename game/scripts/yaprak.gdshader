shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// Ağaç yaprakları: hafif rüzgâr, ışığı arkadan da geçirir.
#include "sehir.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap;
// Yaprak ekranda üst üste biner: resimden başka her şey köşelerde hesaplanır.
uniform float guz = 0.0; // 1: güz sonu (Hava.autumn)
varying float doygun;
varying vec3 tone;
varying vec3 self;
varying float fade;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sis = fog_at(wp, CAMERA_POSITION_WORLD);
	VERTEX.x += sin(TIME * 1.3 + wp.x * 0.7 + wp.y) * 0.04 * COLOR.r;
	VERTEX.y += sin(TIME * 1.9 + wp.z * 0.9 + wp.x) * 0.03 * COLOR.r;
	vec2 k = COLOR.rg;
	// Her ağaç biraz başka yeşil.
	tone = mix(vec3(0.42, 0.49, 0.42), vec3(0.55, 0.52, 0.41), k.y) * mix(vec3(0.62, 0.74, 0.78), vec3(1.0), smoothstep(0.55, 0.85, k.y)) * mix(vec3(1.0), vec3(1.12, 1.0, 0.8), clamp((k.y - 0.88) * 3.0, -0.3, 1.0)) * (0.6 + 0.4 * k.x);
	// Dal dal ton farkı: kimi öbek taze, kimi yaşlı; tepedekiler güneşten açılır.
	float dal = 0.5 + 0.5 * sin(wp.x * 2.3 + sin(wp.z * 1.7) * 2.0) * sin(wp.y * 2.9 + wp.z * 1.3);
	tone *= mix(vec3(0.78, 0.84, 0.88), vec3(1.1, 1.05, 0.88), dal);
	self = vec3(0.72, 0.85, 1.0) * amb * mix(0.62, 1.0, k.x) * (0.74 + 0.3 * wn.y) * mix(1.0, 0.17, night);
	if (night > 0.01) {
		self += lamps(wp) * vec3(0.62, 0.66, 0.6) * mix(0.55, 1.0, k.x) * night;
	}
	// Güz: kimi ağaç önce sararır, kimi kızarır. Kar üstteki yaprakları örter.
	float sari = guz * smoothstep(0.0, 0.5, guz * 1.3 - 0.6 * fract(k.y * 7.3) + 0.2 * dal);
	tone *= mix(vec3(1.0), mix(vec3(2.1, 1.25, 0.5), vec3(2.0, 0.85, 0.42), fract(k.y * 3.7)), sari);
	float ortu = clamp(hava.y * 1.5, 0.0, 1.0) * smoothstep(-0.25, 0.6, wn.y + 0.35 * dal);
	tone = mix(tone, vec3(2.6, 2.75, 2.95), ortu * 0.9);
	doygun = mix(mix(0.72, 0.45, sari), 0.05, ortu);
	self *= mix(vec3(1.0), vec3(1.12, 1.02, 0.9), hava.z);
	// Kameranın dibindeki yaprak seyrelip kaybolur: ağacın altında yürürken ekran kapanmaz.
	float d = length(CAMERA_POSITION_WORLD - wp);
	fade = (1.0 + 0.012 * d) * mix(1.0, smoothstep(2.6, 5.2, d), smoothstep(1.3, 1.9, wp.y)); // alçak çalı kaybolmaz
}

void fragment() {
	vec4 c = texture(tex, UV, -0.6);
	// Yandan görünen dal kartı çizgi çizgi uzar: seyreltilir, yerini arkasındakiler doldurur.
	vec3 yuz = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float yan = smoothstep(0.1, 0.46, abs(dot(yuz, VIEW)));
	FOG = sis;
	ALBEDO = vivid(mix(vec3(dot(c.rgb, vec3(0.3, 0.6, 0.1))), c.rgb, doygun) * tone * vec3(0.56, 0.62, 0.66));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	EMISSION = ALBEDO * self;
	ALPHA = c.a * fade * mix(0.2, 1.0, yan);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += (clamp(d * 0.75 + 0.25, 0.0, 1.0) + clamp(-d, 0.0, 1.0) * 0.32) * ATTENUATION * LIGHT_COLOR / PI;
}
