@tool
extends EditorScenePostImport
## mahalle.glb oyuna alınırken bir kere çalışır; telefonda açılışta yapılacak iş kalmaz.
## Zemin 240 metrelik karolara, uzaktan görünen kaba binalar ikişer üçer birleşir (az çizim);
## ufuktaki gökdelenler ve tepeler ise parçalara bölünür (kameranın arkasındaki hiç çizilmez).

func _post_import(all: Node) -> Object:
	_join(all)
	_kerbs(all)
	_hills(all)
	_ridges(all)
	_shops(all)
	_garage(all)
	_rooms(all)
	_floors(all)
	_sheds(all)
	_drip(all)
	_posters(all)
	_middle(all)
	_coarse(all)
	_thin(all, "p_uzak")
	_thin(all, "p_tepe")
	_west(all)
	_split(all, "p_uzak", 460.0)
	_split(all, "p_tepe", 900.0)
	# Yol çizgisi incedir ama beyazı uzaktan seçilir: iki buçuk kat geç kaybolur.
	for m: MeshInstance3D in all.find_children("p_*", "MeshInstance3D", true, false):
		m.mesh = Seyrek.thin(m.mesh, {"boya": 2.5})
	return all

## Doğudaki tepe, köprü yoluyla pist yolunun geçtiği yerde yarılır ve ovaya iner (Dogu.hill).
func _hills(all: Node) -> void:
	for id in ["p_z12_8", "p_z12_9"]:
		var m: MeshInstance3D = all.get_node_or_null(id)
		if m == null:
			push_error("tepe yok: " + id)
			continue
		var me := ArrayMesh.new()
		for i in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for j in v.size():
				var p := v[j] + m.position
				if p.x > 903.0 and p.y > 0.0:
					v[j].y -= p.y - (p.y * Dogu.hill(p.x, p.z) - 0.06 * (1.0 - Dogu.hill(p.x, p.z)))
			a[Mesh.ARRAY_VERTEX] = v
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			me.surface_set_material(i, m.mesh.surface_get_material(i))
		m.mesh = me

