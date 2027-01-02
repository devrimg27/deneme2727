class_name World
extends Node3D
## Garaj ve sokak sahneleri. Kameraya ters düşen garaj duvarları gizlenir.

var walls := []

## Fotoğraf ortamı: görüntü jpg, ışık ve yansıma hdr.
var photo := ""
var city: City
var yard: Hurda
var rules: Kural
var dag: Dag
var doruk: Dag
var dogu: Dogu # köprü yolu ve test pisti

func _photo(id: String, height := 1.6, radius := 30.0, gain := 1.0) -> void:
	photo = id
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/photo.gdshader")
	m.set_shader_parameter("photo", load("res://env/%s.jpg" % id))
	m.set_shader_parameter("height", height)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("gain", gain)
	var s := SphereMesh.new()
	s.radius = 60
	s.height = 120
	var i := MeshInstance3D.new()
	i.mesh = s
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)

## Bakım ekranı: gezilen garajın kendisi; dünya, araba sıfır noktasında duracak kadar kaydırılır.
var salon: Salon
var ic: Ic # pişmiş dükkân
func garage(p := Game.stage()) -> World:
	Decor.room(self, p)
	transform = Salon.SPOT.affine_inverse()
	return self

const T := 14.0
## Harf haritası. # sokak, = çevre yolu, a-d apartman, V villa, O kule, C cami, L galeri, I depo, Z halı saha, K saat kulesi, Q stadyum, E hastane, A okul, J rakip galeri, U liman, p otopark, n kır, h tepe, f tarla, s kumsal, P meydan, tTg park.
const TOWN := [
	"hhhhhhhnhhhhhnnnhhhhhhhhhnnnhhhhhhnnnnhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh",
	"hhhhhhhnhhhhhnnnhhhhhhhhhnnnhhhhhhnnnnnnnnnnnnnnnnhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh",
	"hhhhhhhnhhhhhnnnnnnnnnnnnnnhhhhhhhnnn==========nnnhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh",
	"hhhhhhhnhhhhhnnnnnnnnnnnnnnhhhnnnnnn==nnnnnnnn==nnnnnnnnnnnnnVVVVVVVVVVVVVnnnnnhhhhhhhhh",
	"hhhhhhhnnnnnnn=============hhhnnnnn==nffffffnnn==nnnnnnnnnnnV#############Vnnhhhhhhnhhhh",
	"hhnnnnnnnnnnn==nnnnn#nnnnn==nnnnnn==hnffffffnnnn==nfffffffnnV#VVVVVVVVVVV#Vnnhhhhhhnhhhh",
	"hhnnnnnnnnnn==nnnnnV#Vfffff==nnnn==hhnffffffnnnnn=nfffffffnnV#VttgtttgttV#Vnnhhhhhhnhhhh",
	"hhnnnnnnnnn==nnnnnnV#Vfffffn======nhhnffffffnhhnn=nnnnnnnnnnV#VtttttttttV#Vnnnnnnnnnhhhh",
	"hhnnnn======hhhhhnnV#Vfffffnnn#nnnnnnnffffffnhhnn=================================nnhhhh",
	"hhnnn==nnnnnhhhhhnnV#Vnnnnnnnn#nnnnnnnnnnnnnnhhnn=nnbbb#ccccc#ddddd#ababa#ccccc#b==nhhhh",
	"hhnn==nnnnnnhhhhhnnV###########nnnnnnnnnnnnnnnnnn=nnaba#ccacc#dbdbd#bbbbb#ctctc#bb==nnhh",
	"hnn==nnnnnnnnnnnnnnV#tZZZZnVVV#############nnnnnn=##############################ttt==nhh",
	"hn==nnnnnnnnnnnnnnnV#tZZZZnVVV#OOPOO#OOPOO#bbtnnn=nndtd#EEEpp#aaaaa#OOPOO#QQQQQ#cTTc=nhh",
	"hn=VVVVVVnnnnnnnnnnV#tZZZZnCCC#OOPOO#OOPOO#bbtnnn=nntTd#EEEpp#aTTTa#OOPOO#QQQQQ#cTTc=nhh",
	"hn=#######nnnntttTtt#TtttttCCC#ppPpp#ppPpp#bbtnnn=nnddd#ttTtt#aaaaa#ppPpp#QQQQQ#cccc=nhh",
	"hn=VVVVVV#VnnntTcbcT#cbcTtTCCC#############bbtnnn=########################QQQQQ#####=nhh",
	"hn=nttttV#VnnnTb#########cTRRR#OOTOO#OOTOO#bbtnnn=nnVVV#AAAgt#PPPPP#OOPOO#QQQQQ#bbbb=nhh",
	"hn=nttttV#Vnnntc#abaPcda#btRRR#OOTOO#OOTOO#bbHHHn=nnttV#AAAtt#PPKPP#OOPOO#QQQQQ#bTTb=nhh",
	"hn=nVVVVV#VnnnTd#cTaGdTb#cTRRR#ppBpp#aaXaa#bbHHHn=nnVVV#tTttt#PPPPP#TtPtT#QQQQQ#bbbb=nhh",
	"hn=##############################################=##################################=nhh",
	"hn=nVVVVV#VVVVTa#dab#cda#aTddd#LLLpp#ccWcc#IIInnn=nnVVV#dcdcd#abcba#JJJpp#IIIpp#aaaa=nhn",
	"hn=nnnnnV#tttttc#TgF#PTb#ctddd#LLLpp#ggggg#IIInnn=nnttV#dTTTd#bTgTb#JJJpp#IIIpp#aTTa=nhn",
	"hn=nnnnnV#VVVVTb#########bTddd#ppYpp#bbbbb#pppppn=nnVVV#cdcdc#abcba#ppppp#ppppp#aaaa=nhn",
	"hn==nnnnV########aSd#bad#########################=##################################=nhn",
	"hnn==fnnV#VVVVTa#TMc#Dtc#aTaaa#IIIpp#IIIpp#IIInnn=nnVVV#PPtttPtttPP#IIIppIIIppnttttn=nhn",
	"hnnn==nnV#tnnntT#########Ttaaa#IIIpp#IIIpp#IIInn==nnntt#PPtTtTtTtPP#IIIppIIIppntttn==nhn",
	"hnnnn==nV#tnnnPPPP#PPP#PPPPttt#ttttt#ttttt#tttn==nntttt#tttgttttgtt#pppppppppppttn==nnhn",
	"hnnnnn=========###########=========================###############################=nnnnn",
	"ssssssssssssssPPPPPPPPPPPPPsssssssssssssssssssssssssPPPPPPPPPPPPPPPUUUUUUUUUUUUUUUssssss",
]
## Dünyanın sıfır noktasındaki kare.
const ORIGIN := Vector2i(20, 21)
const COLS := 88
const ROWS := 29
const GARAGE := Vector2(20, 18)
const STATION := Vector2(18, 23)
const DEPOT := Vector2(21, 24)
const WASH := Vector2(39, 20)
const PARTS := Vector2(33, 22)
const BANK := Vector2(33, 18)
const MECHANIC := Vector2(18, 24)
const EXPERT := Vector2(39, 18)
const SCRAP := Vector2(46, 18)
const RACE := Vector2(21, 27)
## Binanın sol sütunu; orta sütunu +1.
const GALLERY := Vector2(31, 20)
## Satıcıların yerleri: sütun, satır, yön (0: doğu batı, 1: kuzey güney), yolun yanı, adres.
const PARK := [[18, 16, 0, -1, "Fırın Sokak"], [22, 16, 0, 1, "Çarşı Caddesi"], [24, 17, 1, 1, "Bağ Sokak"], [16, 18, 1, -1, "Dere Sokak"],
	[24, 21, 1, -1, "Okul Caddesi"], [22, 22, 0, 1, "Pazar Yolu"], [16, 21, 1, -1, "Değirmen Sokak"], [24, 24, 1, 1, "Sanayi Sokak"],
	[19, 25, 0, 1, "İskele Sokak"], [20, 21, 1, 1, "Çeşme Meydanı"], [17, 27, 0, 1, "Sahil Yolu"], [18, 19, 0, -1, "Park Karşısı"],
	[5, 14, 0, 1, "Villalar Sokağı"], [12, 23, 0, -1, "Bahçeli Evler"], [9, 17, 1, 1, "Zeytinlik Yolu"], [33, 15, 0, 1, "İş Merkezi"],
	[39, 11, 0, -1, "Kuleler Caddesi"], [30, 13, 1, -1, "Cami Sokağı"], [41, 19, 0, 1, "Yeni Mahalle"], [27, 23, 0, -1, "Galeriler Sitesi"],
	[42, 20, 1, -1, "Depolar Yolu"], [24, 10, 0, -1, "Halı Saha Yanı"],
	[58, 11, 0, 1, "Hastane Caddesi"], [64, 19, 0, -1, "Saat Kulesi Meydanı"], [67, 13, 1, -1, "Plaza Caddesi"], [73, 13, 1, 1, "Stadyum Yolu"],
	[70, 19, 0, -1, "Oto Galericiler"], [79, 21, 1, 1, "Liman Mahallesi"], [58, 15, 0, 1, "Okul Sokağı"], [61, 21, 1, -1, "Çınarlı Sokak"],
	[67, 4, 0, -1, "Tepe Villaları"], [80, 23, 0, 1, "Liman Yolu"], [52, 19, 0, 1, "Bağ Evleri"], [59, 27, 0, 1, "Kordon"],
	[76, 11, 0, -1, "Tribün Sokak"], [70, 15, 0, 1, "Yeni Plazalar"]]
