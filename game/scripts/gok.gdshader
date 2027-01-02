shader_type sky;
// Gündüz göğü akşam olunca yıldızlı göğe döner.
global uniform float night;
uniform sampler2D day : filter_linear, repeat_enable;
global uniform float canli;
global uniform vec4 hava; // z: bulut
uniform bool sade = false; // zayıf telefon: yıldız fotoğrafı yalnız gece okunur
uniform sampler2D stars : source_color, filter_linear, repeat_enable;

void sky() {
	vec3 d = texture(day, SKY_COORDS).rgb;
	// Kapalı gök: güneşin yeri belli belirsiz, alt yanı koyu, kabarık bulut.
	float kabar = dot(d, vec3(0.3, 0.5, 0.2));
	vec2 bq = EYEDIR.xz / (abs(EYEDIR.y) + 0.22);
	float dalga = sin(bq.x * 1.7 + sin(bq.y * 1.3) * 1.4) * sin(bq.y * 1.9 + sin(bq.x * 0.9)) * 0.5 + sin(bq.x * 4.1 + bq.y * 2.3 + sin(bq.y * 3.7)) * 0.22;
	vec3 kapali = vec3(0.5, 0.545, 0.595) * (0.9 + 0.13 * dalga) * mix(1.22, 0.92, clamp(EYEDIR.y * 1.6, 0.0, 1.0)) + clamp(kabar - 0.4, 0.0, 0.6) * 0.1;
	if (AT_CUBEMAP_PASS) {
		COLOR = mix(d, kapali, hava.z);
	} else {
		float k = smoothstep(0.35, 0.95, night);
		// Akşamüstü ufuk kızarır.
		float dusk = sin(clamp(night, 0.0, 1.0) * PI) * exp(-abs(EYEDIR.y) * 5.0);
		vec3 s = sade && k < 0.01 ? vec3(0.0) : texture(stars, SKY_COORDS).rgb;
		// Şehir göğü gece neredeyse karadır; ufukta sokak lambalarının sıcak pusu durur.
		vec3 gece = s * s / (1.0 + s * s * 1.2) * vec3(1.5, 1.6, 1.8) * 0.34 + vec3(0.016, 0.018, 0.027) + vec3(0.085, 0.056, 0.036) * exp(-abs(EYEDIR.y) * 5.5);
		// Yaz göğü: koyu lacivert yerine açık, ufka doğru puslu.
		float haze = exp(-max(EYEDIR.y, 0.0) * 4.5);
		d = mix(d, vec3(dot(d, vec3(0.25, 0.6, 0.15))) * vec3(0.86, 0.98, 1.1), 0.6) + vec3(0.05, 0.09, 0.14);
		d = mix(d, vec3(0.62, 0.72, 0.82), haze * 0.55);
		d = mix(d, kapali, smoothstep(0.0, 1.0, hava.z));
		gece = mix(gece, vec3(0.05, 0.043, 0.04) * (1.0 + 0.25 * dalga), hava.z);
		dusk *= 1.0 - 0.8 * hava.z;
		COLOR = mix(d * mix(vec3(1.0), vec3(1.9, 0.95, 0.55), dusk), gece, k);
		COLOR = max(mix(vec3(dot(COLOR, vec3(0.3, 0.59, 0.11))), COLOR, canli), 0.0);
	}
}
