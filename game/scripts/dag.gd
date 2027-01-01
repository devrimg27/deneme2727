class_name Dag
extends Node3D
## Haritanın iki dağı. Batıda yayla yolu ve tepedeki köy; kuzeydoğuda Doruk: daha yüksek, karı kalkmayan, tepesinde tek bir dağ evi.
## Biçimlerini, yüksekliklerini ve yer türlerini tools/make_dag.py çıkarır.

const NONE := -99.0
const EAST := -257.0 # yolun şehrin çevre yoluna bağlandığı yer
const EDGE := -287.0 # şehrin batı kenarı
const ZA := -28.0
const HW := 3.9
const AX := 826.0 # Doruk yolu bu sokağın karşısından kuzeye çıkar
const SOUTH := -187.5 # yolun şehrin çevre yoluna bağlandığı yer
const RIM := -301.0 # şehrin kuzey kenarı

## Bir dağın haritaları.
class Alan:
	var x0: int
	var z0: int
	var w: int
	var h: int
	var px := 2
	var yer: PackedByteArray
	var boy: PackedByteArray
	var road := PackedVector3Array() # yolun ortası, sekiz metrede bir

	func _h(i: int, j: int) -> float:
		var k := (j * (w + 1) + i) * 3
		return (boy[k] * 256 + boy[k + 1]) / 200.0 - 5.0

	func height(p: Vector3) -> float:
		var x := clampf(p.x - x0, 0.0, w - 0.01)
		var z := clampf(p.z - z0, 0.0, h - 0.01)
		var i := int(x)
		var j := int(z)
		return lerpf(lerpf(_h(i, j), _h(i + 1, j), x - i), lerpf(_h(i, j + 1), _h(i + 1, j + 1), x - i), z - j)

	func val(p: Vector3) -> int:
		var x := floori((p.x - x0) * px)
		var z := floori((p.z - z0) * px)
		if x < 0 or z < 0 or x >= w * px or z >= h * px:
			return 2
		return yer[z * w * px + x]

static var road := PackedVector3Array() # yayla yolunun ortası
static var _alan: Array[Alan] = []

static func _load() -> void:
	if not _alan.is_empty():
		return
	for q in [["dag", DagData.X0, DagData.Z0, DagData.W, DagData.H, DagData.PX_, DagData.PY_, DagData.PZ_], ["doruk", DorukData.X0, DorukData.Z0, DorukData.W, DorukData.H, DorukData.PX_, DorukData.PY_, DorukData.PZ_]]:
		var a := Alan.new()
		# Doku değil Image olarak içe aktarılır: sıkıştırma sayıları bozar.
		a.yer = (load("res://models/sehir/%s_yer.png" % q[0]) as Image).get_data()
		a.boy = (load("res://models/sehir/%s_boy.png" % q[0]) as Image).get_data()
		a.x0 = q[1]
		a.z0 = q[2]
		a.w = q[3]
		a.h = q[4]
		for i in q[5].size():
			a.road.append(Vector3(q[5][i], q[6][i], q[7][i]))
		_alan.append(a)
	road = _alan[0].road

static func alan(p: Vector3) -> Alan:
	if _alan.is_empty():
		_load()
	return _alan[int(p.x > -200.0)]

## Dağda mı? Şehirden çıkan yolun ağzı sayılmaz.
static func here(p: Vector3) -> bool:
	return p.x < EDGE or p.z < RIM and p.x > DorukData.X0 and p.x < DorukData.X0 + DorukData.W and p.z > DorukData.Z0

## Dağda ya da dağa çıkan yolun ağzında mı?
static func near(p: Vector3) -> bool:
	return p.x < EAST or p.z < SOUTH and (absf(p.x - AX) < (5.9 if p.z > -206.0 else 34.0) or here(p))

static func doruk(p: Vector3) -> bool:
	return p.x > -200.0 and near(p)

static func height(p: Vector3) -> float:
	return alan(p).height(p)

static func _hump(x: float) -> float:
	return 0.165 * clampf((-256.5 - x) / 2.0, 0, 1) * clampf((x + 268.0) / 4.0, 0, 1)

static func _hump2(z: float) -> float:
	return 0.165 * clampf((-187.5 - z) / 2.0, 0, 1) * clampf((z + 199.0) / 4.0, 0, 1)

