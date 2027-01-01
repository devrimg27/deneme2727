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
	season()

## Kışın zirvede kar hiç kalkmaz.
func season() -> void:
	for s in mats:
		s.set_shader_parameter("zirve", peak())

static func peak() -> float:
	return [0.0, 0.75, 0.25, 0.0][Hava.season()]