## Batıda yayla dağının yeri açılır: oradaki uzak binalar ve ufuk tepeleri kalkar, yolun ağzındaki tepecik yarılır (Dag.hill).
const FAIR := AABB(Vector3(256.0, 0.01, -215.5), Vector3(62.0, 4.0, 65.0))
## Düğün salonuyla evin yeri: çay bahçesinin şemsiyeleri kalkar (YuvaSokak.clears).
const YARDS := [AABB(Vector3(-62.0, 0.25, 62.6), Vector3(27.0, 3.0, 12.0)), AABB(Vector3(-11.2, 0.25, 62.6), Vector3(22.4, 3.0, 12.0))]
func _west(all: Node) -> void:
	# Ufuk tepeleri kesilmez, dağa yaklaştıkça ovaya iner: kesik uçları gökte durmaz.
	var box := [Rect2(-886, -415, 600, 520), Rect2(DorukData.X0 - 12, DorukData.Z0 - 12, DorukData.W + 24, DorukData.H + 12)]
	for m: MeshInstance3D in _parts(all, "p_tepe*"):
		var me := ArrayMesh.new()
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in v.size():
				var p := m.transform * v[i]
				for r: Rect2 in box:
					var d := Vector2(maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0), maxf(maxf(r.position.y - p.z, p.z - r.end.y), 0.0)).length()
					if p.y > 0.0:
						v[i].y = lerpf(-3.0, p.y, smoothstep(10.0, 330.0, d)) - m.position.y
						p.y = v[i].y + m.position.y
			a[Mesh.ARRAY_VERTEX] = v
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			me.surface_set_material(s, m.mesh.surface_get_material(s))
		m.mesh = me
	var gone := 0
	for once in 1:
		for m: MeshInstance3D in _parts(all, "p_*"):
			var bb := m.transform * m.get_aabb()
			if bb.position.x > -286.0 and bb.position.z > -302.0:
				continue
			var me := ArrayMesh.new()
			for s in m.mesh.get_surface_count():
				var a := m.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var keep := PackedInt32Array()
				var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for i in range(0, ix.size(), 3):
					var c := m.transform * ((v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0)
					if maxf(v[ix[i]].y, maxf(v[ix[i + 1]].y, v[ix[i + 2]].y)) + m.position.y < 1.2 or not (c.x < -286.0 and c.x > -885.0 and c.z > -415.0 and c.z < 105.0 or c.x > DorukData.X0 - 75 and c.x < DorukData.X0 + DorukData.W + 12 and c.z < -300.0 and c.z > DorukData.Z0 - 12):
						keep.append_array(ix.slice(i, i + 3))
						# Uzak binaların yalnız şehre bakan yüzü vardı; dağdan bakınca arkaları da görünür.
						if String(m.name).begins_with("p_uzak") and absf((v[ix[i + 1]] - v[ix[i]]).cross(v[ix[i + 2]] - v[ix[i]]).normalized().y) < 0.5:
							keep.append_array([ix[i], ix[i + 2], ix[i + 1]])
				if keep.is_empty():
					continue
				a[Mesh.ARRAY_INDEX] = keep
				me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				me.surface_set_material(me.get_surface_count() - 1, m.mesh.surface_get_material(s))
			m.mesh = me
			gone += 1
	print("batı: %d parça açıldı" % gone)
	var hit := 0
	for m: MeshInstance3D in all.find_children("p_*", "MeshInstance3D", true, false):
		var b := m.transform * m.get_aabb()
		if (b.position.x > -257.0 or b.position.z > -8.0 or b.end.z < -48.0) and (b.position.z > -186.0 or b.position.x > Dag.AX + 34 or b.end.x < Dag.AX - 34) and not b.intersects(FAIR) and not YARDS.any(func(y): return b.intersects(y)) or String(m.name).begins_with("p_uzak") or String(m.name).begins_with("p_tepe"):
			continue
		var me := ArrayMesh.new()
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for j in v.size():
				var p := m.transform * v[j]
				if p.y > 0.0 and p.y < 0.2 and absf(p.x - Dag.AX) < 7.3 and p.z < -186.5 and p.z > -190.3: # Doruk yolunun ağzındaki bordür
					v[j].y -= p.y + 0.06
				elif YARDS[0].has_point(p) or YARDS[1].has_point(p):
					v[j].y -= p.y + 0.3
				elif FAIR.has_point(p): # Panayır Alanı: tarlanın balyaları kalktı
					v[j].y -= p.y + 0.3
				elif p.y > 0.0 and Dag.hill(p.x, p.z) < 1.0:
					v[j].y -= p.y * (1.0 - Dag.hill(p.x, p.z)) + 0.1 * (1.0 - Dag.hill(p.x, p.z))
					hit += 1
			a[Mesh.ARRAY_VERTEX] = v
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			me.surface_set_material(s, m.mesh.surface_get_material(s))
		m.mesh = me
	print("batı: %d köşe indi" % hit)

## Ufuktaki sıradağlar: iki ucu ovaya iner, arka yüzü kapanır. Doğudaki pistten bakınca kesik uçları havada duruyordu.
func _ridges(all: Node) -> void:
	for m: MeshInstance3D in _parts(all, "p_tepe*"):
		var me := ArrayMesh.new()
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var k: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for j in v.size():
				if k[j].round() == Vector2(9, 15):
					var p := v[j] + m.position
					var north := p.z < 60.0
					var x := p.x - 329.0
					x -= clampf(x, -252.0, 252.0)
					var t := atan2((p.z + 98.0) / 0.72, x) if north else atan2(p.z, x)
					if north and t > PI * 0.5:
						t -= TAU
					var ends := [-PI * 1.06, PI * 0.06] if north else [PI * 0.1, PI * 0.9]
					var f := smoothstep(ends[0], ends[0] + 0.36, t) * (1.0 - smoothstep(ends[1] - 0.36, ends[1], t))
					v[j].y = (p.y + 1.2) * f - 1.2 - m.position.y
			var seen := {}
			for t in range(0, ix.size(), 3):
				if k[ix[t]].round() != Vector2(9, 15):
					continue
				for j in 3:
					var p := ix[t + j]
					var q := ix[t + (j + 1) % 3]
					var c := [v[p].snappedf(0.1), v[q].snappedf(0.1)]
					var key := [c[0], c[1]] if c[0] < c[1] else [c[1], c[0]]
					if seen.has(key):
						seen[key] = []
					else:
						seen[key] = [p, q]
			a[Mesh.ARRAY_VERTEX] = v
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			me.surface_set_material(me.get_surface_count() - 1, m.mesh.surface_get_material(s))
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var n := 0
			for e in seen.values():
				if e.is_empty() or maxf(v[e[0]].y, v[e[1]].y) + m.position.y < 0.5:
					continue
				var pts := [v[e[0]], v[e[1]]]
				for j in 2:
					var p: Vector3 = pts[1 - j]
					var g := p + m.position
					var d := Vector3(g.x - 329.0 - clampf(g.x - 329.0, -252.0, 252.0), 0, g.z + (98.0 if g.z < 60.0 else 0.0)).normalized()
					pts.append(Vector3(p.x, -1.3 - m.position.y, p.z) + d * maxf(0.0, g.y + 1.2) * 1.9)
				var o := [0, 1, 2, 0, 2, 3]
				if (pts[1] - pts[0]).cross(pts[2] - pts[0]).y > 0: # Godot'da ön yüz saat yönündedir
					o = [0, 2, 1, 0, 3, 2]
				for j in o:
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2(pts[j].x, pts[j].z) / 9.0)
					st.set_uv2(Vector2(9, 15))
					st.set_color(Color(0.5, 0.5, 0.5, 1.0))
					st.add_vertex(pts[j])
				n += 1
			if n > 0:
				st.generate_normals()
				st.index() # sonraki işler köşe sırası bekler
				st.commit(me)
				me.surface_set_material(me.get_surface_count() - 1, m.mesh.surface_get_material(s))
			print("sıradağ arkası ", n)
		m.mesh = me

