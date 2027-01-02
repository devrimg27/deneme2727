class_name Hava
## Mevsim, günlük hava ve yolun hâli. Hava altışar saatlik dilimlerle önceden bellidir; telefondaki tahmin ona bakar ama arada yanılır.
## Yolun ıslaklığı ve kar kalınlığı oyun saatiyle birikir, diner, kurur, erir; kayıtta durur.

const SEASONS := ["Sonbahar", "Kış", "İlkbahar", "Yaz"]
const LONG := 7 # bir mevsim bir hafta sürer
const NAMES := {"acik": "Açık", "parcali": "Parçalı bulutlu", "bulut": "Bulutlu", "yagmur": "Yağmurlu", "saganak": "Sağanak", "kar": "Kar yağışlı", "tipi": "Yoğun kar", "sis": "Sisli"}
## Mevsime göre dilimin olasılığı
const ODDS := [
	{"acik": 26, "parcali": 24, "bulut": 20, "yagmur": 18, "saganak": 7, "sis": 5},
	{"acik": 15, "parcali": 16, "bulut": 19, "yagmur": 9, "saganak": 2, "kar": 22, "tipi": 9, "sis": 8},
	{"acik": 30, "parcali": 30, "bulut": 14, "yagmur": 17, "saganak": 7, "sis": 2},
	{"acik": 62, "parcali": 27, "bulut": 5, "yagmur": 2, "saganak": 4},
]
const WARM := [[7, 14, 17, 11], [-4, 1, 3, -2], [6, 13, 18, 11], [17, 25, 31, 22]] # gece, sabah, öğlen, akşam derecesi
## bulut, yağmur (0..1), kar (0..1), sis (0..1)
const LOOK := {"acik": [0.0, 0.0, 0.0, 0.0], "parcali": [0.35, 0.0, 0.0, 0.0], "bulut": [0.85, 0.0, 0.0, 0.06], "yagmur": [0.95, 0.5, 0.0, 0.16], "saganak": [1.0, 1.0, 0.0, 0.3],
	"kar": [0.95, 0.0, 0.5, 0.24], "tipi": [1.0, 0.0, 1.0, 0.52], "sis": [0.8, 0.0, 0.0, 0.85]}

static func season(day := -1) -> int:
	return posmod((int(Game.s.day) if day < 0 else day) - 1, LONG * 4) / LONG

## Aynı kayıtta aynı günün havası hep aynıdır.
static func _roll(day: int, part: int, salt := 0) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(data().tohum), day, part, salt])
	r.randf()
	return r.randf()

static func data() -> Dictionary:
	if not Game.s.has("hava"):
		Game.s["hava"] = {"tohum": absi(hash([Game.s.get("name", ""), Game.s.day, Game.s.cash])) % 1000000, "islak": 0.0, "kar": 0.0, "an": Game.now()}
	return Game.s.hava

static var _plan := {}

## Dilimin havası. Aynı hava iki dilim sürebilir; ilk iki gün açıktır: oyuncu önce oyunu öğrensin.
static func kind(day: int, part: int) -> String:
	if part > 3:
		day += part / 4
		part = part % 4
	if day <= 2:
		return "parcali" if part == 2 else "acik"
	if _plan.get("t") != data().tohum:
		_plan = {"t": data().tohum}
	var k := day * 4 + part
	if _plan.has(k):
		return _plan[k]
	var got := ""
	if part > 0 and _roll(day, part, 1) < 0.45:
		got = kind(day, part - 1)
	else:
		var odds: Dictionary = ODDS[season(day)]
		var sum := 0.0
		for q in odds:
			sum += odds[q]
		var at := _roll(day, part) * sum
		for q in odds:
			at -= odds[q]
			if at <= 0:
				got = q
				break
	# Sis gece ve sabah çöker, öğlen dağılır.
	if got == "sis" and part >= 2:
		got = "bulut" if part == 2 else "parcali"
	_plan[k] = got
	return got

static func temp(day: int, part: int) -> int:
	if part > 3:
		day += part / 4
		part = part % 4
	var k := kind(day, part)
	var t: float = WARM[season(day)][part] + (_roll(day, 0, 2) - 0.5) * 7.0
	if k in ["kar", "tipi"]:
		t = minf(t, 0.0)
	elif k in ["yagmur", "saganak"]:
		t = maxf(t - 2.0, 2.0)
	return roundi(t)

