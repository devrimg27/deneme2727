extends Node
## Ambulans kimsenin içine girmesin: defalarca çağrılır, oyuncunun yanına gelir, hastayı alır, gider.
## Her adımda gerçek araba kutuları (en, boy, açı) üst üste biniyor mu diye bakılır. PARCA=0..2: aynı anda çalıştırılabilir.
const EPS := 0.12 # bu kadar (m) sürtünme görünmez

static func corners(p: Vector3, ang: float, l: float, w: float) -> Array:
	var f := Vector2(cos(ang), sin(ang) * -1)
	var r := Vector2(-f.y, f.x)
	var c := Vector2(p.x, p.z)
	return [c + f * l + r * w, c + f * l - r * w, c - f * l - r * w, c - f * l + r * w]

## İki kutunun birbirine ne kadar girdiği (m); 0: değmiyor.
static func depth(a: Array, b: Array) -> float:
	var best := 99.0
	for q in [a, b]:
		for k in 2:
			var n: Vector2 = (q[k + 1] - q[k]).normalized()
			var pa := a.map(func(v): return n.dot(v))
			var pb := b.map(func(v): return n.dot(v))
			best = minf(best, minf(pa.max(), pb.max()) - maxf(pa.min(), pb.min()))
	return maxf(0.0, best)

static func body(q: Dictionary) -> Array:
	var c: Car = q.get("car")
	return corners(q.pos, q.get("angle", 0.0), c.half if c else 2.1, c.extent.z if c else 0.85)

func _ready() -> void:
	Game.autosave = false
	var w := World.new()
	add_child(w)
	w.town()
	var c := w.city
	c.sync()
	var part := int(OS.get_environment("PARCA"))
	var hits := {}
	var picked := 0
	var came := 0
	for n in range(part, int(OS.get_environment("KAC")) if OS.has_environment("KAC") else 24, 3):
		seed(n)
		c.rng.seed = n
		c.clock = n * 3.0
		c.next_ambulance = 1e9
		var at: Dictionary = c.traffic[n % c.traffic.size()]
		while c._arms(at.cell) >= 3 or at.dir != at.out or at.curve or not c._pavement(at.cell):
			c._advance(at, 7.0)
		var f := c._way(at)
		var me: Vector3 = c._at(at, 0.5) + Vector3(-f.z, 0, f.x) * 4.0 # kaldırım
		var a := c.call_out("ambulans", me)
		if a.is_empty():
			continue
		came += 1
		var got := false
		for k in 1800:
			c.next_patrol = 1e9
			c.next_ambulance = 1e9
			c.hazards = [me]
			c.step(1 / 20.0, me)
			if not c.rescue.is_empty() and not got:
				got = true
				picked += 1
			if a.car and a.pos.distance_to(me) < 70:
				var mine := body(a)
				for q in c.traffic + c.parked + c.stands.values():
					if is_same(q, a) or q.pos.distance_to(a.pos) > 7:
						continue
					var d := depth(mine, body(q))
					if d > EPS:
						var kind := "trafik" if q.has("side") else "park" if not q.has("spot") else "satıcı"
						var key := "%d %s" % [n, kind]
						if d > hits.get(key, [0.0])[0]:
							hits[key] = [snappedf(d, 0.01), "sn", snappedf(k / 20.0, 0.1), "hasta alıyor" if got and not c.rescue.is_empty() else "", "kendi yan", snappedf(a.side, 0.1), "v", snappedf(a.v, 0.1), "jam", snappedf(a.get("jam", 0.0), 0.1), "sağ", a.get("right", false), "hold", a.get("hold", false), "pull", snappedf(a.get("pull", -1.0), 0.1), "geçiyor", a.pass, "t", snappedf(a.t, 0.01), a.cell, a.dir, a.out, "| öteki yan", snappedf(q.get("side", 0.0), 0.1), "v", snappedf(q.get("v", 0.0), 0.1), "yön farkı", roundi(rad_to_deg(angle_difference(a.get("angle", 0.0), q.get("angle", 0.0))))]
			if not a in c.traffic:
				break
			if a.get("done", false):
				c.leaving.append(a)
		if a in c.traffic:
			c.leaving.append(a)
			c.step(0.05, me)
	for k in hits:
		print("  iç içe ", k, " ", hits[k])
	print("çağrı ", came, " hasta alınan ", picked, " iç içe ", hits.size())
	print("SONUÇ: HEPSİ GEÇTİ" if hits.is_empty() and picked > 0 else "HATA ambulans %d kere arabanın içine girdi, %d hasta aldı" % [hits.size(), picked])
	get_tree().quit(hits.size() + int(picked == 0))
