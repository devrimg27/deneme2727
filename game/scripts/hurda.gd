class_name Hurda
extends Node3D
## Hurdacı Şeref'in açık hava hurdalığı: her gün başka hurdalar gelir, başına gidip parçasını sökersin; sökülen parça arabada eksik kalır.
## Hurda araba: {id, model, color, year, km, dents, sokuk: [satılan parçalar], motor: {km, tired, dead, heard}}
## Kayıt: s.yard {day, cars, kept}, s.raf (elindeki çıkma parçalar), s.ister (gelince aranacak modeller), s.seref (bekleyen telefon)

const AT := Vector3(364, 0, -42)
## Hurdaların yeri: ilk ikisi komple satılık pertler, gerisi parçalık. [x, z, yön]
const SLOTS := [[-7.0, 3.3, 0.0], [7.0, 3.3, PI], [-7.1, -1.0, 0.04], [7.2, -1.0, PI - 0.05], [-7.0, -5.3, PI - 0.03], [7.0, -5.3, 0.06], [-7.2, -9.6, 0.05], [7.1, -9.6, PI], [-6.9, -13.9, PI + 0.05], [7.2, -13.9, -0.04]]
const HEAPS := [[0, 13.0, 2.6, 0.0], [1, 13.1, -2.2, 0.05], [2, 13.0, -7.2, PI], [3, 12.9, -12.0, 0.0], [0, 13.1, -16.0, PI], [1, -13.6, -3.4, 0.0], [2, -13.3, -11.0, 0.04], [3, 1.6, -16.9, 0.02]]
const MOST := 8
const RARE := ["keci", "yirtici", "doruk", "bozkir"]
const TRUCKS := ["bozkir", "yirtici", "kervan"]

## Parça: adı, giderdiği kusurlar, sökme dakikası. Kaporta gözle görülür; mekanik parça bozuk çıkabilir.
const P := {
	"kaput": {"name": "Kaput", "fix": ["dent"], "mins": 30},
	"kapi": {"name": "Kapı ve kaporta", "fix": ["dent"], "mins": 35},
	"tampon": {"name": "Ön tampon", "fix": ["bumper_off", "bumper"], "mins": 25},
	"far": {"name": "Far", "fix": ["lamp"], "mins": 25},
	"cam": {"name": "Ön cam", "fix": ["cam"], "mins": 40},
	"teker": {"name": "Lastik takımı", "fix": ["tires"], "mins": 30},
	"fren": {"name": "Balata ve disk", "fix": ["brakes"], "mins": 30},
	"radyator": {"name": "Radyatör", "fix": ["radiator"], "mins": 40},
	"motor": {"name": "Motor", "fix": ["olu", "oil", "gasket"], "mins": 90},
	"vites": {"name": "Şanzıman", "fix": ["gearbox"], "mins": 90},
	"beyin": {"name": "Motor beyni", "fix": ["electric"], "mins": 25}}
const TOW := 1500

# --- Hurdalar ---
static func chance(model: String, own: bool) -> int:
	var q: Dictionary = Data.MODELS[model]
	var v: int = 20 if model in RARE else (55 if q.level <= 9 else (35 if q.level <= 16 else 10))
	if model == "simsek":
		v = 2
	elif q.has("pack") and not own:
		v = 30 if q.pack == "efsane" else 6
	return maxi(v, 35 if model in RARE else (65 if q.level <= 16 else 40)) if own else v

static func due(model: String, own: bool) -> bool:
	return not Data.MODELS[model].has("nadide") and posmod(hash([model, int(Game.s.day), "hurda"]), 100) < chance(model, own)

static func cars() -> Array:
	if int(Game.s.yard.day) != int(Game.s.day):
		_fill()
	return Game.s.yard.kept + Game.s.yard.cars

