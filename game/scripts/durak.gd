class_name Durak
extends Node3D
## Otobüs durakları: otobüs kenara yanaşır, kapılar açılır, inen iner, bekleyen biner.

const BEKLER := 10.0 # otobüsün durakta kaldığı süre
const YAN := 2.2 # kaldırıma yanaşırken şeridinden ne kadar kayar
const ARA := 90.0
const BILET := 30
const ADLAR := ["Çarşı", "Sanayi", "Belediye", "Park", "Okul", "Hastane", "Pazar yeri", "Postane", "Kordon", "Yeni Mahalle", "Değirmen", "Kavaklı", "Çınaraltı", "Stadyum", "İskele", "Bahçelievler"]

var city: City
var list := [] # {"pos": otobüsün duracağı yer, "f": yön, "sag": kaldırım yönü, "ad", "node", "dolu": yeniden dolma süresi}
var yuruyen := [] # inen ve binenler

## Durak yerleri haritadan okunur: düz yol, geniş ve boş kaldırım, yakınında kavşak yok.
func setup(c: City) -> Durak:
	city = c
	var w := c.world
	for row in World.TOWN.size():
		for col in World.TOWN[row].length():
			var k := Vector2i(col, row)
			if not duz(k) or not duz(k + _boy(k)) or not duz(k - _boy(k)):
				continue
			for s in [1, -1]:
				var f: Vector3 = Vector3(_boy(k).x, 0, _boy(k).y) * s
				var sag: Vector3 = Vector3(-f.z, 0, f.x)
				var o := w.town_pos(col, row)
				var q: Vector3 = o + sag * (1.75 + YAN)
				if list.any(func(z): return z.pos.distance_to(q) < (ARA if z.f.dot(f) > 0.9 else 24.0)):
					continue
				if _bos(o, f, sag):
					list.append({"pos": q, "f": f, "sag": sag, "ad": ADLAR[list.size() % ADLAR.size()], "node": null, "dolu": 0.0})
	for z in list:
		# Kulübe araba ve insan için de katıdır.
		for x in [-1.7, -0.85, 0.0, 0.85, 1.7]:
			var p: Vector3 = _kulube(z) + z.f * x - z.sag * -0.45
			w._post(Vector3(p.x, p.z, 0.28))
		_bekle(z)
	return self

func duz(k: Vector2i) -> bool:
	var w := city.world
	if not city._pavement(k) or w.chain(k):
		return false
	var ew := w.is_road(k + Vector2i.LEFT) and w.is_road(k + Vector2i.RIGHT)
	var ns := w.is_road(k + Vector2i.UP) and w.is_road(k + Vector2i.DOWN)
	return ew != ns and city._arms(k) == 2

func _boy(k: Vector2i) -> Vector2i:
	return Vector2i(1, 0) if city.world.is_road(k + Vector2i.LEFT) else Vector2i(0, 1)

func _bos(o: Vector3, f: Vector3, sag: Vector3) -> bool:
	var w := city.world
	for x in [-2.0, -1.0, 0.0, 1.0, 2.0]: # kulübenin altı ve önü
		for y in [6.0, 7.0, 8.2]:
			var p: Vector3 = o + f * x + sag * y
			if w._val(p) != 1 or w.blocked(p, 0.25):
				return false
	for x in [3.3, 0.0]: # kapıların önü
		var p: Vector3 = o + f * x + sag * 5.7
		if w._val(p) != 1 or w.blocked(p, 0.3):
			return false
	for x in [-10.0, -5.0, 0.0, 5.0]: # otobüsün yeri
		if w._val(o + f * x + sag * 4.4) != 0:
			return false
	for k in World.PARK.size():
		if City.spot(k).pos.distance_to(o + sag * 4.0) < 13.0:
			return false
	var c := o + sag * 6.0
	return not (YuvaSokak.clears(c.x, c.z) or Venue.clears(c.x, c.z) or c.distance_to(w.town_pos(World.GARAGE.x, World.GARAGE.y)) < 22.0)

