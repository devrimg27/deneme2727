class_name ElFreni
extends Button
## Çekince kalkan el freni kolu. Kol milinde döner, gövdesi önünde durur.

const ARM := preload("res://ui/elfren_kol.png")
const BODY := preload("res://ui/elfren_alt.png")
var on := false
var pull := 0.0

func setup() -> ElFreni:
	flat = true
	focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	return self

func _process(dt: float) -> void:
	var to := 1.0 if on else 0.0
	if pull != to and visible:
		pull = move_toward(pull, to, dt * 5.0)
		queue_redraw()

func _draw() -> void:
	var k := size.x / 590.0
	var o := Vector2(0, size.y - 236 * k)
	var hub := o + Vector2(540, 97) * k
	draw_set_transform(hub, lerpf(-0.13, 0.15, pull), Vector2(k, k))
	draw_texture_rect(ARM, Rect2(-540, -153, 500, 176), false)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(BODY, Rect2(o, Vector2(582, 232) * k), false)
	var f := get_theme_default_font()
	var c := Color.WHITE.lerp(Color("ff6a58"), pull)
	draw_string_outline(f, Vector2(0, size.y + 20), Dil.c("El freni"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 23, 7, Color(0, 0, 0, 0.6))
	draw_string(f, Vector2(0, size.y + 20), Dil.c("El freni"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 23, c)
