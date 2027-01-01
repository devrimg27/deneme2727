class_name Ortam
extends Node
## Çevrenin sesi: her ses kendi yerinden gelir, uzaklaştıkça kısılır, kulağın sağında mı solunda mı belli olur.
## Dışarının sesi "Dis" hattından geçer: kabinde camlar kapalıyken ve içeride boğuklaşır. Kapalı yerlerde "Sahne" hattı hafif yankılanır.

const DIR := "res://audio/ortam/"
const RUNNERS := 4 # aynı anda sesi duyulan trafik arabası
const EAR := 46.0
## Yankı: [ne kadar, oda büyüklüğü, sönme]
const ECHO := {"garage": [0.13, 0.42, 0.55], "usta": [0.15, 0.5, 0.5], "room": [0.06, 0.18, 0.8], "depot": [0.2, 0.65, 0.45], "cami": [0.3, 0.88, 0.35], "kilise": [0.34, 0.92, 0.3], "bank": [0.12, 0.45, 0.5], "shop": [0.08, 0.3, 0.7]}

var m: Node
var beds := {}
var runners := []
var spots := []
var shots: Array[AudioStreamPlayer3D] = []
var low: AudioEffectLowPassFilter
var verb: AudioEffectReverb
var bus := [0, 0]
var shut := 1.0 # 1 açık hava, 0 kapalı yer
var pick_t := 0.0
var next := {"hurda": 2.0, "usta": 3.0, "kopek": 14.0}
var turn := 0

## Ses hatları: Dis (dışarıdan gelen) -> Sahne (yankı) -> Master
static func lines() -> void:
	for q in [["Sahne", "Master"], ["Dis", "Sahne"]]:
		if AudioServer.get_bus_index(q[0]) >= 0:
			continue
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, q[0])
		AudioServer.set_bus_send(i, q[1])
		if q[0] == "Dis":
			AudioServer.add_bus_effect(i, AudioEffectLowPassFilter.new())
		else:
			var v := AudioEffectReverb.new()
			v.hipass = 0.12
			v.spread = 0.8
			AudioServer.add_bus_effect(i, v)

static func clip(n: String, loop := false) -> AudioStreamOggVorbis:
	var s: AudioStreamOggVorbis = load(DIR + n + ".ogg")
	s.loop = loop
	return s

func setup(main: Node) -> void:
	m = main
	lines()
	bus = [AudioServer.get_bus_index("Dis"), AudioServer.get_bus_index("Sahne")]
	low = AudioServer.get_bus_effect(bus[0], 0)
	verb = AudioServer.get_bus_effect(bus[1], 0)
	for k in ["sehir", "kus", "bocek"]:
		var p := AudioStreamPlayer.new()
		p.stream = clip(k, true)
		p.bus = "Dis"
		p.volume_db = -60
		add_child(p)
		beds[k] = p
	for i in RUNNERS:
		runners.append({"p": _at(7.0, EAR + 10.0), "car": null, "d": 0.0, "k": 1.0})
	for i in 6:
		shots.append(_at(9.0, 95.0))