## Bu yere araba park edilmez.
func yasak(p: Vector3) -> bool:
	for z in list:
		var d: Vector3 = p - z.pos
		if absf(d.dot(z.sag)) < 2.5 and d.dot(z.f) > -15.0 and d.dot(z.f) < 10.5:
			return true
	return false

func _kulube(z: Dictionary) -> Vector3:
	return z.pos - z.sag * (1.75 + YAN) + z.sag * 7.95

## Durakta bekleyenler sokağın duran insanlarındandır (City.folk).
func _bekle(z: Dictionary) -> void:
	var i := list.find(z)
	var n := 1 + (i * 7 + Time.get_ticks_msec() / 50000) % 3
	for k in n:
		var oturan: bool = k == 0
		var p: Vector3 = _kulube(z) + z.f * ([-0.55, 0.95, -1.9][k]) + (z.sag * 0.22 if oturan else -z.sag * [0.0, 0.75, 0.95][k])
		city.folk.append({"pos": p, "turn": atan2(-z.sag.x, -z.sag.z) + [0.0, 0.25, -0.35][k], "look": City.extra(i * 5 + k * 3 + 1), "pose": "otur" if oturan else ["", "mesaj", "bekle"][k], "chat": -1, "car": null, "man": null, "durak": z})
	z.dolu = 0.0

## Önündeki durak: uzaklığı (m) ve kendisi; yoksa boş.
func onunde(a: Dictionary, f: Vector3) -> Array:
	for z in list:
		if z.f.dot(f) < 0.95 or is_same(a.get("son"), z):
			continue
		var d: Vector3 = z.pos - a.pos
		var k := d.dot(f)
		if k > -0.8 and k < 24.0 and (d - f * k).length() < 3.2:
			return [k, z]
	return []

## Otobüsün bu karede saptığı yön: son uğradıkları dışındaki en yakın durağa giden yol. Yol yoksa -1.
func yon(a: Dictionary) -> int:
	var key := Vector3i(a.cell.x, a.cell.y, a.dir)
	if not a.get("rota", {}).has(key):
		_rota(a, key)
	return a.rota.get(key, -1)

func _rota(a: Dictionary, start: Vector3i) -> void:
	var w := city.world
	var hedef := {}
	for z in list:
		if not z in a.get("gidilen", []):
			var k: Vector2i = city.road_cell(z.pos - z.sag * (1.75 + YAN))
			for d in 4:
				if Vector3(City.DIRS[d].x, 0, City.DIRS[d].y).dot(z.f) > 0.9:
					hedef[Vector3i(k.x, k.y, d)] = z
	a["rota"] = {}
	a["sonraki"] = {}
	var from := {start: start}
	var q := [start]
	var i := 0
	while i < q.size():
		var s: Vector3i = q[i]
		i += 1
		if s != start and hedef.has(s):
			a.sonraki = hedef[s]
			while s != start:
				a.rota[from[s]] = s.z
				s = from[s]
			return
		for d in 4:
			var k: Vector2i = Vector2i(s.x, s.y) + City.DIRS[d]
			var n := Vector3i(k.x, k.y, d)
			if d != (s.z + 2) % 4 and not from.has(n) and w.is_road(k) and not w.chain(k) and city._pavement(k):
				from[n] = s
				q.append(n)