## Bordür taşları GLB'de ters yüze bakıyor, o yüzden hiç çizilmiyordu: burada düzelir.
## 30 numaralı boya bordürdür (sehir.gdshader): UV.y (üstte) ve UV.x (yanda) taş boyudur, iki metrede bir artar.
func _kerbs(all: Node) -> void:
	var img := Image.new()
	img.load_png_from_buffer(Marshalls.base64_to_raw(TownData.GRID))
	img.convert(Image.FORMAT_L8)
	var step := TownData.N / 14.0
	var cells := img.get_data()
	var wide := img.get_width()
	var tall := img.get_height()
	var on := func(p: Vector3) -> int:
		var q := Vector2i(int((p.x + 287.0) * step), int((p.z + 301.0) * step))
		return cells[q.y * wide + q.x] if q.x >= 0 and q.y >= 0 and q.x < wide and q.y < tall else 1
	var done := [0, 0, 0, 0, 0]
	for m: MeshInstance3D in _parts(all, "p_*"):
		var me := ArrayMesh.new()
		for i in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(i)
			var mt := m.mesh.surface_get_material(i)
			var kind := mt.resource_name.get_slice(".", 0)
			if kind in ["yuzey", "zemin"]:
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var k: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
				var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				var old := k.duplicate()
				for t in range(0, ix.size(), 3):
					if old[ix[t]].round() != Vector2(4, 10):
						continue
					var p := [v[ix[t]] + m.position, v[ix[t + 1]] + m.position, v[ix[t + 2]] + m.position]
					var lo := minf(p[0].y, minf(p[1].y, p[2].y))
					var hi := maxf(p[0].y, maxf(p[1].y, p[2].y))
					var face: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized() # Godot'da ön yüz saat yönündedir
					var mid: Vector3 = (p[0] + p[1] + p[2]) / 3.0
					var flip := false
					if kind == "zemin" and absf(lo - 0.154) < 0.002 and absf(hi - 0.154) < 0.002:
						flip = face.y < 0.0
						done[0] += 1
						done[1] += int(on.call(mid) == 1)
					elif kind == "yuzey" and absf(lo) < 0.002 and absf(hi - 0.15) < 0.002:
						flip = on.call(mid + face * 0.35) == 1 and on.call(mid - face * 0.35) != 1
						done[2] += 1
						done[3] += int(flip)
					else:
						continue
					if flip:
						var x := ix[t + 1]
						ix[t + 1] = ix[t + 2]
						ix[t + 2] = x
						if t % 6 == 3: # sonraki işler dörtgeni "a b c, a c d" sırasıyla bekler
							for j in 3:
								x = ix[t + j]
								ix[t + j] = ix[t - 3 + j]
								ix[t - 3 + j] = x
						face = -face
						done[4] += 1
					for j in range(-3 if t % 6 == 3 else 0, 3):
						n[ix[t + j]] = face
						k[ix[t + j]] = Vector2(4, 30)
				a[Mesh.ARRAY_NORMAL] = n
				a[Mesh.ARRAY_TEX_UV2] = k
				a[Mesh.ARRAY_INDEX] = ix
				a[Mesh.ARRAY_TANGENT] = null
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			me.surface_set_material(i, mt)
		m.mesh = me
	print("bordür: üst, kaldırımda olan, yan, ters yan, çevrilen ", done)