static func part_at(mins: float) -> int:
	return int(mins / 360.0)

static func now_kind() -> String:
	return kind(Game.s.day, part_at(Game.s.time))

## Hava birden değişmez: dilimin ilk kırk dakikasında öncekinden yenisine döner. [bulut, yağmur, kar, sis]
static func look() -> Array:
	if force != "":
		return LOOK[force]
	var t: float = Game.s.time
	var p := part_at(t)
	var b: Array = LOOK[kind(Game.s.day, p)]
	var k := clampf((t - p * 360.0) / 40.0, 0, 1)
	if k >= 1.0:
		return b
	var a: Array = LOOK[kind(Game.s.day, p - 1) if p > 0 else kind(Game.s.day - 1, 3)]
	return range(4).map(func(i): return lerpf(a[i], b[i], smoothstep(0.0, 1.0, k)))

static var force := "" # sınama ve vitrin için
static func degrees() -> float:
	if force != "":
		return -2.0 if force in ["kar", "tipi"] else 12.0
	var t: float = Game.s.time
	var p := part_at(t)
	return lerpf(temp(Game.s.day, p), temp(Game.s.day, p + 1), clampf(t / 360.0 - p, 0, 1))

## Yolun hâli oyun saatiyle yürür. Gece uykusu gibi uzun atlamalar da yarım saatlik adımlarla hesaplanır.
static func tick() -> void:
	var d := data()
	var to := Game.now()
	if to - float(d.an) > 4320.0 or to < float(d.an):
		d.an = to - 4320.0 if to - float(d.an) > 4320.0 else to
	while to - float(d.an) > 0.01:
		var dt := minf(30.0, to - float(d.an))
		var mid: float = d.an + dt / 2
		var day := int(mid / 1440.0)
		var p := int(fmod(mid, 1440.0) / 360.0)
		var l: Array = LOOK[kind(day, p)] if force == "" else LOOK[force]
		var deg := float(temp(day, p))
		if l[1] > 0:
			d.islak = minf(1.0, d.islak + dt / 25.0 * l[1])
		else:
			d.islak = maxf(0.0, d.islak - dt / (70.0 if l[0] < 0.5 else 130.0) * (0.25 if deg <= 0 else 1.0))
		if l[2] > 0:
			d.kar = minf(1.0, d.kar + dt / 150.0 * l[2])
			d.islak = maxf(d.islak, 0.35)
		elif deg > 0:
			var melt := dt * (0.0004 * deg + (0.002 if l[1] > 0 else 0.0))
			if d.kar > 0:
				d.islak = maxf(d.islak, 0.55)
			d.kar = maxf(0.0, d.kar - melt)
		d.an += dt

static func wet() -> float:
	return data().islak

static func snow() -> float:
	return data().kar

static func raining() -> float:
	return look()[1]

static func snowing() -> float:
	return look()[2]

## Islak yol gece donar: karı kalmamış yolda bile buz olabilir.
static func icy() -> float:
	return clampf(wet() * 1.4 - 0.2, 0, 1) * clampf((0.5 - degrees()) / 3.0, 0, 1) * (1.0 - clampf(snow() * 2.0, 0, 1) * 0.5)

## Yerdeki kar: dağda yükseldikçe artar, kışın zirvede hiç kalkmaz (dag.gdshader ile aynı).
static func snow_at(p: Vector3) -> float:
	if not Dag.here(p):
		return snow()
	var n := Dag.doruk(p)
	var u := Dag.line(n)
	var h := Dag.height(p)
	return clampf(snow() * (1.0 + h * 0.012) + Dag.peak(n) * smoothstep(u.x, u.y, h), 0.0, 1.3)

## Tuzlanan yollar: çevre yolu, sahil yolu ve büyük caddeler. Karda herkes buradan gidebilir.
static func salted(world: World, p: Vector3) -> bool:
	if Dag.here(p):
		return false
	var c := world.cell_of(p)
	if not world.is_road(c):
		return false
	return World.TOWN[c.y][c.x] == "=" or c.y in [19, 27] or c.x in [22, 38, 65]