## İlk 22 yer eski mahallededir; Yeni Şehir'deki satıcılar sonradan açılır.
const OLD_SPOTS := 22
## Haritadaki gezilecek yerler: ad, sütun, satır, ne olduğu.
var park: Lunapark
const SIGHTS := {"kule": ["Saat Kulesi", 64, 18.5, "Yeni Şehir'in meydanı"], "stadyum": ["Stadyum", 76, 11.6, "Yeni Şehir Stadı"], "okul": ["Çınar Ortaokulu", 57, 15.6, "Bahçesi yola bakar"], "hastane": ["Devlet Hastanesi", 57, 11.6, "Acil girişi yandadır"],
	"liman": ["Liman", 74, 27.6, "Gemiler buraya yanaşır"], "fener": ["Deniz Feneri", 83, 27.6, "Dalgakıranın ucunda"], "tayfun": ["Tayfun Motors", 69, 19.5, "Yeni Şehir'in galerisi"], "tepe": ["Tepe Villaları", 67, 4.5, "Yukarıdaki sakin sokak"],
	"plaza": ["İş Merkezi", 36, 15.5, "Cam kuleler"], "halisaha": ["Halı Saha", 20, 13.5, "Mahalle maçları burada"], "pist": ["Test Pisti", 91, 19.13, "Giriş ücretli: arabanı burada dene"], "kopru": ["Köprü Yolu", 85.5, 15, "Yapımı sürüyor, yakında açılacak"],
	"sahil": ["Sahil Yolu", 20, 27.5, "Çay bahçesi ve rıhtım"], "kordon": ["Kordon", 59, 27.6, "Yeni Şehir'in deniz kenarı"]}
var posts: Array[Vector3] = []
var _grid: PackedByteArray

static func new_pos(col: float, row: float) -> Vector3:
	return Vector3(col - ORIGIN.x, 0, row - ORIGIN.y) * T

## Galeride araba yerleri: önce camekâna yakın dört yer. [yer, açı]
static func stand(i: int) -> Array:
	return [new_pos(GALLERY.x + 1, GALLERY.y + 0.5) + Vector3(-13.5 + (i % 4) * 9.0, 0, -0.6 + (i / 4) * 7.6), PI / 2 + 0.4]

func town_pos(col: float, row: float) -> Vector3:
	return Vector3(col - ORIGIN.x, 0, row - ORIGIN.y) * T

func _road(col: int, row: int) -> bool:
	return row >= 0 and row < TOWN.size() and col >= 0 and col < TOWN[row].length() and TOWN[row][col] in "#="

func is_road(c: Vector2i) -> bool:
	return _road(c.x, c.y)

func inside(p: Vector3) -> bool:
	if p.x > 899.0 and p.x < 1470.0 and Dogu.val(p) < 4:
		return true
	if Dag.near(p) and Dag.val(p) < 4:
		return true
	return p.x > -(ORIGIN.x + 0.5) * T + 1 and p.x < (COLS - ORIGIN.x - 0.5) * T - 1 and p.z > -(ORIGIN.y + 0.5) * T + 1 and p.z < (ROWS - ORIGIN.y - 0.5) * T - 1

## Izgaradaki değer: 0 asfalt, 1 kaldırım ya da çim, 2 engel, 3 yol kenarı toprağı.
func _val(p: Vector3) -> int:
	if gate and p.z < -38.6 and p.z > (-53.6 if gate.busy else -47.4) and absf(p.x) < 7.0:
		return gate.cell(p - Salon.AT)
	if p.x > 899.0:
		if dogu and dogu.shut(p):
			return 2
		var e := Dogu.val(p)
		if e < 4:
			return e
	if Dag.near(p):
		var e := Dag.val(p)
		if e < 4:
			return e
	const N := TownData.N
	var x := int((p.x / T + ORIGIN.x + 0.5) * N)
	var z := int((p.z / T + ORIGIN.y + 0.5) * N)
	if x < 0 or z < 0 or x >= COLS * N or z >= ROWS * N:
		return 1
	return _grid[z * COLS * N + x]

const KERB := 0.15
const LEVEL := [0.0, 0.15, 0.15, -0.08]

## Zemin yüksekliği; bordür kenarı yumuşak bir rampa gibidir.
func ground(p: Vector3) -> float:
	if Dag.near(p):
		var e := Dag.deck(p)
		if e > Dag.NONE:
			return e
	elif p.x > 899.0:
		var e := Dogu.deck(p)
		if e > Dogu.NONE:
			return e
	elif p.z < -147.4 and (Lunapark.inside(p.x, p.z) or absf(p.x - Lunapark.AT.x) < 6.0 and p.z > -151.0):
		return 0.0
	var h := 0.0
	for d in [Vector3(0.1, 0, 0.1), Vector3(-0.1, 0, 0.1), Vector3(0.1, 0, -0.1), Vector3(-0.1, 0, -0.1)]:
		var v := _val(p + d)
		h += LEVEL[v]
		if v == 3:
			h += _rise(p + d)
	return h / 4 + Bozuk.at(p)

## Tepe eteklerinin yüksekliği (tools/make_arka.gd): 1 metre aralıklı noktaların arası yumuşatılır.
static var _hy: PackedByteArray
static var _hw := 0
func _rise(p: Vector3) -> float:
	if _hw == 0:
		var img: Image = load("res://models/sehir/tepe.png") # Image olarak içe aktarılır, sayıları bozulmaz
		_hw = img.get_width()
		_hy = img.get_data()
	var x := p.x + 287.0
	var z := p.z + 301.0
	var i := int(x)
	var k := int(z) * _hw + i
	if x < 0 or z < 0 or i >= _hw - 1 or k + _hw + 1 >= _hy.size():
		return 0.0
	if _hy[k] + _hy[k + 1] + _hy[k + _hw] + _hy[k + _hw + 1] == 0:
		return 0.0
	x -= i
	z -= int(z)
	return Dag.hill(p.x, p.z) * maxf(0.0, 0.08 + lerpf(lerpf(_hy[k], _hy[k + 1], x), lerpf(_hy[k + _hw], _hy[k + _hw + 1], x), z) / 100.0)

## Ayağın altındaki zemin: asfalt, kaldırım ya da çim (ayak sesi için).
func surface(p: Vector3) -> String:
	if _val(p) == 0:
		return "asfalt"
	if Lunapark.inside(p.x, p.z):
		return "asfalt"
	if Dag.here(p) or p.x > 945.0:
		return "cim"
	var c := int(floorf(p.x / T + ORIGIN.x + 0.5))
	var r := int(floorf(p.z / T + ORIGIN.y + 0.5))
	return "cim" if r >= 0 and r < ROWS and c >= 0 and c < COLS and TOWN[r][c] in "nhfsp" else "yol"

## Araba için yumuşak zemin mi? Kır, tarla, kumsal ve parkların çimi.
func is_soft(p: Vector3) -> bool:
	var v := _val(p)
	if Lunapark.inside(p.x, p.z):
		return false
	if v != 1:
		return v == 3
	var c := int(floorf(p.x / T + ORIGIN.x + 0.5))
	var r := int(floorf(p.z / T + ORIGIN.y + 0.5))
	return r >= 0 and r < ROWS and c >= 0 and c < COLS and TOWN[r][c] in "Ttg"

var _near := {}

## Yakındaki direk ve ağaçlar: 6 metrelik karelere ayrılmış liste.
## Bina duvarı mı? Direk ve ağaçlar sayılmaz.
func wall_at(p: Vector3) -> bool:
	return _val(p) == 2

func posts_at(p: Vector3) -> Array:
	return _near.get(Vector2i(floori(p.x / 6), floori(p.z / 6)), [])

func blocked(p: Vector3, r := 0.0) -> bool:
	if _val(p) == 2:
		return true
	if r > 0:
		for d in [Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]:
			# Yarısına da bakılır: 25 santimlik duvar iki noktanın arasında kaybolmasın.
			if _val(p + d) == 2 or _val(p + d * 0.5) == 2:
				return true
	for l: Vector3 in posts_at(p):
		var dx := l.x - p.x
		var dz := l.y - p.z
		if dx * dx + dz * dz < (l.z + r) * (l.z + r):
			return true
	return false

func _road_near(p: Vector3) -> Vector2i:
	var at := Vector2i(roundi(p.x / T) + ORIGIN.x, roundi(p.z / T) + ORIGIN.y)
	var best := Vector2i(GARAGE.x, GARAGE.y + 1)
	var bd := INF
	# Yakından uzağa halka halka bakılır.
	for ring in 30:
		for a in range(-ring, ring + 1):
			for c in ([Vector2i(a, -ring), Vector2i(a, ring), Vector2i(-ring, a), Vector2i(ring, a)] if ring > 0 else [Vector2i.ZERO]):
				if is_road(at + c):
					var d := road_mid(at + c).distance_squared_to(p)
					if d < bd:
						bd = d
						best = at + c
		if bd < INF:
			break
	return best

const DIRS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]

## Yolun karedeki kolları (DIRS sırası).
func arms(c: Vector2i) -> Array:
	return range(4).filter(func(d): return is_road(c + DIRS[d]))

static var _tan := {}

## Çevre yolunun kavşak olmayan karesi: içinden kıvrılarak geçilir.
func chain(c: Vector2i) -> bool:
	return _road(c.x, c.y) and TOWN[c.y][c.x] == "=" and arms(c).size() == 2

## Yolun hız sınırı (km/s): sokak 50, okul ve hastane önü 30, sahil yolu 70, çevre yolu 90.
static var _slow := {}
func limit(c: Vector2i) -> int:
	if _slow.is_empty():
		for y in ROWS:
			for x in COLS:
				if TOWN[y][x] in "AE":
					for dy in range(-1, 2):
						for dx in range(-1, 2):
							_slow[Vector2i(x + dx, y + dy)] = true
	if not is_road(c):
		return 50
	if TOWN[c.y][c.x] == "#":
		return 30 if _slow.has(c) else (70 if c.y == 27 else 50)
	return 70 if c.y == 27 else 90

func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / T) + ORIGIN.x, roundi(p.z / T) + ORIGIN.y)

## (c) karesinden d yönüne çıkarken yolun doğrultusu.
func tangent(c: Vector2i, d: int) -> Vector3:
	if _tan.is_empty():
		for q in TownData.TANGENTS:
			_tan[Vector3i(q[0], q[1], q[2])] = Vector3(q[3], 0, q[4])
	return _tan.get(Vector3i(c.x, c.y, d), Vector3(DIRS[d].x, 0, DIRS[d].y))

func edge_mid(c: Vector2i, d: int) -> Vector3:
	return town_pos(c.x, c.y) + Vector3(DIRS[d].x, 0, DIRS[d].y) * T / 2

func road_mid(c: Vector2i) -> Vector3:
	if not chain(c):
		return town_pos(c.x, c.y)
	var a := arms(c)
	return (edge_mid(c, a[0]) + edge_mid(c, a[1])) / 2