## Garajın iki kepenk ağzı gerçekten açılır: girintinin arka duvarı kalkar, yerine salon.gd'nin kepengi gelir.
func _garage(all: Node) -> void:
	var m: MeshInstance3D = all.get_node("p_5_4")
	var me := ArrayMesh.new()
	var back := ArrayMesh.new() # arka duvar ayrı durur: kepenk açıkken gizlenir, garaj ondan derindir
	var gone := 0
	for i in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var keep := []
		var rear := []
		for t in range(0, ix.size(), 3):
			var b := AABB(m.position + v[ix[t]], Vector3.ZERO).expand(m.position + v[ix[t + 1]]).expand(m.position + v[ix[t + 2]])
			if b.position.z > -39.15 and b.end.z < -38.98 and b.end.y < 3.5 and b.size.x > 3.5 and b.position.x > -6.1 and b.end.x < 3.1:
				gone += 1
			elif b.end.z < -47.35 and b.position.z > -47.45 and b.size.x > 13 and b.end.y < 5:
				rear.append_array([ix[t], ix[t + 1], ix[t + 2]])
			else:
				keep.append_array([ix[t], ix[t + 1], ix[t + 2]])
		me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _cut(a, keep))
		me.surface_set_material(i, m.mesh.surface_get_material(i))
		if not rear.is_empty():
			back.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _cut(a, rear))
			back.surface_set_material(back.get_surface_count() - 1, m.mesh.surface_get_material(i))
	m.mesh = me
	var r := MeshInstance3D.new()
	r.name = "garaj_arka"
	r.mesh = back
	r.position = m.position
	r.visibility_range_end = 60
	all.add_child(r)
	r.owner = m.owner
	print("garaj ağzı açıldı ", gone)

## Galeri, tamirci ve ekspertizin içi oyunda pişmiş odayla dolar (Ic.street): eski kaba iç kalkar. Camlar ve ön cephe kalır.
const ROOMS := {"p_7_5": [AABB(Vector3(149.46, 0.04, -12.51), Vector3(37.08, 5.17, 18.03))],
	"p_17_5": [AABB(Vector3(667.46, 0.04, -12.51), Vector3(37.08, 5.17, 18.03))],
	"p_4_6": [AABB(Vector3(-34.91, 0.03, 36.35), Vector3(13.82, 3.85, 6.1))],
	"p_4_5": [AABB(Vector3(-33.25, -0.02, 31.42), Vector3(10.5, 3.16, 1.95)),
		AABB(Vector3(-31.9, -0.02, 23.55), Vector3(1.4, 2.25, 5.3)), AABB(Vector3(-25.5, -0.02, 23.55), Vector3(1.4, 2.25, 5.3))],
	"p_9_4": [AABB(Vector3(259.09, 0.03, -47.45), Vector3(13.82, 3.66, 5.9))], "p_9_5": [AABB(Vector3(259.3, 0.0, -17.45), Vector3(13.4, 3.005, 7.67))]}
