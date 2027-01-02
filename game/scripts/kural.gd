class_name Kural
extends Node3D
## Trafik kuralları: hız levhaları, radar, polis ve cezalar. Şehrin çocuğudur.

const RED_FINE := 5000
## Sınırı yüzde kaç aşana ne kadar: [oran, ceza]
const SPEED_FINES := [[1.5, 15000], [1.3, 7000], [1.1, 3000]]
var world: World
var day := -1
var radars := [] # {cell, pos}
var daily: Node3D
var last := Vector2i(-99, -99)
var wait := 0.0
var fast := 0.0
var limit := 50
var posts: Array[Vector3] = [] # hız levhalarının yerleri
var warned := 0.0
var peek := 0.0
signal fined(kind: String, cost: int, text: String, cop: Dictionary)
signal flashed
## Yakındaki polis arabanın evrakına bakar: ana sahne cevaplar, sorun yoksa boş döner.
var papers := Callable()

func setup(w: World) -> Kural:
	world = w
	_signs()
	return self

static func fine_of(kmh: float, lim: int) -> int:
	for q in SPEED_FINES:
		if kmh > lim * q[0]:
			return q[1]
	return 0

# --- Levhalar ---
static var _mt: StandardMaterial3D
static func skin() -> StandardMaterial3D:
	if _mt == null:
		_mt = StandardMaterial3D.new()
		_mt.albedo_texture = preload("res://models/sehir/trafik.png")
		_mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_mt.alpha_scissor_threshold = 0.5
		_mt.roughness = 0.5
		_mt.emission_enabled = true # reflektörlü boya: gece de okunur
		_mt.emission_texture = _mt.albedo_texture
		_mt.emission_energy_multiplier = 0.1
	return _mt

static func _quad(st: SurfaceTool, o: Vector3, x: Vector3, y: Vector3, cell: int, z := Vector3.INF) -> void:
	var n := x.cross(y).normalized() if z == Vector3.INF else z
	var u := Vector2(cell % 4, cell / 4) * Vector2(0.25, 0.5)
	for q in [[-1, -1], [-1, 1], [1, 1], [-1, -1], [1, 1], [1, -1]]:
		st.set_normal(n)
		st.set_uv(u + Vector2(0.125 + q[0] * 0.122, 0.25 - q[1] * 0.244))
		st.add_vertex(o + x * q[0] + y * q[1])

## Direk ve üstünde levhalar. f: levhanın baktığı yön.
static func post(st: SurfaceTool, at: Vector3, f: Vector3, cells: Array, high := 2.35, r := 0.36) -> void:
	var x := Vector3.UP.cross(f)
	var tall := high + r * 0.6 + (cells.size() - 1) * r * 2.1
	for d in [f, -f, x, -x]:
		_quad(st, at + Vector3(0, tall / 2, 0) + d * 0.035, Vector3.UP.cross(d) * 0.035, Vector3.UP * tall / 2, 6)
	for i in cells.size():
		var o := at + Vector3(0, high + i * r * 2.1, 0) + f * 0.06
		_quad(st, o, x * r, Vector3.UP * r, cells[i])
		_back(st, o - f * 0.012, -x * r, Vector3.UP * r, cells[i])

## Levhanın arkası: aynı biçimde kesilmiş gri yüz. Köşeler yuvarlak kalsın diye sekizgen çizilir.
static func _back(st: SurfaceTool, o: Vector3, x: Vector3, y: Vector3, cell: int) -> void:
	var pts := [[-1, -1], [1, -1], [1, 1], [-1, 1]]
	if cell < 4:
		pts = range(16).map(func(i): return [cos(i * TAU / 16) * 0.98, sin(i * TAU / 16) * 0.98])
	elif cell == 5:
		pts = [[-1, -0.85], [1, -0.85], [0, 0.95]]
	var n := x.cross(y).normalized()
	for i in range(1, pts.size() - 1):
		for q in [pts[0], pts[i + 1], pts[i]]:
			st.set_normal(n)
			st.set_uv(Vector2(0.625, 0.75))
			st.add_vertex(o + x * q[0] + y * q[1])

