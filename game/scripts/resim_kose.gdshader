shader_type canvas_item;
// Resmin köşelerini yuvarlatır, istenen kenarını kartın rengine eritir.
uniform vec2 size = vec2(400.0, 220.0);
uniform vec4 r = vec4(24.0); // sol üst, sağ üst, sağ alt, sol alt
uniform vec4 col : source_color = vec4(0.06, 0.08, 0.1, 1.0);
uniform vec2 part = vec2(1.0); // resmin görünen payı
uniform vec2 fade = vec2(0.0); // x: sağ kenar, y: alt kenar; payı
void fragment() {
	COLOR = texture(TEXTURE, (UV - 0.5) * part + 0.5);
	vec2 p = (UV - 0.5) * size;
	float k = p.y < 0.0 ? (p.x < 0.0 ? r.x : r.y) : (p.x > 0.0 ? r.z : r.w);
	vec2 q = abs(p) - size * 0.5 + k;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - k;
	if (fade.x > 0.0) COLOR.rgb = mix(COLOR.rgb, col.rgb, smoothstep(1.0 - fade.x, 1.0, UV.x));
	if (fade.y > 0.0) COLOR.rgb = mix(COLOR.rgb, col.rgb, smoothstep(1.0 - fade.y, 1.0, UV.y));
	COLOR.a *= clamp(0.5 - d, 0.0, 1.0);
}
