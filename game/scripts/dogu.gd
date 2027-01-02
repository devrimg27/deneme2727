class_name Dogu
extends Node3D
## Haritanın doğusu: köprü yolu, köprüdeki şantiye ve ücretli test pisti. Biçimleri tools/make_dogu.py çıkarır;
## buradaki sayılar oradakilerle aynıdır.

const NONE := -99.0
const BX := 979.0 # köprünün x'i
const TOP := 20.0 # köprünün üstü
const BLOCK := 292.0 # şantiyenin beton duvarı
const ARC := 60.0
const ZA := -84.0 # köprü yolunun çıktığı sokak
const ZB := -28.0 # pist yolunun çıktığı sokak
const HW := 5.6
const S0 := 12.0
const S1 := 268.0
const BL := 45.0
const L0 := BX - ARC - 903.5
const L1 := L0 + ARC * PI / 2.0
const GATE := 1000.0
const START_X := 1200.0
const FEE := 1500
## Gişenin önü ve köprü yolunun ağzı: haritadaki yerler.
const DOOR := Vector3(992, 0, ZB + 1.8)

static var _yer: PackedByteArray
static var _w := 0
static var _h := 0

## Yer haritası: 0 asfalt, 3 çim, 2 engel, 255 şehir.
static func _cell(p: Vector3) -> int:
	if _w == 0:
		# Doku değil Image olarak içe aktarılır: doku sıkıştırması sayıları bozar, telefonda bütün yol engel olur.
		var img: Image = load("res://models/sehir/dogu_yer.png")
		_w = img.get_width()
		_h = img.get_height()
		_yer = img.get_data()
	var x := floori((p.x - DoguData.X0) * DoguData.PX)
	var z := floori((p.z - DoguData.Z0) * DoguData.PX)
	if x < 0 or z < 0 or x >= _w or z >= _h:
		return 255 if p.x < 945 else 2
	return _yer[z * _w + x]

## Köprü yolunda kaçıncı metrede (x) ve ortasından ne kadar sağda (y).
static func along(p: Vector3) -> Vector2:
	if p.z > ZA + ARC:
		return Vector2(L1 + p.z - ZA - ARC, BX - p.x)
	if p.x < BX - ARC:
		return Vector2(p.x - 903.5, p.z - ZA)
	var d := Vector2(p.x - BX + ARC, ZA + ARC - p.z)
	return Vector2(L0 + ARC * atan2(d.x, d.y), ARC - d.length())

static func rise(s: float) -> float:
	const K := TOP / (S1 - S0 - BL)
	const E := S1 - S0
	var u := clampf(s - S0, 0.0, E)
	if u < BL:
		return K * u * u / 2.0 / BL
	if u > E - BL:
		return TOP - K * (E - u) * (E - u) / 2.0 / BL
	return K * (u - BL / 2.0)

## Sokağın kaldırımını aşan hafif sırt.
static func _hump(x: float) -> float:
	return 0.165 * clampf((x - 899.2) / 2.0, 0, 1) * clampf((907.5 - x) / 3.0, 0, 1)

## Köprü yolunun altında mı? Pist yolu ve ayakların başladığı yerden sonrası alttan geçilir.
static func _under(p: Vector3) -> bool:
	return p.y < 3.0 and p.x > 940.0 and (absf(p.z - ZB) < 6.6 or rise(along(p).x) > 4.6)

## Yükseltilmiş yolun yüzeyi; orada değilse NONE.
static func deck(p: Vector3) -> float:
	if p.x < 899.2 or p.x > 990.0 or p.z < -91.0:
		return NONE
	if p.x < 907.5 and absf(p.z - ZB) < 5.2:
		return _hump(p.x)
	var q := along(p)
	if absf(q.y) > HW + 0.7 or _under(p):
		return NONE
	return rise(q.x) if q.x > 5.0 else (_hump(p.x) if absf(q.y) < HW else NONE)

## Yerin türü (World._val ile aynı); şehre aitse 255.
static func val(p: Vector3) -> int:
	if p.z < Dag.RIM: # orası Doruk
		return 255
	if p.x < 990.0 and p.z > -92.0 and not _under(p):
		var q := along(p)
		var off := absf(q.y)
		if q.x > -4.3 and off < HW:
			return 2 if p.z > BLOCK - 0.31 else 0
		if q.x > 9.0 and (off < HW + 0.75 or p.y > 3.0 and off < HW + 5.0):
			return 2
	return _cell(p)

static func in_track(p: Vector3) -> bool:
	return p.x > GATE + 2.0 and p.z < 150.0 and p.z > Dag.RIM

static func on_road(p: Vector3) -> bool:
	return p.x > 905.0

