shader_type sky;
// Gündüz göğü akşam olunca yıldızlı göğe döner.
global uniform float night;
uniform sampler2D day : filter_linear, repeat_enable;
uniform sampler2D stars : source_color, filter_linear, repeat_enable;

void sky() {
	vec3 d = texture(day, SKY_COORDS).rgb;
	if (AT_CUBEMAP_PASS) {
		COLOR = d;
	} else {
		float k = smoothstep(0.35, 0.95, night);
		// Akşamüstü ufuk kızarır.
		float dusk = sin(clamp(night, 0.0, 1.0) * PI) * exp(-abs(EYEDIR.y) * 5.0);
		vec3 s = texture(stars, SKY_COORDS).rgb;
		COLOR = mix(d * mix(vec3(1.0), vec3(1.9, 0.95, 0.55), dusk), s * s * vec3(1.5, 1.75, 2.3) * 1.7 + vec3(0.05, 0.08, 0.17), k);
	}
}
