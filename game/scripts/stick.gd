class_name Stick
extends Control
## Yaya kumandası: sol altta yürüme topuzu, ekranın kalanında kamera çevirme ve dokunma.

signal tapped(at: Vector2)

var vec := Vector2.ZERO
var look := Vector2.ZERO
var fingers := {}
var edge := 24.0
var blockers: Array = []

func center() -> Vector2:
	return Vector2(edge + 200, size.y - 210)

var map: MiniMap

func _over_button(p: Vector2) -> bool:
	if map and p.distance_to(map.global_position + map.size / 2) < map.size.x / 2 + 14:
		return true
	for root in blockers:
		if is_instance_valid(root) and root.is_visible_in_tree():
			for b in [root] + root.find_children("*", "BaseButton", true, false):
				if b is BaseButton and b.is_visible_in_tree() and b.get_global_rect().has_point(p):
					return true
	return false

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			if not _over_button(e.position):
				fingers[e.index] = {"from": e.position, "at": e.position, "stick": e.position.distance_to(center()) < 230, "t": Time.get_ticks_msec()}
		elif fingers.has(e.index):
			var f: Dictionary = fingers[e.index]
			fingers.erase(e.index)
			if not f.stick and f.from.distance_to(e.position) < 24 and Time.get_ticks_msec() - f.t < 450:
				tapped.emit(e.position)
	elif e is InputEventScreenDrag and fingers.has(e.index):
		var f: Dictionary = fingers[e.index]
		if not f.stick:
			look += e.position - f.at
		f.at = e.position

func _process(_dt: float) -> void:
	if not is_visible_in_tree():
		fingers.clear()
		vec = Vector2.ZERO
		look = Vector2.ZERO
		return
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	for f in fingers.values():
		if f.stick:
			v = ((f.at - center()) / 130.0).limit_length(1.0)
	vec = Vector2.ZERO if v.length() < 0.12 else v
	queue_redraw()

func _draw() -> void:
	var c := center()
	draw_circle(c, 150, Color(0.07, 0.13, 0.15, 0.45))
	draw_arc(c, 150, 0, TAU, 48, Color(1, 1, 1, 0.35), 4, true)
	draw_circle(c + vec * 105, 66, Color("f5b81c", 0.92))