## Yoldan sokağa kadar olan noktalar: önce sokağın ağzı. Doğuda değilse boş.
static func way(p: Vector3) -> Array:
	if p.x < 906.0 or p.z < Dag.RIM:
		return []
	if deck(p) > NONE and absf(p.z - ZB) > 5.2 or p.z > 150.0 or p.z < ZA + 8.0 and p.x < 940.0:
		var s := along(p).x
		var out := [Vector3(897, 0, ZA)]
		var k := 16.0
		while k < minf(s, L1 + 12.0):
			var a := clampf((k - L0) / ARC, 0.0, PI / 2.0)
			out.append(Vector3(903.5 + k, 0, ZA) if k < L0 else Vector3(BX - ARC + ARC * sin(a), 0, ZA + ARC - ARC * cos(a)))
			k += 14.0
		return out
	var o := [Vector3(897, 0, ZB)]
	if p.x > 1012.0:
		o.append(Vector3(1010, 0, ZB))
	return o

## Tepenin yola yakın yeri yarılır, doğuya doğru ovaya iner (0: düz, 1: eskisi gibi).
static func hill(x: float, z: float) -> float:
	if x < 903.0 or z < -140.0 or z > 60.0:
		return 1.0
	var p := Vector3(x, 0, z)
	var d := minf(absf(along(p).y) if z < 30.0 else 99.0, absf(z - ZB))
	return smoothstep(9.0, 26.0, d) * (1.0 - smoothstep(926.0, 943.0, x))

## Ağaç, direk bu yolların üstünde mi kalıyor?
static func clears(x: float, z: float, r := 7.6) -> bool:
	return x > 898.5 and x < 960.0 and (absf(z - ZB) < r or absf(along(Vector3(x, 0, z)).y) < r)

# --- Sahne ---
var world: World
var arm: Node3D
var open := 0.0
var paid := false
var lamps: Array[MeshInstance3D] = []
var t := 0.0

func setup(w: World) -> Dogu:
	world = w
	return self

func build() -> void:
	# Rampanın dolu kısmı burada biter: altına girilen açıklığın beton alnı.
	var s := L0
	while rise(s) < 4.72:
		s += 0.1
	var a := (s - L0) / ARC
	var wall := Car.box(self, Vector3(0.3, 4.0, HW * 2 + 0.7), Vector3(BX - ARC + ARC * sin(a), 1.7, ZA + ARC - ARC * cos(a)), Car.mat(Color("5f5a50"), 0.95))
	wall.rotation.y = -a
	wall.visibility_range_end = 420
	var top := {"col": "yuzey.jpg", "nor": "yuzey_n.jpg", "glow": "isik.jpg", "shade": "golge.jpg", "leke": "leke.jpg", "acik": true}
	var skins := {"yuzey": world._skin("sehir", top), "zemin": world._skin("sehir", top), "boya": world._skin("boya", top), "levha2": world._skin("resim", {"tex": "dogu.jpg", "lit": 0.08, "lit_night": 0.55}), "tel": _wire()}
	skins.zemin.set_shader_parameter("ground", true)
	skins.zemin.render_priority = 1
	var all: Node3D = load(World.SKIN + "dogu.glb").instantiate()
	add_child(all)
	for m: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if m.name in ["viyaduk", "kapi", "levhalar", "tribun", "lastik", "santiye", "cevre"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var far: float = {"lastik": 230.0, "santiye": 420.0, "kapi": 420.0, "levhalar": 260.0, "yol": 400.0, "pist": 340.0, "tribun": 420.0, "cevre": 340.0, "viyaduk": 480.0, "vinc": 560.0}.get(String(m.name), 0.0)
		if far > 0:
			m.visibility_range_end = far + m.get_aabb().size.length() / 2
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, skins[m.mesh.surface_get_material(i).resource_name.get_slice(".", 0)])
	_barrier()
	_site()
	for q in TRACK_CONES:
		_cones.append(Transform3D(Basis(Vector3.UP, q[0]), Vector3(q[0], 0, q[1])))
	world._crowd(world._cone(), _cones, 0, 140, true, Vector3(1108, 0, 105))
	world._loosen("duba", _cones, world.get_child(-1))

var _cones := []
## Deneme şeridinin ilk yarısı slalom.
const TRACK_CONES := [[1092.0, 105.0], [1099.0, 105.0], [1106.0, 105.0], [1113.0, 105.0], [1120.0, 105.0], [1127.0, 105.0]]

func _wire() -> StandardMaterial3D:
	var img := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := mini(posmod(x + y, 32), posmod(x - y, 32))
			d = mini(d, 32 - maxi(posmod(x + y, 32), posmod(x - y, 32)))
			img.set_pixel(x, y, Color(0.42, 0.44, 0.45, 1.0 if d < 2 else 0.0))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_scale = Vector3(4, 4, 4)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.6
	return m

func _barrier() -> void:
	arm = Node3D.new()
	add_child(arm)
	arm.position = Vector3(GATE, 0.98, ZB - 5.1)
	Car.box(self, Vector3(0.34, 1.1, 0.34), Vector3(GATE, 0.52, ZB - 5.1), Car.mat(Color("d99a16"), 0.6)).visibility_range_end = 260
	for i in 9:
		Car.box(arm, Vector3(0.07, 0.11, 1.08), Vector3(0, 0, 0.62 + i * 1.08), Car.mat(Color("c2261d") if i % 2 == 0 else Color("e9e7e0"), 0.6))
	Venue._pack(arm)
	for q in arm.find_children("*", "MeshInstance3D", true, false):
		q.visibility_range_end = 260