## Otobüs durdu: kapılar açılır, yolcular yer değiştirir.
func geldi(a: Dictionary, z: Dictionary) -> void:
	a["son"] = z
	a["gidilen"] = (a.get("gidilen", []) + [z]).slice(-5)
	a.erase("rota")
	a["kalan"] = BEKLER
	a["durakta"] = z
	if a.car == null:
		return
	var o: Otobus = a.car
	o.kapi(true)
	# İnenler orta kapıdan
	var n := 0
	for k in o.yolcu.keys():
		if n < 2 and o.yolcu.size() > 5 and (int(k) + int(a.cell.x)) % 3 == 0:
			o.otur(k, false)
			var h := _insan(o.kim(k), o.to_global(Vector3(Otobus.KAPI[1] + 0.15, 0.4, 0.3 - n * 0.5)))
			h.rotation.y = atan2(z.sag.x, z.sag.z)
			var cik: Vector3 = o.to_global(Vector3(Otobus.KAPI[1] + 0.15, 0, 0)) * Vector3(1, 0, 1) + z.sag * 2.35
			var yon: float = -1.0 if n else 1.0
			yuruyen.append({"man": h, "yol": [cik, cik + z.f * yon * 2.5 + z.sag * 0.35, cik + z.f * yon * 45.0 + z.sag * 0.35], "bekle": 1.3 + n * 1.5, "bin": null})
			n += 1
	# Binenler ön kapıdan, sırayla
	n = 0
	for q in city.folk.duplicate():
		if is_same(q.get("durak"), z):
			city.folk.erase(q)
			city.live.erase(q)
			if q.man and not q.has("down"):
				q.man.pose = ""
				var kapi: Vector3 = o.to_global(Vector3(Otobus.KAPI[0] - 0.35, 0, 0)) * Vector3(1, 0, 1)
				yuruyen.append({"man": q.man, "yol": [kapi + z.sag * 2.0 - z.f * 0.15, kapi + z.sag * 0.35, kapi - z.sag * 0.1 - z.f * 0.9], "bekle": 1.2 + n * 1.4, "bin": o})
				n += 1
			elif q.man:
				city._drop(q)
	z.dolu = 60.0

## Yanında durulan, kapısı açık otobüs.
func binilir(p: Vector3) -> Dictionary:
	for a in city.traffic:
		if a.has("durakta") and a.car and a.kalan > 1.0 and a.pos.distance_to(p) < 6.5:
			var l: Vector3 = (p - a.pos).rotated(Vector3.UP, -a.get("angle", 0.0))
			if l.z > 0.0 and absf(l.x) < 5.0:
				return a
	return {}

func _insan(look: String, at: Vector3) -> Human:
	var h := Human.new().build(look)
	city.add_child(h)
	h.position = at
	return h

## Kalkabilir mi? Kapıda yolcu varken ya da yanından araba geçerken bekler.
func _kalkar(a: Dictionary, z: Dictionary) -> bool:
	if a.kalan < -7.0:
		return true
	for y in yuruyen:
		if is_same(y.bin, a.car) or y.man.position.distance_to(a.pos) < 2.3:
			return false
	for o in city.traffic:
		if is_same(o, a) or o.v < 1.0:
			continue
		var d: Vector3 = o.pos - a.pos
		if d.dot(z.f) > -16.0 and d.dot(z.f) < 7.0 and absf(d.dot(z.sag) + YAN) < 1.5 and city._way(o).dot(z.f) > 0.5:
			return false
	return true

func step(dt: float, me: Vector3) -> void:
	for a in city.traffic:
		if a.has("durakta"):
			a.kalan -= dt
			if a.kalan < 1.6 and a.car and _kapi_bos(a):
				a.car.kapi(false)
			if a.kalan < 0.0 and _kalkar(a, a.durakta):
				if a.car:
					a.car.kapi(false)
				a.erase("durakta")
	for i in range(yuruyen.size() - 1, -1, -1):
		var y: Dictionary = yuruyen[i]
		if not is_instance_valid(y.man):
			yuruyen.remove_at(i)
			continue
		_yuru(y, dt, me)
		if y.yol.is_empty() or y.man.position.distance_to(me) > 55.0:
			if y.bin != null and is_instance_valid(y.bin):
				y.bin.otur(y.bin.bos(), true) if y.bin.bos() >= 0 else null
			y.man.queue_free()
			yuruyen.remove_at(i)
	for z in list:
		var d: float = z.pos.distance_to(me)
		if z.node == null and d < 150.0:
			z.node = _kur(z)
		elif z.node != null and d > 175.0:
			z.node.queue_free()
			z.node = null
		if z.dolu > 0.0:
			z.dolu -= dt
			if z.dolu <= 0.0:
				if d > 50.0:
					_bekle(z)
				else:
					z.dolu = 5.0

