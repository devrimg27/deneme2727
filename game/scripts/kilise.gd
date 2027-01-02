class_name Kilise
extends Node
## Mahalle kilisesi: mum yakılır, sıraya oturup dua edilir, yardım kutusu vardır. Tamamen isteğe bağlı; camiyle eş değerdir.
## Burada reklam, satış ve mesaj olmaz; saat durur.

const IN := "res://models/kilise/"
## Mumluğun yeri ve oyuncunun oturduğu sıra (tools/make_kilise.py).
const TRAY := Vector3(-5.5, 0.94, -4.7)
const PEW := Vector3(1.3, 0, 1.42)
var m: Node
var me: Human
var folk := []
var phase := ""
var t := 0.0
var said := -1
var hand: Node3D

static func center() -> Vector3:
	return World.new_pos(28, 17)

static func door() -> Vector3:
	return center() + Vector3(0, 0, -6.9)

## Çanın asılı olduğu yer.
static func tower() -> Vector3:
	return center() + Vector3(-11.2, 13.5, -1.6)

# --- Duruşlar (Cami.POSE ile aynı düzen) ---
const POSE := {
	"dur": {"p": Vector3(0, 0.9, 0), "b": 0.0, "s": 0.0, "h": 0.16, "y": 0.0, "f": 0.0, "w": Vector3(0.05, 1.0, 0.2), "r": Vector3(-0.05, 0.98, 0.22), "d": Vector3(-0.8, -0.35, 0.3), "u": Vector3(0, 1, 0.2)},
	"uzat": {"p": Vector3(0, 0.89, -0.03), "b": 0.16, "s": 0.06, "h": 0.26, "y": 0.0, "f": 0.0, "w": Vector3(0.1, 0.98, 0.2), "r": Vector3(-0.05, 1.2, 0.47), "d": Vector3(0.12, -0.1, 1), "u": Vector3(0.3, 1, 0)},
	"dik": {"p": Vector3(0, 0.89, -0.04), "b": 0.2, "s": 0.08, "h": 0.3, "y": 0.0, "f": 0.0, "w": Vector3(0.1, 0.98, 0.2), "r": Vector3(-0.03, 1.09, 0.5), "d": Vector3(0.12, -0.25, 1), "u": Vector3(0.3, 1, 0)},
	"el": {"p": Vector3(0, 0.9, 0), "b": 0.03, "s": 0.04, "h": 0.42, "y": 0.0, "f": 0.0, "w": Vector3(0.03, 1.13, 0.27), "r": Vector3(-0.03, 1.13, 0.27), "d": Vector3(-0.06, 1, 0.3), "u": Vector3(-0.1, 0.3, -1)},
	"otur": {"z": 0.43, "p": Vector3(0, 0.575, 0), "b": 0.04, "s": 0.05, "h": 0.16, "y": 0.0, "f": 0.0, "w": Vector3(0.12, 0.69, 0.33), "r": Vector3(-0.12, 0.69, 0.33), "d": Vector3(-0.1, -0.2, 1), "u": Vector3(-1, 0.3, 0)},
	"dua": {"z": 0.43, "p": Vector3(0, 0.575, 0), "b": 0.24, "s": 0.12, "h": 0.46, "y": 0.0, "f": 0.0, "w": Vector3(0.03, 0.93, 0.36), "r": Vector3(-0.03, 0.93, 0.36), "d": Vector3(-0.06, 1, 0.25), "u": Vector3(-0.1, 0.25, -1)}}
const CANDLE := [["dur", 0.1, 1.2], ["uzat", 1.1, 1.0], ["dik", 0.9, 1.1], ["dur", 1.0, 0.3], ["el", 1.0, 4.2], ["dur", 1.0, 0.5]]
const PRAYER := [["otur", 0.1, 2.2], ["dua", 1.5, 10.5], ["otur", 1.5, 1.4]]
const WORDS := {1: "Allah'ım, evimizi, mahallemizi, sevdiklerimizi koru. Kazancımız helal, yolumuz doğru olsun.", 2: "Amin."}

