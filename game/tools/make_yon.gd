extends Node
## Yön tabelalarının yerlerini ve yazılarını çıkarır: godot --headless --path . res://tools/make_yon.tscn -> scripts/yon_data.gd
## Kural: tabelada olmayan yer için düz gidilir. Bu yüzden bir yer, sapılacak her kavşakta yazılıdır.
const MOST := 5
## Önce en çok aranan yerler yer kapar (Yon.NAMES sırası).
const TIERS := [[0], [5, 1], [9, 10, 6, 7], [2], [4], [8, 3, 16], [14, 13, 17, 15, 12], [11, 18, 19]]
const EXTRA := {Vector2i(85, 19): Vector2i(84, 19), Vector2i(85, 15): Vector2i(84, 15)} # pist ve köprü yolu: şehrin karelerinde yok
## Aynı mahalledeki yerler uzak tabelalarda birbirinin yerini almasın.
const CAP := {9: 7, 4: 40, 5: 45, 2: 60, 16: 32, 6: 9, 7: 7, 10: 9}
var w: World

static func road(v: World, c: Vector2i) -> bool:
	return EXTRA.has(c) or v.is_road(c)

static func next_to(v: World, c: Vector2i) -> Array:
	if EXTRA.has(c):
		return [2]
	return range(4).filter(func(d):
		var n: Vector2i = c + World.DIRS[d]
		return EXTRA[n] == c if EXTRA.has(n) else v.is_road(n))

static func goals(v: World) -> Array:
	var out := []
	var o := Outside.new()
	for q in ["garaj", World.SIGHTS.kule, Vector2i(85, 19), Vector2i(85, 15), World.STATION - Vector2(0, 0.5), "mechanic", "expert", "scrap", "depot", "gallery", "bank", "parts", "cami", World.SIGHTS.sahil, World.SIGHTS.hastane, World.SIGHTS.stadyum, World.SIGHTS.liman, World.SIGHTS.plaza, World.SIGHTS.tepe, "race"]:
		if q is Vector2i:
			out.append(q)
		else:
			out.append(v._road_near(Harita.home_pos() if q is String and q == "garaj" else (o.place_at(q) if q is String else (World.new_pos(q.x, q.y) if q is Vector2 else World.new_pos(q[1], q[2])))))
	o.free()
	return out

func _ready() -> void:
	w = World.new()
	add_child(w)
	w.town()
	var to := goals(w)
	var dist := []
	for g in to:
		var d := {g: 0}
		var todo := [g]
		while not todo.is_empty():
			var c: Vector2i = todo.pop_front()
			for k in next_to(w, c):
				var n: Vector2i = c + World.DIRS[k]
				if not d.has(n):
					d[n] = d[c] + 1
					todo.append(n)
		dist.append(d)
	# Kavşağa her giriş: hangi yer hangi yönde?
	var ins := [] # {j, d, way: {yer: çıkış}}
	for y in World.ROWS:
		for x in World.COLS:
			var j := Vector2i(x, y)
			if not w.is_road(j) or next_to(w, j).size() < 3:
				continue
			for d in 4:
				var from: Vector2i = j - World.DIRS[d]
				if not w.is_road(from) or not (d + 2) % 4 in next_to(w, j):
					continue
				var way := {}
				for i in to.size():
					if j == to[i] or not dist[i].has(j) or dist[i][from] <= dist[i][j]:
						continue
					var best := next_to(w, j).filter(func(k): return dist[i][j + World.DIRS[k]] < dist[i][j])
					way[i] = d if d in best else best[0]
				ins.append({"j": j, "d": d, "way": way})
	# Her yerin tabelası ne kadar uzaktan başlasın? Hiçbir tabelada beşten çok satır olmayacak kadar.
	var far := []
	far.resize(to.size())
	far.fill(0)
	var turns := TIERS.duplicate(true)
	while not turns.is_empty():
		var open: Array = turns[0]
		if open.is_empty():
			turns.pop_front()
		for i in open.duplicate():
			var ring: Array = ins.filter(func(q): return q.way.has(i) and q.way[i] != q.d and dist[i][q.j] == far[i] + 1)
			if far[i] >= CAP.get(i, 130) or ring.any(func(q): return q.get("n", 0) >= MOST):
				open.erase(i)
				continue
			far[i] += 1
			for q in ring:
				q["n"] = q.get("n", 0) + 1
	for i in to.size():
		print(Yon.NAMES[i], " kare ", to[i], " tabelası ", far[i], " kareden başlar")
	var lines := []
	var lost := 0
	for q in ins:
		var turn: Array = q.way.keys().filter(func(k): return q.way[k] != q.d and dist[k][q.j] <= far[k])
		if turn.is_empty():
			continue
		var by := func(a, b): return dist[a][q.j] < dist[b][q.j]
		var on: Array = q.way.keys().filter(func(k): return q.way[k] == q.d and dist[k][q.j] <= far[k])
		on.sort_custom(by)
		turn.sort_custom(by)
		on = on.slice(0, mini(2, MOST - turn.size()))
		var rows := []
		for l in [[on, 0], [turn.filter(func(k): return (q.way[k] - q.d + 4) % 4 == 3), 2], [turn.filter(func(k): return (q.way[k] - q.d + 4) % 4 == 1), 1]]:
			for k in l[0]:
				var m: float = (dist[k][q.j] + 1.5) * World.T
				rows.append([l[1], k, step_of(m)])
		var p := place(q.j, q.d)
		if p.is_empty():
			lost += 1
			print("YER YOK ", q.j, " yön ", q.d, " ", rows)
			continue
		# Tabelanın arkası karşıdan gelene bakar: kavşağı geçti, düz gidince nerelere varır?
		var from: Vector2i = q.j - World.DIRS[q.d]
		var ahead: Array = range(to.size()).filter(func(k): return dist[k].has(from) and dist[k][from] < dist[k][q.j])
		ahead.sort_custom(func(a, b): return dist[a][from] < dist[b][from])
		if 0 in ahead: # evin yolu hep yazar
			ahead.erase(0)
			ahead.push_front(0)
		ahead = ahead.slice(0, mini(3, rows.size()))
		ahead.sort_custom(func(a, b): return dist[a][from] < dist[b][from])
		var back: Array = ahead.map(func(k): return [0, k, step_of((dist[k][from] + 0.5) * World.T)])
		lines.append("[Vector2i(%d, %d), %d, %.2f, %.2f, %.2f, %.3f, %.3f, %s, %d, %s]" % [q.j.x, q.j.y, q.d, p[0].x, p[0].y, p[0].z, p[1].x, p[1].z, str(rows), p[2], str(back)])
	var f := FileAccess.open("res://scripts/yon_data.gd", FileAccess.WRITE)
	f.store_string("class_name YonData\n## tools/make_yon.gd yazar, elle değiştirilmez. [kavşak, geliş yönü, x, y, z, gidiş x, gidiş z, [[ok, yer, mesafe]], direk sağda mı (1) solda mı (-1), karşıdan gelenin gördüğü satırlar]\nconst SIGNS := [\n\t" + ",\n\t".join(lines) + "]\n")
	f.close()
	print("tabela ", lines.size(), " yer bulunamayan ", lost)
	get_tree().quit()

