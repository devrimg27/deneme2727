extends Node
## Her arabanın kabinine ışın atıp gösterge ekranının ve ön camın yerini bulur, scripts/dash_meta.gd yazar.
## godot --headless --path . res://tools/fit_dash.tscn

func faces(n: Car, glass: bool) -> PackedVector3Array:
	var out := PackedVector3Array()
	for m: MeshInstance3D in n.chassis.find_children("*", "MeshInstance3D", true, false):
		if (m.material_override == n.glass) != glass or n.parts.steer.is_ancestor_of(m):
			continue
		var xf := Transform3D.IDENTITY
		var q: Node = m
		while q != n.chassis:
			xf = q.transform * xf
			q = q.get_parent()
		out.append_array(xf * m.mesh.get_faces())
	return out

func ray(f: PackedVector3Array, a: Vector3, d: Vector3) -> float:
	var best := 9.0
	for i in range(0, f.size(), 3):
		var h = Geometry3D.ray_intersects_triangle(a, d, f[i], f[i + 1], f[i + 2])
		if h != null:
			best = minf(best, a.distance_to(h))
	return best

func near(f: PackedVector3Array, s: Vector3, x1: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var b := AABB(s + Vector3(-0.35, -0.5, -0.45), Vector3(x1 + 0.35, 1.3, 0.9))
	for i in range(0, f.size(), 3):
		if b.intersects(AABB(f[i], Vector3.ZERO).expand(f[i + 1]).expand(f[i + 2])):
			out.append_array(f.slice(i, i + 3))
	return out

func _ready() -> void:
	Game.autosave = false
	Game.new_game()
	var t := "class_name DashMeta\n## tools/fit_dash.gd üretir. dash: göz ekseninde gösterge uzaklığı, eğim, genişlik. glass: ön camın alt ve üst noktası.\nconst M := {\n"
	for k in Data.MODELS:
		var n := Car.new().build({"id": 1, "model": k, "color": "Beyaz", "defects": [], "plate": "34 A 1"})
		var s: Vector3 = n.parts.steer.get_meta("home")
		var e := n.eye() + Vector3(0, DashMeta.M.get(k, {}).get("eye", 0.0), 0)
		var inside := near(faces(n, false), s, 1.0)
		var win := near(faces(n, true), s, 2.4)
		# Tavan görüşü kapatıyorsa göz biraz alçalır.
		var down := 0.0
		while down < 0.16 and ray(win, e, Vector3(1, 0.19, 0).normalized()) > 5:
			down += 0.02
			e.y -= 0.02
		if ray(win, e, Vector3(1, 0.19, 0).normalized()) > 5:
			e.y += down * 0.5
			down *= 0.5
		var res := []
		# Direksiyonun üst yarısından görünen yer: birkaç eğim denenir, en geniş boşluk seçilir.
		for up in [0.15, 0.13, 0.11, 0.09, 0.07]:
			var c := (s + Vector3(0, up, 0) - e).normalized()
			var side := c.cross(Vector3.UP).normalized()
			var u := side.cross(c)
			var far := 9.0
			for i in 5:
				for j in 3:
					var d := (c + side * (i - 2) * 0.09 + u * (j - 1) * 0.07).normalized()
					far = minf(far, ray(inside, e, d) * d.dot(c))
			res.append([far, up])
		var pick: Array = res[0]
		for q in res:
			if pick[0] > 0.86 and q[0] < pick[0] - 0.05:
				pick = q
		var g := []
		for p in [-0.08, 0.13]:
			var d := Vector3(1, p, 0).normalized()
			var l := ray(win, e, d)
			var at := e + d * l
			g.append_array([snappedf(at.x, 0.001), snappedf(at.y, 0.001)] if l < 5 else [0, 0])
		print(k, " direksiyon ", s, " göz ", e, " uzaklık ", res.map(func(q): return "%.2f@%.2f" % q), " cam ", g)
		t += "\t\"%s\": {\"far\": %.3f, \"up\": %.2f, \"eye\": %.2f, \"glass\": %s},\n" % [k, clampf(pick[0] - 0.012, 0.42, 1.0), pick[1], down, JSON.stringify(g)]
		n.free()
	FileAccess.open("res://scripts/dash_meta.gd", FileAccess.WRITE).store_string(t + "}\n")
	# Döşeme dokuları: koyu renkler sıkışınca lekelenmesin diye yüksek nitelikte tutulur.
	for id in Car._skins:
		if id[0] == "interior" and id[1]:
			print("DOKU ", id[1].resource_path)
	get_tree().quit()