## Dağ yolunda iki nokta arasındaki virajlar.
func _between(wa: Array, wb: Array) -> Array:
	var out := wb.slice(wa.size()) if wb.size() > wa.size() else wa.slice(wb.size())
	if wa.size() > wb.size():
		out.reverse()
	return out

## Sokaklardan geçen en kısa yol.
func route(a: Vector3, b: Vector3) -> Array:
	# Köprü yolu ve test pisti şehrin karelerinde değildir: önce sokağın ağzına bağlanır.
	var wa := Dogu.way(a) + Dag.way(a)
	var wb := Dogu.way(b) + Dag.way(b)
	if not wa.is_empty() and not wb.is_empty() and wa[0] == wb[0]:
		if wa[0].x < 890: # ikisi de dağ yolunda: aradaki virajlar
			return [a] + _between(wa, wb) + [b]
		return [a, b]
	if not wa.is_empty() or not wb.is_empty():
		wa.reverse()
		return (([a] + wa) if not wa.is_empty() else []) + route(a if wa.is_empty() else wa[-1], b if wb.is_empty() else wb[0]) + ((wb.slice(1) + [b]) if not wb.is_empty() else [])
	var from := _road_near(a)
	var to := _road_near(b)
	var prev := {to: to}
	var todo := [to]
	while not todo.is_empty() and not prev.has(from):
		var c: Vector2i = todo.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if is_road(c + d) and not prev.has(c + d):
				prev[c + d] = c
				todo.append(c + d)
	var out := [a]
	var at := from
	while prev.has(at) and at != to:
		out.append(road_mid(at))
		at = prev[at]
	return out + [road_mid(to), b]

## Güneş, pişen ışıkla aynı yerden gelir (tools/make_town.py SUN); gök fotoğrafı da ona göre döner.
## Zayıf telefon: renk tonu tam ekran ikinci bir geçiş yerine çizerken uygulanır. Sayılar sinema tonuna
## (AgX + doygunluk 1.22 + kontrast 1.06) kare kare eşlendi: gündüzden geceye beş nokta.
static var lite := false
const LITE_LIGHT := [1.18, 1.94, 2.23, 2.41, 2.47]
const LITE_VIVID := [0.93, 1.12, 1.14, 1.12, 1.08]
static func _along(l: Array, k: float) -> float:
	var i := mini(int(k * 4), 3)
	return lerpf(l[i], l[i + 1], clampf(k * 4 - i, 0, 1))

static func _haze(env: Environment, sun: DirectionalLight3D) -> void:
	var c := env.fog_light_color.srgb_to_linear() * env.fog_light_energy
	RenderingServer.global_shader_parameter_set("sis_renk", Vector4(c.r, c.g, c.b, env.fog_density if env.fog_enabled else 0.0))
	c = sun.light_color.srgb_to_linear() * sun.light_energy
	RenderingServer.global_shader_parameter_set("gunes", Vector4(c.r, c.g, c.b, 0))
	c *= PI * env.fog_sun_scatter
	RenderingServer.global_shader_parameter_set("sis_gunes", Vector4(c.r, c.g, c.b, 1.0 / maxf(env.fog_depth_end, 1.0)))

static func daylight(env: Environment, sun: DirectionalLight3D, night := 0.0, street := true) -> void:
	RenderingServer.global_shader_parameter_set("night", night)
	RenderingServer.global_shader_parameter_set("lamba", night if street else 0.0)
	RenderingServer.global_shader_parameter_set("car_env_gain", lerpf(1.0, 0.16 if street else 0.3, night))
	sun.basis = Basis.looking_at(Vector3(0.52, -0.72, -0.46))
	sun.light_energy = lerpf(2.6, 0.16, smoothstep(0.0, 1.0, night))
	# Akşamüstü güneş kızarır, gece ay ışığı mavidir.
	sun.light_color = Color("ffe9c8").lerp(Color("ff9a55"), sin(night * PI)).lerp(Color("b4bfdc"), smoothstep(0.6, 1.0, night))
	env.sky_rotation = Vector3(0, 2.894, 0)
	env.background_energy_multiplier = lerpf(1.5, 0.17, sqrt(night))
	env.ambient_light_energy = lerpf(1.8, 1.15, smoothstep(0.0, 0.5, night))
	# Gölgeye yalnız gök değil, güneş vuran duvar ve yol da ışık verir: gölgedeki araba lacivert görünmez.
	env.ambient_light_color = Color(0.72, 0.71, 0.69).lerp(Color(0.10, 0.10, 0.12), sqrt(night))
	env.ambient_light_sky_contribution = 0.45
	# Canlı renk: sinema tonu, az doygunluk ve kontrast. Parlamayı main.quality() telefona göre açar.
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	# Gündüz sayıları on gerçek sokak fotoğrafının parlaklık dağılımına göre seçildi: gölgede kalan simsiyah olmaz.
	env.tonemap_exposure = lerpf(2.05, 2.9, sqrt(night))
	env.tonemap_agx_contrast = lerpf(1.13, 1.25, smoothstep(0.0, 0.4, night))
	env.adjustment_enabled = true
	# Gündüz renkler fotoğraftaki gibi ölçülüdür; gece ışıklar canlı kalır.
	env.adjustment_saturation = lerpf(1.22, 1.08, night)
	env.adjustment_contrast = lerpf(1.02, 1.06, night)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 35
	env.fog_depth_end = 800
	env.fog_depth_curve = 1.0
	env.fog_density = 0.62
	env.fog_sky_affect = 0.0
	# Hiç sıfır olmaz: sıfırda motor bütün malzemelerin başka programına geçer, gece olurken ve hava kapanırken oyun takılırdı.
	env.fog_sun_scatter = lerpf(0.25, 0.0015, night)
	env.fog_light_color = Color("a9c3de").lerp(Color("120e0c"), sqrt(night))
	Hava.paint(env, sun, street)
	_haze(env, sun)
	RenderingServer.global_shader_parameter_set("canli", _along(LITE_VIVID, night) if lite else 1.0)
	Human.rain = street and maxf(Hava.raining(), Hava.snowing() * 0.7) > 0.12
	if lite:
		env.adjustment_enabled = false
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_white = 20.0
		env.tonemap_exposure = _along(LITE_LIGHT, night)
		# Gündüz: hızlı ton gölgeyi ezer; güneş kısılıp genel aydınlık açılır ki gölgedeki adam simsiyah kalmasın.
		var gun := 1.0 - smoothstep(0.0, 0.5, night)
		env.tonemap_exposure *= 1.0 + 0.42 * gun
		sun.light_energy *= 1.0 - 0.3 * gun
		env.ambient_light_energy *= 1.0 + 0.45 * gun
		env.background_energy_multiplier *= 1.0 - 0.16 * gun

## Bu uzaklıktan sonra binaların sade hâli çizilir (m).
const DETAIL := 135.0

## Zayıf telefonda ayrıntı daha yakında biter.
var blocks_far := []
var leaves := [] # ağaç yapraklarının malzemeleri; orta ve zayıf telefonda ucuz boyanır
## Uzaklık karonun ortasından ölçülür: ne kadar kısılırsa kısılsın, dibinde durulan bina ayrıntılı kalır.
static func near_end(m: MeshInstance3D, k: float) -> float:
	var b := m.custom_aabb if m.custom_aabb.has_volume() else m.get_aabb()
	return maxf(DETAIL * k, maxf(m.get_meta("wide", 0.0), Vector2(b.size.x, b.size.z).length() / 2) + 16.0)

## Üç kademe: ayrıntılı karo, orta hâli, birleşik kaba küme. Kümenin ortası karonunkinden "slack" kadar kayar;
## kaba küme ancak bütün karoları orta kademeye geçince başlar, orta kademe de o kesin başlayınca biter.
static func set_range(m: MeshInstance3D, step: int, k: float) -> void:
	var off: float = m.get_meta("slack", 0.0)
	match step:
		0:
			m.visibility_range_end = near_end(m, k)
		1:
			var b := m.custom_aabb
			m.visibility_range_begin = maxf(DETAIL * k, Vector2(b.size.x, b.size.z).length() / 2 + 16.0)
			m.visibility_range_end = near_end(m, k) + off * 2 + 4
		2:
			m.visibility_range_begin = maxf(DETAIL * k, m.get_meta("wide") + 16.0) + off + 2 if m.has_meta("wide") and m.get_meta("wide") > 0 else 0.0
			m.visibility_range_end = 560.0 # daha uzağı ufuk çizgisinde seçilmez

func detail(k: float) -> void:
	for q in leaves:
		q.shader = load("res://scripts/yaprak_hafif.gdshader" if k < 0.8 else "res://scripts/yaprak.gdshader")
	for q in blocks_far:
		set_range(q[0], q[1], k)
	# Ağacın ayrıntılı hâli zayıf telefonda daha erken sadeleşir; ikisi hep aynı uzaklıkta yer değiştirir.
	var near := clampf(k + 0.2, 0.5, 1.0)
	for q in trees_near:
		q[0].visibility_range_end = q[1] * near
	# Klima, bank, kutu gibi küçük eşya zayıf telefonda biraz daha yakında belirir.
	for q in props:
		q[0].visibility_range_end = q[1] * clampf(k + 0.35, 0.6, 1.0)
	for q in twins: # uzak hâl, yakınının bittiği yerde başlar
		q[0].visibility_range_begin = q[1] * clampf(k + 0.35, 0.6, 1.0)
	for q in trees_mid:
		q[0].visibility_range_begin = q[1] * near
	for t in trees_far:
		t.visibility_range_end = 0.0 if k >= 1.0 else 520.0 * k
var trees_near := []
var trees_mid := []
var props := []
var twins := []
var trees_far := []
const SKIN := "res://models/sehir/"

