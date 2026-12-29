class_name Bozuk
extends Node3D
## Yolun bozuk yerleri: kasisler ve çukurlar. Tekerin altındaki yükseklik buradan gelir, süspansiyon gerisini yapar.

const UP := 0.07 # kasisin yüksekliği
const HALF := 0.46 # kasisin yarı eni
## Yaya geçidinin önündeki kasis daha yüksek ve daha geniştir. Kavşağın ortasından ne kadar uzakta:
const WALK_UP := 0.11
const WALK_HALF := 0.6
const WALK_AT := 10.7
const BLOCK := 112.0
## Kasisler: sütun, satır, yol doğu batı mı, ortadan kayma. Okul, cami, park ve hastane önleri.
const HUMPS := [[20, 13, false, 0.0], [25, 10, true, 0.0], [12, 19, true, 4.0], [33, 19, true, 0.0], [27, 23, true, 0.0], [33, 15, true, 0.0], [39, 15, true, 0.0],
	[52, 11, true, 0.0], [64, 11, true, 0.0], [58, 15, true, 0.0], [70, 15, true, 0.0], [45, 19, true, 4.0], [64, 19, true, 0.0], [76, 19, true, 0.0], [39, 27, true, 0.0]]
## Çukurlar: sütun, satır, yol boyunca ve yolun sağına kayma, yarı boy, yarı en, derinlik.
const HOLES := [[19, 19, -3.0, 1.7, 0.62, 0.5, 0.06], [18, 19, 2.0, -2.4, 0.5, 0.42, 0.05], [22, 19, 4.0, 1.2, 0.8, 0.55, 0.07], [16, 20, 1.0, -1.6, 0.6, 0.5, 0.06], [16, 17, -2.0, 2.0, 0.75, 0.5, 0.07], [16, 17, 0.4, 1.3, 0.4, 0.34, 0.045],
	[24, 21, 0.0, 1.8, 0.7, 0.55, 0.07], [20, 23, 5.0, -1.4, 0.6, 0.46, 0.06], [24, 25, 0.0, 1.5, 0.85, 0.6, 0.075], [27, 19, -1.0, -1.9, 0.6, 0.5, 0.06], [28, 19, 3.0, 2.1, 0.5, 0.4, 0.05], [30, 13, 0.0, 1.6, 0.7, 0.5, 0.065],
	[33, 11, 0.0, -1.5, 0.6, 0.55, 0.06], [38, 15, 2.0, 1.9, 0.55, 0.45, 0.055], [40, 23, -2.0, 1.4, 0.8, 0.6, 0.075], [41, 23, 1.0, -1.8, 0.5, 0.42, 0.05], [30, 25, 0.0, -1.6, 0.7, 0.5, 0.07], [9, 17, 0.0, 1.4, 0.65, 0.5, 0.06], [9, 21, 1.0, -1.7, 0.6, 0.48, 0.06],
	[52, 19, 1.0, -1.7, 0.6, 0.5, 0.06], [57, 19, -2.0, 1.8, 0.7, 0.5, 0.065], [64, 23, 2.0, 1.6, 0.75, 0.55, 0.07], [66, 23, -1.0, -2.0, 0.55, 0.45, 0.055], [72, 23, 0.0, 1.5, 0.85, 0.6, 0.075], [73, 23, 1.5, 2.2, 0.45, 0.4, 0.05], [79, 17, 0.0, -1.6, 0.6, 0.5, 0.06], [61, 25, 0.0, 1.7, 0.7, 0.55, 0.07], [73, 13, 1.0, 1.5, 0.6, 0.5, 0.06]]

static var _map := {}
static var humps := [] # [yer, doğu batı mı, yolun yarısı, yükseklik, yarı en, yaya geçidi mi]
static var walks := [] # yaya geçitleri: [kavşak, kol, kasisi var mı]
static var holes := [] # [yer, yarı x, yarı z, derinlik]

static func _fill(w: World) -> void:
	for q in HUMPS:
		var c := Vector2i(q[0], q[1])
		if w.is_road(c):
			humps.append([w.town_pos(c.x, c.y) + (Vector3(q[3], 0, 0) if q[2] else Vector3(0, 0, q[3])), q[2], _half(w, c, q[2], q[3]), UP, HALF, false])
	_walks(w)
	for q in HOLES:
		var c := Vector2i(q[0], q[1])
		if w.is_road(c):
			var ew := w.is_road(c + Vector2i(1, 0)) and w.is_road(c - Vector2i(1, 0))
			holes.append([w.town_pos(c.x, c.y) + (Vector3(q[2], 0, q[3]) if ew else Vector3(q[3], 0, q[2])), q[4] if ew else q[5], q[5] if ew else q[4], q[6]])
	# Pistteki deneme şeridi
	for x in [1137.0, 1146.0]:
		humps.append([Vector3(x, 0, 105), true, 3.8, UP, HALF, false])
	for q in [[1155, 103.4, 0.7], [1159, 106.4, 0.6], [1163, 103.9, 0.85], [1168, 106.0, 0.75], [1172, 103.2, 0.6], [1176, 106.6, 0.9]]:
		holes.append([Vector3(q[0], 0, q[1]), q[2], q[2] * 0.8, 0.075])
	for q in humps:
		_put(q[0], maxf(q[2], 1.0), [0, q])
	for q in holes:
		_put(q[0], 1.5, [1, q])