## Yerin türü (World._val ile aynı); şehre aitse 255.
static func val(p: Vector3) -> int:
	if not near(p):
		return 255
	if p.x > -200.0:
		if p.z < RIM:
			return alan(p).val(p)
		var d := absf(p.x - AX)
		return 0 if d < HW else (3 if d < 5.4 else (2 if p.z < -206.0 else 255)) # ötesi korkuluk
	var off := absf(p.z - ZA)
	if p.x > EDGE:
		return 0 if off < HW else (3 if off < 5.4 else 255)
	return alan(p).val(p)

static func deck(p: Vector3) -> float:
	if not near(p):
		return NONE
	if p.x > -200.0 and p.z > RIM:
		return _hump2(p.z) + 0.03 if absf(p.x - AX) < 5.4 else NONE
	if p.x > EDGE and p.x < -200.0:
		return _hump(p.x) + 0.03 if absf(p.z - ZA) < 5.4 else NONE
	return height(p) + (0.035 if val(p) == 0 else 0.0)

static func on_road(p: Vector3) -> bool:
	return here(p)

static func in_village(p: Vector3) -> bool:
	return p.x < -600.0 and Vector2(p.x, p.z).distance_to(DagData.VILLAGE) < 46.0

## Yolun p'ye en yakın noktası (o dağın road dizisinde).
static func at(p: Vector3) -> int:
	var r := alan(p).road
	var best := 0
	var bd := INF
	for i in r.size():
		var d := Vector2(r[i].x - p.x, r[i].z - p.z).length_squared()
		if d < bd:
			bd = d
			best = i
	return best

## Şehrin yolundan p'ye kadar: önce yolun ağzı. Dağda değilse boş.
static func way(p: Vector3) -> Array:
	if not here(p - Vector3(2, 0, 2) if p.x < 0.0 else p - Vector3(0, 0, 2)) and not (near(p) and p.z < -200.0 and p.x > 0.0):
		return []
	var out := [Vector3(-252, 0, ZA) if p.x < 0.0 else Vector3(AX, 0, -182)]
	var r := alan(p).road
	for i in range(2, at(p) + 1):
		out.append(r[i])
	return out

## Şehrin kenarındaki tepecik, yolun geçtiği yerde yarılır.
static func hill(x: float, z: float) -> float:
	if x < -256.0:
		return smoothstep(6.5, 19.0, absf(z - ZA))
	return smoothstep(7.0, 34.0, absf(x - AX)) if z < -190.2 and absf(x - AX) < 34.0 else 1.0

static func clears(x: float, z: float, r := 7.2) -> bool:
	if x < 0.0:
		return x < -256.0 and absf(z - ZA) < r or x < EDGE - 1.0 and x > DagData.X0 and z > DagData.Z0 and z < DagData.Z0 + DagData.H
	return z < -186.0 and absf(x - AX) < r or z < RIM - 1.0 and x > DorukData.X0 and x < DorukData.X0 + DorukData.W and z > DorukData.Z0

# --- Sahne ---
var world: World
var mats: Array[ShaderMaterial] = []
var north := false # Doruk
var rd: PackedVector3Array
var _far: Array[MeshInstance3D] = []

func setup(w: World, n := false) -> Dag:
	world = w
	north = n
	_load()
	rd = _alan[int(n)].road
	return self

func build() -> void:
	for i in 2:
		var s := world._skin("dag", {"col": "dag.jpg", "nor": "dag_n.jpg"})
		s.set_shader_parameter("arazi", float(i))
		mats.append(s)
	if north:
		# Uzaktan kaba biçimi görünür; yakını oyuncu yaklaşınca arkada yüklenir (_process).
		_dress(load(World.SKIN + "doruk_u.glb").instantiate())
	else:
		_dress(load(World.SKIN + "dag.glb").instantiate())
	_signs()
	_gate()
	season()
	set_process(north)

const NEAR := "res://models/sehir/doruk.glb"
var _step := 0 # 0: uzakta, 1: yükleniyor, 2: hazır