func _skin(shader: String, tex := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/%s.gdshader" % shader)
	m.set_shader_parameter("sky", load("res://env/gok.hdr"))
	for k in tex:
		m.set_shader_parameter(k, load(SKIN + tex[k]) if tex[k] is String else tex[k])
	return m

## Kar izleri için karo başına: doğu-batı yolu, kuzey-güney yolu, tuzlanan yol.
func _ways() -> ImageTexture:
	var img := Image.create(COLS, ROWS, false, Image.FORMAT_RGB8)
	for y in ROWS:
		for x in COLS:
			var c := Vector2i(x, y)
			if is_road(c):
				img.set_pixel(x, y, Color(float(is_road(c + Vector2i.RIGHT) or is_road(c + Vector2i.LEFT)), float(is_road(c + Vector2i.UP) or is_road(c + Vector2i.DOWN)), float(Hava.salted(self, town_pos(x, y)))))
	return ImageTexture.create_from_image(img)

## Yerin haritası: yol, kaldırım, duvar, kır.
func read_grid() -> void:
	var img := Image.new()
	img.load_png_from_buffer(Marshalls.base64_to_raw(TownData.GRID))
	img.convert(Image.FORMAT_L8)
	_grid = img.get_data()

## Mahalle: binalar ve yollar tools/make_town.py ile hazırlanır, ışıkları önceden pişmiştir.
func town() -> World:
	read_grid()
	for p in TownData.POSTS:
		if Lunapark.inside(p[0], p[1], 1.5) or Venue.clears(p[0], p[1]) or Dogu.clears(p[0], p[1]) or Dag.clears(p[0], p[1]) or absf(p[0] + 6.0) < 0.5 and absf(p[1] + 38.05) < 0.1: # garajın önündeki eski lastikler kalktı
			continue
		_post(Vector3(p[0], p[1], p[2]))
	# Kepenklerin iki yanı: ince duvarın ucu, çapraz çıkan arabanın köşeleri arasından gövdeye girmesin.
	for x in Salon.LANES:
		for s in [-1.0, 1.0]:
			_post(Vector3(Salon.AT.x + x + s * (Salon.HALF + 0.3), Salon.AT.z + Salon.FRONT + 0.1, 0.2))
	for p in MotorData.AT:
		_post(Vector3(p[1], p[2], 0.5))
	var top := {"col": "yuzey.jpg", "nor": "yuzey_n.jpg", "glow": "isik.jpg", "shade": "golge.jpg", "leke": "leke.jpg", "yollar": _ways()}
	var skins := {"yuzey": _skin("sehir", top), "zemin": _skin("sehir", top), "pencere": _skin("resim", {"tex": "pencere.png", "home": 1.0}), "tabela": _skin("resim", {"tex": "tabela.jpg", "lit": 0.12, "lit_night": 0.75}), "levha": _skin("resim", {"tex": "levha.jpg", "lit": 0.1, "lit_night": 0.7}), "kule": _skin("kule"),
		"raf": _skin("resim", {"tex": "dukkan.jpg", "inside": 0.62}), "vitrin": _skin("cam"), "demir": _skin("demir"), "boya": _skin("boya", top), "isik": Car.mat(Color("d8c49a"), 1.0), "afis": _skin("afis", {"tex": "afis.png"}),
		"cami": _skin("resim", {"tex": "../cami/dis.jpg", "lit_night": 0.1}), "camicam": _skin("resim", {"tex": "../cami/dis.jpg", "lit": 0.05, "lit_night": 0.75}),
		"kilise": _skin("resim", {"tex": "../kilise/dis.jpg", "lit_night": 0.1}), "kilisecam": _skin("resim", {"tex": "../kilise/dis.jpg", "lit": 0.05, "lit_night": 0.75})}
	skins.zemin.set_shader_parameter("ground", true)
	skins.isik.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Önce yakındakiler, sonra yer, en son ufuk çizilir: arkada kalan nokta boşuna boyanmaz, görüntü aynıdır.
	skins.zemin.render_priority = 1
	var rear := {}
	var all: Node3D = load(SKIN + "mahalle.glb").instantiate()
	add_child(all)
	Ic.street(self)
	var pumps := _apron(6)
	pumps.position = Vector3(-28, 0, 26.2)
	add_child(pumps)
	for q in [[158.8, 4.4, 1.1], [156.4, 3.5, 0.45], [161.1, 3.5, 0.45], [185.6, 4.7, 0.4], [150.4, 4.7, 0.4]]: # galerideki koltuklar, saksılar
		_post(Vector3(q[0], q[1], q[2]))
	for m: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# p_3_2: ayrıntılı parça, p_M3_2: orta uzaklıktaki sade eşi, p_L3_2: uzaktaki birleşik hâli, p_z3_2: zemin (hep çizilir).
		var part := String(m.name).get_slice("_", 1)
		if part.is_valid_int():
			blocks_far.append([m, 0])
		elif part.begins_with("M"):
			blocks_far.append([m, 1])
		elif part.begins_with("L"):
			blocks_far.append([m, 2])
		elif part.begins_with("z"):
			m.visibility_range_end = 720.0
		for i in m.mesh.get_surface_count():
			var id := m.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			if part in ["uzak", "tepe"]:
				if not rear.has(id):
					rear[id] = skins[id].duplicate()
					rear[id].render_priority = 2
				m.set_surface_override_material(i, rear[id])
			else:
				m.set_surface_override_material(i, skins[id])
	for q in blocks_far:
		set_range(q[0], q[1], 1.0)
	# Arka avlulardaki binaların arka yüzleri (tools/make_arka.gd)
	var backs := MeshInstance3D.new()
	backs.name = "arka_yuzler"
	backs.mesh = load(SKIN + "arka.res")
	for i in backs.mesh.get_surface_count():
		backs.set_surface_override_material(i, skins[backs.mesh.surface_get_name(i)])
	backs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	backs.visibility_range_end = 330.0
	add_child(backs)
	# Canlı gölge: arabalar ve insanlar binanın gölgesine girince kararsın diye kaba kutular.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in TownData.BLOCKS:
		var box := BoxMesh.new()
		box.size = Vector3(b[2] - b[0] - 0.3, b[5] - b[4] - 0.3, b[3] - b[1] - 0.3)
		st.append_from(box, 0, Transform3D(Basis(), Vector3(b[0] + b[2], b[4] + b[5], b[1] + b[3]) / 2))
	var sh := MeshInstance3D.new()
	sh.mesh = st.commit()
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(sh)
	_hide_behind()
	loose = Esya.new().setup(self)
	add_child(loose)
	_props()
	_yard()
	# Ova; doğuda pistin kendi çimi vardır, orası boş bırakılır.
	var plain := _skin("dag", {"col": "dag.jpg", "nor": "dag_n.jpg", "arazi": 1.0})
	for q in [Rect2(-1121, -895, 2066, 1000), Rect2(945, -895, 530, 785), Rect2(1475, -895, 304, 1000)]:
		var k := SurfaceTool.new()
		k.begin(Mesh.PRIMITIVE_TRIANGLES)
		k.set_color(Color(0.6, 0.6, 0.62, 1.0))
		k.set_normal(Vector3.UP)
		for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			k.add_vertex(Vector3(q.position.x + q.size.x * c.x, -0.15, q.position.y + q.size.y * c.y))
		var far := MeshInstance3D.new()
		far.mesh = k.commit()
		far.material_override = plain
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(far)
	var kopru: Node3D = all.get_node_or_null("p_kopru_0")
	if kopru: # köprü biraz alçalır, güneye kayar: yolu şehre bağlanır
		kopru.position += Vector3(0, -10.75, 60)
	dogu = Dogu.new().setup(self)
	add_child(dogu)
	dogu.build()
	dag = Dag.new().setup(self)
	add_child(dag)
	dag.build()
	doruk = Dag.new().setup(self, true)
	add_child(doruk)
	doruk.build()
	add_child(Bozuk.new().setup(self))
	var sea := MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	sea.mesh.size = Vector2(3600, 900)
	sea.position = Vector3(329, -1.5, 555)
	sea.material_override = _skin("deniz", {"dalga": "dalga.png"})
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	var boats := Node3D.new() # hepsi tek çizim
	add_child(boats)
	for i in 22:
		_boat(boats, Vector3(-240 + i * 97 % 1140, -1.4, 134 + i * 17 % 60), i)
	Venue._pack(boats)
	_birds()
	_clock_hands()
	city = City.new().setup(self)
	add_child(city)
	rules = Kural.new().setup(self)
	add_child(rules)
	add_child(Yon.new().setup(self))
	_murals()
	front()
	Cami.street(self)
	Kilise.street(self)
	Venue.street(self)
	yard = Hurda.new()
	add_child(yard)
	yard.setup(self)
	park = Lunapark.new()
	add_child(park)
	park.setup(self)
	return self

## Binaların arkasında kalan hiçbir şey çizilmez: görüntü aynı kalır, telefon rahatlar.
## Kutular binadan biraz küçüktür; vitrinin ya da köşenin ardındaki yanlışlıkla kaybolmasın.
func _hide_behind() -> void:
	var v := PackedVector3Array()
	var n := PackedInt32Array()
	for b in TownData.BLOCKS:
		var a := Vector3(b[0] + IN, b[4], b[1] + IN)
		var z := Vector3(b[2] - IN, b[5] - 0.4, b[3] - IN)
		if z.x - a.x < 1.5 or z.z - a.z < 1.5 or z.y - a.y < 2.5 or (b[0] > -7.5 and b[2] < 7.5 and b[1] > -48.0 and b[3] < -38.0): # garajın içi kepenkten görünür
			continue
		var o := v.size()
		for i in 8:
			v.append(Vector3(z.x if i & 1 else a.x, z.y if i & 2 else a.y, z.z if i & 4 else a.z))
		for i in [0, 2, 1, 1, 2, 3, 4, 5, 6, 5, 7, 6, 0, 4, 2, 4, 6, 2, 1, 3, 5, 5, 3, 7, 2, 6, 3, 3, 6, 7]:
			n.append(o + i)
	var q := OccluderInstance3D.new()
	q.occluder = ArrayOccluder3D.new()
	q.occluder.set_arrays(v, n)
	add_child(q)

const IN := 1.6

## Saat kulesinin akrep ve yelkovanı oyunun saatini gösterir.
var hands := []
func _clock_hands() -> void:
	for q in TownData.CLOCK:
		for k in 2:
			var h := Node3D.new()
			add_child(h)
			h.position = Vector3(q[0], q[1], q[2]) + Vector3(q[3], q[4], q[5]) * (0.02 + k * 0.02)
			h.basis = Basis(Vector3.UP, atan2(q[3], q[5]))
			var b := Car.box(h, Vector3([0.13, 0.08][k], [0.7, 1.05][k], 0.02), Vector3(0, [0.27, 0.42][k], 0), Car.mat(Color("15181a"), 0.6))
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b.visibility_range_end = 160
			hands.append([h, h.basis, k])

func set_clock(mins: float) -> void:
	for q in hands:
		q[0].basis = q[1] * Basis(Vector3.BACK, -TAU * (mins / 720.0 if q[2] == 0 else mins / 60.0))

## Garajın dış yüzü: tabela ve cephe büyütme basamağına göre değişir.
var face: Node3D
var gate: Salon # sokaktaki salon: kepenkleri yaklaşınca açılır
func front() -> void:
	if gate == null or gate.stage != Game.stage():
		if gate:
			gate.queue_free()
		gate = Salon.new().setup(Game.stage(), true)
		gate.position = Salon.AT
		add_child(gate)
		var rear := find_child("garaj_arka", true, false)
		if rear:
			rear.add_to_group("garaj_arkasi")
	var key := [Game.stage(), Game.place_name(), Game.shut(), Game.s.sign.duplicate()]
	if face and face.get_meta("p") == key:
		return
	if face:
		face.queue_free()
	face = Node3D.new()
	face.set_meta("p", key)
	add_child(face)
	face.position = town_pos(GARAGE.x, GARAGE.y) + Vector3(0, 0, 3.2)
	Decor.front(self, face, Game.stage())
	Venue._pack(face)
	face.add_child(_apron(Game.stage()))

## Duvar resimleri: penceresiz yan duvarlarda. [ortası, baktığı yön, en, boy, resim]
const MURALS := [[Vector3(-7.1, 2.6, 38.2), Vector3(1, 0, 0), 3.9, 3.9, "duvar2.png"], [Vector3(150, 3.35, 53.5), Vector3(-1, 0, 0), 4.2, 5.78, "duvar.png"], [Vector3(234, 3.1, 53.5), Vector3(-1, 0, 0), 5.0, 5.0, "duvar2.png"],
	[Vector3(318, 3.1, -1), Vector3(-1, 0, 0), 5.0, 5.0, "duvar2.png"], [Vector3(668, 3.35, 54), Vector3(-1, 0, 0), 4.2, 5.78, "duvar.png"], [Vector3(752, 3.1, -1), Vector3(-1, 0, 0), 5.0, 5.0, "duvar2.png"]]
func _murals() -> void:
	for q in MURALS:
		var x: Vector3 = Vector3.UP.cross(q[1]) * q[2] / 2.0
		var y: Vector3 = Vector3.UP * q[3] / 2.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [[-1, -1], [-1, 1], [1, 1], [-1, -1], [1, 1], [1, -1]]:
			st.set_normal(q[1])
			st.set_uv(Vector2(0.5 + v[0] * 0.5, 0.5 - v[1] * 0.5))
			st.set_uv2(Vector2(0.96, 0))
			st.set_color(Color(0.45, 0.45, 0.46, 1.0))
			st.add_vertex(x * v[0] + y * v[1])
		var m := MeshInstance3D.new()
		m.name = "duvar_resmi"
		m.mesh = st.commit()
		m.material_override = _skin("afis", {"tex": q[4]})
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 140.0
		m.position = q[0] + q[1] * 0.03
		add_child(m)

## Ağaçlar ve sokak eşyaları: 56 metrelik bölgelere ayrılır, uzaktaki küçükler çizilmez.
func _props() -> void:
	var leaf := _skin("yaprak", {"tex": "yaprak.png", "shade": "golge.jpg"})
	var needle := _skin("yaprak", {"tex": "igne.png", "shade": "golge.jpg"})
	leaves = [leaf, needle]
	var bark := Car.mat(Color("b3a896"), 1.0)
	bark.albedo_texture = load(SKIN + "kabuk.jpg")
	bark.vertex_color_use_as_albedo = true
	bark.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	bark.distance_fade_min_distance = 2.4
	bark.distance_fade_max_distance = 4.2
	# Direk, çöp kutusu gibi ufaklar ve ağaç gölgeleri daha geniş bölgelerde: az üçgen, az çizim.
	var groups := {}
	var shades := {}
	for kind in TownData.PLACES:
		if kind == "fiskiye":
			var f: Array = TownData.PLACES[kind][0]
			_fountain(Vector3(f[0], f[1], f[2]))
			continue
		var i := 0
		for p in TownData.PLACES[kind]:
			i += 1
			if Lunapark.inside(p[0], p[2], 3.0) or Venue.clears(p[0], p[2]) or Dogu.clears(p[0], p[2]) or Dag.clears(p[0], p[2]) or kind == "lastik" and absf(p[0]) < 7 and p[2] < -36 and p[2] > -39:
				continue
			var id: String = kind + ("2" if kind == "agac" and i % 3 == 0 else "")
			var size := 56.0 if id in TREES else _tile(id)
			var at := Transform3D(Basis(Vector3.UP, p[3]).scaled(Vector3.ONE * p[4]), Vector3(p[0], p[1] * Dag.hill(p[0], p[2]) if p[0] < 903.0 or p[1] < 0.0 else p[1] * Dogu.hill(p[0], p[2]), p[2]))
			groups.get_or_add([id, floori(p[0] / size), floori(p[2] / size)], []).append(at)
			if id in TREES:
				# Ağacın gölgesini hafif hâli düşürür: yerde fark edilmez, yükü beşte bire iner.
				shades.get_or_add([TREES[id][0], floori(p[0] / 112), floori(p[2] / 112)], []).append(at)
	# Kaldırıma park etmiş motosikletler: yan sehpada hafif yatık durur.
	for p in MotorData.AT:
		var at := Transform3D(Basis(Vector3.UP, p[3]) * Basis(Vector3.BACK, 0.09), Vector3(p[1], KERB, p[2]))
		groups.get_or_add([p[0], floori(p[1] / _tile(p[0])), floori(p[2] / _tile(p[0]))], []).append(at)
	for p in DoguData.TREES:
		var at := Transform3D(Basis(Vector3.UP, p[2]).scaled(Vector3.ONE * p[3]), Vector3(p[0], -0.1, p[1]))
		groups.get_or_add([p[4], floori(p[0] / 56.0), floori(p[1] / 56.0)], []).append(at)
		shades.get_or_add([TREES[p[4]][0], floori(p[0] / 112), floori(p[1] / 112)], []).append(at)
	for p in DagData.TREES + DorukData.TREES:
		var at := Transform3D(Basis(Vector3.UP, p[3]).scaled(Vector3(p[4], p[4] * (0.9 + fmod(p[3], 0.35)), p[4])), Vector3(p[0], p[1], p[2]))
		groups.get_or_add(["ladin", floori(p[0] / 56.0), floori(p[2] / 56.0)], []).append(at)
	var meshes := {}
	var far := {}
	for k in groups:
		var tree: bool = k[0] in TREES
		if tree:
			_crowd(_model(k[0], meshes, needle if k[0].get_slice("_", 0) in NEEDLES else leaf, bark), groups[k], 0, TREES[k[0]][1], false, _cell(k[1], k[2], 56))
			trees_near.append([get_child(-1), TREES[k[0]][1]])
			far.get_or_add([TREES[k[0]][0], k[1], k[2], TREES[k[0]][1]], []).append_array(groups[k])
		else:
			_crowd(_model(k[0], meshes, needle if k[0].get_slice("_", 0) in NEEDLES else leaf, bark), groups[k], 0, {"lamba": 125, "cali": 90, "klima": 70, "masa": 62, "bank": 70, "motor": 34, "skuter": 34, "skuter2": 34}.get(k[0], 78), not k[0] in ["klima", "cali"], _cell(k[1], k[2], _tile(k[0])))
			props.append([get_child(-1), get_child(-1).visibility_range_end])
			if k[0] in Esya.KINDS:
				_loosen(k[0], groups[k], get_child(-1))
			if k[0] in ["motor", "skuter", "skuter2"]:
				var from: float = props[-1][1]
				_crowd(_model(k[0] + "_u", meshes, leaf, bark), groups[k], from, 110, false, get_child(-1).position)
				props.append([get_child(-1), 110.0])
				twins.append([get_child(-1), from])
	for k in shades:
		_crowd(_model(k[0], meshes, needle if k[0].get_slice("_", 0) in NEEDLES else leaf, bark), shades[k], 0, 90, true, _cell(k[1], k[2], 112), true)
	# Uzak ağaçlar: 200 metreye kadar bölge bölge, sonrası dokuz bölgelik kümeler hâlinde çizilir.
	# Küme 200 - 79 metrede başlar (bölge ile küme ortasının en çok farkı): arada boşluk kalmaz, üst üste binen yer aynı görünür.
	var wide := {}
	for k in far:
		_crowd(_model(k[0], meshes, needle if k[0].get_slice("_", 0) in NEEDLES else leaf, bark), far[k], k[3], 200, false, _cell(k[1], k[2], 56))
		trees_mid.append([get_child(-1), k[3]])
		wide.get_or_add([k[0], floori(k[1] / 3.0), floori(k[2] / 3.0)], []).append_array(far[k])
	for k in wide:
		_crowd(_thin(k[0], _model(k[0], meshes, needle if k[0].get_slice("_", 0) in NEEDLES else leaf, bark), meshes), wide[k], 120, 0, false, _cell(k[1], k[2], 168))
		trees_far.append(get_child(-1))

var loose: Esya # çarpınca devrilen eşyalar
func _loosen(kind: String, at: Array, n: MultiMeshInstance3D) -> void:
	for i in at.size():
		loose.add(kind, at[i], n.multimesh, i, at[i].translated(-n.position))

## Garajın önü: varil, lastik, koli, sandalye, duba ve top. Hepsi itilir, tekmelenir, arabayla devrilir.
const YARD := 0.024 # beton sahanın yüksekliği
var _bits := {}
## Yürüyenin ve arabanın takıldığı engel: x, z, yarıçap.
func _post(p: Vector3) -> void:
	posts.append(p)
	var seen := {}
	for dx: float in [-1.5, 0.0, 1.5]:
		for dz: float in [-1.5, 0.0, 1.5]:
			seen[Vector2i(floori((p.x + dx * (1 + p.z)) / 6), floori((p.y + dz * (1 + p.z)) / 6))] = true
	for k in seen:
		_near.get_or_add(k, []).append(p)

func _bit(id: String) -> Mesh:
	if _bits.is_empty():
		var things: Node3D = load("res://models/garaj/parca.glb").instantiate()
		var goods := StandardMaterial3D.new()
		goods.albedo_texture = load("res://models/garaj/esya.jpg")
		goods.roughness = 0.85
		for m: MeshInstance3D in things.find_children("*", "MeshInstance3D", true, false):
			var k: Mesh = m.mesh.duplicate()
			if m.name == "old_tyre": # tarama ayakta duruyor; yere yatırılır
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				var b := k.get_aabb()
				var lay := Basis(Vector3.RIGHT, PI / 2) if b.size.z < b.size.x else Basis(Vector3.BACK, PI / 2)
				st.append_from(k, 0, Transform3D(lay, -(lay * b.get_center()) + Vector3(0, minf(b.size.x, b.size.z) / 2, 0)))
				k = st.commit()
			k.surface_set_material(0, goods)
			_bits[String(m.name)] = k
		things.free()
	return _bits[id]

func _yard() -> void:
	var at := func(x: float, z: float, y := 0.0, turn := 0.0): return Transform3D(Basis(Vector3.UP, turn), Vector3(x, YARD + y, z))
	for q in [["koli", _bit("cardboard_box_01"), [at.call(-6.62, -37.55), at.call(-6.12, -37.5, 0.0, 0.4), at.call(-6.5, -37.52, 0.34, 0.2)]],
		["varil", _bit("Barrel_01"), [at.call(-1.7, -38.2, 0.0, 0.6)]], ["varil", _bit("barrel_03"), [at.call(-6.55, -38.2, 0.0, 2.0)]],
		["lastik", _bit("old_tyre"), [at.call(-1.2, -38.15), at.call(-1.22, -38.13, 0.19, 1.0), at.call(-1.18, -38.16, 0.38, 2.2)]],
		["sandalye", _bit("plastic_monobloc_chair_01"), [at.call(3.6, -38.05, 0.0, 0.25)]],
		["tabure", _bit("wooden_stool_01"), [at.call(4.2, -37.6, 0.0, 0.5)]],
		["duba", _cone(), [at.call(-6.8, -34.2), at.call(6.8, -34.2)]],
		["top", _ball(), [at.call(5.9, -35.4)]]]:
		_crowd(q[1], q[2], 0, 60, true, Vector3(0, 0, -37))
		if q[0] in ["varil", "lastik"]:
			_post(Vector3(q[2][0].origin.x, q[2][0].origin.z, 0.3))
		_loosen(q[0], q[2], get_child(-1))

## Garajın önündeki beton saha ve cephenin eskilikleri (tools/make_cephe.py).
func _apron(p: int) -> Node3D:
	var v: int = [0, 0, 1, 2, 2, 2, 3, 4][p] # 6: benzinlik sahası, 7: hurdalık avlusu (tools/make_istasyon.py)
	var n: Node3D = load("res://models/garaj/cephe_%d.glb" % v).instantiate()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 220.0 if m.name == "saha" else (50.0 if m.name == "esya" else 90.0) # raftaki kutu elli metreden seçilmez
		if m.name == "tahta":
			m.visible = Game.s.sign.zemin == "stok"
		for i in m.mesh.get_surface_count():
			var id := m.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			var s := _skin("cephe", {"glow": "isik.jpg", "shade": "golge.jpg"})
			s.set_shader_parameter("isik", load("res://models/garaj/cephe_%d.png" % v))
			s.set_shader_parameter("esya", id == "esya")
			if id == "esya":
				s.set_shader_parameter("tex", load("res://models/garaj/esya.jpg"))
			elif id != "duz":
				s.set_shader_parameter("tex", load("res://models/garaj/kap_%s.jpg" % id))
			m.set_surface_override_material(i, s)
	return n

func _cone() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[0.17, 0.115, 0.03, 0.24, "d8431a"], [0.115, 0.075, 0.24, 0.40, "ece9e2"], [0.075, 0.03, 0.40, 0.66, "d8431a"]]:
		var c := CylinderMesh.new()
		c.bottom_radius = q[0]
		c.top_radius = q[1]
		c.height = q[3] - q[2]
		c.radial_segments = 20
		c.rings = 1
		_tint(st, c, Color(q[4]), Vector3(0, (q[2] + q[3]) / 2, 0))
	_tint(st, _bx(Vector3(0.4, 0.035, 0.4)), Color("23211f"), Vector3(0, 0.018, 0))
	var m := Car.mat(Color.WHITE, 0.65)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	var out := st.commit()
	out.surface_set_material(0, m)
	return out

