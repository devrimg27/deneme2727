extends SceneTree
## Arka avlulardaki binaların çizilmemiş yüzleri ve tepe eteklerinin yüksekliği.
## godot --headless --path . -s tools/make_arka.gd  ->  models/sehir/arka.res, models/sehir/tepe.png (metre başına 100, 1 m aralık)
## make_town.py bu binaların yalnız şehre bakan yüzlerini çizer; eksik yüz, çizilmiş yüzün kendi çevresinde döndürülmüşüdür.
const T := 14.0
const X0 := -287
const Z0 := -301
const W := 1232
const H := 407

func _init() -> void:
	var town: Node = load("res://models/sehir/mahalle.glb").instantiate()
	_walls(town)
	_hills(town)
	town.free()
	quit()

func _walls(town: Node) -> void:
	var img := Image.new()
	img.load_png_from_buffer(Marshalls.base64_to_raw(load("res://scripts/town_data.gd").GRID))
	img.convert(Image.FORMAT_L8)
	var g := img.get_data()
	var w := img.get_width()
	var rows := Array(FileAccess.get_file_as_string("res://scripts/world.gd").get_slice("const TOWN := [", 1).get_slice("]", 0).split("\"")).filter(func(l): return l.length() > 40)
	var homes := []
	for r in 29:
		for c in 88:
			var full := true
			for z in range(12, 43, 3):
				for x in range(12, 43, 3):
					full = full and g[(r * 56 + z) * w + c * 56 + x] == 2
			for k in range(0, 56, 5):
				full = full and g[(r * 56 + 1) * w + c * 56 + k] != 2 and g[(r * 56 + 54) * w + c * 56 + k] != 2 and g[(r * 56 + k) * w + c * 56 + 1] != 2 and g[(r * 56 + k) * w + c * 56 + 54] != 2
			if full and rows[r][c] in "tT":
				homes.append({"at": Vector3((c - 20) * T, 0, (r - 21) * T), "tris": []})
	for m: MeshInstance3D in town.find_children("*", "MeshInstance3D", true, false):
		var part := String(m.name).get_slice("_", 1)
		if not part.is_valid_int():
			continue
		var box := m.transform * m.get_aabb()
		var mine := homes.filter(func(h): return box.has_point(h.at + Vector3(0, 2, 0)))
		if mine.is_empty():
			continue
		for s in m.mesh.get_surface_count():
			var id: String = m.mesh.surface_get_material(s).resource_name.get_slice(".", 0)
			if not id in ["yuzey", "pencere"]:
				continue
			var a: Array = m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in range(0, ix.size(), 3):
				var p := [m.transform * v[ix[i]], m.transform * v[ix[i + 1]], m.transform * v[ix[i + 2]]]
				var mid: Vector3 = (p[0] + p[1] + p[2]) / 3.0
				for h in mine:
					if absf(mid.x - h.at.x) < 6.9 and absf(mid.z - h.at.z) < 6.9:
						var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
						h.tris.append([id, a, ix[i], ix[i + 1], ix[i + 2], p, mid, n])
	var out := {"yuzey": _new(), "pencere": _new()}
	var made := 0
	for h in homes:
		var o := _center(h)
		if o == Vector3.INF:
			continue
		var faces := []
		for k in 4:
			var n := Vector3.RIGHT.rotated(Vector3.UP, k * PI / 2).round()
			var list := []
			var area := 0.0
			for t in h.tris:
				var q: Vector3 = t[6] - o
				if q.dot(n) > 5.3 and q.dot(n) < 5.8 and absf(q.dot(n.cross(Vector3.UP))) < 5.62 and t[7].dot(n) > -0.5 and t[7].y > -0.99:
					list.append(t)
					if t[7].dot(n) > 0.9:
						area += (t[5][1] - t[5][0]).cross(t[5][2] - t[5][0]).length() / 2
			faces.append([list, area])
		var best := 0
		for k in 4:
			if faces[k][1] > faces[best][1]:
				best = k
		print("bina ", h.at, " orta ", o.snapped(Vector3.ONE * 0.01), " yüzler ", faces.map(func(f): return int(f[1])))
		if h.tris.is_empty() or faces[best][1] < 150:
			continue
		for k in 4:
			if faces[k][1] > 60:
				continue
			made += 1
			var turn := Basis(Vector3.UP, (k - best) * PI / 2)
			# Kaynak yüz avlunun karanlığında pişmiştir; arka yüz açık havaya bakar.
			var lum := []
			for t in faces[best][0]:
				lum.append(t[1][Mesh.ARRAY_COLOR][t[2]].get_luminance())
			lum.sort()
			var gain := clampf(0.4 / maxf(lum[lum.size() / 2], 0.02), 1.0, 8.0)
			for t in faces[best][0]:
				var d: Dictionary = out[t[0]]
				for j in 3:
					var a: Array = t[1]
					var i: int = t[2 + j]
					d.v.append(o + turn * (t[5][j] - o))
					d.n.append(turn * a[Mesh.ARRAY_NORMAL][i])
					var c: Color = a[Mesh.ARRAY_COLOR][i]
					d.c.append(Color(minf(c.r * gain, 0.6), minf(c.g * gain, 0.6), minf(c.b * gain, 0.6), c.a))
					d.u.append(a[Mesh.ARRAY_TEX_UV][i])
					d.w.append(a[Mesh.ARRAY_TEX_UV2][i] if a[Mesh.ARRAY_TEX_UV2] != null else Vector2.ZERO)
	var mesh := ArrayMesh.new()
	for id in out:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = out[id].v
		a[Mesh.ARRAY_NORMAL] = out[id].n
		a[Mesh.ARRAY_COLOR] = out[id].c
		a[Mesh.ARRAY_TEX_UV] = out[id].u
		a[Mesh.ARRAY_TEX_UV2] = out[id].w
		var st := SurfaceTool.new()
		st.create_from_arrays(a)
		st.index()
		st.commit(mesh)
		mesh.surface_set_name(mesh.get_surface_count() - 1, id)
	ResourceSaver.save(mesh, "res://models/sehir/arka.res", ResourceSaver.FLAG_COMPRESS)
	print("eklenen yüz ", made, " üçgen ", out.yuzey.v.size() / 3 + out.pencere.v.size() / 3)

