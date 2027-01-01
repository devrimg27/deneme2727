class_name Dag
extends Node3D
## Haritanın batısı: virajlı yayla yolu, çam ormanı, tepedeki köy. Biçimini, yüksekliğini ve yer türlerini tools/make_dag.py çıkarır.

const NONE := -99.0
const EAST := -257.0 # yolun şehrin çevre yoluna bağlandığı yer
const EDGE := -287.0 # şehrin batı kenarı
const ZA := -28.0
const HW := 3.9
static var _yer: PackedByteArray
static var _boy: PackedByteArray
static var road := PackedVector3Array() # yolun ortası, sekiz metrede bir

static func _load() -> void:
	if road.size() > 0:
		return
	# Doku değil Image olarak içe aktarılır: sıkıştırma sayıları bozar.
	_yer = (load("res://models/sehir/dag_yer.png") as Image).get_data()
	_boy = (load("res://models/sehir/dag_boy.png") as Image).get_data()
	for i in DagData.PX_.size():
		road.append(Vector3(DagData.PX_[i], DagData.PY_[i], DagData.PZ_[i]))

static func _h(i: int, j: int) -> float:
	var k := (j * (DagData.W + 1) + i) * 3
	return (_boy[k] * 256 + _boy[k + 1]) / 200.0 - 5.0

static func height(p: Vector3) -> float:
	if _yer.is_empty():
		_load()
	var x := clampf(p.x - DagData.X0, 0.0, DagData.W - 0.01)
	var z := clampf(p.z - DagData.Z0, 0.0, DagData.H - 0.01)
	var i := int(x)
	var j := int(z)
	return lerpf(lerpf(_h(i, j), _h(i + 1, j), x - i), lerpf(_h(i, j + 1), _h(i + 1, j + 1), x - i), z - j)

static func _hump(x: float) -> float:
	return 0.165 * clampf((-256.5 - x) / 2.0, 0, 1) * clampf((x + 268.0) / 4.0, 0, 1)

## Yerin türü (World._val ile aynı); şehre aitse 255.
static func val(p: Vector3) -> int:
	if p.x > EAST:
		return 255
	if _yer.is_empty():
		_load()
	var off := absf(p.z - ZA)
	if p.x > EDGE:
		return 0 if off < HW else (3 if off < 5.4 else 255)
	var x := int((p.x - DagData.X0) * DagData.PX)
	var z := int((p.z - DagData.Z0) * DagData.PX)
	if x < 0 or z < 0 or x >= DagData.W * DagData.PX or z >= DagData.H * DagData.PX:
		return 2
	return _yer[z * DagData.W * DagData.PX + x]

static func deck(p: Vector3) -> float:
	if p.x > EAST:
		return NONE
	if p.x > EDGE:
		return _hump(p.x) + 0.03 if absf(p.z - ZA) < 5.4 else NONE
	return height(p) + (0.035 if val(p) == 0 else 0.0)

static func on_road(p: Vector3) -> bool:
	return p.x < EDGE

static func in_village(p: Vector3) -> bool:
	return p.x < -600.0 and Vector2(p.x, p.z).distance_to(DagData.VILLAGE) < 46.0

## Yolun p'ye en yakın noktası (road dizisinde).
static func at(p: Vector3) -> int:
	if road.is_empty():
		_load()
	var best := 0
	var bd := INF
	for i in road.size():
		var d := Vector2(road[i].x - p.x, road[i].z - p.z).length_squared()
		if d < bd:
			bd = d
			best = i
	return best

## Şehrin yolundan p'ye kadar: önce yolun ağzı. Dağda değilse boş.
static func way(p: Vector3) -> Array:
	if p.x > EDGE + 2.0:
		return []
	var out := [Vector3(-252, 0, ZA)]
	for i in range(2, at(p) + 1):
		out.append(road[i])
	return out

## Şehrin batı ucundaki tepecik, yolun geçtiği yerde yarılır.
static func hill(x: float, z: float) -> float:
	return smoothstep(6.5, 19.0, absf(z - ZA)) if x < -256.0 else 1.0

static func clears(x: float, z: float, r := 7.2) -> bool:
	return x < -256.0 and absf(z - ZA) < r or x < EDGE - 1.0 and x > DagData.X0 and z > DagData.Z0 and z < DagData.Z0 + DagData.H

# --- Sahne ---
var world: World
var mats: Array[ShaderMaterial] = []

func setup(w: World) -> Dag:
	world = w
	return self

func build() -> void:
	for i in 2:
		var s := world._skin("dag", {"col": "dag.jpg", "nor": "dag_n.jpg"})
		s.set_shader_parameter("arazi", float(i))
		mats.append(s)
	var all: Node3D = load(World.SKIN + "dag.glb").instantiate()
	add_child(all)
	for m: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		var id := String(m.name).get_slice("_", 0)
		m.material_override = mats[int(id in ["arazi", "uzak"])]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if id == "koy" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var half := m.get_aabb().size.length() / 2
		match id:
			"arazi":
				if all.has_node(NodePath(String(m.name).replace("arazi", "uzak"))):
					m.visibility_range_end = 300.0
			"uzak":
				m.visibility_range_begin = 300.0
			_:
				m.visibility_range_end = {"yol": 420.0, "ray": 150.0, "direk": 130.0, "kaya": 170.0, "koy": 330.0}.get(id, 300.0) + half
	_signs()
	_gate()
	season()

## Şehirden dağa çıkan yolun iki yanında çelik korkuluk: orada yoldan çıkılmaz, sebebi görünsün.
func _gate() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l in [[[-280.6, -16.4], [-278.1, -16.2], [-277.9, -19.5], [-278.1, -22.4], [-291.0, -22.4]], [[-279.9, -42.3], [-278.5, -38.4], [-278.4, -36.4], [-279.6, -34.0], [-291.0, -34.0]]]:
		for i in l.size() - 1:
			var a := Vector3(l[i][0], 0, l[i][1])
			var b := Vector3(l[i + 1][0], 0, l[i + 1][1])
			a.y = height(a)
			b.y = height(b)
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
	m.material_override = Car.mat(Color("a4a9ac"), 0.45)
	m.visibility_range_end = 220.0
	add_child(m)

## Yolun başında ve sert virajlarda levhalar (tools/make_dag_levha.py). Sürücünün sağında durur.
func _signs() -> void:
	_load()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_board(st, 2, true, 0)
	_plate(st, 4, true, [0, 3])
	_board(st, 6, true, 1)
	var last := road.size() - 1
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
	m.material_override.albedo_texture = load(World.SKIN + "dag_levha.png")
	m.material_override.emission_texture = m.material_override.albedo_texture
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

static func _dir(i: int) -> Vector3:
	var a := clampi(i, 0, road.size() - 2)
	return ((road[a + 1] - road[a]) * Vector3(1, 0, 1)).normalized()

## i. yol noktasının yanında levha yeri ve baktığı yön.
func _side(i: int, up: bool) -> Array:
	var t := _dir(i) * (1.0 if up else -1.0)
	var p := road[i] + Vector3(-t.z, 0, t.x) * 5.1
	p.y = maxf(height(p), road[i].y - 0.6)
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

## Kışın zirvede kar hiç kalkmaz.
func season() -> void:
	for s in mats:
		s.set_shader_parameter("zirve", peak())

static func peak() -> float:
	return [0.0, 0.75, 0.25, 0.0][Hava.season()]
