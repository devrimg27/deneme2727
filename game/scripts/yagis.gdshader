shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Yağmur ve kar: binlerce damla tek ağdır, hepsini köşe hesabı düşürür. Kutu kameranın çevresinde durur, çıkan damla öbür yandan girer.
global uniform float night;
global uniform sampler2D lamp_map : filter_linear, repeat_disable;
uniform float kar = 0.0; // 0 yağmur, 1 kar
uniform float oran = 1.0; // kaçta kaçı düşsün
uniform vec3 yel = vec3(1.2, 0.0, 0.6);
uniform float yakin = 0.5; // bundan yakını çizilmez: kabinin içine yağmaz
const vec3 KUTU = vec3(26.0, 15.0, 26.0);
varying float gor;
varying vec2 q;

void vertex() {
	vec3 h = vec3(UV2, COLOR.r); // damlanın kutudaki yeri
	vec3 v = mix(vec3(yel.x, -11.0 - 3.0 * COLOR.g, yel.z), vec3(yel.x * 0.9, -1.15 - 0.8 * COLOR.g, yel.z * 0.9), kar);
	vec3 p = h * KUTU + v * TIME;
	p.xz += kar * vec2(sin(TIME * 1.3 + h.x * 40.0), cos(TIME * 1.1 + h.z * 40.0)) * 0.35;
	vec3 c = CAMERA_POSITION_WORLD - KUTU * 0.5;
	p = mod(p - c, KUTU) + c;
	vec3 look = CAMERA_POSITION_WORLD - p;
	float d = length(look);
	vec3 yon = normalize(-v);
	vec3 yan = normalize(cross(yon, look));
	float en = mix(0.0055 + d * 0.0007, 0.016 + 0.014 * COLOR.b + d * 0.0006, kar);
	float boy = mix(0.27 + 0.2 * COLOR.b, 0.0, kar);
	vec3 dik = kar > 0.5 ? normalize(cross(look, yan)) : yon;
	q = UV * 2.0 - 1.0;
	p += yan * q.x * en + dik * q.y * (boy + en * kar);
	gor = step(COLOR.a, oran) * smoothstep(yakin, yakin + 0.6, d) * smoothstep(13.0, 8.0, d) * step(0.02, p.y);
	if (gor <= 0.0) p = vec3(0.0, -999.0, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float a = kar > 0.5 ? smoothstep(1.0, 0.25, length(q)) * 0.9 : (1.0 - q.x * q.x) * (1.0 - q.y * q.y) * 0.34;
	ALBEDO = mix(mix(vec3(0.72, 0.77, 0.82), vec3(0.93, 0.95, 0.98), kar), mix(vec3(0.2, 0.19, 0.18), vec3(0.34, 0.33, 0.32), kar), night);
	ALPHA = a * gor;
}
