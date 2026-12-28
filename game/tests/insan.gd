extends Node3D
## Gövde iskelete bağlı mı? Bağlı değilse iskelet yürür ama ekranda kollar açık donar, insan yürümeden kayar.
func _ready() -> void:
	var bad := 0
	var n := 0
	for f in ResourceLoader.list_directory("res://models/insan"):
		var who := f.trim_suffix(".glb")
		if not f.ends_with(".glb") or who.begins_with("hareket"):
			continue
		var h := Human.new()
		add_child(h)
		h.build(who)
		n += 1
		var tied := 0
		for m: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
			if m.skin != null and m.get_node_or_null(m.skeleton) == h.sk and m.get_skin_reference() != null:
				tied += 1
		# Yürürken el iner, ayak ileri geri gider.
		h.speed = 1.2
		var lo := 9.0
		var hi := -9.0
		for i in 90:
			h.step(1 / 30.0)
			var z := h.sk.get_bone_global_pose(h.sk.find_bone("Bip01 L Foot")).origin.z
			lo = minf(lo, z)
			hi = maxf(hi, z)
		if tied == 0 or hi - lo < 0.4:
			bad += 1
			print("HATA: ", who, " bağlı gövde ", tied, ", adım ", snappedf(hi - lo, 0.01))
		h.free()
	if n < 15:
		bad += 1
		print("HATA: yalnız ", n, " insan bulundu")
	print("İNSANLAR YÜRÜYOR (%d)" % n if bad == 0 else "BOZUK: %d" % bad)
	get_tree().quit(1 if bad else 0)
