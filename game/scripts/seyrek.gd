@tool
class_name Seyrek
## Ekranda bir noktadan küçük kalan parçayı çizmez: her yüzeye kademe ekler, hangisinin çizileceğini motor uzaklığa göre seçer.
## Parça: köşeleri birbirine değen üçgenler. Boyu ortanca kenarıdır (on metrelik ince boru, kalınlığı kadar sayılır).

const STEPS := [0.06, 0.12, 0.25, 0.5, 1.0, 2.0]

static var _up: PackedInt32Array

static func _root(i: int) -> int:
	while _up[i] != i:
		_up[i] = _up[_up[i]]
		i = _up[i]
	return i

## Üçgen başına ait olduğu parçanın boyu.
static func sizes(v: PackedVector3Array, ix: PackedInt32Array) -> PackedFloat32Array:
	_up = PackedInt32Array(range(v.size()))
	var at := {}
	for i in v.size():
		var k := Vector3i((v[i] * 200.0).round())
		if at.has(k):
			_up[i] = at[k]
		else:
			at[k] = i
	for t in range(0, ix.size(), 3):
		var a := _root(ix[t])
		_up[_root(ix[t + 1])] = a
		_up[_root(ix[t + 2])] = a
	var lo := {}
	var hi := {}
	for i in ix:
		var r := _root(i)
		lo[r] = v[i].min(lo.get(r, v[i]))
		hi[r] = v[i].max(hi.get(r, v[i]))
	var out := PackedFloat32Array()
	out.resize(ix.size() / 3)
	for t in out.size():
		var r := _root(ix[t * 3])
		var d: Vector3 = hi[r] - lo[r]
		out[t] = d.x + d.y + d.z - d[d.max_axis_index()] - d[d.min_axis_index()]
	return out

## Yüzeyin kademeleri: {küçük sayılan boy: kalan üçgenler}. "keen": parça bu kat daha geç kaybolur.
static func steps(a: Array, keen := 1.0) -> Dictionary:
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var out := {}
	if ix.size() < 60:
		return out
	var size := sizes(a[Mesh.ARRAY_VERTEX], ix)
	var last := ix.size()
	for s: float in STEPS:
		var keep := PackedInt32Array()
		for t in size.size():
			if size[t] >= s:
				keep.append_array([ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]])
		if keep.size() < 3:
			break
		if keep.size() < last * 0.88:
			out[s * keen] = keep
			last = keep.size()
	return out

## Pencereler: uzakta her "cell" metrelik karedeki camlar, toplam alanı aynı kalan tek cama iner; cephe düz duvara dönmez.
static func panes(a: Array, cell: float, at: float) -> Dictionary:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var sets := {}
	for t in range(0, ix.size() - 5, 6):
		var ids := {}
		for j in 6:
			ids[ix[t + j]] = true
		if ids.size() != 4:
			return {} # dörtgen değil
		var mid := Vector3.ZERO
		for i in ids:
			mid += v[i] / 4
		var n := nor[ix[t]]
		var side := Vector3(-n.z, 0, n.x).normalized() if absf(n.y) < 0.9 else Vector3.RIGHT
		var k := [Vector3i((n * 20).round()), roundi(mid.dot(n) * 4), floori(mid.dot(side) / cell), floori(mid.y / cell)]
		sets.get_or_add(k, []).append([t, ids.keys(), mid])
	if sets.size() > ix.size() / 6 * 0.7:
		return {}
	var from := []
	var pos := []
	var idx := PackedInt32Array()
	for k in sets:
		var g: Array = sets[k]
		var mid := Vector3.ZERO
		for q in g:
			mid += q[2] / g.size()
		var one: Array = g[g.size() / 2]
		var base := v.size() + from.size()
		for i in one[1]:
			from.append(i)
			pos.append(mid + (v[i] - one[2]) * sqrt(g.size()))
		for j in 6:
			idx.append(base + one[1].find(ix[one[0] + j]))
	for k in Mesh.ARRAY_MAX:
		if a[k] == null or k == Mesh.ARRAY_INDEX:
			continue
		var w: int = a[k].size() / v.size()
		var q = a[k].duplicate()
		for i in from:
			for j in w:
				q.append(a[k][i * w + j])
		if k == Mesh.ARRAY_VERTEX:
			for i in pos.size():
				q[v.size() + i] = pos[i]
		a[k] = q
	return {at: idx}

## Bütün yüzeylerine kademe eklenmiş kopya. "keen" ve "skip" malzeme adına bakar.
static func thin(src: Mesh, keen := {}, skip := []) -> ArrayMesh:
	var me := ArrayMesh.new()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var m := src.surface_get_material(s)
		var id := m.resource_name.get_slice(".", 0) if m else ""
		var lod := {}
		if id == "pencere":
			lod = panes(a, 6.4, 0.9)
		elif not id in skip:
			lod = steps(a, keen.get(id, 1.0))
		me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lod)
		me.surface_set_material(s, m)
	me.resource_name = src.resource_name
	return me
