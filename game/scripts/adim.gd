class_name Adim
extends Node
## Ayak sesleri: gerçek kayıtlar. Ayak yere değdiği anda çalar; her adım başka bir kayıttır, zemin değişince sesi de değişir.

const SETS := {"yol": 6, "asfalt": 6, "ic": 8, "cim": 5}
const LOUD := {"yol": -9.0, "asfalt": -10.0, "ic": -8.0, "cim": -9.0}
var bank := {}
var pool := []
var next := 0
var old := {}
var count := 0
var surface := ""

func _ready() -> void:
	for k in SETS:
		bank[k] = range(SETS[k]).map(func(i): return load("res://audio/adim/%s%d.ogg" % [k, i]))
	for i in 5:
		var p := AudioStreamPlayer.new()
		p.bus = "Sahne"
		add_child(p)
		pool.append(p)

## speed: m/sn; far: kulağa uzaklık (m). Kendi adımın 0'dır.
func hit(kind: String, speed: float, far := 0.0) -> void:
	count += 1
	surface = kind
	if not Game.s.sound or far > 16:
		return
	var i := randi() % int(SETS[kind])
	if i == old.get(kind, -1):
		i = (i + 1) % int(SETS[kind])
	old[kind] = i
	var p: AudioStreamPlayer = pool[next]
	next = (next + 1) % pool.size()
	p.stream = bank[kind][i]
	p.pitch_scale = randf_range(0.93, 1.07) * lerpf(0.97, 1.05, clampf((speed - 1.2) / 3.0, 0, 1))
	p.volume_db = LOUD[kind] + randf_range(-2.0, 1.0) + lerpf(-4.0, 3.0, clampf((speed - 0.8) / 3.4, 0, 1)) - far * 1.5
	p.play()