func _process(_dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	if _step == 0:
		if Engine.get_process_frames() % 20 == 0 and close(c.global_position):
			_step = 1
			ResourceLoader.load_threaded_request(NEAR)
	elif ResourceLoader.load_threaded_get_status(NEAR) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		bring()

static func close(p: Vector3) -> bool:
	return p.z < -60.0 and p.x > DorukData.X0 - 120.0

## Yakın biçimi hemen getirir (testler de çağırır).
func bring() -> void:
	set_process(false)
	_step = 2
	_dress((ResourceLoader.load_threaded_get(NEAR) if ResourceLoader.load_threaded_get_status(NEAR) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else load(NEAR)).instantiate())

## Hikâyede yola düşen kayalar: yalnız o adımda görünür ve çarpılır.
var heaps := []
func rocks() -> void:
	heaps.clear()
	var on := Zirve.rocky()
	var l := Zirve.rocks()
	for i in l.size():
		var up: bool = on and not i in Zirve._ints(Zirve.data().tas)
		for n in find_children("tas_%d" % i, "MeshInstance3D", true, false):
			n.visible = up
		if up:
			var k := Hurda.Kutu.new()
			k.half = 2.1
			k.extent = Vector3(2.1, 1.2, 2.1)
			heaps.append({"pos": l[i][0], "angle": l[i][1], "car": k, "man": null})

func _dress(all: Node3D) -> void:
	add_child(all)
	for m: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		var id := String(m.name).get_slice("_", 0)
		m.material_override = mats[int(id in ["arazi", "uzak"])]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if id == "koy" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var half := m.get_aabb().size.length() / 2
		match id:
			"arazi":
				var u := String(m.name).replace("arazi", "uzak")
				if all.has_node(NodePath(u)):
					m.visibility_range_end = 300.0
				for f in _far:
					if f.name == u:
						m.visibility_range_end = 300.0
						f.visibility_range_begin = 300.0
			"uzak":
				if north:
					_far.append(m)
				else:
					m.visibility_range_begin = 300.0
			_:
				m.visibility_range_end = {"yol": 420.0, "ray": 150.0, "direk": 130.0, "kaya": 170.0, "tas": 400.0, "koy": 330.0}.get(id, 300.0) + half
	rocks()

## Şehirden dağa çıkan yolun iki yanında çelik korkuluk: orada yoldan çıkılmaz, sebebi görünsün.
func _gate() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var all := [[[-280.6, -16.4], [-278.1, -16.2], [-277.9, -19.5], [-278.1, -22.3], [-292.5, -22.3]], [[-279.9, -42.3], [-278.5, -38.4], [-278.4, -36.4], [-279.6, -33.8], [-292.5, -33.7]]]
	if north: # tepeciğin yarıldığı yer: yolun iki yanından arkaya geçilmez
		all = [[[820.1, -205.6]], [[831.9, -205.6]]]
		for i in 8:
			all[0].append([816.0 - i * 3.5, -206.4])
			all[1].append([836.0 + i * 3.5, -206.4])
		for i in 16:
			all[0].append([791.4, -210.0 - i * 3.6])
	for l in all:
		for i in l.size() - 1:
			var a := Vector3(l[i][0], 0, l[i][1])
			var b := Vector3(l[i + 1][0], 0, l[i + 1][1])
			a.y = world._rise(a) if north else height(a)
			b.y = world._rise(b) if north else height(b)
			var f := (b - a) * Vector3(1, 0, 1)
			var side := Vector3.UP.cross(f.normalized())
			# Oluklu sac: orta çukur, üst alt çıkık; iki yüzünden de görünür.
			var cut := [[0.46, 0.0], [0.53, 0.05], [0.60, 0.05], [0.64, 0.0], [0.68, 0.05], [0.75, 0.05], [0.82, 0.0]]
			for s in [1.0, -1.0]:
				for k in cut.size() - 1:
					var p := [a, b, b, a].map(func(v): return v)
					var q := [cut[k], cut[k], cut[k + 1], cut[k + 1]]
					for j in 4:
						p[j] += Vector3(0, q[j][0], 0) + side * (q[j][1] - 0.02) * s
					var n: Vector3 = (side * s * 0.05 + Vector3.UP * (cut[k][1] - cut[k + 1][1])).normalized()
					for j in ([0, 1, 2, 0, 2, 3] if s < 0 else [0, 2, 1, 0, 3, 2]):
						st.set_normal(n)
						st.add_vertex(p[j])
			for k in int(f.length() / 2.0) + 1:
				var o := a.lerp(b, minf(1.0, k * 2.0 / f.length()))
				for d in [side, -side, f.normalized(), -f.normalized()]:
					var x := Vector3.UP.cross(d) * 0.05
					for c in [[-1, 0.0], [1, 0.78], [1, 0.0], [-1, 0.0], [-1, 0.78], [1, 0.78]]:
						st.set_normal(d)
						st.add_vertex(o + d * 0.05 + x * c[0] + Vector3(0, c[1], 0))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = Car.mat(Color("85888a"), 0.75)
	m.visibility_range_end = 220.0
	add_child(m)

## Yolun başında ve sert virajlarda levhalar (tools/make_dag_levha.py). Sürücünün sağında durur.
func _signs() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_board(st, 2, true, 0)
	_plate(st, 4, true, [0, 3])
	_board(st, 18 if north else 6, true, 1)
	var last := rd.size() - 1
	_plate(st, last - 6, false, [1, 3])
	# Sert viraj: önündeki 40 metrede yol 55 dereceden çok dönüyorsa. Aynı viraja bir levha yeter.
	for up in [true, false]:
		var free := 0
		for k in range(8, last - 8):
			var i := k if up else last - k
			var s := 1 if up else -1
			if k >= free and absf(_dir(i + s * 3).signed_angle_to(_dir(i + s * 8), Vector3.UP)) > 0.95:
				_plate(st, i, up, [2])
				free = k + 14
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = Kural.skin().duplicate()
	m.material_override.albedo_texture = load(World.SKIN + ("doruk_levha.png" if north else "dag_levha.png"))
	m.material_override.emission_texture = m.material_override.albedo_texture
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func _dir(i: int) -> Vector3:
	var a := clampi(i, 0, rd.size() - 2)
	return ((rd[a + 1] - rd[a]) * Vector3(1, 0, 1)).normalized()

## i. yol noktasının yanında levha yeri ve baktığı yön.
func _side(i: int, up: bool) -> Array:
	var t := _dir(i) * (1.0 if up else -1.0)
	var p := rd[i] + Vector3(-t.z, 0, t.x) * 5.1
	p.y = maxf(height(p), rd[i].y - 0.6)
	return [p, -t]

func _bar(st: SurfaceTool, at: Vector3, f: Vector3, high: float) -> void:
	for d in [f, -f, Vector3.UP.cross(f), -Vector3.UP.cross(f)]:
		_face(st, at + Vector3(0, high / 2, 0) + d * 0.035, Vector3.UP.cross(d) * 0.035, Vector3.UP * high / 2, Rect2(0.004, 0.008, 0.008, 0.016))

func _face(st: SurfaceTool, o: Vector3, x: Vector3, y: Vector3, r: Rect2) -> void:
	for q in [[-1, -1], [-1, 1], [1, 1], [-1, -1], [1, 1], [1, -1]]:
		st.set_normal(x.cross(y).normalized())
		st.set_uv(r.position + r.size * Vector2(0.5 + q[0] * 0.49, 0.5 - q[1] * 0.49))
		st.add_vertex(o + x * q[0] + y * q[1])

func _plate(st: SurfaceTool, i: int, up: bool, cells: Array) -> void:
	var s := _side(i, up)
	var x := Vector3.UP.cross(s[1])
	_bar(st, s[0], s[1], 2.3 + cells.size() * 0.8)
	for k in cells.size():
		var o: Vector3 = s[0] + Vector3(0, 2.3 + k * 0.84, 0) + s[1] * 0.06
		var r := Rect2(cells[k] * 0.25, 0, 0.25, 0.5)
		_face(st, o, x * 0.4, Vector3.UP * 0.4, r)
		_face(st, o - s[1] * 0.012, -x * 0.4, Vector3.UP * 0.4, r)

func _board(st: SurfaceTool, i: int, up: bool, n: int) -> void:
	var s := _side(i, up)
	var x := Vector3.UP.cross(s[1])
	var mid: Vector3 = s[0] + _dir(i).cross(Vector3.UP) * (0.7 if up else -0.7)
	for k in [-0.7, 0.7]:
		_bar(st, mid + x * k, s[1], 3.0)
	_face(st, mid + Vector3(0, 2.5, 0) + s[1] * 0.06, x * 1.1, Vector3.UP * 0.55, Rect2(n * 0.5, 0.5, 0.5, 0.5))
	_face(st, mid + Vector3(0, 2.5, 0) + s[1] * 0.045, -x * 1.1, Vector3.UP * 0.55, Rect2(0.004, 0.008, 0.008, 0.016))

## Yaylanın tepesinde kar kışın, Doruk'un başında bütün yıl kalkmaz.
func season() -> void:
	for s in mats:
		s.set_shader_parameter("zirve", peak(north))
		s.set_shader_parameter("ust", line(north))

static func peak(n := false) -> float:
	return [0.85, 1.0, 0.95, 0.85][Hava.season()] if n else [0.0, 0.75, 0.25, 0.0][Hava.season()]

## Kalıcı karın başladığı ve tam tuttuğu yükseklik.
static func line(n := false) -> Vector2:
	return ([Vector2(92, 132), Vector2(8, 60), Vector2(50, 110), Vector2(78, 126)][Hava.season()] if n else Vector2(25, 95))
