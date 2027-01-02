class_name Ezan
extends Node
## Vakit girince minareden ezan okunur. Gerçek ezan altı dakikadır; oyunda bir gün 36 dakika sürdüğü için ezan boyunca saat ağırlaşır, ezan hep yarım saatlik vakte sığar.

## Kısa: cümle bitince susar (saniye). Tam: kaydın hepsi.
const SHORT := 74.6
const FULL := 353.0
## Her vakit okunsa ezan hiç susmaz. İki sesli ezan arasında en az bu kadar gerçek saniye geçer: günde en çok iki ezan.
const REST := 1200.0
## Ezan okunurken oyunda geçen dakika.
const SPAN := 22.0
var m: Node
var p: AudioStreamPlayer
var t := -1.0
var which := -1
var day := -1
var seen := -1.0
var fade := 0.0
var quiet := 0.0 # sıradaki sesli ezana kalan saniye

static func mode() -> String:
	return Game.s.get("ezan", "kisa")

static func length() -> float:
	return FULL if mode() == "tam" else SHORT

func playing() -> bool:
	return t >= 0

## Saatin hızı: ezan okunurken ağırlaşır.
func pace() -> float:
	return minf(1.0, SPAN / (length() * m.SPEED)) if playing() else 1.0

func step(dt: float) -> void:
	if m.town and m.town.park:
		m.town.park.quiet = playing()
	var now: float = Game.s.time
	quiet = maxf(0.0, quiet - dt)
	# Yeni kayıt, yeni gün ya da zaman atlaması: geçmiş vakitler okunmaz.
	if day != Game.s.day or now < seen or now - seen > 12.0:
		day = Game.s.day
		seen = now
	_bell(dt, now)
	for i in Game.VAKIT.size():
		if seen < Game.VAKIT[i][1] and now >= Game.VAKIT[i][1] and mode() != "kapali" and not playing():
			if quiet > 0:
				m.toast("%s vakti girdi." % Game.vakit_name(i), 2.5)
			else:
				call_out(i)
	seen = now

## Okunan ezan. Saat dursa da yürür: abdest alırken, pencere açıkken ses de sayaç da birlikte ilerler. Namaza durunca ezan biter.
func run(dt: float) -> void:
	if not playing():
		return
	t += dt
	if m.screen in ["race", "tanit", "job"] or mode() == "kapali":
		stop()
		return
	if m.cami.phase == "namaz":
		fade += dt / 2.0
	if t > length() or fade >= 1.0:
		stop()
		return
	p.volume_db = loud(m.cam.global_position.distance_to(Cami.center()) if m.world_kind == "town" else 90.0, m.world_kind != "town", m.screen == "drive") + linear_to_db(maxf(1.0 - fade, 0.001)) if Game.s.sound else -80.0

# --- Kilise çanı ---
## Sabah 10:00 ve akşamüstü 18:00. Ezan vakitlerine en az kırk dakika uzaktır; ezan okunurken zaten çalmaz.
const BELL := [600.0, 1080.0]
const GAP := 2.7
var bell: AudioStreamPlayer
var strokes := 0
var next_in := 0.0

func _bell(dt: float, now: float) -> void:
	for at in BELL:
		if seen < at and now >= at and Game.s.get("can", true):
			strokes = 10 if Game.weekday() == 6 else 6
			next_in = 0.0
	if strokes <= 0:
		return
	if playing() or m.screen in ["race", "tanit", "job"]:
		strokes = 0
		return
	if bell == null:
		bell = AudioStreamPlayer.new()
		bell.stream = load("res://audio/can.wav")
		bell.max_polyphony = 3
		add_child(bell)
	bell.volume_db = loud(m.cam.global_position.distance_to(Kilise.tower()) if m.world_kind == "town" else 90.0, m.world_kind != "town", m.screen == "drive") if Game.s.sound else -80.0
	next_in -= dt
	if next_in <= 0.0:
		next_in = GAP
		strokes -= 1
		bell.play()

## Uzaklaştıkça kısılır; içeride ve arabada daha boğuk gelir.
static func loud(d: float, inside: bool, car: bool) -> float:
	return -5.0 - 17.0 * clampf(log(maxf(d, 25.0) / 25.0) / log(16.0), 0, 1) - (6.0 if inside else 0.0) - (4.0 if car else 0.0)

func call_out(i: int) -> void:
	if p == null:
		p = AudioStreamPlayer.new()
		p.stream = load("res://audio/ezan.ogg")
		p.volume_db = -80
		add_child(p)
	which = i
	quiet = REST
	t = 0.0
	fade = 0.0
	p.play()
	m.toast("%s ezanı okunuyor." % Game.vakit_name(i), 3.5)

func stop() -> void:
	t = -1.0
	if p:
		p.stop()
