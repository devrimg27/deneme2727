extends SceneTree
## Şehir parçalarının çarpışma ızgarası: 0 asfalt, 1 kaldırım ya da çim, 2 engel.
## Çalıştır: godot --headless --path . -s tools/make_grid.gd
const N := 56
const T := 14.0

func _init() -> void:
	var out := "class_name TownGrid\n## tools/make_grid.gd üretir, elle değiştirme.\nconst N := %d\nconst G := {\n" % N
	for f in DirAccess.get_files_at("res://models/sehir"):
		if not f.ends_with(".glb"):
			continue
		var id := f.get_basename()
		var road := id.begins_with("road")
		var n: Node = load("res://models/sehir/" + f).instantiate()
		var fs: PackedVector3Array = n.find_children("*", "MeshInstance3D", true, false)[0].mesh.get_faces()
		var g := PackedByteArray()
		g.resize(N * N)
		for i in range(0, fs.size(), 3):
			var a := fs[i]
			var e1 := fs[i + 1] - a
			var e2 := fs[i + 2] - a
			# Engel: üçgenin bel hizasındaki yatay düzlemlerle kesişen çizgisi.
			for y in [0.5, 0.8, 1.1, 1.5]:
				var h: float = (y + (0.0 if road else 0.525)) / (T * (0.25 if road else 1.0))
				var cut := []
				for q in 3:
					var p := fs[i + q]
					var r := fs[i + (q + 1) % 3]
					if (p.y - h) * (r.y - h) < 0:
						cut.append(p.lerp(r, (h - p.y) / (r.y - p.y)))
				if cut.size() == 2:
					var m := int(cut[0].distance_to(cut[1]) * N * 3) + 1
					for q in m + 1:
						g[_c(cut[0].lerp(cut[1], float(q) / m))] = 2
			if absf(e1.cross(e2).normalized().y) < 0.5:
				continue
			var k := clampi(int(maxf(e1.length(), e2.length()) * N * 1.6), 1, 160)
			for u in k + 1:
				for v in k + 1 - u:
					var p := a + e1 * (float(u) / k) + e2 * (float(v) / k)
					var y := p.y * T * (0.25 if road else 1.0) - (0.0 if road else 0.525)
					if y > 0.08 and y < 0.45:
						g[_c(p)] = maxi(g[_c(p)], 1)
		# Duvarla çevrili yerin içi de doludur: kenardan ulaşılamayan hücreleri kapat.
		var seen := {}
		var todo := []
		for q in N:
			for c in [q, (N - 1) * N + q, q * N, q * N + N - 1]:
				if g[c] != 2 and not seen.has(c):
					seen[c] = true
					todo.append(c)
		while not todo.is_empty():
			var c: int = todo.pop_back()
			for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				var x: int = c % N + d[0]
				var z: int = c / N + d[1]
				if x < 0 or z < 0 or x >= N or z >= N or seen.has(z * N + x) or g[z * N + x] == 2:
					continue
				seen[z * N + x] = true
				todo.append(z * N + x)
		for c in N * N:
			if not seen.has(c):
				g[c] = 2
		var s := ""
		for b in g:
			s += str(b)
		out += "\t\"%s\": \"%s\",\n" % [id, s]
	FileAccess.open("res://scripts/town_grid.gd", FileAccess.WRITE).store_string(out + "}\n")
	quit()

func _c(p: Vector3) -> int:
	return clampi(int((p.z + 0.5) * N), 0, N - 1) * N + clampi(int((p.x + 0.5) * N), 0, N - 1)