## Lastiğin tuttuğu oran: kuru asfalt 1. v: hız (m/s), chain: zincir takılı, lug: arazi lastiği.
static func hold(world: World, p: Vector3, v := 0.0, chain := false, lug := 0.0) -> float:
	var h := 1.0 - 0.2 * wet()
	# Sağanakta yol göllenir: hızlıyken lastik suyun üstüne çıkar.
	h -= 0.22 * raining() * wet() * smoothstep(19.0, 31.0, v)
	var s := snow_at(p)
	var tuz := salted(world, p)
	if tuz:
		s *= 0.15
	if s > 0.02:
		var on_snow := 0.3 + 0.13 * lug
		if chain:
			on_snow = 0.66
		h = lerpf(h, on_snow, smoothstep(0.02, 0.35, s))
	elif chain:
		h *= 0.86 # zincir kuru yolda tutmaz, takırdar
	var ice := icy() * (0.12 if tuz else 1.0)
	return lerpf(h, 0.5 if chain else 0.2 + 0.05 * lug, ice)

## Arabanın çekişli tekerlerinde zincir var mı?
static func chained(c: Dictionary) -> bool:
	return int(c.get("zincir", 0)) > 0

## Trafik havaya göre ağırlaşır.
static func pace() -> float:
	var l := look()
	return clampf(1.0 - 0.14 * wet() - 0.16 * l[1] - 0.34 * smoothstep(0.02, 0.4, snow()) - 0.22 * l[3] - 0.2 * icy(), 0.42, 1.0)

static func warn() -> String:
	if icy() > 0.5:
		return "Yolda gizli buz var"
	if snow() > 0.25:
		return "Yollar karlı, ana caddeler tuzlandı"
	if look()[3] > 0.6:
		return "Görüş düşük, farları yak"
	if raining() > 0.7:
		return "Sağanak: hızlı gidersen lastik suyun üstüne çıkar"
	if wet() > 0.4:
		return "Yollar ıslak, fren mesafesi uzadı"
	return ""

## Telefondaki tahmin: yarın çoğu kez tutar, üç gün sonrası yazı tura gibidir. [ad, derece, tür]
static func forecast(day: int, part: int) -> Array:
	var far := maxi(0, day - int(Game.s.day))
	var k := kind(day, part)
	if far > 0 and _roll(day, part, 40 + far) < [0.0, 0.12, 0.25, 0.36][mini(far, 3)]:
		k = kind(day, part + (1 if _roll(day, part, 50) < 0.5 else 2))
		if k == "sis" and part >= 2:
			k = "bulut"
	return [NAMES[k], temp(day, part) + roundi((_roll(day, part, 60 + far) - 0.5) * 2.5 * far), k]

## Ağaçlar güz boyunca sararır, baharda yeşerir.
static func autumn() -> float:
	var k: float = (posmod(int(Game.s.day) - 1, LONG) + Game.s.time / 1440.0) / LONG
	return [clampf(k * 1.3, 0.1, 1.0), 0.95, clampf(0.6 - k * 2.5, 0.0, 1.0), 0.0][season()]

## Gölgelendiricilere giden sayılar: x ıslak, y kar, z bulut, w yağmur.
static func paint(env: Environment, sun: DirectionalLight3D, street := true) -> void:
	var l := look() if street else [0.0, 0.0, 0.0, 0.0]
	RenderingServer.global_shader_parameter_set("hava", Vector4(wet(), snow(), l[0], l[1]) if street else Vector4.ZERO)
	if not street:
		return
	var night := Game.night()
	sun.light_energy *= 1.0 - 0.97 * smoothstep(0.2, 0.95, l[0])
	env.background_energy_multiplier *= 1.0 - 0.28 * l[0]
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.56, 0.58, 0.60) * lerpf(1.0, 0.16, sqrt(night)), l[0])
	var grey := Color("b7bfc6").lerp(Color("dfe5ea"), smoothstep(0.0, 0.5, l[2]))
	env.fog_light_color = env.fog_light_color.lerp(grey.lerp(Color("1b1917"), sqrt(night)), smoothstep(0.2, 0.9, l[0]))
	env.fog_sun_scatter = maxf(env.fog_sun_scatter * (1.0 - l[0]), 0.0015) # sıfıra inmez: world.gd'deki nota bak
	env.fog_density = lerpf(env.fog_density, 0.97, smoothstep(0.0, 0.6, l[3]))
	env.fog_depth_begin = lerpf(35.0, 3.0, sqrt(l[3]))
	env.fog_depth_end = lerpf(800.0, 75.0, pow(l[3], 0.42))
	env.fog_sky_affect = smoothstep(0.1, 0.8, l[3])