## Köprüdeki dubalar, variller ve yanıp sönen ikaz lambaları.
func _site() -> void:
	var cones := []
	for i in 14:
		cones.append(Transform3D(Basis(Vector3.UP, i * 1.7), Vector3(BX + 4.7 - i * 0.18, TOP + 0.01, 236.0 + i * 2.9)))
		cones.append(Transform3D(Basis(Vector3.UP, i * 0.9), Vector3(BX - 4.7 + i * 0.18, TOP + 0.01, 236.0 + i * 2.9)))
	world._crowd(world._cone(), cones, 0, 170, true, Vector3(BX, 0, 255))
	world._loosen("duba", cones, world.get_child(-1))
	var drums := []
	for q in [[-3.4, 288.6], [-1.1, 289.0], [1.2, 288.8], [3.5, 288.5]]:
		drums.append(Transform3D(Basis(Vector3.UP, q[1]), Vector3(BX + q[0], TOP + 0.01, q[1])))
	world._crowd(world._bit("Barrel_01"), drums, 0, 150, true, Vector3(BX, 0, 288))
	world._loosen("varil", drums, world.get_child(-1))
	for i in 4:
		for s in [-1.0, 1.0]:
			world._post(Vector3(BX + s * (4.4 - i * 0.42), BLOCK - 15 + i * 3.6, 0.4))
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(1.9, 0.95, 0.12)
	var ball := SphereMesh.new()
	ball.radius = 0.1
	ball.height = 0.2
	ball.radial_segments = 10
	ball.rings = 5
	for i in 6:
		var m := MeshInstance3D.new()
		m.mesh = ball
		m.material_override = mt
		m.position = Vector3(BX - 4.9 + i * 1.96, TOP + 0.97, BLOCK)
		m.visibility_range_end = 260
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		lamps.append(m)

## Kapalı kolun durdurduğu yer.
func shut(p: Vector3) -> bool:
	return open < 0.7 and absf(p.x - GATE) < 0.3 and absf(p.z - ZB) < 5.4 and p.y < 3.0

func _process(dt: float) -> void:
	t += dt
	for i in lamps.size():
		lamps[i].visible = fmod(t + (i % 2) * 0.5, 1.0) < 0.5

# --- Pistteki araba ---
var on := false # piste girdi
var lap := -1.0 # -1: tur başlamadı
var last_lap := 0.0
var best := 0.0
var laps := 0
var gates := 0 # turun ara noktaları: kestirmeden giden tur sayılmaz
var run := -1.0 # 0-100 sayacı
var quick := 0.0
var top_speed := 0.0
var _old := Vector3.ZERO
signal lapped(time: float, record: bool)

const CHECKS := [Vector3(1413, 0, 93), Vector3(1186, 0, 42), Vector3(1077, 0, -70), Vector3(1021, 0, 77)]

## true: seans bitti (kapıdan çıktı).
func watch(p: Vector3, kmh: float, dt: float) -> bool:
	var near_gate := absf(p.x - GATE) < 11.0 and absf(p.z - ZB) < 6.0
	var go := near_gate and (paid or p.x > GATE)
	open = move_toward(open, 1.0 if go else 0.0, dt * 1.1)
	arm.rotation.x = -1.42 * smoothstep(0.0, 1.0, open)
	if not on:
		if paid and in_track(p):
			on = true
			lap = -1.0
			laps = 0
			quick = 0.0
			best = 0.0
			last_lap = 0.0
			top_speed = 0.0
			_old = p
		return false
	if p.x < GATE - 5.0:
		on = false
		paid = false
		return true
	top_speed = maxf(top_speed, kmh)
	if kmh < 1.5:
		run = 0.0
	elif run >= 0.0:
		run += dt
		if kmh >= 100.0:
			quick = run if quick == 0.0 else minf(quick, run)
			run = -1.0
	if lap >= 0.0:
		lap += dt
		if gates < CHECKS.size() and Vector2(p.x - CHECKS[gates].x, p.z - CHECKS[gates].z).length() < 16.0:
			gates += 1
	if _old.x < START_X and p.x >= START_X and absf(p.z - 130.0) < 8.0:
		if lap > 0.0 and gates == CHECKS.size():
			last_lap = lap
			laps += 1
			var rec := best == 0.0 or lap < best
			if rec:
				best = lap
			lapped.emit(lap, rec)
		lap = 0.0
		gates = 0
	_old = p
	return false

static func clock(s: float) -> String:
	return "%d:%05.2f" % [int(s) / 60, fmod(s, 60.0)] if s > 0.0 else "-:--"

# --- Haritalar ---
static var _loop: PackedVector2Array
static func loop() -> PackedVector2Array:
	if _loop.is_empty():
		_loop = PackedVector2Array(DoguData.TRACK)
		_loop.append(_loop[0])
	return _loop

static func bridge() -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(897, ZA), Vector2(BX - ARC, ZA)])
	for i in range(1, 9):
		var a := i * PI / 16.0
		out.append(Vector2(BX - ARC + ARC * sin(a), ZA + ARC - ARC * cos(a)))
	out.append(Vector2(BX, BLOCK))
	return out