static func step_of(m: float) -> int:
	var s := 0
	while s < Yon.STEPS.size() - 1 and absf(Yon.STEPS[s + 1] - m) < absf(Yon.STEPS[s] - m):
		s += 1
	return s

## Kavşaktan önce, sağda boş bir direk yeri: [yer, gidiş yönü].
func place(j: Vector2i, d: int) -> Array:
	var dir: Vector2i = World.DIRS[d]
	var tries := []
	var a := j - dir
	var b := a - dir
	if w.is_road(b) and w.arms(a).size() == 2 and w.arms(b).size() == 2:
		for o in [0.0, 2.0, -2.0, 4.0, 5.5, -4.0]:
			tries.append([b, o])
	for o in ([-5.0, -4.2, -3.5, -2.7, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0, 4.0] if w.arms(a).size() == 2 else [2.0, 2.8, 3.5, 4.2, 5.0, 5.7, 6.5, 1.0, 0.0]):
		tries.append([a, o])
	# Ara sokak ağzı: kaldırım ancak köşededir, direk asfaltın ortasına dikilmez.
	for o in [-6.5, 6.2, 6.6, 7.0]:
		tries.append([a, o])
	var open: Array = tries.map(func(k): return [k[0], k[1], true, 1, true])
	for q in tries.map(func(k): return [k[0], k[1], false, 1]) + tries.map(func(k): return [k[0], k[1], true, 1]) + tries.map(func(k): return [k[0], k[1], true, -1]) + open:
		var c: Vector2i = q[0]
		var t := w.tangent(c, d) if w.chain(c) else Vector3(dir.x, 0, dir.y)
		t = t.normalized()
		if t.dot(Vector3(dir.x, 0, dir.y)) < 0.9:
			continue
		var r: Vector3 = Vector3(-t.z, 0, t.x) * float(q[3]) # -1: sağ duvarsa direk soldadır
		var p: Vector3 = w.road_mid(c) + t * q[1]
		for i in range(15, 50):
			if i == 34 and q.size() > 4 and not w.is_road(c + World.DIRS[(d + 3) % 4]) and not w.is_road(c + World.DIRS[(d + 1) % 4]) and not w.chain(c) and not w.blocked(p + r * 6.4, 0.5): # kenarı otopark: direk yolun bittiği çizgide
				return [p + r * 6.4 + Vector3(0, w.ground(p + r * 6.4), 0), t, q[3]]
			var e: Vector3 = p + r * i * 0.2
			if w._val(e) == 0:
				continue
			for k in [0.4, 0.7, 1.0, 1.3]:
				var o: Vector3 = e + r * k
				if clear_at(o, r, q[2]):
					o.y = w.ground(o)
					return [o, t, q[3]]
			break
	return []

## tight: sıkışık sokakta yalnız direğin yeri boş olsun yeter; tabela ağacın önünde kalır.
func clear_at(e: Vector3, r: Vector3, tight: bool) -> bool:
	if w.blocked(e, 0.3) or w._val(e) == 0:
		return false
	for p in w.rules.posts:
		if p.distance_to(e) < (1.5 if tight else 3.0):
			return false
	# Tabelanın altında ağaç olmasın.
	for k in (0 if tight else 6):
		var at := e - r * k * 0.9
		for dx in [-1.6, 0.0, 1.6]:
			if k < 3 and w.blocked(at + Vector3(-r.z, 0, r.x) * dx, 0.2):
				return false
	return true