func _rooms(all: Node) -> void:
	for id in ROOMS:
		var m: MeshInstance3D = all.get_node_or_null(id)
		if m == null:
			push_error("oda binası yok: " + id)
			continue
		var me := ArrayMesh.new()
		var gone := 0
		for i in m.mesh.get_surface_count():
			var mt := m.mesh.surface_get_material(i)
			var a := m.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var keep := []
			for t in range(0, ix.size(), 3):
				var b := AABB(m.position + v[ix[t]], Vector3.ZERO).expand(m.position + v[ix[t + 1]]).expand(m.position + v[ix[t + 2]])
				if (mt.resource_name != "vitrin" or id == "p_4_5") and ROOMS[id].any(func(r): return r.encloses(b)):
					gone += 1
				else:
					keep.append_array([ix[t], ix[t + 1], ix[t + 2]])
			if keep.is_empty():
				continue
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _cut(a, keep))
			me.surface_set_material(me.get_surface_count() - 1, mt)
		m.mesh = me
		print("içi boşaltıldı ", id, " ", gone)

## Zemin katın boş duvarlarına afiş ve sprey yazı (afis.png: 4x3 göz; ilk sekizi afiş, son dördü yazı).
func _posters(all: Node) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var skin := StandardMaterial3D.new()
	skin.resource_name = "afis"
	var done := [0, 0]
	for m: MeshInstance3D in _parts(all, "p_*"):
		if not String(m.name).get_slice("_", 1).is_valid_int():
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any := false
		for s in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(s).resource_name.get_slice(".", 0) != "yuzey":
				continue
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for t in range(0, ix.size() - 5, 6):
				var n: Vector3 = a[Mesh.ARRAY_NORMAL][ix[t]]
				var lay := roundi(a[Mesh.ARRAY_TEX_UV2][ix[t]].x)
				if absf(n.y) > 0.1 or lay < 4 or lay > 7:
					continue
				var b := AABB(v[ix[t]] + m.position, Vector3.ZERO)
				var tone := Color(0, 0, 0, 0)
				for j in 6:
					b = b.expand(v[ix[t + j]] + m.position)
					tone += a[Mesh.ARRAY_COLOR][ix[t + j]] / 6.0
				var wide := maxf(b.size.x, b.size.z)
				if b.position.y > 0.95 or b.end.y < 3.0 or b.end.y > 6.0 or wide < 1.05 or b.position.y < 0.6 and wide < 3.0:
					continue
				var out := b.get_center() + n * 0.9
				if TownData.BLOCKS.any(func(q): return out.x > q[0] and out.x < q[2] and out.z > q[1] and out.z < q[3]):
					continue # bitişik bina: önü kapalı
				if rng.randf() > (0.3 if wide < 3.0 else 0.6):
					continue
				var side := Vector3.UP.cross(n)
				var spray := rng.randf() < (0.1 if wide < 1.9 else 0.4)
				var tall := rng.randf_range(1.5, 1.9) if spray else rng.randf_range(0.72, 0.98)
				var w := tall * 0.75
				var count := 1 if spray or wide < 2.0 else rng.randi_range(1, 4)
				var at := rng.randf_range(w / 2 + 0.08, maxf(w / 2 + 0.08, wide - 0.08 - w / 2 - (count - 1) * (w + 0.06)))
				var pick := rng.randi_range(0, 7)
				var same := rng.randf() < 0.55 # aynı afiş yan yana asılır
				for c in count:
					var one := rng.randi_range(8, 11) if spray else (pick if same else (pick + c * 3) % 8)
					var mid := b.get_center() - side * wide / 2 + side * (at + c * (w + 0.06)) + n * 0.025
					mid.y = maxf(b.position.y + tall / 2 + 0.06, 1.62 + rng.randf_range(-0.12, 0.12))
					var tilt := rng.randf_range(-0.045, 0.045)
					var x := side.rotated(n, tilt) * w / 2
					var y := Vector3.UP.rotated(n, tilt) * tall / 2
					var g := Vector2(one % 4, one / 4)
					for q in [[-1, 1], [1, 1], [1, -1], [-1, 1], [1, -1], [-1, -1]]:
						st.set_normal(n)
						st.set_color(tone)
						st.set_uv((g + Vector2(0.504 + q[0] * 0.492, 0.5 - q[1] * 0.492)) / Vector2(4, 3))
						st.set_uv2(Vector2(0.8 if spray else 1.0, 0))
						st.add_vertex(mid + x * q[0] + y * q[1] - m.position)
					any = true
					done[int(spray)] += 1
		if any:
			st.index()
			st.set_material(skin)
			var me: ArrayMesh = ArrayMesh.new()
			for s in m.mesh.get_surface_count():
				me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.mesh.surface_get_arrays(s))
				me.surface_set_material(s, m.mesh.surface_get_material(s))
			m.mesh = st.commit(me)
	print("afiş, yazı ", done)

