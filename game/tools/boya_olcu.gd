extends Node
## İki renkli boya ve dövme için her modelin ölçüsü: [bel çizgisi y, ön cam dibi x, arka cam dibi x, tavan başı x, tavan sonu x, kaput y].
## godot --headless --path . res://tools/boya_olcu.tscn > ...; çıkan satırlar CarMeta değil, scripts/boya.gd içindeki OLCU'ya yazılır.
func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	for k in Data.MODELS:
		var c := Car.new().build({"id": 1, "model": k, "color": "Beyaz", "defects": [], "mods": {}})
		add_child(c)
		var g := []
		var b := []
		for m: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
			var glass: bool = m.material_override == c.glass
			if not glass and not m.material_override in c.paints.values() or not m.is_visible_in_tree():
				continue
			var t := c.chassis.global_transform.affine_inverse() * m.global_transform
			for i in m.mesh.get_surface_count():
				for v in m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					(g if glass else b).append(t * v)
		var d: Dictionary = CarMeta.M[k]
		var ys := g.filter(func(v): return absf(v.z) > d.side * 0.72).map(func(v): return v.y)
		ys.sort()
		var belt: float = ys[int(ys.size() * 0.06)] if ys.size() > 10 else d.top * 0.66
		var mid := g.filter(func(v): return absf(v.z) < d.side * 0.5 and v.y > belt - 0.1).map(func(v): return v.x)
		mid.sort()
		var roof := b.filter(func(v): return v.y > d.top - 0.11 and absf(v.z) < d.side * 0.6).map(func(v): return v.x)
		roof.sort()
		var f: float = mid[-1] if mid.size() else d.cabin_f
		var hood := b.filter(func(v): return v.x > f + 0.15 and v.x < d.front - 0.35 and absf(v.z) < 0.4 and v.y > belt - 0.45).map(func(v): return v.y)
		hood.sort()
		print("OLCU \"%s\": [%.2f, %.2f, %.2f, %.2f, %.2f, %.2f]," % [k, belt, f, mid[0] if mid.size() else d.cabin_r, roof[-1] if roof.size() else 0.0, roof[0] if roof.size() else -1.0, hood[hood.size() * 3 / 4] if hood.size() else 0.0])
		c.free()
	get_tree().quit()