func _tint(st: SurfaceTool, p: PrimitiveMesh, c: Color, pos: Vector3) -> void:
	var a := p.get_mesh_arrays()
	var k := PackedColorArray()
	k.resize(a[Mesh.ARRAY_VERTEX].size())
	k.fill(c)
	a[Mesh.ARRAY_COLOR] = k
	var one := ArrayMesh.new()
	one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	st.append_from(one, 0, Transform3D(Basis(), pos))

## Futbol topu: on iki kara beşgen.
func _ball() -> Mesh:
	var s := SphereMesh.new()
	s.radius = 0.11
	s.height = 0.22
	s.radial_segments = 24
	s.rings = 12
	var a := s.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i].y += 0.11
	a[Mesh.ARRAY_VERTEX] = v
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;
varying vec3 q;
void vertex() { q = NORMAL; }
void fragment() {
	vec3 n = normalize(q);
	const float g = 1.618034;
	float a = 0.0; float b = 0.0;
	vec3 s = abs(n);
	float d[3] = {(s.y + s.z * g) / 1.902, (s.x + s.y * g) / 1.902, (s.z + s.x * g) / 1.902};
	for (int i = 0; i < 3; i++) { if (d[i] > a) { b = a; a = d[i]; } else if (d[i] > b) { b = d[i]; } }
	float seam = smoothstep(0.004, 0.02, a - b);
	ALBEDO = mix(mix(vec3(0.42), vec3(0.8, 0.79, 0.76), seam), vec3(0.03), smoothstep(0.925, 0.932, a));
	ROUGHNESS = 0.45;
}"
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.surface_set_material(0, m)
	return out