func _at(size: float, far: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "Dis"
	p.unit_size = size
	p.max_distance = far
	p.panning_strength = 1.3
	add_child(p)
	return p

## Bir kerelik ses, olduğu yerden.
func shot(s: AudioStream, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	if not Game.s.get("sound", true):
		return
	var p := shots[turn]
	turn = (turn + 1) % shots.size()
	p.global_position = at + Vector3(0, 1.2, 0)
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()

## Dışarısı ne kadar açık? 1 sokakta, kabinde cam açıkken arada, kapalıyken az, içeride en az.
func _open() -> float:
	if m.world_kind != "town":
		return 0.0
	if m.screen == "drive" and m.cabin:
		return 0.72 if m.ctl.window else 0.3
	return 1.0

func step(dt: float) -> void:
	var on: bool = Game.s.get("sound", true) and not m.screen in ["tanit", "race", "job"]
	shut = lerpf(shut, _open(), minf(1, dt * 4))
	low.cutoff_hz = lerpf(420, 19000, pow(shut, 2.2))
	AudioServer.set_bus_effect_enabled(bus[0], 0, shut < 0.97)
	AudioServer.set_bus_volume_db(bus[0], lerpf(-16, 0, shut))
	var e: Array = ECHO.get(m.world_kind, [0.0, 0.3, 0.5])
	AudioServer.set_bus_effect_enabled(bus[1], 0, e[0] > 0)
	if e[0] > 0:
		verb.wet = e[0]
		verb.room_size = e[1]
		verb.damping = e[2]
	# Şehrin uğultusu gündüz, kuş sabah, böcek gece. İçeride de hafiften duyulur.
	var night: float = Game.night()
	var h: float = Game.s.time / 60.0
	var inner: float = 1.0 if m.world_kind in ["town", "garage", "usta", "room"] else 0.35
	var ezan: float = 0.45 if m.ezan.playing() else 1.0
	_bed("sehir", lerpf(0.55, 0.16, night) * inner * ezan if on else 0.0, dt)
	_bed("kus", (1.0 - night) * (0.6 if h < 10.5 else 0.24) * inner * ezan if on else 0.0, dt)
	_bed("bocek", night * 0.6 * inner * ezan if on else 0.0, dt)
	if on and m.world_kind == "town" and m.town:
		_traffic(dt)
		_places(dt)
	else:
		for r in runners:
			r.car = null
			r.p.stop()

func _bed(k: String, v: float, dt: float) -> void:
	var p: AudioStreamPlayer = beds[k]
	var now := db_to_linear(p.volume_db)
	now = lerpf(now, v, minf(1, dt * 1.5))
	if now < 0.01 and v < 0.01:
		p.stop()
		return
	p.volume_db = linear_to_db(maxf(now, 0.002))
	if not p.playing:
		p.play(randf() * 8.0)

## En yakın dört trafik arabası: kendi motor kaydı, hızına göre devir, yaklaşırken tiz uzaklaşırken pes.
func _traffic(dt: float) -> void:
	var ear: Vector3 = m.cam.global_position
	pick_t -= dt
	if pick_t <= 0:
		pick_t = 0.35
		var near := []
		for a in m.town.city.traffic:
			if a.car and not a.get("siren", false):
				var d: float = ear.distance_to(a.pos)
				if d < EAR:
					near.append([d, a])
		near.sort_custom(func(x, y): return x[0] < y[0])
		near = near.slice(0, RUNNERS).map(func(q): return q[1])
		for r in runners:
			if r.car and not near.any(func(a): return is_same(a, r.car)):
				r.car = null
				r.p.stop()
		for a in near:
			if runners.any(func(r): return r.car != null and is_same(r.car, a)):
				continue
			for r in runners:
				if r.car == null:
					r.car = a
					r.d = ear.distance_to(a.pos)
					r.k = 1.0
					var f := "res://audio/motor/m_%s_0.wav" % a.c.model
					var w: AudioStreamWAV = load(f if ResourceLoader.exists(f) else "res://audio/motor/i4_0.wav")
					w.loop_mode = AudioStreamWAV.LOOP_FORWARD
					w.loop_begin = 0
					w.loop_end = int(w.get_length() * w.mix_rate)
					r.p.stream = w
					r.p.global_position = a.pos + Vector3(0, 0.6, 0)
					r.p.play(randf() * w.get_length())
					break
	for r in runners:
		if r.car == null:
			continue
		var at: Vector3 = r.car.pos + Vector3(0, 0.6, 0)
		r.p.global_position = at
		var d := ear.distance_to(at)
		var k := clampf(1.0 - (d - r.d) / maxf(dt, 0.001) / 340.0, 0.88, 1.14) # yaklaşma hızı
		r.k = lerpf(r.k, k, minf(1, dt * 6))
		r.d = d
		r.p.pitch_scale = (1.0 + absf(float(r.car.v)) * 0.085) * r.k
		r.p.volume_db = lerpf(-15, -5, clampf(absf(float(r.car.v)) / 12.0, 0, 1))

func _places(dt: float) -> void:
	if spots.is_empty():
		var c := _at(3.2, 30.0)
		c.stream = clip("kafe", true)
		c.global_position = Venue.cafe_mid() + Vector3(1.8, 1.4, 0)
		spots = [c]
	var ear: Vector3 = m.cam.global_position
	var work: bool = Game.s.time > 8 * 60 and Game.s.time < 19 * 60
	var cafe: AudioStreamPlayer3D = spots[0]
	var near: bool = ear.distance_to(cafe.global_position) < 30 and Game.s.time > 8 * 60 and Game.s.time < 23 * 60
	if near != cafe.playing:
		if near:
			cafe.play(randf() * 10)
		else:
			cafe.stop()
	for k in next:
		next[k] -= dt
	if next.hurda <= 0:
		next.hurda = randf_range(1.6, 5.0)
		if work and ear.distance_to(Hurda.AT) < 90:
			var grind := randf() < 0.25
			shot(clip("taslama%d" % (randi() % 2) if grind else "cekic%d" % (randi() % 6)), Hurda.AT + Vector3(randf_range(-9, 9), 0, randf_range(-7, 7)), -6.0 if grind else 0.0, randf_range(0.9, 1.1))
	if next.usta <= 0:
		next.usta = randf_range(4.0, 11.0)
		var at := World.new_pos(World.MECHANIC.x, World.MECHANIC.y)
		if work and ear.distance_to(at) < 70:
			shot(clip("tabanca%d" % (randi() % 3)), at, -5.0, randf_range(0.95, 1.05))
	if next.kopek <= 0:
		next.kopek = randf_range(25, 70)
		if Game.night() > 0.3 or randf() < 0.4:
			var a := randf() * TAU
			shot(clip("kopek%d" % (randi() % 5)), ear + Vector3(cos(a), 0, sin(a)) * randf_range(28, 50), -2.0, randf_range(0.85, 1.1))
