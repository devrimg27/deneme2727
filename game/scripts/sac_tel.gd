class_name SacTel
## Kısa saçlıların saçı kafaya boyalıydı: saçın yerine (models/insan/<ad>_tel.png, tools/make_sac.py) tel katmanları örülür.

const KAT := 9
static var _hazir := {}
static var _boya := {}

static func has(who: String) -> bool:
	return ResourceLoader.exists("res://models/insan/%s_tel.png" % who)

## Kafayı da taşıyan gövdenin üstüne saçı ekler; iskelet ve kemik ağırlıkları gövdeninkidir.
static func add(body: MeshInstance3D, surface: int, who: String) -> MeshInstance3D:
	if not _hazir.has(who):
		_hazir[who] = _weave(body.mesh, surface, load("res://models/insan/%s_tel.png" % who), who)
	var m := MeshInstance3D.new()
	m.name = "SacTel"
	m.mesh = _hazir[who]
	m.skin = body.skin
	m.set_surface_override_material(0, _boya[who])
	body.get_parent().add_child(m)
	m.transform = body.transform
	m.skeleton = NodePath("..") if body.get_parent() is Skeleton3D else body.skeleton
	m.custom_aabb = body.custom_aabb
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 7.0
	return m

## Şapka, bere ve takke altında teller gizlenir, yoksa kumaşı deler.
static func under(h: Human, covered: bool) -> void:
	var m: Node3D = h.sk.get_node_or_null("SacTel")
	if m:
		m.visible = not covered

static func _weave(src: Mesh, surface: int, mask: Image, who: String) -> ArrayMesh:
	var a := src.surface_get_arrays(surface)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var per := bones.size() / v.size()
	var size := mask.get_width()
	var long := PackedFloat32Array()
	# Dikişte aynı yerde iki köşe olur: yönleri ve boyları ortaklaşmazsa saç ortadan yarılır.
	var mean := {}
	for i in v.size():
		var k: float = mask.get_pixel(clampi(int(uv[i].x * size), 0, size - 1), clampi(int(uv[i].y * size), 0, size - 1)).r
		long.append(k)
		var key := Vector3i((v[i] * 2000.0).round())
		var o: Array = mean.get_or_add(key, [Vector3.ZERO, 0.0])
		o[0] += n[i]
		o[1] = maxf(o[1], k)
	var map := {}
	var order := PackedInt32Array()
	var tris := PackedInt32Array()
	for i in range(0, idx.size(), 3):
		if maxf(long[idx[i]], maxf(long[idx[i + 1]], long[idx[i + 2]])) < 0.25:
			continue
		for j in 3:
			var p := idx[i + j]
			if not map.has(p):
				map[p] = order.size()
				order.append(p)
			tris.append(map[p])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	var ou := PackedVector2Array()
	var o2 := PackedVector2Array()
	var ob := PackedInt32Array()
	var ow := PackedFloat32Array()
	var oi := PackedInt32Array()
	for k in KAT:
		var t := (k + 0.6) / KAT
		for p in order:
			var o: Array = mean[Vector3i((v[p] * 2000.0).round())]
			var dir: Vector3 = o[0].normalized()
			var l: float = o[1]
			# Üstte uzun, yanda ve ensede kısa. Tel önce çıkar, sonra tarandığı yöne (üstte arkaya, yanda aşağı) yatar.
			var high := smoothstep(0.15, 0.75, dir.y)
			var comb := Vector3(0, -0.8, -0.2).lerp(Vector3(0.25, 0, -1), high)
			comb = (comb - dir * dir.dot(comb)).normalized()
			ov.append(v[p] + (dir * t * lerpf(0.0045, 0.013, high) + comb * t * t * lerpf(0.005, 0.014, high)) * l)
			on.append(dir)
			ou.append(uv[p])
			o2.append(Vector2(t, l))
			for j in per:
				ob.append(bones[p * per + j])
				ow.append(w[p * per + j])
		for q in tris:
			oi.append(q + k * order.size())
	out[Mesh.ARRAY_VERTEX] = ov
	out[Mesh.ARRAY_NORMAL] = on
	out[Mesh.ARRAY_TEX_UV] = ou
	out[Mesh.ARRAY_TEX_UV2] = o2
	out[Mesh.ARRAY_BONES] = ob
	out[Mesh.ARRAY_WEIGHTS] = ow
	out[Mesh.ARRAY_INDEX] = oi
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	var mt := ShaderMaterial.new()
	mt.shader = preload("res://scripts/sac_tel.gdshader")
	mt.set_shader_parameter("tex", (src.surface_get_material(surface) as BaseMaterial3D).albedo_texture)
	_boya[who] = mt
	# Kıyafet kodu malzeme adına bakar: saç telini giysi ya da püskül sanmasın.
	var plain := StandardMaterial3D.new()
	plain.resource_name = "tel"
	m.surface_set_material(0, plain)
	return m