static func pose_at(list: Array, at: float) -> Dictionary:
	var x := maxf(at, 0)
	for i in list.size():
		if x < list[i][1] + list[i][2] or i == list.size() - 1:
			var to: Dictionary = POSE[list[i][0]]
			var from: Dictionary = POSE[list[maxi(i - 1, 0)][0]]
			var k := smoothstep(0.0, 1.0, clampf(x / list[i][1], 0, 1))
			var out := {"z": lerpf(from.get("z", 0.0), to.get("z", 0.0), k)}
			for q in to:
				out[q] = lerp(from[q], to[q], k) if from.has(q) else to[q]
			return out
		x -= list[i][1] + list[i][2]
	return POSE.dur

# --- İçerisi ---
## Malzeme: [resim, renk, parlaklık, yaldız]
const SKIN := {"zemin": ["zemin", "ffffff", 0.5, 0.0], "gok": ["gok", "ffffff", 0.0, 0.0], "serit": ["serit", "ffffff", 0.0, 0.0], "vitray": ["vitray", "ffffff", 0.0, 0.0], "vitray2": ["vitray2", "ffffff", 0.0, 0.0], "ikona": ["ikona", "ffffff", 0.3, 0.0],
	"oyma": ["oyma", "ffffff", 0.25, 0.0], "tahta": ["tahta", "ffffff", 0.25, 0.0], "mozaik": ["mozaik", "ffffff", 0.35, 0.0], "kapi": ["kapi", "ffffff", 0.2, 0.0], "mermer": ["../cami/mermer", "fff8ea", 0.45, 0.0],
	"altin": ["", "e8bd62", 0.0, 0.85], "ahsap2": ["", "8a5a34", 0.25, 0.0], "hali2": ["", "a33842", 0.0, 0.0], "mum": ["", "f7f2e0", 0.1, 0.0], "kitap": ["", "9c3330", 0.1, 0.0], "ortu": ["", "e9dcc0", 0.0, 0.0], "kum": ["", "c9b48c", 0.0, 0.0], "siva": ["", "f1e8d5", 0.0, 0.0], "isik": ["", "ffe2ad", 0.0, 0.0]}

## tools/make_kilise.py ile hazırlanır; ışığı önceden pişmiştir.
static func build(w: World) -> void:
	w.photo = "garaj"
	w.glow = 0.85
	var all: Node3D = load(IN + "ic.glb").instantiate()
	w.add_child(all)
	var white := ImageTexture.create_from_image(Image.create_from_data(1, 1, false, Image.FORMAT_RGB8, PackedByteArray([255, 255, 255])))
	for m: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var id: String = m.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			var q: Array = SKIN[id]
			var k := ShaderMaterial.new()
			k.shader = preload("res://scripts/cami.gdshader")
			k.set_shader_parameter("tex", load(IN + q[0] + ".jpg") if q[0] != "" else white)
			k.set_shader_parameter("day", load(IN + "isik_gunduz.jpg"))
			k.set_shader_parameter("dark", load(IN + "isik_gece.jpg"))
			var c := Color(q[1]).srgb_to_linear()
			k.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
			k.set_shader_parameter("soft", 1.0)
			k.set_shader_parameter("gloss", q[2])
			k.set_shader_parameter("metal", q[3])
			if id.begins_with("vitray"):
				k.set_shader_parameter("glow_day", 0.8)
				k.set_shader_parameter("tint", Vector3(0.6, 0.6, 0.6))
				k.set_shader_parameter("glow_night", 0.05)
			elif id == "isik":
				k.set_shader_parameter("glow_day", 1.6)
				k.set_shader_parameter("glow_night", 3.0)
			m.set_surface_override_material(i, k)
	for p in [Vector3(0, 4.2, 1.2), Vector3(-5.4, 3.2, -4), Vector3(5.4, 3.2, -4), Vector3(0, 3.4, -5), Vector3(0, 3.6, 6)]:
		w._lamp(p, 9.0, 1.2, Color("ffe6bd"))
	# Yardım kutusu kapının yanında.
	var n := Node3D.new()
	w.add_child(n)
	n.position = Vector3(-2.3, 0, 7.75)
	n.rotation.y = PI
	var wood := Car.mat(Color("6b4426"), 0.5)
	Car.box(n, Vector3(0.09, 0.8, 0.09), Vector3(0, 0.4, 0), Car.mat(Color("3b2a1a"), 0.7))
	Car.box(n, Vector3(0.44, 0.46, 0.3), Vector3(0, 1.0, 0), wood)
	Car.box(n, Vector3(0.48, 0.05, 0.34), Vector3(0, 1.25, 0), Car.mat(Color("c9a35a"), 0.35, 0.7))
	Car.box(n, Vector3(0.18, 0.012, 0.03), Vector3(0, 1.277, 0), Car.mat(Color("0c0c0c"), 1.0))
	w._text(n, "YARDIM", Vector3(0, 1.03, 0.155), 0.00115, Color("fff3d0"))

