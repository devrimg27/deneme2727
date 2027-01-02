extends Node
## Bir binanın dibinde durunca ayrıntılı hâli görünmeli (dükkânı, tabelası olan), hiçbir uzaklıkta bina kaybolmamalı.
## Her görüntü ayarında, bütün sokaklardan bakılır.
const LEVELS := [1.0, 0.85, 0.7, 0.55, 0.36]
const NEAR := 14.0 # kaldırımdan ve karşı şeritten

func _ready() -> void:
	var w := World.new()
	add_child(w)
	w.town()
	var eyes := []
	for y in World.TOWN.size():
		for x in World.TOWN[y].length():
			if w.is_road(Vector2i(x, y)):
				eyes.append(w.town_pos(x, y) + Vector3(0, 2.5, 0))
	var near := {}
	var mid := {}
	var far := []
	for q in w.blocks_far:
		var m: MeshInstance3D = q[0]
		match q[1]:
			0: near[String(m.name).trim_prefix("p_")] = m
			1: mid[String(m.name).trim_prefix("p_M")] = m
			2: far.append(m)
	print("göz ", eyes.size(), " ayrıntılı ", near.size(), " orta ", mid.size(), " kaba ", far.size())
	var plain := 0
	var gone := 0
	for k in LEVELS:
		w.detail(k)
		for id in near:
			var m: MeshInstance3D = near[id]
			var b: AABB = m.global_transform * (m.custom_aabb if m.custom_aabb.has_volume() else m.get_aabb())
			var c := b.get_center()
			# Bu karoyu içine alan kaba küme
			var group: MeshInstance3D = null
			if mid.has(id):
				for f: MeshInstance3D in far:
					if f.get_meta("members", []).has(id):
						group = f
			for e: Vector3 in eyes:
				var d := e.distance_to(c)
				if d > 330:
					continue
				var close := e.clamp(b.position, b.end).distance_to(e)
				var on := d < m.visibility_range_end
				if close < NEAR and not on:
					plain += 1
					if plain < 6:
						print("  sade kaldı ", id, " ayar ", k, " uzak ", snappedf(close, 1))
				if mid.has(id) and not on:
					var h: MeshInstance3D = mid[id]
					var there := d >= h.visibility_range_begin and d < h.visibility_range_end
					if group:
						var gd := e.distance_to((group.global_transform * group.get_aabb()).get_center())
						there = there or gd >= group.visibility_range_begin
					if not there:
						gone += 1
						if gone < 6:
							print("  kayboldu ", id, " ayar ", k, " uzak ", snappedf(d, 1), " küme ", group)
	print("yakında sade kalan ", plain, " kaybolan ", gone)
	print("SONUÇ: HEPSİ GEÇTİ" if plain + gone == 0 else "HATA %d yerde yakındaki bina sade, %d yerde bina yok" % [plain, gone])
	get_tree().quit(mini(plain + gone, 100))