## Binanın ortası: çizilmiş duvarların durduğu düzlemlerden (bina 11 x 11 metre).
func _center(h: Dictionary) -> Vector3:
	var o := Vector3.INF
	var side := Vector3.INF
	for k in 4:
		var n := Vector3.RIGHT.rotated(Vector3.UP, k * PI / 2).round()
		var planes := {}
		for t in h.tris:
			if t[0] == "yuzey" and t[7].dot(n) > 0.99:
				var d := snappedf((t[6] - h.at).dot(n), 0.02)
				if d > 4.3 and d < 6.7:
					var q: Array = planes.get_or_add(d, [0.0, AABB(t[5][0], Vector3.ZERO)])
					q[0] += (t[5][1] - t[5][0]).cross(t[5][2] - t[5][0]).length() / 2
					for p in t[5]:
						q[1] = q[1].expand(p)
		var best := 0.0
		var at := 0.0
		for d in planes:
			if planes[d][0] > best:
				best = planes[d][0]
				at = d
		if best < 40:
			continue
		var c: Vector3 = h.at + n * (at - 5.5)
		var mid: Vector3 = planes[at][1].get_center()
		if n.x != 0:
			o.x = c.x
			side.z = mid.z
		else:
			o.z = c.z
			side.x = mid.x
	if o == Vector3.INF:
		return o
	return Vector3(o.x if is_finite(o.x) else side.x, 0, o.z if is_finite(o.z) else side.z)

func _new() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "w": PackedVector2Array()}

## Zemin parçalarının üstten yüksekliği; düz yer 0 kalır.
func _hills(town: Node) -> void:
	var high := PackedByteArray()
	high.resize(W * H)
	for m: MeshInstance3D in town.find_children("*", "MeshInstance3D", true, false):
		if not String(m.name).begins_with("p_z"):
			continue
		for s in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(s).resource_name.get_slice(".", 0) != "yuzey":
				continue
			var a: Array = m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in range(0, ix.size(), 3):
				var p := m.transform * v[ix[i]]
				var q := m.transform * v[ix[i + 1]]
				var r := m.transform * v[ix[i + 2]]
				var n := (r - p).cross(q - p).normalized()
				var lo := p.min(q).min(r)
				var hi := p.max(q).max(r)
				# Tepenin karoları 2.8 metredir; binaların, kaldırımların parçaları sayılmaz.
				if n.y < 0.5 or absf(hi.x - lo.x - 2.8) > 0.06 or absf(hi.z - lo.z - 2.8) > 0.06 or hi.y < 0.02:
					continue
				# Karonun tam kenarına düşen nokta kaçmasın diye üçgen kıl payı büyütülür.
				var o := Vector2(p.x + q.x + r.x, p.z + q.z + r.z) / 3.0
				var grow := func(e: Vector3) -> Vector2: return o + (Vector2(e.x, e.z) - o) * 1.01
				for z in range(ceili(lo.z - 0.01), floori(hi.z + 0.01) + 1):
					for x in range(ceili(lo.x - 0.01), floori(hi.x + 0.01) + 1):
						if x < X0 or z < Z0 or x >= X0 + W or z >= Z0 + H:
							continue
						if Geometry2D.point_is_inside_triangle(Vector2(x, z), grow.call(p), grow.call(q), grow.call(r)):
							var y := p.y - (n.x * (x - p.x) + n.z * (z - p.z)) / n.y
							var k := (z - Z0) * W + x - X0
							high[k] = maxi(high[k], clampi(roundi(y * 100), 0, 255))
	Image.create_from_data(W, H, false, Image.FORMAT_L8, high).save_png("res://models/sehir/tepe.png")
	var some := 0
	for b in high:
		some += int(b > 0)
	print("tepe noktası ", some)