## Ağaç -> uzaktan görünen hafif hâli ve ona geçilen uzaklık.
const NEEDLES := ["cam", "selvi", "ladin"]
const TREES := {"ladin": ["ladin_u", 70.0], "agac": ["agac_u", 75.0], "agac2": ["agac_u", 75.0], "cam": ["cam_u", 75.0], "selvi": ["selvi_u", 60.0]}

func _model(id: String, meshes: Dictionary, leaf: Material, bark: Material) -> Mesh:
	if id == "lastik" and not meshes.has(id):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in [Vector3(-0.36, 0, 0), Vector3(-0.34, 0.19, 0.02), Vector3(-0.37, 0.38, -0.01), Vector3(0.36, 0, 0.03), Vector3(0.35, 0.19, 0)]:
			st.append_from(_bit("old_tyre"), 0, Transform3D(Basis(Vector3.UP, q.x * 9 + q.y * 7), q))
		var pile := st.commit()
		pile.surface_set_material(0, _bit("old_tyre").surface_get_material(0))
		meshes[id] = pile
	if id in ["skuter2", "motor_u", "skuter_u", "skuter2_u"] and not meshes.has(id):
		# Uzak hâl yakınınkinin boyasını, kırmızı scooter yeşilin kalıbını kullanır.
		var kind := id.trim_suffix("_u")
		var node: Node = load(SKIN + id.replace("2", "") + ".glb").instantiate()
		var k: Mesh = node.find_children("*", "MeshInstance3D", true, false)[0].mesh.duplicate()
		node.free()
		var paint: StandardMaterial3D = _model(kind, meshes, leaf, bark).surface_get_material(0) if id.ends_with("_u") else _model("skuter", meshes, leaf, bark).surface_get_material(0).duplicate()
		if id == "skuter2":
			paint.albedo_texture = load(SKIN + "skuter2.jpg")
		k.surface_set_material(0, paint)
		meshes[id] = k
	if not meshes.has(id):
		var src: Node = load(SKIN + id + ".glb").instantiate()
		var me: Mesh = src.find_children("*", "MeshInstance3D", true, false)[0].mesh
		src.free()
		for s in me.get_surface_count():
			var m := me.surface_get_material(s)
			if m.resource_name.get_slice(".", 0) == "yaprak":
				me.surface_set_material(s, leaf)
			elif id in ["motor", "skuter"]: # boya göğü ayna gibi yansıtmasın, renginde kalsın
				m.albedo_color = Color(0.78, 0.78, 0.78)
				m.metallic_specular = 0.35
				m.metallic = 0.35
			elif m.resource_name.get_slice(".", 0) == "kabuk":
				me.surface_set_material(s, bark)
		me.resource_name = id
		meshes[id] = me
	return meshes[id]

## Çok uzaktaki ağaç: yaprak kartlarının üçte biri, aynı alanı kaplasın diye büyütülmüş.
func _thin(id: String, src: Mesh, meshes: Dictionary) -> Mesh:
	if meshes.has(id + "_i"):
		return meshes[id + "_i"]
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		if src.surface_get_material(s) is ShaderMaterial:
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX].duplicate()
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			# Kartlar: köşesi ortak üçgen kümeleri.
			var card := {}
			var cards := []
			for i in range(0, idx.size(), 3):
				var c = null
				for j in 3:
					c = card.get(idx[i + j], c)
				if c == null:
					c = cards.size()
					cards.append([])
				for j in 3:
					card[idx[i + j]] = c
					cards[c].append(idx[i + j])
			var keep := PackedInt32Array()
			for c in range(0, cards.size(), 3):
				var mid := Vector3.ZERO
				var seen := {}
				for i in cards[c]:
					seen[i] = true
				for i in seen:
					mid += v[i] / seen.size()
				for i in seen:
					v[i] = mid + (v[i] - mid) * 1.55
				keep.append_array(PackedInt32Array(cards[c]))
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(s))
	out.resource_name = id + "_i"
	meshes[id + "_i"] = out
	return out