static func candle(p: Node3D, at: Vector3, tall := 0.24) -> Node3D:
	var n := Node3D.new()
	p.add_child(n)
	n.position = at
	Car.cyl(n, 0.0085, tall, Vector3(0, tall / 2, 0), Car.mat(Color("f2e3b4"), 0.6), 0.007, 8)
	var fire := Car.mat(Color("ffd98a"), 1.0).duplicate()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color(2.2, 1.5, 0.7)
	var f := Car.cyl(n, 0.008, 0.035, Vector3(0, tall + 0.018, 0), fire, 0.001, 8)
	f.name = "alev"
	return n

## Papazın cüppesi: belden ayağa bol kumaş, silindir başlık, göğsünde haç. Otururken dizden aşağı dökülür.
static func robe(h: Human, c := Color("15151a"), plain := false) -> void:
	_dye(h, c)
	h.ap.play(h.pose if h.pose != "" else h.idle)
	h.ap.advance(0.4)
	var at := func(a: String) -> Vector3: return h.sk.get_bone_global_pose(h.sk.find_bone("Bip01 " + a)).origin
	var hip: Vector3 = at.call("Pelvis")
	var sp: Vector3 = at.call("Spine1")
	var kl: Vector3 = at.call("L Calf")
	var kr: Vector3 = at.call("R Calf")
	var fl: Vector3 = at.call("L Foot")
	var fr: Vector3 = at.call("R Foot")
	var knee := (kl + kr) / 2
	var foot := (fl + fr) / 2
	var wide := absf(kl.x - kr.x) / 2
	var sit := knee.z - hip.z > 0.25
	var rings := [[sp + Vector3(0, 0.06, 0.0), Vector3.UP, 0.185, 0.15], [sp.lerp(hip, 0.5), Vector3.UP, 0.2, 0.165]]
	if sit:
		var f := (knee - hip).normalized()
		rings += [[hip + f * 0.06 + Vector3(0, 0.02, 0), (Vector3.UP * 0.8 - f).normalized(), 0.215, 0.18], [hip.lerp(knee, 0.55) + Vector3(0, 0.02, 0), -f, wide + 0.13, 0.125],
			[knee + Vector3(0, 0.0, -0.02), (Vector3.UP * 0.7 - f).normalized(), wide + 0.14, 0.135], [knee.lerp(foot, 0.35) + Vector3(0, 0, -0.01), Vector3.UP, wide + 0.15, 0.15], [Vector3(foot.x, 0.05, foot.z + 0.0), Vector3.UP, wide + 0.19, 0.2]]
	else:
		rings += [[hip, Vector3.UP, 0.215, 0.175], [hip.lerp(foot, 0.5), Vector3.UP, 0.235, 0.205], [Vector3(foot.x, 0.05, foot.z + 0.03), Vector3.UP, 0.285, 0.26]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 40
	for i in rings.size():
		var q: Array = rings[i]
		var side := Vector3.RIGHT
		var fwd: Vector3 = side.cross(q[1]).normalized()
		for k in N + 1:
			var a := k * TAU / N
			var fold := 1.0 + 0.045 * sin(a * 9.0 + i * 0.35) * i / rings.size()
			st.add_vertex(q[0] + side * sin(a) * q[2] * fold + fwd * cos(a) * q[3] * fold)
	for i in rings.size() - 1:
		for k in N:
			var a := i * (N + 1) + k
			for v in [a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1]:
				st.add_index(v)
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = Dress._cloth(c)
	h.sk.add_child(n)
	if plain:
		return
	# Başlık
	var cap := Dress._on_head(h)
	SacTel.under(h, true)
	var p: Node3D = cap.get_meta("in")
	var b: AABB = Cami._skull(h.sk, h.sk.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x.skin != null and x.name != &"SacTel"))
	var mid := Vector3(b.get_center().x, 0, b.get_center().z)
	Dress._lathe(p, [[1.0, b.end.y - 0.07], [1.02, b.end.y - 0.02], [1.08, b.end.y + 0.075], [1.04, b.end.y + 0.085], [0.0, b.end.y + 0.088]], b.size.x / 2 + 0.014, b.size.z / 2 + 0.014, mid, Dress._cloth(c, 0.8))
	# Haç ve zinciri
	var hang := BoneAttachment3D.new()
	hang.bone_name = "Bip01 Spine2"
	h.sk.add_child(hang)
	var g := Node3D.new()
	g.transform = h.sk.get_bone_global_rest(h.sk.find_bone("Bip01 Spine2")).affine_inverse()
	hang.add_child(g)
	var gold := Car.mat(Color("d8b25a"), 0.3, 0.85)
	var y: float = h.sk.get_bone_global_rest(h.sk.find_bone("Bip01 Spine2")).origin.y
	var z := 0.0
	for x: MeshInstance3D in h.sk.find_children("*", "MeshInstance3D", true, false):
		if x.skin != null:
			for s in x.mesh.get_surface_count():
				for v: Vector3 in x.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					if absf(v.x) < 0.05 and absf(v.y - y) < 0.05:
						z = maxf(z, v.z)
	Car.box(g, Vector3(0.012, 0.085, 0.008), Vector3(0, y, z + 0.008), gold)
	Car.box(g, Vector3(0.05, 0.012, 0.008), Vector3(0, y + 0.015, z + 0.008), gold)
	for s in [-1, 1]:
		var a := Vector3(0, y + 0.04, z + 0.006)
		var e := Vector3(0.085 * s, y + 0.27, z - 0.055)
		var l := Car.cyl(g, 0.0025, a.distance_to(e), (a + e) / 2, gold, -1.0, 5)
		l.basis = Basis(Quaternion(Vector3.UP, (e - a).normalized()))