## Yolun sağ kenarında, asfaltın hemen dışındaki yer; bulunmazsa INF.
func roadside(c: Vector2i, d: int, extra := 0.55) -> Vector3:
	var a := world.edge_mid(c, d)
	var t := world.tangent(c, d) if world.chain(c) else Vector3(World.DIRS[d].x, 0, World.DIRS[d].y)
	var p := world.road_mid(c) if world.chain(c) else world.town_pos(c.x, c.y)
	p = p.lerp(a, 0.35)
	var r := Vector3(-t.z, 0, t.x)
	for i in range(20, 60):
		var q := p + r * i * 0.2
		if world._val(q) != 0:
			q += r * extra
			if world.blocked(q, 0.25):
				return Vector3.INF
			q.y = world.ground(q)
			return q
	return Vector3.INF

func _signs() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for y in World.ROWS:
		for x in World.COLS:
			var c := Vector2i(x, y)
			if not world.is_road(c):
				continue
			for d in 4:
				var dir: Vector2i = World.DIRS[d]
				var from := c - dir
				if not world.is_road(from) or world.arms(c).size() != 2:
					continue
				var lim := world.limit(c)
				# Sınır değişince, büyük kavşaktan sonra ve uzun yolda arada bir
				var need := world.limit(from) != lim or world.arms(from).size() > 2 and (world.limit(from - dir) != lim or (x * 7 + y * 3 + d * 5) % 6 == 0) or world.chain(c) and (x * 5 + y * 11 + d) % 13 == 0
				if not need:
					continue
				var out := d if world.is_road(c + dir) else int(world.arms(c).filter(func(k): return k != (d + 2) % 4)[0])
				var p := roadside(c, out)
				if p == Vector3.INF:
					continue
				var t := world.tangent(c, out) if world.chain(c) else Vector3(World.DIRS[out].x, 0, World.DIRS[out].y)
				posts.append(p)
				post(st, p, -t, [[30, 50, 70, 90].find(lim)] + ([5] if lim == 30 else []))
				n += 1
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = skin()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	set_meta("signs", n)

# --- Her gün değişen radar ve polis yerleri ---
## Radar konabilecek düzlükler: çevre yolunda iki yanı da düz giden kareler.
var _spots := []
func radar_spots() -> Array:
	if _spots.is_empty():
		for y in World.ROWS:
			for x in World.COLS:
				var c := Vector2i(x, y)
				if not world.chain(c):
					continue
				for d in 2:
					var ok := true
					for k in range(-4, 5):
						var q: Vector2i = c + World.DIRS[d] * k
						ok = ok and world.is_road(q) and World.TOWN[q.y][q.x] == "=" and (absi(k) > 1 or world.chain(q))
					if ok:
						_spots.append([c, d])
	return _spots

func new_day() -> void:
	if day == int(Game.s.day):
		return
	day = int(Game.s.day)
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 977 + 13
	radars.clear()
	if daily:
		daily.queue_free()
	daily = Node3D.new()
	add_child(daily)
	for q in world.city.parked.filter(func(x): return x.has("cop")):
		world.city._drop(q)
		if q.has("civil"):
			q.c = q.civil
			q.erase("civil")
			q.erase("cop")
		else:
			world.city.parked.erase(q)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var list := radar_spots()
	for n in 30:
		if radars.size() >= 2 or list.is_empty():
			break
		var s: Array = list[rng.randi() % list.size()]
		var c: Vector2i = s[0]
		if radars.any(func(q): return Vector2(q.cell - c).length() < 22):
			continue
		var d: int = s[1] + rng.randi() % 2 * 2
		var p := roadside(c, d, 0.8)
		if p == Vector3.INF:
			continue
		var t := Vector3(World.DIRS[d].x, 0, World.DIRS[d].y)
		_box(st, p, -t)
		for k in [d, (d + 2) % 4]:
			var w := roadside(c - World.DIRS[k] * 4, k)
			if w != Vector3.INF:
				post(st, w, -Vector3(World.DIRS[k].x, 0, World.DIRS[k].y), [4], 2.3, 0.45)
		radars.append({"cell": c, "pos": p, "hit": 0.0})
		if radars.size() == 1:
			# İlk radarın yanında polis arabası bekler.
			var o := roadside(c + World.DIRS[d], d, 1.9)
			if o != Vector3.INF:
				world.city.parked.append({"c": City.service_car("polis", 1), "pos": o, "angle": atan2(-t.z, t.x), "car": null, "man": null, "cop": true})
	if not radars.is_empty():
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = skin()
		m.visibility_range_end = 170
		m.visibility_range_end_margin = 5
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		daily.add_child(m)
	# Işıklı iki kavşakta, kaldırım kenarında polis arabası
	var by: Array = world.city.parked.filter(func(q): return not q.has("cop") and not q.has("racer") and int(q.c.id) > -800 and World.DIRS.any(func(k): return City.has_light(world.cell_of(q.pos) + k)))
	for n in mini(3, by.size()):
		var q: Dictionary = by[rng.randi() % by.size()]
		if q.has("cop"):
			continue
		world.city._drop(q)
		q["civil"] = q.c
		q["cop"] = true
		q.c = City.service_car("polis", 2 + n)