static func _fill() -> void:
	var y: Dictionary = Game.s.yard
	y.day = Game.s.day
	y.kept = y.kept.filter(func(w): return int(w.until) > int(Game.s.day))
	y.cars = []
	var own := {}
	for c in Game.s.garage:
		own[c.model] = true
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(Game.s.day), "hurdalik"])
	var todo: Array = Data.MODELS.keys()
	for i in range(todo.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t = todo[i]
		todo[i] = todo[j]
		todo[j] = t
	# Önce senin arabalarının eşi, sonra rastgele gelenler.
	for mine in [true, false]:
		for model in todo:
			if y.kept.size() + y.cars.size() < MOST and own.has(model) == mine and due(model, mine):
				y.cars.append(_make(model, r, y.cars.size()))

static func _make(model: String, r: RandomNumberGenerator, i: int) -> Dictionary:
	var q: Dictionary = Data.MODELS[model]
	var colors: Array = Data.COLORS.keys()
	var dents := []
	for k in r.randi_range(3, 7):
		dents.append([r.randf_range(-2.2, 2.2), r.randf_range(0.4, 0.95), r.randf_range(0.5, 0.85) * (1 if r.randf() < 0.5 else -1), r.randf_range(0.25, 0.75)])
	var gone := []
	for k in P:
		if r.randf() < (0.3 if k in ["teker", "far"] else 0.16):
			gone.append(k)
	var km := r.randi_range(190, 420) * 1000
	return {"id": -70000 - int(Game.s.day) % 900 * 20 - i, "model": model, "color": colors[r.randi() % colors.size()], "year": r.randi_range(q.years[0], q.years[1]), "km": km,
		"defects": ["dirt", "rust", "dent", "rims"], "known": ["dirt", "rust", "dent", "rims"], "dents": dents, "mods": {}, "sokuk": gone, "motor": _motor(r, km)}

static func _motor(r: RandomNumberGenerator, km: int) -> Dictionary:
	return {"km": km, "tired": r.randf() < 0.18 + km / 1500000.0, "dead": r.randf() < 0.14, "heard": false}

static func has(model: String) -> bool:
	return cars().any(func(w): return w.model == model)

## Bu arabaya parça verebilecek hurda.
static func donor(model: String, d := "") -> Dictionary:
	for w in cars():
		if w.model == model and (d == "" or P.keys().any(func(k): return d in P[k].fix and not k in w.sokuk)):
			return w
	return {}

## Satılan araba birkaç gün hurdalıkta durur.
static func keep(c: Dictionary) -> void:
	var w := {"sokuk": [], "until": int(Game.s.day) + Game.rng.randi_range(3, 5)}
	for k in ["id", "model", "color", "year", "km", "defects", "dents", "mods", "tavan", "rim", "ride", "tread", "plate"]:
		if c.has(k):
			w[k] = c[k].duplicate(true) if c[k] is Array or c[k] is Dictionary else c[k]
	w["known"] = w.defects.duplicate()
	for k in P:
		if k != "motor" and k != "kaput" and k != "kapi" and P[k].fix.any(func(d): return d in c.defects):
			w.sokuk.append(k)
	w["motor"] = {"km": int(c.km), "tired": "oil" in c.defects or "gasket" in c.defects, "dead": "olu" in c.defects, "heard": true}
	if cars().size() >= MOST and not Game.s.yard.cars.is_empty():
		Game.s.yard.cars.pop_back()
	Game.s.yard.kept.append(w)

# --- Parça ---
## Bu parçanın lazım olduğu araban: [araba, kusur] ya da boş.
static func need(model: String, k: String) -> Array:
	for c in Game.s.garage:
		if c.has("emanet") or not (c.model == model or k == "teker" and Game.bay(c) == Game.bay({"model": model})):
			continue
		for d in P[k].fix:
			if d in c.defects and d in c.known and not c.get("parts", {}).has(d) and not (Tamir.working(c) and d in c.tamir.jobs):
				return [c, d]
	return []

static func price(w: Dictionary, k: String) -> int:
	if k == "motor":
		return motor_price(w.model)
	var q := need(w.model, k)
	if not q.is_empty():
		return Game.part_cost(q[0], q[1], true)
	return maxi(500, Game._round(Data.MODELS[w.model].base * 0.6 * Data.DEFECTS[P[k].fix[0]].fix * Game.USED, 100))

static func sold(w: Dictionary, k: String) -> bool:
	return k in w.sokuk

## "ok", "cash", "gone". Lazım olan arabanın bagajına gider; kimseye lazım değilse rafta bekler.
static func buy(w: Dictionary, k: String) -> String:
	if sold(w, k):
		return "gone"
	var q := need(w.model, k)
	if not q.is_empty():
		if not Game.buy_part(q[0], q[1], true, w.color):
			return "cash"
	else:
		if not Game.pay(price(w, k), "tamir"):
			return "cash"
		Game.s.raf.append({"key": k, "model": w.model, "color": w.color})
	w.sokuk.append(k)
	Game.commit()
	return "ok"

## Raftaki parça lazım olunca kendiliğinden o arabaya ayrılır. Ayrılanların adını döndürür.
static func claim() -> Array:
	var out := []
	for q in Game.s.raf.duplicate():
		if q.key == "motor":
			continue
		var n := need(q.model, q.key)
		if n.is_empty():
			continue
		Game.s.raf.erase(q)
		n[0].get_or_add("parts", {})[n[1]] = "used"
		if q.key == "tampon":
			n[0]["tampon_yeni"] = q.color
		out.append(P[q.key].name)
	return out

static func raf_name(q: Dictionary) -> String:
	return "%s %s" % [Data.MODELS[q.model].name, "motoru" if q.key == "motor" else P[q.key].name.to_lower()]

## Şeref'in eldeki parçaya verdiği para: bozuğu demir fiyatına alır.
static func raf_price(q: Dictionary) -> int:
	if q.key == "motor":
		return maxi(500, Game._round(motor_price(q.model) * (0.14 if q.get("bad", false) or q.tired and q.heard else 0.45), 100))
	return maxi(200, Game._round(Data.MODELS[q.model].base * 0.6 * Data.DEFECTS[P[q.key].fix[0]].fix * Game.USED * 0.45, 100))

static func sell_part(q: Dictionary) -> void:
	if not q in Game.s.raf:
		return
	Game.s.raf.erase(q)
	Game.s.cash += raf_price(q)
	Game._log("hurda")
	Game.commit()

# --- Motor ---
static func motor_price(model: String) -> int:
	return maxi(2500, Game._round(21600.0 * pow(Data.MODELS[model].hp / 140.0, 1.75), 100))

static func size(model: String) -> int:
	var hp: int = Data.MODELS[model].hp
	return 1 if hp <= 140 else (2 if hp <= 260 else 3)

## Motor bu kasaya olur mu? "ayni": tak çalıştır. "uyar": takoz ve tesisat değişir, işçilik artar. Ötekiler niye olmadığını söyler.
static func fits(model: String, c: Dictionary) -> String:
	var a: Dictionary = Data.MODELS[model]
	var b: Dictionary = Data.MODELS[c.model]
	if model == c.model:
		return "ayni"
	if "kasirga" in [model, c.model] or "cekirge" in [model, c.model]:
		return "motoru arkada duran araba bu, başka kasaya olmaz"
	if a.drive != b.drive:
		return "biri önden çekiş, öteki arkadan itiş, şanzımana bağlanmaz"
	if (a.voice == "dizel") != (b.voice == "dizel"):
		return "biri dizel, öteki benzinli"
	if size(model) > Game.bay(c):
		return "kaputun altına sığmaz"
	if a.hp > b.hp * 2.2:
		return "bu kasaya fazla güçlü, şasesi kaldırmaz"
	return "uyar"

static func can_fit(model: String, c: Dictionary) -> bool:
	return fits(model, c) in ["ayni", "uyar"]

## Kendi kamyonetin hurdalığın önündeyse motoru bedava taşır.
static func truck() -> bool:
	return Game.s.garage.any(func(c): return c.model in TRUCKS and c.has("out") and not "olu" in c.defects and Vector2(c.out[0] - AT.x, c.out[1] - AT.z).length() < 48)

static func buy_motor(w: Dictionary) -> String:
	if sold(w, "motor"):
		return "gone"
	if not Game.pay(motor_price(w.model) + (0 if truck() else TOW), "tamir"):
		return "cash"
	var t: Dictionary = w.motor
	Game.s.raf.append({"key": "motor", "model": w.model, "km": int(t.km), "tired": bool(t.tired) or bool(t.dead), "heard": bool(t.heard)})
	w.sokuk.append("motor")
	Game.commit()
	return "ok"

## Eldeki motorlardan bu arabaya olanlar. Mağazadan alınmış ya da özel motor takılıysa karışılmaz.
static func motors_for(c: Dictionary) -> Array:
	if Game.engine(c) != "stok":
		return []
	return Game.s.raf.filter(func(q): return q.key == "motor" and not q.get("bad", false) and can_fit(q.model, c))

static func labour(c: Dictionary) -> int:
	return maxi(2500, Game._round(Game.clean_value(c) * 0.03 * (1.0 if c.get("takas", {}).get("model", c.model) == c.model else 1.8), 100))

## Usta motoru takar; eski motor oyuncuya kalır.
static func swap(c: Dictionary) -> void:
	var q: Dictionary = c.get("takas", {})
	c.erase("takas")
	if q.is_empty():
		return
	var ill := ["olu", "oil", "gasket"].filter(func(d): return d in c.defects)
	Game.s.raf.append({"key": "motor", "model": c.get("swap", {}).get("model", c.model), "km": int(c.get("swap", {}).get("km", c.km)), "tired": not ill.is_empty(), "heard": true, "bad": not ill.is_empty()})
	for d in ill:
		c.defects.erase(d)
		c.known.erase(d)
		c.get("parts", {}).erase(d)
	if q.tired:
		c.defects.append("oil")
		if q.heard:
			c.known.append("oil")
	c["swap"] = {"model": q.model, "km": int(q.km)}
	if q.model == c.model and absi(int(q.km) - int(c.km)) < 1:
		c.erase("swap")
	Game.s.xp += 15

# --- Hurdaya araba satmak ---
## Şeref'in hesabı: demir, üstüne sağlam çıkan her parça. Hepsi sağlamsa gerçek değerin yarısı eder.
static func count(c: Dictionary) -> Array:
	var v := Game.real_value(c)
	var out := [["Demir kilosu", Game._round(v * 0.30, 100), true]]
	for q in [["Motor", 0.07, ["olu", "oil", "gasket"]], ["Şanzıman", 0.04, ["gearbox"]], ["Kaporta", 0.04, ["dent", "bumper_off", "bumper", "rust"]], ["Lastik ve fren", 0.03, ["tires", "brakes"]], ["Elektrik ve farlar", 0.02, ["electric", "lamp", "fog"]]]:
		var ok: bool = not q[2].any(func(d): return d in c.defects)
		out.append([q[0], Game._round(v * q[1], 100) if ok else 0, ok])
	return out

static func worth(c: Dictionary) -> int:
	return Game._round(count(c).reduce(func(a, q): return a + q[1], 0), 500)

static func offer(c: Dictionary) -> Dictionary:
	if int(c.get("hurda", {}).get("day", -1)) != int(Game.s.day):
		c["hurda"] = {"day": int(Game.s.day), "price": worth(c), "n": 0, "done": false}
	return c.hurda

## "Biraz daha ver": birkaç kere tutar, sonra son sözünü söyler. Araba yine en az buraya gider.
static func ask_more(c: Dictionary) -> bool:
	var q := offer(c)
	if q.done:
		return false
	q.n += 1
	if Game.rng.randf() < [0.8, 0.5, 0.2][mini(q.n - 1, 2)]:
		q.price = Game._round(q.price * (1.0 + Game.rng.randf_range(0.03, 0.06)), 500)
		q.done = q.n >= 3
		Game.commit()
		return true
	q.done = true
	Game.commit()
	return false

## Araba hurdalığın önünde değilse çekici parası düşülür.
static func fetch(c: Dictionary) -> int:
	return 0 if c.has("out") and Vector2(c.out[0] - AT.x, c.out[1] - AT.z).length() < 48 else Game.tow_cost(c)

static func can_sell(c: Dictionary) -> bool:
	return not Game.gifted(c) and not c.has("tamir") and not c.has("gal")

static func sell(c: Dictionary) -> int:
	var n: int = maxi(0, offer(c).price - fetch(c))
	Game.scrap(c, n)
	return n

# --- Sabah ---
static func morning(news: Array) -> void:
	if not Game.unlocked("scrap"):
		return
	for model in Game.s.ister.duplicate():
		if has(model):
			Game.s.ister.erase(model)
			Game.s.seref = model
			news.append("Hurdacı Şeref'e %s gelmiş." % Data.MODELS[model].name)

static func call_due() -> String:
	return Game.s.seref if Game.s.seref != "" and Game.open("scrap") and has(Game.s.seref) else ""

# --- Sahne ---
## Yığınlar da araba gibi engeldir.
class Kutu extends RefCounted:
	var half := 2.3
	var extent := Vector3(2.3, 1.4, 0.95)
	var lite := true

var world: Node
var things := [] # çarpışma ve yakınlık: {w, pos, angle, car, whole}
var heaps := []
var focus := {} # bakılan hurda
static var _mesh := []
static var _mt: StandardMaterial3D

static func door() -> Vector3:
	return AT + Vector3(-15.0, 0, -0.75)

static func gate() -> Vector3:
	return AT + Vector3(0, 0, 5.2)

static func inside(p: Vector3) -> bool:
	return absf(p.x - AT.x) < 20.4 and p.z > AT.z - 20.4 and p.z < AT.z + 6.6

func setup(w: Node) -> Hurda:
	world = w
	if _mesh.is_empty():
		var n: Node = Kit.scene("res://models/hurda/yigin.glb").instantiate()
		_mesh = n.find_children("*", "MeshInstance3D", true, false).map(func(q): return q.mesh)
		n.free()
		_mt = StandardMaterial3D.new()
		_mt.vertex_color_use_as_albedo = true
		_mt.vertex_color_is_srgb = false
		_mt.albedo_color = Color(1.9, 1.85, 1.8)
		_mt.roughness = 0.85
		_mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	for q in HEAPS:
		var m := MeshInstance3D.new()
		m.mesh = _mesh[q[0]]
		m.material_override = _mt
		m.visibility_range_end = 130
		add_child(m)
		var p := AT + Vector3(q[1], 0, q[2])
		m.position = p + Vector3(0, world.ground(p), 0)
		m.rotation.y = q[3]
		var k := Kutu.new()
		heaps.append({"pos": p, "angle": q[3], "car": k, "man": null})
	# Köşedeki lastik yığını
	var tyre := TorusMesh.new()
	tyre.inner_radius = 0.17
	tyre.outer_radius = 0.33
	tyre.rings = 18
	tyre.ring_segments = 8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 44:
		var col := i % 9
		var p := AT + Vector3(-19.2 + (col % 3) * 0.78, 0.3 + (i / 9) * 0.17, -6.8 - (col / 3) * 0.8)
		st.append_from(tyre, 0, Transform3D(Basis.from_euler(Vector3(sin(i * 2.1) * 0.1, i, cos(i * 1.7) * 0.1)), p + Vector3(sin(i * 3.3), 0, cos(i * 5.1)) * 0.05))
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = Car.mat(Color("1d1d1e"), 0.95)
	n.visibility_range_end = 90
	add_child(n)
	return self

func _want() -> Array:
	var out := []
	var i := 0
	for c in Game.s.wrecks.slice(0, 2):
		out.append([c, i, true])
		i += 1
	i = 2
	for c in cars():
		if i < SLOTS.size():
			out.append([c, i, false])
			i += 1
	return out

func step(me: Vector3) -> void:
	var d := Vector2(me.x - AT.x, me.z - AT.z).length()
	if d > 90:
		if not things.is_empty():
			for q in things:
				_free(q)
			things = []
		return
	var want := _want()
	var ids := want.map(func(q): return [int(q[0].id), q[1]])
	for q in things.duplicate():
		if not [int(q.w.id), q.slot] in ids:
			_free(q)
			things.erase(q)
	for q in want:
		var old := things.filter(func(t): return int(t.w.id) == int(q[0].id))
		if old.is_empty():
			var s: Array = SLOTS[q[1]]
			things.append({"w": q[0], "pos": AT + Vector3(s[0], 0, s[1]), "angle": s[2], "slot": q[1], "car": null, "man": null, "whole": q[2], "look": ""})
		else:
			old[0].w = q[0]
	# Karede en çok bir araba kurulur; yalnız dibindeki ayrıntılıdır.
	if world.city and world.city.busy:
		return
	for q in things:
		var far: float = q.pos.distance_to(me)
		var full: bool = far < (9.0 if q.car == null or q.car.lite else 13.0)
		if q.car == null or q.car.lite == full or q.look != str(q.w.sokuk if q.w.has("sokuk") else []):
			body(q, not full)
			if world.city:
				world.city.busy = true
			return

func _free(q: Dictionary) -> void:
	if q.car:
		q.car.queue_free()
	q.car = null

func body(q: Dictionary, lite: bool) -> void:
	_free(q)
	var w: Dictionary = q.w
	var gone: Array = w.get("sokuk", [])
	var c: Dictionary = w.duplicate(true)
	for k in [["tampon", "bumper_off"], ["far", "lamp"], ["cam", "cam"]]:
		if k[0] in gone and not k[1] in c.defects:
			c.defects.append(k[1])
	q.look = str(gone)
	q.car = Car.new().build(c, lite)
	q.car.refresh(c)
	add_child(q.car)
	q.car.position = q.pos + Vector3(0, world.ground(q.pos), 0)
	q.car.rotation.y = q.angle
	strip(q.car, gone)

## Sökülen parçalar arabadan eksilir.
static func strip(n: Car, gone: Array) -> void:
	if gone.is_empty():
		return
	if "teker" in gone:
		for w: MeshInstance3D in n.wheels:
			w.visible = false
			Car.box(n, Vector3(0.24, 0.16, 0.34), Vector3(w.position.x * 0.82, 0.08, w.position.z * 0.72), Car.mat(Color("6d6a63"), 0.95))
		n.chassis.position.y -= n.wheel_r * 0.42
	if "cam" in gone:
		for m: MeshInstance3D in n.chassis.find_children("*glass*", "MeshInstance3D", true, false):
			m.visible = false
			m.set_meta("yok", true)
	if n.lite:
		return
	for k in [["kaput", ["hood"]], ["kapi", ["doorl", "doorr"]]]:
		if not k[0] in gone:
			continue
		for part in k[1]:
			if not n.can_open(part):
				continue
			n.split()
			n._apart(true)
			n.opened[part] = true
			n.parts[part].visible = false
			if part == "hood" and n.bays.has("hood"):
				n.bays.hood.visible = not "motor" in gone
	if "cam" in gone:
		for m: MeshInstance3D in n.pieces:
			if "glass" in String(m.name):
				m.visible = false

func near(p: Vector3, reach := 2.0) -> Dictionary:
	var best := {}
	if not inside(p):
		return best
	for q in things:
		if q.car == null:
			continue
		var l: Vector3 = (p - q.pos).rotated(Vector3.UP, -q.angle)
		var d := Vector2(maxf(0, absf(l.x) - q.car.half), maxf(0, absf(l.z) - q.car.extent.z)).length()
		if d < reach:
			reach = d
			best = q
	return best

## Parçanın arabadaki yeri; etiket oraya konur.
static func anchor(n: Car, k: String) -> Vector3:
	var h := n.half
	var z := n.extent.z
	match k:
		"kaput":
			return n.spots.get("hood", Vector3(h * 0.6, 0.9, 0))
		"motor":
			return n.spots.get("engine", Vector3(h * 0.6, 0.9, 0)) + Vector3(0, 0.22, 0)
		"tampon":
			return Vector3(h, 0.38, -z * 0.35)
		"far":
			return Vector3(h - 0.06, 0.64, z * 0.75)
		"cam":
			return n.spots.get("vin", Vector3(h * 0.3, 1.1, 0)) + Vector3(-0.2, 0.3, 0)
		"kapi":
			return n.spots.get("door", Vector3(0.2, 0.7, z))
		"teker":
			return n.spots.get("wheels", Vector3(-h * 0.6, 0.3, z))
	return Vector3(0, n.extent.y, 0)

## Dokunulan yer hangi parça?
static func part_of(n: Car, h: Dictionary) -> String:
	var t: String = h.part
	if t == "hood":
		return "kaput"
	if t == "bumperf":
		return "tampon"
	if t.begins_with("door") or t.begins_with("rear"):
		return "kapi"
	if t.begins_with("lamp"):
		return "far"
	if t.begins_with("wheel"):
		return "teker"
	var p: Vector3 = h.pos
	var hood: float = n.spots.get("vin", Vector3(n.half * 0.35, 0, 0)).x
	if p.x > n.half - 0.35 and p.y < 0.85 and absf(h.normal.y) < 0.7:
		return "far" if p.y > 0.52 and absf(p.z) > n.extent.z * 0.5 else "tampon"
	if p.x > hood and h.normal.y > 0.5:
		return "kaput"
	if p.x > hood - 0.9 and p.y > n.extent.y * 0.66 and h.normal.x > 0.25:
		return "cam"
	return "kapi"