func _kapi_bos(a: Dictionary) -> bool:
	return not yuruyen.any(func(y): return is_same(y.bin, a.car) or y.man.position.distance_to(a.pos) < 2.3)

func _yuru(y: Dictionary, dt: float, me: Vector3) -> void:
	var h: Human = y.man
	y.bekle -= dt
	var v := 0.0
	if y.bekle <= 0.0 and not y.yol.is_empty():
		if y.bin != null and not is_instance_valid(y.bin): # otobüs gitti
			y.yol = []
			return
		var d: Vector3 = (y.yol[0] - h.position) * Vector3(1, 0, 1)
		v = 1.25
		if d.length() < 0.12:
			y.yol.pop_front()
		else:
			h.position += d.normalized() * minf(v * dt, d.length())
			h.rotation.y = lerp_angle(h.rotation.y, atan2(d.x, d.z), minf(1, dt * 8))
	# Basamak: otobüsün içindeyken taban yüksekliğinde.
	var yer := city.world.ground(h.position)
	for a in city.traffic:
		if a.has("bus") and a.car and City.in_box(h.position, a.pos, a.get("angle", 0.0), 4.1, 1.12):
			yer = a.car.position.y + 0.4
	h.position.y = move_toward(h.position.y, yer, dt * 1.6)
	h.speed = v
	h.tick(dt, h.position.distance_to(me), city._seen(h))

func _kur(z: Dictionary) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = _kulube(z) + Vector3(0, World.KERB, 0)
	n.rotation.y = atan2(-z.sag.x, -z.sag.z)
	var g: Node3D = Kit.scene("res://models/durak.glb").instantiate()
	for m: MeshInstance3D in g.get_children():
		m.owner = null
		g.remove_child(m)
		n.add_child(m)
		if m.name == &"cam":
			var c := ShaderMaterial.new()
			c.shader = preload("res://scripts/camlar.gdshader")
			c.set_shader_parameter("tint", Color(0.05, 0.07, 0.07, 0.12))
			m.material_override = c
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visibility_range_end = 60
		else:
			m.material_override = Car._vcol()
			m.visibility_range_end = 150
	g.free()
	_yaz(n, "D", Vector3(2.35, 2.44, 0.567), 0.0042, Color.WHITE)
	_yaz(n, "DURAK\n17 · 24", Vector3(2.35, 1.92, 0.562), 0.0013, Color("20262c"))
	var i := list.find(z)
	var r: Array = [["NAZAR\nBAYAN\nKUAFÖRÜ", "b03a6a"], ["ZÜLEYHA\nSARE\nKAFE", "7a4a2a"], ["NECATİ\nUSTA\n\nTamirin\nadresi", "1f4f86"], ["YAYLA\nSUYU\n\nDağdan\nsofraya", "2b7f9e"], ["LUNAPARK\n\nYakında\nşehirde", "c0561f"]][i % 5]
	for s in [[1.768, PI / 2], [1.655, -PI / 2]]:
		var b := Car.box(n, Vector3(0.82, 1.78, 0.012), Vector3(s[0], 1.3, -0.03), Car.mat(Color(r[1]), 0.35))
		b.rotation.y = s[1]
		b.visibility_range_end = 60
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_yaz(b, r[0], Vector3(0, 0.15, 0.008), 0.00135, Color("fff4e0"))
	_yaz(n, Game.caps(String(z.ad)), Vector3(-0.3, 2.49, 0.743), 0.0012, Color.WHITE)
	return n

func _yaz(n: Node3D, t: String, at: Vector3, px: float, col: Color) -> void:
	var l := Label3D.new()
	l.text = t
	l.font_size = 96
	l.outline_size = 0
	l.pixel_size = px
	l.modulate = col
	l.position = at
	l.visibility_range_end = 50
	n.add_child(l)

func sleep() -> void:
	for y in yuruyen:
		if is_instance_valid(y.man):
			y.man.queue_free()
	yuruyen.clear()
