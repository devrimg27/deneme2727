class_name Voice extends Node
## Motor ve egzoz sesi: motorun üç devir kaydı birbirine geçer, egzoz kendi süzgecinden geçirir.

const RPMS := {"dizel": [850.0, 2000.0, 3800.0]}

var layers: Array[AudioStreamPlayer] = []
var pops: AudioStreamPlayer
var bus := ""
var base: Array = [950.0, 2800.0, 5600.0]
var tone := 1.0
var ex: Dictionary = Data.EXHAUSTS.stok
var varex := false
## Takılan motorun sesi egzozda kaybolmasın: en az bu kadar tiz geçer (Hz), bu kadar yükselir (dB). Orijinal motorda ikisi de 0.
var clear := 0.0
var lift := 0.0
var low: AudioEffectLowPassFilter
var dist: AudioEffectDistortion
var body: AudioEffectEQ6
var last_gas := 0.0
var pop_t := 0.0
var volume := 0.0
var _burst := 0

func _init(name_ := "Motor") -> void:
	bus = name_
	for i in 3:
		layers.append(AudioStreamPlayer.new())
		layers[i].bus = bus
		add_child(layers[i])
	pops = AudioStreamPlayer.new()
	pops.bus = bus
	add_child(pops)
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, bus)
		if AudioServer.get_bus_index("Sahne") >= 0:
			AudioServer.set_bus_send(i, "Sahne")
		AudioServer.add_bus_effect(i, AudioEffectEQ6.new())
		AudioServer.add_bus_effect(i, AudioEffectDistortion.new())
		AudioServer.add_bus_effect(i, AudioEffectLowPassFilter.new())
	body = AudioServer.get_bus_effect(i, 0)
	dist = AudioServer.get_bus_effect(i, 1)
	low = AudioServer.get_bus_effect(i, 2)

## Arabanın öbür sesleri de kendine göredir: ağır arabanın kapısı tok kapanır, büyük motorun marşı kalın basar.
static func trait_of(model: String) -> Dictionary:
	var q: Dictionary = Data.MODELS.get(model, Data.MODELS.ruzgar)
	var own := float(absi(hash(model)) % 100) / 100.0 - 0.5
	var heavy := clampf((float(q.kg) - 750.0) / 1800.0, 0, 1)
	var big: float = {"hava": 1.14, "i3": 1.16, "i4": 1.05, "i4eski": 0.98, "i4t": 1.04, "i5": 1.0, "v6": 0.95, "i6": 0.97, "v8": 0.86, "v10": 0.92, "dizel": 0.8}.get(q.voice, 1.0)
	return {"start": big + own * 0.07, "door": 1.22 - heavy * 0.46 + own * 0.08, "tick": 1.0 + own * 0.5, "tool": 1.0 + own * 0.3}

static func horn_of(model: String) -> AudioStream:
	var p := "res://audio/korna/%s.wav" % model
	return load(p if ResourceLoader.exists(p) else "res://audio/korna.wav")

static func voice_of(c: Dictionary) -> String:
	var e := Game.engine(c)
	return Data.ENGINES[e].voice if Data.ENGINES.has(e) else Data.MODELS[heart(c)].voice

## Motoru hangi modelden? Hurdadan başka motor takılmış olabilir.
static func heart(c: Dictionary) -> String:
	return c.get("swap", {}).get("model", c.model)

func setup(c: Dictionary, exhaust := "") -> void:
	# Dinletme sürerken yola çıkılırsa iki ses birbirine karışmasın.
	if _tw:
		_tw.kill()
		set_process(false)
	stop()
	var e := Game.engine(c)
	var own: bool = Data.ENGINES.has(e)
	var top: bool = own and Data.ENGINES[e].has("pack")
	clear = 5200.0 if top else (2600.0 if own else 0.0)
	lift = 4.0 if top else (2.0 if own else 0.0)
	var v := voice_of(c)
	# Orijinal motorda her arabanın kendi kaydı var; takılan motorda o motorun sesi.
	var file: String = v if own else "m_" + heart(c)
	base = RPMS.get(v, [950.0, 2800.0, 5600.0])
	# Aynı motor her arabada biraz başka duyulur.
	tone = (Data.MODELS[c.model].tone if own else 1.0 + (Data.MODELS[heart(c)].tone - 1.0) * 0.5) * (1.0 + (int(c.get("id", 0)) * 37 % 11 - 5) * 0.006)
	ex = Data.EXHAUSTS[exhaust if exhaust != "" else Game.exhaust(c)]
	varex = ex == Data.EXHAUSTS.varex
	for i in 3:
		var w: AudioStreamWAV = load("res://audio/motor/%s_%d.wav" % [file, i])
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
		layers[i].stream = w
	dist.mode = AudioEffectDistortion.MODE_ATAN
	dist.drive = ex.drive
	dist.post_gain = -ex.drive * 9.0
	dist.keep_hf_hz = 5000
	# EQ bantları: 32, 100, 320, 1000, 3200, 10000 Hz
	var hz := [32.0, 100.0, 320.0, 1000.0, 3200.0, 10000.0]
	for i in 6:
		var d: float = absf(log(hz[i] / float(ex.body)) / log(3.2))
		body.set_band_gain_db(i, maxf(0.0, 1.3 - d) * 6.0 + ([-4.0, -3.0, 0.0, 5.0, 5.0, 2.0][i] if clear > 2600 else ([0.0, 0.0, 0.0, 3.0, 2.0, 0.0][i] if clear > 0 else 0.0)))

