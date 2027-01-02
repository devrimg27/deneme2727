shader_type spatial;
render_mode unshaded, shadows_disabled;
// Lunaparkın ampulleri ve ışıklı levhaları. Gündüz sönük cam, gece sırayla koşan ışık.
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform bool levha = false;
uniform float acik = 1.0; // 0: kapalı, 1: çalışıyor
uniform float hiz = 2.2;
global uniform float night;
varying float yan;

void vertex() {
	if (!levha) {
		// Sırada dört ampulden biri söner, sönük yer ilerler.
		float s = fract(UV.x - TIME * hiz * 0.25);
		yan = acik * (0.35 + 0.65 * smoothstep(0.0, 0.3, s) * smoothstep(1.0, 0.72, s));
		// Uzakta ampul bir noktadan küçülmesin diye biraz büyür.
		float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
		VERTEX += NORMAL * clamp(d * 0.00055 - 0.01, 0.0, 0.14);
	}
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (levha) {
		c = texture(tex, UV).rgb;
		ALBEDO = c * mix(0.78, mix(0.1, 0.62, acik), night);
	} else {
		vec3 cam = mix(c, vec3(0.75), 0.25) * mix(0.62, 0.1, night);
		ALBEDO = mix(cam, c * mix(1.05, 1.45, night), yan);
	}
}
