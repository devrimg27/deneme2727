shader_type canvas_item;
// Düğme resmi saydam zemine çizildiği için rengi saydamlıkla çarpılmış durur; burada geri açılır (tus.gd).
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(c.rgb / max(c.a, 0.004), c.a);
}