## İmam: beyaz takke, koyu gri ceket.
static func imam(h: Human) -> void:
	_dye(h, Color("4a4d50"))
	var cap := Dress._on_head(h)
	SacTel.under(h, true)
	var b: AABB = Cami._skull(h.sk, h.sk.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x.skin != null and x.name != &"SacTel"))
	var y := b.end.y
	Dress._lathe(cap.get_meta("in"), [[1.0, y - 0.06], [1.0, y - 0.02], [0.9, y + 0.006], [0.6, y + 0.02], [0.0, y + 0.024]], b.size.x / 2 + 0.01, b.size.z / 2 + 0.01, Vector3(b.get_center().x, 0, b.get_center().z), Dress._cloth(Color("f4f1ea")))

## Gövdenin kumaşı boyanır, eller kalır.
static func _dye(h: Human, c: Color) -> void:
	for x: MeshInstance3D in h.sk.find_children("*", "MeshInstance3D", true, false):
		if x.skin == null:
			continue
		for i in x.mesh.get_surface_count():
			var src: BaseMaterial3D = x.mesh.surface_get_material(i)
			if src.resource_name == "govde":
				var k := ShaderMaterial.new()
				k.shader = preload("res://scripts/insan.gdshader")
				k.set_shader_parameter("tex", src.albedo_texture)
				k.set_shader_parameter("nrm", src.normal_texture)
				k.set_shader_parameter("ten", false)
				k.set_shader_parameter("boya", c)
				x.set_surface_override_material(i, k)

