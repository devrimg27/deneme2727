extends Node
## Sürüşte gerçekten çıkan motor sesini kaydeder: orijinal ve özel motorlar aynı yolda sürülür. SES=klasör
var m
func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	Store.owned = ["motor"]
	Game.s.tips = ["drive", "welcome", "smoke"]
	m = load("res://main.tscn").instantiate()
	add_child(m)
	m.ctl.auto = true
	var c := Game.make_car()
	c.merge({"model": "ruzgar", "defects": [], "known": [], "fuel": 100}, true)
	c.erase("engine")
	c.erase("exhaust")
	Game.s.garage = [c]
	var rec := AudioEffectRecord.new()
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Motor"), rec)
	for id in ["", "fisek", "boga", "anka"]:
		Game.set_special(c, "engine", id)
		m.start_drive(c)
		m.modal.visible = false
		m.ctl.on = true
		await get_tree().create_timer(0.3).timeout
		for inside in [false, true]:
			# Aynı devir ve gaz: fark yalnız motordan gelsin.
			m.set_process(false)
			m.set_physics_process(false)
			rec.set_recording_active(true)
			var t := 0.0
			while t < 2.4:
				var dt := get_process_delta_time()
				t += dt
				m.voice.update(1500.0 + 1700.0 * t, 0.8, true, inside, dt)
				await get_tree().process_frame
			rec.set_recording_active(false)
			rec.get_recording().save_to_wav(OS.get_environment("SES") + "/%s_%s.wav" % [id if id != "" else "orijinal", "ic" if inside else "dis"])
			print(id, " ", m.voice.layers[0].stream.resource_path, " ", m.voice.is_processing())
		m.set_process(true)
		m.set_physics_process(true)
	get_tree().quit()