## Çizgili geçitler kavşakların kollarındadır. Işıksız olanların önüne kasis konur: hem girerken hem çıkarken geçilir.
static func _walks(w: World) -> void:
	for y in World.ROWS:
		for x in World.COLS:
			var c := Vector2i(x, y)
			if not w.is_road(c) or w.arms(c).size() < 3 or World.TOWN[y][x] == "=":
				continue
			for d in w.arms(c):
				var n: Vector2i = c + World.DIRS[d]
				var ew: bool = d % 2 == 0
				var o := w.town_pos(x, y) + Vector3(World.DIRS[d].x, 0, World.DIRS[d].y) * WALK_AT
				var bump: bool = not City.has_light(c) and w.arms(n).size() == 2 and World.TOWN[n.y][n.x] != "=" and o.x < 890.0
				if bump and humps.any(func(q): return q[0].distance_to(o) < 9.0 and not q[5]):
					bump = false
				walks.append([c, d, bump])
				if bump:
					humps.append([o, ew, _half(w, n, ew, (WALK_AT - 14.0) * (World.DIRS[d].x + World.DIRS[d].y)), WALK_UP, WALK_HALF, true])

static func _put(at: Vector3, r: float, q: Array) -> void:
	for x in range(floori((at.x - r) / 4), floori((at.x + r) / 4) + 1):
		for z in range(floori((at.z - r) / 4), floori((at.z + r) / 4) + 1):
			_map.get_or_add(Vector2i(x, z), []).append(q)

## Asfaltın ortadan kenara genişliği.
static func _half(w: World, c: Vector2i, ew: bool, off: float) -> float:
	var o := w.town_pos(c.x, c.y) + (Vector3(off, 0, 0) if ew else Vector3(0, 0, off))
	var r := 2.0
	while r < 7.0 and w._val(o + (Vector3(0, 0, r) if ew else Vector3(r, 0, 0))) == 0 and w._val(o - (Vector3(0, 0, r) if ew else Vector3(r, 0, 0))) == 0:
		r += 0.1
	return r - 0.25

## Yolun buradaki kabarması (artı) ya da çökmesi (eksi), metre.
static func at(p: Vector3) -> float:
	var l = _map.get(Vector2i(floori(p.x / 4), floori(p.z / 4)))
	if l == null:
		return 0.0
	var h := 0.0
	for e in l:
		var q: Array = e[1]
		var dx: float = p.x - q[0].x
		var dz: float = p.z - q[0].z
		if e[0] == 0:
			var a := absf(dx if q[1] else dz)
			if a < q[4] and absf(dz if q[1] else dx) < q[2]:
				h += q[3] * pow(cos(a / q[4] * PI / 2), 1.4)
		else:
			var d: float = (dx / q[1]) * (dx / q[1]) + (dz / q[2]) * (dz / q[2])
			if d < 1.0:
				h -= q[3] * minf(1.0, (1.0 - d) * 1.7)
	return h

## Bu yönde giderken önündeki en yakın kasise kaç metre var (yoksa 99): trafik yavaşlar.
static func ahead(p: Vector3, f: Vector3) -> float:
	var best := 99.0
	for i in 5:
		var l = _map.get(Vector2i(floori((p.x + f.x * i * 4) / 4), floori((p.z + f.z * i * 4) / 4)))
		if l == null:
			continue
		for e in l:
			if e[0] == 0:
				var d: float = (e[1][0] - p).dot(f)
				if d > -2.5 and d < best and absf((e[1][0] - p).dot(Vector3(-f.z, 0, f.x))) < 6.0:
					best = d
	return best

func setup(w: World) -> Bozuk:
	if _map.is_empty():
		_fill(w)
	_humps(w)
	_holes(w)
	return self