# --- Meydan (sokak): imamla papazın çay içtiği bank ---
## TownData.PLACES.bank içinde meydandaki banklardan camiye yakın olanı.
static func street(w: World) -> void:
	var b := bench()
	var n := Node3D.new()
	w.add_child(n)
	n.position = b
	var tray := Car.mat(Color("b9bdc0"), 0.3, 0.8)
	Car.cyl(n, 0.13, 0.012, Vector3(0, 0.475, 0.02), tray)
	for s in [-1, 1]:
		Car.cyl(n, 0.032, 0.006, Vector3(0.055 * s, 0.486, 0.02), Car.mat(Color("f3efe6"), 0.3))
		Car.cyl(n, 0.016, 0.06, Vector3(0.055 * s, 0.52, 0.02), Car.mat(Color("8c2f12"), 0.08), 0.021, 10)
	for x: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		x.visibility_range_end = 30.0

static func bench() -> Vector3:
	return center() + Vector3(-9.5, 0.15, -18.3)

static func neighbours() -> Array:
	var b := bench()
	return [{"pos": b + Vector3(-0.42, 0, 0), "turn": 0.28, "look": "riza", "pose": "otur", "chat": 900, "car": null, "man": null, "giysi": "imam"},
		{"pos": b + Vector3(0.42, 0, 0), "turn": -0.28, "look": "bekir", "pose": "otur", "chat": 901, "car": null, "man": null, "giysi": "papaz"}]

# --- Akış ---
func quiet() -> void:
	phase = ""
	for h in folk + [me]:
		if is_instance_valid(h):
			h.queue_free()
	folk = []
	me = null
	hand = null

func leave() -> void:
	quiet()
	m.outside.enter(door() + Vector3(0, 0, -0.8), PI)

func draw() -> void:
	if m.world_kind != "kilise":
		quiet()
		m.show_car({})
		m.set_world("kilise")
		me = Dress.me(false)
		m.world.add_child(me)
		_stand()
		# Papaz sunağın önünde; sıralarda birkaç komşu.
		var p := Human.new().build("bekir")
		m.world.add_child(p)
		p.pose = "dur"
		p.position = Vector3(1.9, 0, -4.9)
		p.rotation.y = -0.25
		robe(p)
		folk.append(p)
		for q in [["y2", -1.5, 1.42], ["cengiz", -2.5, -0.13], ["nurten", 2.5, -1.68]]:
			var h := Human.new().build(q[0])
			m.world.add_child(h)
			h.position = Vector3(q[1], 0, q[2])
			h.rotation.y = PI
			Cami.apply(h, POSE.otur)
			folk.append(h)
		for i in Game.candles():
			candle(m.world, _slot(i), 0.24 - 0.02 * (i % 3))
	m.sheet.visible = phase == ""
	if phase != "":
		return
	m.body.add_child(m.label("Mahalle Kilisesi", 46, m.INK, true))
	m.body.add_child(m.label("“Hoş geldin evladım. Bu kapı herkese açıktır.”", 34))
	m.body.add_child(m.label("Mum yakabilir, bir sıraya oturup sessizce dua edebilirsin." if not Game.worshipped() else "Duanı ettin. Allah kabul etsin.", 32, m.MUTED))
	m.body.add_child(m.label("Yardım kutusu kapının yanında. Verip vermemek sana kalmış.", 30, m.MUTED))
	var bs := []
	for n in [100, 500, 2000]:
		bs.append(m.button(Data.money(n), give.bind(n), Color("cfe3da")))
	m.body.add_child(m.row(bs, 10))
	m.foot.add_child(m.button("Çık", leave, m.PETROL))
	m.foot.add_child(m.button("Mum yak", start.bind("mum"), m.YELLOW))
	m.foot.add_child(m.button("Otur, dua et", start.bind("dua"), m.GREEN))

