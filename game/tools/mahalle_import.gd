@tool
extends EditorScenePostImport
## mahalle.glb oyuna alınırken bir kere çalışır; telefonda açılışta yapılacak iş kalmaz.
## Zemin 240 metrelik karolara, uzaktan görünen kaba binalar ikişer üçer birleşir (az çizim);
## ufuktaki gökdelenler ve tepeler ise parçalara bölünür (kameranın arkasındaki hiç çizilmez).

func _post_import(all: Node) -> Object:
	_join(all)
	_middle(all)
	_coarse(all)
	_split(all, "p_uzak", 460.0)
	_split(all, "p_tepe", 900.0)
	return all

func _parts(all: Node, pat: String) -> Array:
	return all.find_children(pat, "MeshInstance3D", true, false)

func _add(all: Node, name: String, mesh: Mesh) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = name
	n.mesh = mesh
	all.add_child(n)
	n.owner = all
	return n

func _drop(m: Node) -> void:
	m.get_parent().remove_child(m)
	m.free()

func _merge(ms: Array) -> ArrayMesh:
	var sets := {}
	for m: MeshInstance3D in ms:
		for i in m.mesh.get_surface_count():
			var mt := m.mesh.surface_get_material(i)
			var q: Array = sets.get_or_add(mt.resource_name, [SurfaceTool.new(), mt])
			q[0].append_from(m.mesh, i, m.transform)
	var me := ArrayMesh.new()
	for id in sets:
		sets[id][0].set_material(sets[id][1])
		sets[id][0].commit(me)
	return me

func _join(all: Node) -> void:
	var by := {}
	for m: MeshInstance3D in _parts(all, "*_z*"):
		var o := m.get_aabb().get_center() + m.position
		by.get_or_add([floori(o.x / 240), floori(o.z / 240)], []).append(m)
	for k in by:
		var one := _merge(by[k])
		by[k].map(_drop)
		by[k] = one
	for k in by: # adlar eskilerle çakışmasın diye önce hepsi kalkar
		_add(all, "p_z%d_%d" % [k[0] + 9, k[1] + 9], by[k])

## Orta kademe: ayrıntılı binanın kendisi, uzaktan seçilmeyen ince parçaları (pervaz, korkuluk, boru, cam yansıması) olmadan (p_M3_2).
## İkisinin ölçü kutusu aynıdır, tam aynı uzaklıkta yer değiştirirler; hiçbir zaman üst üste binmezler.
func _middle(all: Node) -> void:
	for l: MeshInstance3D in _parts(all, "p_L*"):
		var id := String(l.name).trim_prefix("p_L")
		var near: MeshInstance3D = all.get_node_or_null("p_" + id)
		if near == null:
			continue
		var me := ArrayMesh.new()
		for i in near.mesh.get_surface_count():
			var mt := near.mesh.surface_get_material(i)
			if mt.resource_name in ["vitrin", "demir"]:
				continue
			var a := near.mesh.surface_get_arrays(i)
			if mt.resource_name == "yuzey":
				a = _big(a)
			if a[Mesh.ARRAY_INDEX].size() > 0:
				me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				me.surface_set_material(me.get_surface_count() - 1, mt)
		var box := near.get_aabb()
		var one := _add(all, "p_M" + id, me)
		one.custom_aabb = box
		near.custom_aabb = box

const SMALL := 0.2 # m²

func _big(a: Array) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var out := []
	for t in range(0, ix.size(), 3):
		if (v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]]).length() > SMALL:
			out.append_array([ix[t], ix[t + 1], ix[t + 2]])
	return _cut(a, out)

## Kaba binalar: ortası en çok 32 m kayan komşular tek parça olur. "slack": kümenin ne kadar erken görünmesi gerektiği.
func _coarse(all: Node) -> void:
	var left := _parts(all, "p_L*")
	var n := 0
	while not left.is_empty():
		var g := [left.pop_front()]
		var box: AABB = g[0].get_aabb()
		while true:
			var best = null
			var small := 32.0
			for m in left:
				var b: AABB = box.merge(m.get_aabb())
				var off := _slack(g + [m], b)
				if off < small:
					small = off
					best = m
			if best == null:
				break
			g.append(best)
			left.erase(best)
			box = box.merge(best.get_aabb())
		var one := _add(all, "p_L%d_0" % (100 + n), _merge(g))
		# Kümenin orta kademesi ile kaba hâli aynı sayıları bilir: kayma payı ve en iri karonun yarıçapı (World._range).
		var mids: Array = g.map(func(m): return all.get_node_or_null("p_M" + String(m.name).trim_prefix("p_L"))).filter(func(m): return m != null)
		var wide := 0.0
		var off := 0.0
		for m in mids:
			var b: AABB = m.custom_aabb
			wide = maxf(wide, Vector2(b.size.x, b.size.z).length() / 2)
			off = maxf(off, b.get_center().distance_to(box.get_center()))
		one.set_meta("members", g.map(func(m): return String(m.name).trim_prefix("p_L")))
		for m in mids + [one]:
			m.set_meta("slack", off)
			m.set_meta("wide", wide)
		g.map(_drop)
		n += 1

func _slack(g: Array, box: AABB) -> float:
	return g.map(func(m): return m.get_aabb().get_center().distance_to(box.get_center())).max()

func _split(all: Node, name: String, size: float) -> void:
	for m: MeshInstance3D in _parts(all, name + "*"):
		var cells := {}
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var part := {}
			for t in range(0, ix.size(), 3):
				var c := (v[ix[t]] + v[ix[t + 1]] + v[ix[t + 2]]) / 3
				var k := Vector2i(floori(c.x / size), floori(c.z / size))
				if not part.has(k):
					part[k] = []
				part[k].append_array([ix[t], ix[t + 1], ix[t + 2]])
			for k in part:
				var me: ArrayMesh = cells.get_or_add(k, ArrayMesh.new())
				me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _cut(a, part[k]))
				me.surface_set_material(me.get_surface_count() - 1, m.mesh.surface_get_material(s))
		var n := 0
		for k in cells:
			_add(all, "%s_%d" % [name, 10 + n], cells[k]).transform = m.transform
			n += 1
		_drop(m)

## Yalnız kullanılan köşeleri taşır.
func _cut(a: Array, ix: Array) -> Array:
	var at := {}
	var from := []
	var idx := PackedInt32Array()
	for i in ix:
		if not at.has(i):
			at[i] = from.size()
			from.append(i)
		idx.append(at[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for k in Mesh.ARRAY_MAX:
		if a[k] == null or k == Mesh.ARRAY_INDEX:
			continue
		var w: int = a[k].size() / a[Mesh.ARRAY_VERTEX].size()
		var q = a[k].duplicate()
		q.resize(from.size() * w)
		for i in from.size():
			for j in w:
				q[i * w + j] = a[k][from[i] * w + j]
		out[k] = q
	out[Mesh.ARRAY_INDEX] = idx
	return out
