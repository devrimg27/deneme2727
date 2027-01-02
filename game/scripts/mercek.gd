class_name Mercek
extends Node
## Güçlü telefonun görüntü ekleri: köşe gölgesi, kenar yumuşatma ve film dokunuşu, garaj zemininde gerçek yansıma.
## Zayıf kademelerde hepsi kapalıdır.

var kose: MeshInstance3D
var film: ColorRect
var layer: CanvasLayer
var ayna: SubViewport
var ayna_cam: Camera3D
var cam: Camera3D
var level := 9

func setup(c: Camera3D) -> Mercek:
	cam = c
	kose = MeshInstance3D.new()
	kose.mesh = QuadMesh.new()
	kose.extra_cull_margin = 16384
	kose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kose.layers = 1 << 19
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/kose.gdshader")
	m.render_priority = -100 # camdan, dumandan, yazıdan önce
	kose.material_override = m
	kose.position.z = -1
	cam.add_child(kose)
	layer = CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	film = ColorRect.new()
	film.set_anchors_preset(Control.PRESET_FULL_RECT)
	film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film.material = ShaderMaterial.new()
	film.material.shader = preload("res://scripts/film.gdshader")
	layer.add_child(film)
	return self

func set_level(n: int) -> void:
	level = n
	kose.visible = n < 2
	layer.visible = n < 2
	if n >= 2:
		_drop()

func _drop() -> void:
	if ayna:
		ayna.queue_free()
		ayna = null

## Garajın cilalı zemini: oda, kameranın yere göre aynadaki yerinden bir daha çizilir.
func mirror(hall: Node3D, floor_y := 0.0) -> void:
	if hall == null or level >= 2 or hall.stage < 1:
		if ayna:
			_drop()
			if hall:
				_give(hall, null)
		return
	if ayna == null:
		ayna = SubViewport.new()
		ayna.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		ayna.positional_shadow_atlas_size = 0
		add_child(ayna)
		ayna_cam = Camera3D.new()
		ayna_cam.cull_mask = 0xFFFFF & ~(1 << 19) & ~(1 << 18)
		var e: Environment = cam.get_world_3d().environment.duplicate()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color.BLACK
		e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		e.tonemap_exposure = 0.4 # aydınlık lamba kırpılmasın; gölgelendirici geri açar
		e.glow_enabled = false
		e.adjustment_enabled = false
		e.fog_enabled = false
		ayna_cam.environment = e
		ayna.add_child(ayna_cam)
	var win := get_viewport().get_visible_rect().size
	var size := Vector2i(win * (0.6 if level == 0 else 0.45) * minf(1.0, 1080.0 / win.y))
	if ayna.size != size:
		ayna.size = size
	var t := cam.global_transform
	var b := t.basis.orthonormalized()
	var f := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	ayna_cam.global_transform = Transform3D(Basis(f.call(b.x), -f.call(b.y), f.call(b.z)), Vector3(t.origin.x, 2.0 * floor_y - t.origin.y, t.origin.z))
	ayna_cam.fov = cam.fov
	ayna_cam.near = maxf(cam.near, 0.05)
	ayna_cam.far = 60
	ayna_cam.h_offset = cam.h_offset
	ayna_cam.v_offset = -cam.v_offset
	_give(hall, ayna.get_texture())

func _give(hall: Node3D, t: Texture2D) -> void:
	if hall.has_meta("canli_ayna") and hall.get_meta("canli_ayna") == t:
		return
	hall.set_meta("canli_ayna", t)
	for s in hall.skins:
		s.set_shader_parameter("canli_ayna", t)
		s.set_shader_parameter("canli_var", t != null)