func _stand() -> void:
	me.position = Vector3(0.0, 0, 4.9)
	me.rotation.y = PI
	Cami.apply(me, POSE.dur)

static func _slot(i: int) -> Vector3:
	return TRAY + Vector3((i % 5 - 2) * 0.075, 0, 0.27 + 0.07 * (i / 5))

func give(n: int) -> void:
	m.toast("Allah kabul etsin." if Game.charity(n) else "Paran yetmiyor.")

func start(k: String) -> void:
	phase = k
	t = 0
	said = -1
	if k == "mum":
		me.position = Vector3(TRAY.x + 0.03, 0, TRAY.z + 0.78)
		hand = candle(m.world, Vector3.ZERO)
	else:
		me.position = PEW
	m.draw_screen()
	m.foot.add_child(m.button("Geç", finish, m.PETROL))

func finish() -> void:
	if phase == "mum":
		Game.light_candle()
		if is_instance_valid(hand):
			hand.queue_free()
		candle(m.world, _slot(Game.candles() - 1))
		m.toast("Mumun yanıyor.")
	elif phase == "dua":
		Game.worship()
		m.toast("Allah kabul etsin.")
	phase = ""
	_stand()
	m.draw_screen()

func step(dt: float) -> void:
	t += dt
	var cam: Camera3D = m.cam
	cam.near = 0.05
	cam.fov = 50
	if not is_instance_valid(me):
		return
	for i in folk.size():
		if i == 0:
			folk[0].step(dt)
		else:
			var q: Dictionary = POSE["dua" if i == 2 else "otur"].duplicate()
			q.b += sin(t * 1.3 + i) * 0.006
			q.h += sin(t * 0.5 + i * 2.0) * 0.03
			Cami.apply(folk[i], q)
	if phase == "mum":
		Cami.apply(me, pose_at(CANDLE, t))
		var down := clampf((t - 4.0) / 0.5, 0, 1)
		var palm: Vector3 = me.sk.global_transform * me.sk.get_bone_global_pose(me.get_meta("bones")["R Hand"]).origin
		var held := palm + Vector3(0, -0.06, -0.1)
		hand.position = held.lerp(_slot(Game.candles()), smoothstep(0, 1, down)) if t > 3.2 else held
		var a := TRAY + Vector3(0.05, 0.22, 0.3)
		var k := smoothstep(0, 1, clampf(t / 9.0, 0, 1))
		cam.look_at_from_position(a + Vector3(1.55 - k * 0.5, 0.42 - k * 0.1, 0.35 - k * 0.55).normalized() * lerpf(1.9, 1.45, k), a)
		m.frame(0)
		if t > Cami.length(CANDLE):
			finish()
	elif phase == "dua":
		Cami.apply(me, pose_at(PRAYER, t))
		var now := Cami.index_at(PRAYER, t)
		if now != said:
			said = now
			if WORDS.has(now):
				m.toast(WORDS[now], Konus.say(WORDS[now], me.who, m.screen) + 0.4)
		var k := smoothstep(0, 1, clampf(t / Cami.length(PRAYER), 0, 1))
		var a := PEW + Vector3(-0.1, 1.05, -0.2)
		var ang := lerpf(-0.75, 0.25, k)
		cam.look_at_from_position(a + Vector3(sin(ang) * 2.7, 0.5 + 0.35 * k, cos(ang) * 2.7), a + Vector3(0, 0.15 * k, -0.6 * k))
		m.frame(0)
		if t > Cami.length(PRAYER):
			finish()
	else:
		Cami.apply(me, POSE.dur)
		cam.look_at_from_position(Vector3(-0.9, 1.9, 7.4), Vector3(0.1, 2.5, -4))
		m.frame(4.0)