## Kauçuk kasis: sarı siyah parçalar, uçları yuvarlak.
func _humps(w: World) -> void:
	var parts := {} # 112 metrelik parçalar: uzaktakiler çizilmez
	var sg := SurfaceTool.new()
	sg.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in humps:
		var key := Vector2i(floori(q[0].x / BLOCK), floori(q[0].z / BLOCK))
		if not parts.has(key):
			parts[key] = SurfaceTool.new()
			parts[key].begin(Mesh.PRIMITIVE_TRIANGLES)
		var st: SurfaceTool = parts[key]
		var up: float = q[3]
		var half: float = q[4]
		var o: Vector3 = q[0]
		var along_ := Vector3(1, 0, 0) if q[1] else Vector3(0, 0, 1)
		var across := Vector3(0, 0, 1) if q[1] else Vector3(1, 0, 0)
		var n := maxi(2, roundi(q[2] * 2 / 0.5))
		var wide: float = q[2] * 2 / n
		for i in n:
			var tone := Color("b8800c") if i % 2 == 0 else Color("0c0c0d")
			var a: float = -q[2] + i * wide
			for k in 8:
				var x0 := -half + k * half / 4
				var x1 := x0 + half / 4
				var pts := []
				for v in [[a, x0], [a, x1], [a + wide - 0.012, x1], [a + wide - 0.012, x0]]:
					pts.append(o + across * v[0] + along_ * v[1] + Vector3(0, 0.012 + up * pow(cos(v[1] / half * PI / 2) if absf(v[1]) < half - 0.001 else 0.0, 1.4), 0))
				var nn: Vector3 = (pts[2] - pts[0]).cross(pts[1] - pts[0]).normalized()
				var order := [0, 1, 2, 0, 2, 3]
				if nn.y < 0:
					nn = -nn
					order = [0, 2, 1, 0, 3, 2]
				for j in order:
					st.set_color(tone)
					st.set_normal(nn)
					st.add_vertex(pts[j])
		if q[5]: # yaya geçidinin levhasını Yon diker
			continue
		for s in [-1.0, 1.0]: # iki yönden gelene üçgen levha
			var f: Vector3 = along_ * s
			var side := Vector3(-f.z, 0, f.x)
			var p: Vector3 = o - f * 7.0 + side * (q[2] + 1.1)
			if w.blocked(p, 0.3) or w._val(p) == 0:
				continue
			p.y = w.ground(p)
			_sign(sg, p, -f)
	var mt := Car.mat(Color.WHITE, 0.85).duplicate()
	mt.vertex_color_use_as_albedo = true
	mt.vertex_color_is_srgb = true
	for k in parts:
		var m := MeshInstance3D.new()
		m.mesh = parts[k].commit()
		m.material_override = mt
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 90.0 + BLOCK * 0.7
		add_child(m)
	var b := MeshInstance3D.new()
	b.mesh = sg.commit()
	b.material_override = w._skin("resim", {"tex": "dogu.jpg", "lit": 0.1, "lit_night": 0.55})
	add_child(b)

## Kasis levhası: direk, kırmızı üçgen, gri arka.
static func _sign(st: SurfaceTool, at_: Vector3, f: Vector3) -> void:
	var x := Vector3.UP.cross(f)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, n: Vector3, uv: Array):
		for k in 3:
			st.set_normal(n)
			st.set_uv(uv[k])
			st.set_color(Color(0.45, 0.45, 0.46, 1.0))
			st.add_vertex([a, b, c][k])
	var gri := [Vector2(0.93, 0.9), Vector2(0.94, 0.9), Vector2(0.93, 0.91)]
	for d in [f, -f, x, -x]:
		var r: Vector3 = Vector3.UP.cross(d) * 0.03
		var o: Vector3 = at_ + d * 0.03
		var u := Vector3(0, 2.75, 0)
		tri.call(o - r, o + r + u, o + r, d, gri)
		tri.call(o - r, o - r + u, o + r + u, d, gri)
	var c := at_ + Vector3(0, 2.2, 0) + f * 0.05
	tri.call(c - x * 0.42, c + Vector3(0, 0.74, 0), c + x * 0.42, f, [Vector2(0.752, 0.985), Vector2(0.8125, 0.752), Vector2(0.873, 0.985)])
	c -= f * 0.012
	tri.call(c + x * 0.42, c + Vector3(0, 0.74, 0), c - x * 0.42, -f, gri)

## Çukurlar yere yapışan bir yüzeydir; derinliği gölgelendirici bakış açısına göre verir.
func _holes(w: World) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var i := 0
	for q in holes:
		i += 1
		var o: Vector3 = q[0] + Vector3(0, 0.02, 0)
		var a := Vector3(q[1] * 1.75, 0, 0)
		var b := Vector3(0, 0, q[2] * 1.75)
		for v in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v[0], v[1]) * 1.75)
			st.set_uv2(Vector2(i * 7.31, q[3]))
			st.set_color(Color(1.0 if i % 4 == 1 else 0.0, 1.0 if q[0].x > 945 else 0.0, 0, 1)) # her dördüncüsünde su birikmiş
			st.add_vertex(o + a * v[0] + b * v[1])
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = w._skin("cukur", {"col": "yuzey.jpg", "glow": "isik.jpg", "shade": "golge.jpg"})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