## Kirin nereden akacağı: UV2.y'nin küsuratı saçağa (0,45: saçak, 0: otuz metre altı), UV2.x'inki pencere denizliğine yakınlıktır.
func _drip(all: Node) -> void:
	var done := [0, 0]
	for m: MeshInstance3D in _parts(all, "p_*"):
		if m.name in ["p_uzak", "p_tepe"] or String(m.name).begins_with("p_z"):
			continue
		var me := ArrayMesh.new()
		var box := m.mesh.get_aabb()
		box.position += m.position
		var near := TownData.BLOCKS.filter(func(b): return b[0] < box.end.x + 1 and b[2] > box.position.x - 1 and b[1] < box.end.z + 1 and b[3] > box.position.z - 1)
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			if m.mesh.surface_get_material(s).resource_name.get_slice(".", 0) == "yuzey":
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var k: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
				var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for i in k.size():
					k[i] = k[i].round()
				for t in range(0, ix.size() - 5, 6):
					if absf(n[ix[t]].y) > 0.5:
						continue
					var b := AABB(v[ix[t]] + m.position, Vector3.ZERO)
					for j in 6:
						b = b.expand(v[ix[t + j]] + m.position)
					var mid := b.get_center()
					var wide := maxf(b.size.x, b.size.z)
					var sill := absf(b.size.y - 0.92) < 0.02 and wide > 1.1 and wide < 1.7
					var top := -1.0
					for q in near:
						if mid.x > q[0] - 1.1 and mid.x < q[2] + 1.1 and mid.z > q[1] - 1.1 and mid.z < q[3] + 1.1 and q[5] > mid.y:
							top = maxf(top, q[5])
					for i in {ix[t]: 0, ix[t + 1]: 0, ix[t + 2]: 0, ix[t + 3]: 0, ix[t + 4]: 0, ix[t + 5]: 0}:
						var y := v[i].y + m.position.y
						if top > 0.0 and k[i].y - roundf(k[i].y) < 0.001:
							k[i].y += clampf(0.45 * (1.0 - (top - y) / 30.0), 0.0, 0.45)
						if sill:
							k[i].x += 0.4 * clampf((y - b.position.y) / b.size.y, 0.0, 1.0)
					done[0] += int(top > 0.0)
					done[1] += int(sill)
				a[Mesh.ARRAY_TEX_UV2] = k
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			me.surface_set_material(s, m.mesh.surface_get_material(s))
		m.mesh = me
	print("kir akıntısı ", done)