## gas 0..1, cabin: içeriden daha boğuk.
func update(rpm: float, gas: float, on: bool, cabin := false, delta := 0.016) -> void:
	on = on and Game.s.get("sound", true)
	if not on:
		if layers[0].playing:
			stop()
		return
	if not layers[0].playing:
		for p in layers:
			p.play()
	var k := clampf((rpm - base[0]) / (base[1] - base[0]), 0, 1) + clampf((rpm - base[1]) / (base[2] - base[1]), 0, 1)
	var open := 1.0
	if varex:
		open = clampf(gas * 1.4 + (rpm - 3500.0) / 3000.0, 0.15, 1.0)
	var db: float = lerpf(-19.0, -8.5, clampf(gas * 0.75 + rpm / 24000.0, 0, 1)) + ex.loud * (open if varex else 1.0) - ((1.0 if clear > 0 else 3.0) if cabin else 0.0) + lift + volume
	for i in 3:
		var w := maxf(0.0, 1.0 - absf(k - i))
		layers[i].volume_db = db + linear_to_db(maxf(sqrt(w), 0.0001))
		layers[i].pitch_scale = clampf(rpm / base[i] * tone, 0.3, 3.2)
	low.cutoff_hz = clampf(maxf(ex.cut * open, clear) * (0.55 + 0.6 * gas + rpm / 12000.0) * ((0.8 if clear > 0 else 0.6) if cabin else 1.0), 350.0, 11000.0)
	pop_t -= delta
	if last_gas > 0.6 and gas < 0.2 and rpm > 3400 and randf() < ex.pop * 1.3:
		_burst = randi_range(1, 4)
		pop_t = 0.08
	if _burst > 0 and pop_t <= 0:
		_burst -= 1
		pop_t = randf_range(0.05, 0.18)
		pop(db + 5.0)
	last_gas = gas

func pop(db := -6.0) -> void:
	pops.stream = load("res://audio/motor/pat%d.wav" % randi_range(0, 2))
	pops.pitch_scale = randf_range(0.85, 1.2)
	pops.volume_db = db
	pops.play()

func stop() -> void:
	for p in layers:
		p.stop()

var _tw: Tween
var demo_rpm := 900.0
var demo_gas := 0.0

## Mağazada dinletmek için: rölanti, iki gaz, bırak.
## Hurdadaki motor akü bağlanıp çalıştırılır. Yorgunsa tekler, devri oynar, patlatır.
func bench(model: String, tired: bool) -> void:
	setup({"model": model, "id": 0})
	if _tw:
		_tw.kill()
	demo_rpm = 300.0
	demo_gas = 0.3
	_tw = create_tween()
	var way := [[950, 0.0, 0.8], [950, 0.0, 1.0], [3400, 1.0, 0.6], [1500, 0.0, 0.6], [950, 0.0, 1.4]]
	if tired:
		way = [[1000, 0.2, 0.7], [520, 0.0, 0.18], [1050, 0.3, 0.16], [600, 0.0, 0.2], [980, 0.1, 0.15], [480, 0.0, 0.22], [2300, 1.0, 0.5], [1100, 0.1, 0.16], [2100, 0.9, 0.2], [700, 0.0, 0.3], [1000, 0.2, 0.15], [500, 0.0, 0.25], [860, 0.1, 0.2], [420, 0.0, 0.5]]
	for q in way:
		_tw.tween_callback(func():
			demo_gas = q[1]
			if tired and q[0] in [520, 1100, 700]:
				pop(-9.0))
		_tw.tween_property(self, "demo_rpm", float(q[0]), q[2])
	_tw.tween_callback(stop)
	_tw.tween_callback(set_process.bind(false))
	set_process(true)

func demo(c: Dictionary, exhaust := "") -> void:
	setup(c, exhaust)
	if _tw:
		_tw.kill()
	demo_rpm = 900.0
	demo_gas = 0.0
	_tw = create_tween()
	for q in [[950, 0.0, 0.7], [4300, 1.0, 0.45], [1500, 0.0, 0.7], [6300, 1.0, 0.9], [6400, 1.0, 0.35], [950, 0.0, 1.3], [900, 0.0, 0.5]]:
		_tw.tween_callback(func(): demo_gas = q[1])
		_tw.tween_property(self, "demo_rpm", float(q[0]), q[2])
	_tw.tween_callback(stop)
	_tw.tween_callback(set_process.bind(false))
	set_process(true)

func _ready() -> void:
	set_process(false)

func _process(delta: float) -> void:
	update(demo_rpm, demo_gas, true, false, delta)
