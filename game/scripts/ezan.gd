class_name Ezan
extends Node
## Vakit girince minareden ezan okunur. Gerçek ezan altı dakikadır; oyunda bir gün 24 dakika sürdüğü için ezan boyunca saat ağırlaşır, ezan hep yarım saatlik vakte sığar.

## Kısa: cümle bitince susar (saniye). Tam: kaydın hepsi.
const SHORT := 74.6
const FULL := 353.0
## Oyunda bir gün on beş dakika sürer; her vakit okunsa ezan hiç susmaz. İki sesli ezan arasında en az bu kadar gerçek saniye geçer.
const REST := 900.0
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
	return minf(1.0, SPAN / length()) if playing() else 1.0

func step(dt: float) -> void:
	var now: float = Game.s.time
	quiet = maxf(0.0, quiet - dt)
	# Yeni kayıt, yeni gün ya da zaman atlaması: geçmiş vakitler okunmaz.
	if day != Game.s.day or now < seen or now - seen > 12.0:
		day = Game.s.day
		seen = now
	for i in Game.VAKIT.size():
		if seen < Game.VAKIT[i][1] and now >= Game.VAKIT[i][1] and mode() != "kapali" and not playing():
			if quiet > 0:
				m.toast("%s vakti girdi." % Game.vakit_name(i), 2.5)
			else:
				call_out(i)
	seen = now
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