static func _tile(id: String) -> float:
	# Masa takımı ağırdır: küçük bölgelerde durur, uzaktaki bölge kendiliğinden sadeleşir.
	return {"lamba": 112.0, "masa": 28.0, "bank": 40.0, "motor": 14.0, "skuter": 14.0, "skuter2": 14.0}.get(id, 80.0)

static func _cell(x: int, z: int, size: float) -> Vector3:
	return Vector3((x + 0.5) * size, 0, (z + 0.5) * size)

func _crowd(mesh: Mesh, at: Array, from: float, to: float, shadow: bool, mid: Vector3, only := false) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i].translated(-mid))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.position = mid
	# Uzaklık kutunun ortasından ölçülür: aynı bölgenin yakın ve uzak hâli tam aynı yerde yer değiştirsin.
	var w := 0.0
	var lo := 1e6
	var hi := -1e6
	var tall := mesh.get_aabb().end.y
	for t in at:
		lo = minf(lo, t.origin.y - 0.6)
		hi = maxf(hi, t.origin.y + tall * t.basis.y.length())
		w = maxf(w, maxf(absf(t.origin.x - mid.x), absf(t.origin.z - mid.z)) + 5)
	n.custom_aabb = AABB(Vector3(-w, lo, -w), Vector3(w * 2, hi - lo, w * 2))
	n.visibility_range_begin = from
	n.visibility_range_end = to
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if only else (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	add_child(n)

## Mahallenin üstünde dönen martılar: tek çizim, kanadı ve yolu gölgelendirici çevirir.
func _birds() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Gövde ve ikişer parçalı iki kanat; x: kanat açıklığı, z: ileri.
	for q in [[Vector3(0, 0, 0.32), Vector3(0.07, 0, 0), Vector3(0, 0, -0.3)], [Vector3(0, 0, 0.32), Vector3(0, 0, -0.3), Vector3(-0.07, 0, 0)]]:
		for v in q:
			st.add_vertex(v)
	for s: float in [-1.0, 1.0]:
		for q in [[Vector3(0, 0, 0.14), Vector3(0.42, 0, 0.2), Vector3(0, 0, -0.08)], [Vector3(0.42, 0, 0.2), Vector3(0.42, 0, 0.0), Vector3(0, 0, -0.08)], [Vector3(0.42, 0, 0.2), Vector3(0.95, 0, -0.06), Vector3(0.42, 0, 0.0)]]:
			for v: Vector3 in q:
				st.add_vertex(Vector3(v.x * s, 0, v.z))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = 34
	var r := RandomNumberGenerator.new()
	r.seed = 8
	for i in mm.instance_count:
		# Üç sürü: ikisi mahallenin, biri sahilin üstünde.
		var mid: Vector3 = [Vector3(-20, 27, -20), Vector3(30, 31, 20), Vector3(0, 15, 112)][i % 3]
		mm.set_instance_transform(i, Transform3D(Basis(), mid + Vector3(r.randf_range(-12, 12), r.randf_range(-4, 5), r.randf_range(-12, 12))))
		mm.set_instance_custom_data(i, Color(r.randf(), r.randf_range(14, 34), r.randf_range(0.75, 1.15), 1.0 if i % 2 else -1.0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = ShaderMaterial.new()
	n.material_override.shader = load("res://scripts/marti.gdshader")
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-90, 5, -80), Vector3(180, 45, 250))
	add_child(n)

func _fountain(p: Vector3) -> void:
	var f := CPUParticles3D.new()
	f.position = p
	f.amount = 90
	f.lifetime = 0.9
	f.preprocess = 1
	f.direction = Vector3.UP
	f.spread = 16
	f.initial_velocity_min = 2.6
	f.initial_velocity_max = 3.6
	f.mesh = QuadMesh.new()
	f.mesh.size = Vector2(0.05, 0.12)
	var m := Car.mat(Color(0.9, 0.96, 1, 0.5), 0.2)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	f.mesh.material = m
	f.visibility_range_end = 45
	add_child(f)

func _text(p: Node3D, t: String, pos: Vector3, px: float, c := Color.WHITE) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = preload("res://fonts/Baloo2.ttf")
	l.font_size = 96
	l.pixel_size = px
	l.outline_size = 0
	l.modulate = c
	l.position = pos
	p.add_child(l)
	return l

## Deponun sarmal kepengi; garajınkiyle aynı.
func _shutter(p: Node3D, _pos: Vector3, _w: float, _h: float) -> ShaderMaterial:
	var n := Node3D.new()
	n.position = Vector3(0, 0, -Salon.FRONT - 0.15)
	n.scale.x = 4.5 / (Salon.HALF * 2)
	p.add_child(n)
	var d := Salon._blind(n, 1, 0, false)
	d.set_shader_parameter("boya", Color("b0644e"))
	d.set_shader_parameter("kuvvet", 0.95)
	return d

var units := []

## İçerinin zayıf ya da güçlü ışığı.
var glow := 1.0
var solid := [] # [x0, z0, x1, z1]: gezilen garajda geçilmeyen yerler
var bays := []
var board: Label3D

func _tex(file: String, k: float, c := Color.WHITE, rough := 0.9) -> StandardMaterial3D:
	var m := Car.mat(c, rough)
	m.albedo_texture = load("res://models/doku/%s.jpg" % file)
	if ResourceLoader.exists("res://models/doku/%s_n.jpg" % file):
		m.normal_enabled = true
		m.normal_texture = load("res://models/doku/%s_n.jpg" % file)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * k
	return m

func _lamp(p: Vector3, reach: float, e: float, c := Color("ffe9c8")) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.omni_range = reach
	l.light_energy = e
	l.light_color = c
	l.omni_attenuation = 0.8
	add_child(l)

## İçeri kabuğu: zemin, duvar, tavan, floresanlar.
func _hall(r: Vector3, wall: Material, floor_: Material) -> void:
	photo = "garaj"
	Car.box(self, Vector3(r.x * 2, 0.1, r.z * 2), Vector3(0, -0.05, 0), floor_)
	Car.box(self, Vector3(r.x * 2, 0.1, r.z * 2), Vector3(0, r.y, 0), Car.mat(Color("4b4f50"), 1.0))
	for s in [-1, 1]:
		Car.box(self, Vector3(0.2, r.y, r.z * 2), Vector3((r.x + 0.1) * s, r.y / 2, 0), wall)
		Car.box(self, Vector3(r.x * 2, r.y, 0.2), Vector3(0, r.y / 2, (r.z + 0.1) * s), wall)
		Car.box(self, Vector3(0.03, 0.18, r.z * 2), Vector3((r.x - 0.01) * s, 0.09, 0), Car.mat(Color("2a2e30"), 0.8))
		Car.box(self, Vector3(r.x * 2, 0.18, 0.03), Vector3(0, 0.09, (r.z - 0.01) * s), Car.mat(Color("2a2e30"), 0.8))
	for i in 5:
		Car.box(self, Vector3(0.22, 0.25, r.z * 2), Vector3((i - 2) * r.x * 0.42, r.y - 0.16, 0), Car.mat(Color("7a2f22"), 0.7, 0.2))
	var tube := Car.mat(Color("fff8ea"), 1.0)
	tube.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for x in [-0.63, -0.21, 0.21, 0.63]:
		for z in [-0.45, 0.45]:
			Car.box(self, Vector3(1.9, 0.07, 0.16), Vector3(x * r.x, r.y - 0.36, z * r.z), tube)

## Senin garajın: içinde yürünür. Büyüttükçe görünümü değişir (Decor).
var lo := Vector3.ZERO
var hi := Vector3.ZERO
func room() -> World:
	Decor.room(self, Game.stage())
	return self

func kafe() -> World:
	Venue.cafe(self)
	return self

func dugun() -> World:
	Ic.build(self, "dugun")
	return self

func ev() -> World:
	Ic.build(self, "ev")
	return self

func kuafor() -> World:
	Venue.salon(self)
	return self

## Mahalle camiinin içi.
func cami() -> World:
	Cami.build(self)
	return self

## Mahalle kilisesinin içi.
func kilise() -> World:
	Kilise.build(self)
	return self

func hits(p: Vector3, rad: float) -> bool:
	if salon and p.z > hi.z - rad - 0.1 and salon.is_open(salon.lane(p.x, rad)):
		return false
	if p.x < lo.x + rad or p.x > hi.x - rad or p.z < lo.z + rad or p.z > hi.z - rad:
		return true
	for q in solid:
		if p.x > q[0] - rad and p.x < q[2] + rad and p.z > q[1] - rad and p.z < q[3] + rad:
			return true
	return false

## Oto yedek parça dükkânı: ortadaki aletlerin rafını oyun doldurur (scripts/places.gd).
func shop() -> World:
	Ic.build(self, "parca")
	_text(self, "OTO YEDEK PARÇA", Vector3(-0.5, 3.075, -2.94), 0.0019, Color.WHITE)
	return self

## Hurdacı Şeref'in hurdalığı.
func scrap() -> World:
	Ic.build(self, "hurda")
	return self

## Banka şubesi.
func bank() -> World:
	Ic.build(self, "banka")
	_text(self, "MAHALLE BANKASI", Vector3(0, 2.575, -4.45), 0.0032, Color("ffe2a0"))
	for x in [-1.1, 1.1]:
		Ic.glass(self, Vector3(0.012, 0.62, 0.5), Vector3(x, 1.39, -1.42), 0.22)
	return self

func _many(mesh: Mesh, m: Material, at: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i] if at[i] is Transform3D else Transform3D(Basis.IDENTITY, at[i]))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func _bx(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b

func _lit(c: Color) -> StandardMaterial3D:
	var m := Car.mat(c, 1.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

## Gece yarışının düz yolu: x boyunca, başlangıç çizgisi 0'da, bitiş 402 metrede.
func strip() -> World:
	var road := _tex("asfalt", 0.22, Color("8d9096"), 0.75)
	var goal := 402.0
	for i in 18:
		Car.box(self, Vector3(40, 0.1, 13), Vector3(-60 + i * 40, -0.05, 0), road)
	Car.box(self, Vector3(760, 0.3, 5), Vector3(300, 0.0, -9), _tex("beton", 0.25, Color("9a9a98")))
	Car.box(self, Vector3(760, 0.3, 5), Vector3(300, 0.0, 9), _tex("beton", 0.25, Color("9a9a98")))
	Car.box(self, Vector3(760, 0.1, 60), Vector3(300, -0.1, -41), Car.mat(Color("3c4238"), 1.0))
	var white := Car.mat(Color("f2f2ea"), 0.7)
	var dash := []
	for i in 84:
		dash.append(Vector3(-50 + i * 8, 0.012, 0))
	_many(_bx(Vector3(3.6, 0.01, 0.16)), white, dash)
	for z in [-6.0, 6.0]:
		Car.box(self, Vector3(740, 0.01, 0.16), Vector3(300, 0.012, z), white)
	var sq := []
	for x in [2.4, 2.9, goal, goal + 0.5, goal + 1.0]:
		for k in 24:
			if (k + int(x * 2)) % 2:
				sq.append(Vector3(x, 0.014, -5.75 + k * 0.5))
	_many(_bx(Vector3(0.5, 0.01, 0.5)), white, sq)
	# Sokak lambaları, yerdeki ışık havuzları, korkuluk.
	var poles := []
	var arms := []
	var heads := []
	var pools := []
	var rails := []
	for i in 28:
		var x := -52.0 + i * 24
		for s in [-1, 1]:
			poles.append(Vector3(x, 3.6, 7.4 * s))
			arms.append(Vector3(x, 7.15, 6.4 * s))
			heads.append(Vector3(x, 7.08, 5.4 * s))
			pools.append(Vector3(x, 0.03, 4.0 * s))
		rails.append(Vector3(x, 0.75, 11.2))
	var steel := Car.mat(Color("5c666c"), 0.5, 0.5)
	_many(_bx(Vector3(0.14, 7.2, 0.14)), steel, poles)
	_many(_bx(Vector3(0.1, 0.1, 2.2)), steel, arms)
	_many(_bx(Vector3(0.35, 0.08, 0.7)), _lit(Color(1.0, 0.86, 0.6)), heads)
	_many(_bx(Vector3(24, 0.35, 0.08)), steel, rails)
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(1.0, 0.78, 0.45, 0.5))
	g.gradient.set_color(1, Color(1.0, 0.7, 0.35, 0.0))
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 64
	g.height = 64
	var glow := _lit(Color.WHITE)
	glow.albedo_texture = g
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var disc := PlaneMesh.new()
	disc.size = Vector2(21, 13)
	_many(disc, glow, pools)
	# Karşı kıyı: ışıklı apartman silueti.
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var town_ := []
	var win := []
	for i in 46:
		var h := r.randf_range(9, 30)
		var w := r.randf_range(9, 15)
		var p := Vector3(-60 + i * 16, h / 2, -r.randf_range(24, 48))
		town_.append(Transform3D(Basis.from_scale(Vector3(w, h, 9)), p))
		for k in 16:
			if r.randf() < 0.55:
				win.append(Vector3(p.x - w / 2 + 1.2 + (k % 4) * (w - 2.4) / 3, 2.5 + (k / 4) * (h - 4) / 4, p.z + 4.53))
	_many(_bx(Vector3.ONE), Car.mat(Color("4c4f5c"), 1.0), town_)
	_many(_bx(Vector3(0.9, 1.2, 0.05)), _lit(Color(1.0, 0.76, 0.4)), win)
	var sea := MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	sea.mesh.size = Vector2(1500, 500)
	sea.position = Vector3(300, -1.5, 262)
	sea.material_override = _skin("deniz", {"dalga": "dalga.png"})
	add_child(sea)
	# Bitiş takı ve pankartlar.
	for q in [[goal, "BİTİŞ"], [-7.0, "GECE YARIŞLARI"]]:
		for s in [-1, 1]:
			Car.box(self, Vector3(0.35, 6.4, 0.35), Vector3(q[0], 3.2, 7.0 * s), Car.mat(Color("c4261d"), 0.5))
		if q[0] > 0:
			Car.box(self, Vector3(0.3, 1.3, 14), Vector3(q[0], 5.8, 0), Car.mat(Color("c4261d"), 0.5))
			var l := _text(self, q[1], Vector3(q[0] - 0.17, 5.8, 0), 0.011, Color("fff6e5"))
			l.rotation.y = -PI / 2
	_lamp(Vector3(-4, 5.0, 0), 13, 2.4, Color("ffe0b0"))
	get_child(-1).name = "follow"
	return self

## Mezat günü içerisi: yan yana depolar, her birinin kepengi ayrı açılır.
func depot(lots: Array) -> World:
	_photo("depo", 1.7, 34.0)
	Car.box(self, Vector3(70, 0.1, 30), Vector3(12, -0.06, 3), Decor.clad("zemin_eski", Color("b8b4ac"), 3.6))
	var wall := Decor.clad("siva_yikik", Color("d9d2c4"), 3.0)
	var brick := Decor.clad("tugla", Color("cfc0b2"), 2.6)
	var dark := Decor.clad("beton", Color("8d877c"), 3.2)
	var things: Node3D = load("res://models/garaj/parca.glb").instantiate()
	var goods := StandardMaterial3D.new()
	goods.albedo_texture = load("res://models/garaj/esya.jpg")
	goods.roughness = 0.85
	for i in lots.size():
		var l: Dictionary = lots[i]
		var u := Node3D.new()
		u.position.x = i * 5.0
		add_child(u)
		Car.box(u, Vector3(0.5, 4.2, 7), Vector3(-2.5, 2.1, -3.5), wall)
		Car.box(u, Vector3(5, 4.2, 0.2), Vector3(0, 2.1, -7), brick)
		Car.box(u, Vector3(5, 0.2, 7), Vector3(0, 4.1, -3.5), dark)
		Car.box(u, Vector3(5, 1.0, 0.3), Vector3(0, 3.7, 0.05), wall)
		# Kepengin çelik çerçevesi, dipteki ve köşelerdeki gölge
		var steel := Car.mat(Color("2b2f31"), 0.6, 0.4)
		Car.box(u, Vector3(4.6, 0.12, 0.36), Vector3(0, 3.2, 0.06), steel)
		for x in [-2.26, 2.26]:
			Car.box(u, Vector3(0.1, 3.26, 0.36), Vector3(x, 1.6, 0.06), steel)
			Decor.spot(u, Vector2(2.2, 8), Vector3(x, 0.012, -3.5), Vector3(-PI / 2, 0, 0), Color(0, 0, 0, 0.75))
		Decor.spot(u, Vector2(6.5, 2.0), Vector3(0, 0.014, 0.2), Vector3(-PI / 2, 0, 0), Color(0, 0, 0, 0.6))
		Decor.spot(u, Vector2(6, 3.0), Vector3(0, 0.0, -6.88), Vector3.ZERO, Color(0, 0, 0, 0.7))
		Decor.spot(u, Vector2(6, 3.4), Vector3(0, 0.016, -6.6), Vector3(-PI / 2, 0, 0), Color(0, 0, 0, 0.7))
		Car.box(u, Vector3(1.0, 0.56, 0.03), Vector3(0, 3.68, 0.215), Car.mat(Color("e9e2cf"), 0.6))
		_text(u, str(l.n), Vector3(0, 3.68, 0.24), 0.007, Color("17262b"))
		var inside := Node3D.new()
		u.add_child(inside)
		# Depo lambası: içerisi kepenk açılınca seçilsin.
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, 3.4, -1.6)
		lamp.omni_range = 8
		lamp.light_energy = 2.2
		lamp.light_color = Color("ffe2b8")
		inside.add_child(lamp)
		var r := RandomNumberGenerator.new()
		r.seed = l.n
		if not l.car.is_empty():
			var c := Car.new().build(l.car)
			c.rotation.y = -PI / 2
			c.position = Vector3(0.1, 0, -3.3)
			inside.add_child(c)
		for k in l.loot.size() * 3:
			var kinds := ["cardboard_box_01", "cardboard_box_01", "wooden_crate_01", "old_tyre", "cardboard_box_01", "metal_toolbox", "plastic_crate_01", "metal_jerrycan_green", "cement_bag", "boombox", "wooden_stool_01"]
			var g: MeshInstance3D = things.get_node(kinds[r.randi() % kinds.size()]).duplicate()
			g.material_override = goods
			g.transform = Transform3D(Basis(Vector3.UP, r.randf_range(-0.5, 0.5)), Vector3.ZERO)
			var x: float = r.randf_range(-1.8, 1.8) if l.car.is_empty() else (-1.75 if k % 2 else 1.75) + r.randf_range(-0.1, 0.1)
			g.position = Vector3(x, 0, r.randf_range(-6.3, -0.9 if l.car.is_empty() else -4.0))
			inside.add_child(g)
			Decor.spot(inside, Vector2(1.1, 1.1), g.position + Vector3(0, 0.02 + k * 0.001, 0), Vector3(-PI / 2, 0, 0), Color(0, 0, 0, 0.6))
		var d := _shutter(u, Vector3(0, 1.6, -0.1), 4.5, 3.2)
		units.append({"door": d, "inside": inside})
		inside.visible = false
	things.free()
	Car.box(self, Vector3(0.5, 4.2, 7), Vector3(lots.size() * 5.0 - 2.5, 2.1, -3.5), wall)
	return self

func open_unit(i: int, open := true) -> void:
	var u: Dictionary = units[i]
	u.inside.visible = true
	var t := create_tween()
	var d: ShaderMaterial = u.door
	t.tween_method(func(a: float):
		d.set_shader_parameter("acik", a)
		(d.get_meta("bar") as Node3D).position.y = a + 0.045, 0.0 if open else 3.1, 3.1 if open else 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	if not open:
		t.tween_callback(func(): u.inside.visible = false)

func cull(cam: Vector3) -> void:
	for w in walls:
		w[0].visible = (cam - w[0].position).dot(w[1]) > 0

func _boat(to: Node3D, pos: Vector3, i: int) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = i * 1.3
	to.add_child(n)
	Car.box(n, Vector3(5, 1, 1.8), Vector3(0, 0.4, 0), Car.mat(Color("e9e4d8")))
	Car.box(n, Vector3(5.1, 0.3, 1.9), Vector3(0, 0.7, 0), Car.mat(Color("8f3a2a") if i % 2 else Color("1f5a63")))
	Car.box(n, Vector3(1.6, 1.1, 1.2), Vector3(-0.8, 1.3, 0), Car.mat(Color("e9e4d8")))
