extends Node3D
## Ayaklar yerde mi? Gerçek kullanım: hareket geçişleri ve jestler. En alçak ayağın yerden yüksekliği (cm).
func low(h: Human) -> float:
	var m := 9.0
	for n in ["Bip01 L Foot", "Bip01 R Foot", "Bip01 L Toe0", "Bip01 R Toe0"]:
		var i := h.sk.find_bone(n)
		m = minf(m, (h.global_transform.affine_inverse() * h.sk.global_transform * h.sk.get_bone_global_pose(i)).origin.y - h.sk.get_bone_global_rest(i).origin.y)
	return m * 100

func _ready() -> void:
	var bad := 0
	for who in ["oyuncu", "nurten", "y4"]:
		var h := Human.new()
		add_child(h)
		h.build(who)
		var log := {}
		for turn in 3:
			for a in ["dur", "yuru", "bak", "evet", "dur2", "hayir", "yuru2", "omuz", "konus", "gez", "dur", "bekle", "mesaj", "dur"]:
				if a in ["evet", "hayir", "omuz"]:
					h.speed = 0
					h.gesture(a)
				elif a.begins_with("yuru") or a == "gez":
					h.walk = a
					h.speed = 1.2
				else:
					h.speed = 0
					h.pose = a
				var hi := -99.0
				var at := 0
				for f in 150:
					h.step(1 / 60.0)
					var l := low(h)
					if absf(l) > hi:
						hi = absf(l)
						at = f
				log[a] = maxf(log.get(a, 0), hi)
				if hi > 3:
					bad += 1
					print("  ", who, " ", a, " kare ", at, " ", snappedf(hi, 0.1))
		print(who, " ", log)
	print("AYAKLAR YERDE" if bad == 0 else "BOZUK: %d" % bad)
	get_tree().quit()