func _box(st: SurfaceTool, at: Vector3, f: Vector3) -> void:
	var x := Vector3.UP.cross(f)
	for d in [f, -f, x, -x]:
		_quad(st, at + Vector3(0, 0.7, 0) + d * 0.05, Vector3.UP.cross(d) * 0.05, Vector3.UP * 0.7, 6)
		_quad(st, at + Vector3(0, 1.75, 0) + d * 0.22, Vector3.UP.cross(d) * 0.22, Vector3.UP * 0.4, 7 if absf(d.dot(f)) > 0.5 else 6)
	_quad(st, at + Vector3(0, 2.15, 0), x * 0.22, -f * 0.22, 6, Vector3.UP)

# --- Oyuncuyu izler ---
func watch(p: Vector3, angle: float, kmh: float, dt: float) -> void:
	new_day()
	wait = maxf(0, wait - dt)
	warned = maxf(0, warned - dt)
	var c := world.cell_of(p)
	if world.is_road(c):
		limit = world.limit(c)
	for r in radars:
		r.hit = maxf(0, r.hit - dt)
		if r.hit <= 0 and c == r.cell:
			r.hit = 25.0
			var cost := fine_of(kmh, limit)
			if cost > 0:
				flashed.emit()
				fined.emit("radar", cost, "%d sınırında %d ile geçtin." % [limit, roundi(kmh)], {})
	if c != last:
		var d := World.DIRS.find(c - last)
		# Garajdan ya da bir bahçeden çıkana ışık bakmaz: yalnız sokaktan gelen kırmızıda geçmiş sayılır.
		if d >= 0 and world.is_road(last) and City.has_light(c) and world.city.light(c, d) == 0 and kmh > 9 and Vector2(cos(angle), -sin(angle)).dot(World.DIRS[d]) > 0.5 and wait <= 0:
			var cop: Dictionary = world.city.police_near(p)
			if not cop.is_empty():
				wait = 40
				fined.emit("isik", RED_FINE, "Kırmızı ışıkta geçtin.", cop)
		last = c
	# Yol kenarındaki ekibin önünden geçerken evrak sorulur.
	if wait <= 0 and papers.is_valid() and kmh > 4:
		peek -= dt
		if peek <= 0:
			peek = 0.5
			var cop: Dictionary = world.city.police_near(p, 15.0)
			if not cop.is_empty():
				var q: Dictionary = papers.call()
				if not q.is_empty():
					wait = 40
					fined.emit("uyari" if q.warn else "evrak", q.cost, q.text, cop)
	# Devriyenin gözü önünde hız yapmak
	fast = fast + dt if kmh > limit * 1.3 + 5 else 0.0
	if fast > 1.2 and wait <= 0:
		var cop: Dictionary = world.city.police_near(p, 42.0)
		fast = 0.6
		if not cop.is_empty():
			wait = 40
			fined.emit("hiz", fine_of(kmh, limit), "%d sınırında %d ile gidiyordun." % [limit, roundi(kmh)], cop)

func radar_ahead(p: Vector3) -> bool:
	return radars.any(func(r): return r.pos.distance_to(p) < 75)