## Sanayi depolarının düz duvarı oluklu sac (17), mezat deposununki beton panel (18), kepenkleri lata (19) olur; hepsini sehir.gdshader çizer.
func _sheds(all: Node) -> void:
	var done := [0, 0]
	for m: MeshInstance3D in _parts(all, "p_*"):
		for i in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(i).resource_name != "yuzey":
				continue
			var a := m.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var k: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var hit := false
			for t in range(0, ix.size(), 3):
				var b := AABB(m.position + v[ix[t]], Vector3.ZERO).expand(m.position + v[ix[t + 1]]).expand(m.position + v[ix[t + 2]])
				if absf(n[ix[t]].y) > 0.5:
					continue
				var lay := int(k[ix[t]].x + 0.5)
				var tint := int(k[ix[t]].y + 0.5)
				var to := Vector2(-1, 0)
				if lay == 5 and tint == 10 and absf(b.size.y - 8.6) < 0.05 and b.position.y < 0.1:
					to = Vector2(17, 10)
					done[0] += 1
				elif lay == 5 and tint == 17 and b.size.x > 30 and absf(b.end.y - 5.2) < 0.05:
					to = Vector2(18, 11) # galerilerin sokağa bakan arkası
					done[1] += 1
				elif DEPOT.encloses(b):
					if lay == 4 and tint == 0:
						to = Vector2(18, 0)
						done[1] += 1
					elif lay == 5 and tint == 21:
						to = Vector2(19, 24)
				if to.x > 0:
					hit = true
					for j in 3:
						if tint == 21 and int(k[ix[t + j]].y + 0.5) == 21:
							# Kepenk lataları birbirine değsin: aradan arkası görünmesin.
							var y := v[ix[t + j]].y + m.position.y
							v[ix[t + j]].y += 0.012 * signf(y - (floorf(y / 0.25) + 0.5) * 0.25)
						k[ix[t + j]] = to
			if hit:
				a[Mesh.ARRAY_TEX_UV2] = k
				a[Mesh.ARRAY_VERTEX] = v
				var me := ArrayMesh.new()
				for s in m.mesh.get_surface_count():
					me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a if s == i else m.mesh.surface_get_arrays(s))
					me.surface_set_material(s, m.mesh.surface_get_material(s))
				m.mesh = me
	print("depo duvarı ", done)
const DEPOT := AABB(Vector3(12.9, -0.1, 34.9), Vector3(8.2, 5.0, 14.2))

## Vitrinin ardındaki zemin güneş almış gibi parlamasın: içerisi loştur.
func _floors(all: Node) -> void:
	var done := 0
	for m: MeshInstance3D in _parts(all, "p_*"):
		var me := ArrayMesh.new()
		for i in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(i)
			var mt := m.mesh.surface_get_material(i)
			if mt.resource_name == "yuzey" and a[Mesh.ARRAY_COLOR] != null:
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var k: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
				var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
				for j in v.size():
					var y := v[j].y + m.position.y
					if n[j].y > 0.9 and int(k[j].x + 0.5) == 12 and int(k[j].y + 0.5) == 0 and (absf(y - 0.02) < 0.006 or absf(y - 0.17) < 0.006):
						c[j] = Color(c[j].r * 0.3, c[j].g * 0.28, c[j].b * 0.26, 0.0)
						done += 1
				a[Mesh.ARRAY_COLOR] = c
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			me.surface_set_material(i, mt)
		m.mesh = me
	print("loş zemin ", done)

