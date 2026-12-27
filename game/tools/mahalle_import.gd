@tool
extends EditorScenePostImport
## mahalle.glb oyuna alınırken bir kere çalışır; telefonda açılışta yapılacak iş kalmaz.
## Zemin 240 metrelik karolara, uzaktan görünen kaba binalar ikişer üçer birleşir (az çizim);
## ufuktaki gökdelenler ve tepeler ise parçalara bölünür (kameranın arkasındaki hiç çizilmez).

func _post_import(all: Node) -> Object:
	_join(all)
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
		one.set_meta("slack", _slack(g, box))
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