## Dükkânın arka duvarına, tabelasına göre kendi içinin resmi gelir (dukkan.jpg, tools/make_dukkan.py: 6x4 oda, altta eski 8 raf).
## Yan duvarlar resmin kenar rengini alır, oda derinleşerek sürüyor gibi görünür.
const ATLAS := Vector2(3072, 2432)
func _shops(all: Node) -> void:
	var done := 0
	for m: MeshInstance3D in _parts(all, "p_*"):
		var raf := -1
		var signs := []
		for i in m.mesh.get_surface_count():
			var id := m.mesh.surface_get_material(i).resource_name
			if id == "raf":
				raf = i
			elif id == "tabela":
				signs = _quads(m.mesh.surface_get_arrays(i))
		if raf < 0:
			continue
		var a: Array = m.mesh.surface_get_arrays(raf)
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var quads := _quads(a)
		for q in quads:
			q["cell"] = -1
			if q.size.x < 2.0 or q.size.y < 2.0 or q.low > 0.3:
				continue
			for t in signs:
				var d: Vector3 = t.mid - q.mid
				var out: float = d.dot(q.n)
				if t.n.dot(q.n) > 0.95 and out > 1.4 and out < 2.4 and d.y > 0.8 and d.y < 2.6 and absf(d.dot(q.u)) < 0.6:
					var c := int(t.uv.x * 2) + 2 * int(t.uv.y * 16)
					q.cell = c if c < 24 else (0 if c == 28 else -1)
					done += int(q.cell >= 0)
		for q in quads:
			var room := -1
			var edge := 0.0
			if q.cell < 0 and q.size.x > 1.5 and q.size.x < 1.9 and q.size.y > 2.0:
				# Yan duvar: hangi odanın kenarına değiyor?
				for w in quads:
					if w.cell >= 0 and absf(w.n.dot(q.n)) < 0.1 and absf((q.mid - w.mid).dot(w.n) - q.size.x / 2) < 0.15 and absf(absf((q.mid - w.mid).dot(w.u)) - w.size.x / 2) < 0.15:
						room = w.cell
						edge = 0.985 if (q.mid - w.mid).dot(w.u) > 0 else 0.003
			for i in q.ids:
				var c: int = q.cell if q.cell >= 0 else room
				if c >= 0:
					var f: Vector2 = uv[i] - q.corner # hücrenin içindeki yeri
					f = Vector2(f.x * 4, f.y * 2).clamp(Vector2.ZERO, Vector2.ONE)
					f = f * 0.992 + Vector2(0.004, 0.004)
					if room >= 0:
						f.x = edge + f.x * 0.012
					uv[i] = (Vector2(c % 6, c / 6) + f) * 512.0 / ATLAS
				else:
					var f: Vector2 = (uv[i] - q.corner) * Vector2(4, 2)
					var k := int(q.corner.x * 4 + 0.5) + 4 * int(q.corner.y * 2 + 0.5)
					uv[i] = (Vector2(k, 0) * 384.0 + Vector2(0, 2048) + (f * 0.99 + Vector2(0.005, 0.005)) * 384.0) / ATLAS
		a[Mesh.ARRAY_TEX_UV] = uv
		var me := ArrayMesh.new()
		for i in m.mesh.get_surface_count():
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a if i == raf else m.mesh.surface_get_arrays(i))
			me.surface_set_material(i, m.mesh.surface_get_material(i))
		m.mesh = me
	print("içi yapılan dükkân ", done)

## Yüzeyi dörtgenlerine ayırır: köşeler, orta, yön, boy, resimdeki göz.
func _quads(a: Array) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var at := {}
	var out := []
	for t in range(0, ix.size(), 3):
		var g = null
		for k in 3:
			if at.has(ix[t + k]):
				g = at[ix[t + k]]
		if g == null:
			g = {}
			out.append(g)
		for k in 3:
			g[ix[t + k]] = true
			at[ix[t + k]] = g
	return out.map(func(g):
		var ids: Array = g.keys()
		var mid := Vector3.ZERO
		var c := Vector2.ZERO
		var lo := v[ids[0]]
		var hi := lo
		for i in ids:
			mid += v[i] / ids.size()
			c += uv[i] / ids.size()
			lo = lo.min(v[i])
			hi = hi.max(v[i])
		var side: Vector3 = Vector3.UP.cross(n[ids[0]]).normalized()
		return {"ids": ids, "mid": mid, "n": n[ids[0]], "u": side, "uv": c, "corner": Vector2(floorf(c.x * 4) / 4, floorf(c.y * 2) / 2), "low": lo.y, "size": Vector2(Vector2(hi.x - lo.x, hi.z - lo.z).length(), hi.y - lo.y)})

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
			if mt.resource_name in ["vitrin", "demir", "afis"]:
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

## Ufuktaki binaların üç metreden küçük çıkıntıları (denizlik, saçak ağzı) bir noktadan küçük görünür: hiç çizilmez.
func _thin(all: Node, name: String) -> void:
	for m: MeshInstance3D in _parts(all, name + "*"):
		var me := ArrayMesh.new()
		var gone := 0
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var keep := []
			for t in range(0, ix.size(), 3):
				var b := AABB(v[ix[t]], Vector3.ZERO).expand(v[ix[t + 1]]).expand(v[ix[t + 2]])
				if m.mesh.surface_get_material(s).resource_name == "yuzey" and b.get_longest_axis_size() < 3.0:
					gone += 1
				else:
					keep.append_array([ix[t], ix[t + 1], ix[t + 2]])
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _cut(a, keep))
			me.surface_set_material(s, m.mesh.surface_get_material(s))
		m.mesh = me
		print(name, " sadeleşti ", gone)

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
