extends Node
## Yön tabelaları: tabelayı izleyen oraya varır; tabelada adı yoksa düz gidilir.
var bad := 0
func expect(ok: bool, what: String) -> void:
	print("  tamam  " if ok else "HATA: ", what)
	bad += int(not ok)

func _ready() -> void:
	var tool: GDScript = load("res://tools/make_yon.gd")
	var w := World.new()
	add_child(w)
	w.town()
	var to: Array = tool.goals(w)
	expect(to.size() == Yon.NAMES.size() and YonData.SIGNS.size() > 100, "%d tabela, %d yer" % [YonData.SIGNS.size(), to.size()])
	var at := {}
	for q in YonData.SIGNS:
		at[[q[0], q[1]]] = q
	var seen := {}
	var lost := 0
	for q in YonData.SIGNS:
		for r in q[7]:
			seen[r[1]] = seen.get(r[1], 0) + 1
			var c: Vector2i = q[0]
			var d: int = (q[1] + [0, 1, 3][r[0]]) % 4
			var n := 0
			while c != to[r[1]] and n < 200:
				n += 1
				c += World.DIRS[d]
				if c == to[r[1]]:
					break
				var ways: Array = tool.next_to(w, c).filter(func(k): return k != (d + 2) % 4)
				var s = at.get([c, d])
				var rows: Array = s[7].filter(func(k): return k[1] == r[1]) if s else []
				if not rows.is_empty():
					d = (d + [0, 1, 3][rows[0][0]]) % 4
				elif not d in ways:
					if ways.size() != 1:
						break
					d = ways[0]
			if c != to[r[1]]:
				lost += 1
				print("   kayboldu: ", Yon.NAMES[r[1]], " tabela ", q[0], " yön ", q[1], " -> ", c)
	expect(lost == 0, "her tabela oraya götürür")
	for i in to.size():
		if not seen.has(i):
			print("   yazılmamış: ", Yon.NAMES[i])
	expect(seen.size() == to.size(), "bütün yerler yazılı")
	var wall := 0
	for q in YonData.SIGNS:
		if w.blocked(Vector3(q[2], q[3], q[4]), 0.1):
			wall += 1
	expect(wall == 0, "direkler boş yerde")
	var mid := 0
	for q in YonData.SIGNS: # direk kaldırımda; kaldırımsız yerde de başka bir yolun üstünde değil
		var p := Vector3(q[2], q[3], q[4])
		if w._val(p) != 0 or p.x > 899.0:
			continue
		for s in [-3.0, 3.0]:
			var o: Vector3 = p + Vector3(-q[6], 0, q[5]) * s
			if w.cell_of(o) != w.cell_of(p) and w.is_road(w.cell_of(o)):
				mid += 1
				print("   yolun ortasında: ", q[0], " yön ", q[1], " ", p)
	expect(mid == 0, "direk yolun ortasında değil")
	var bumps := Bozuk.humps.filter(func(q): return q[5])
	var signs: int = w.find_children("*", "Yon", true, false)[0].get_meta("walks")
	print("   geçit ", Bozuk.walks.size(), " levha ", signs, " kasis ", bumps.size())
	expect(bumps.size() > 40 and signs > Bozuk.walks.size() * 0.85, "yaya geçitlerinin levhası ve kasisi var")
	expect(bumps.all(func(q): return w._val(q[0]) == 0 and Bozuk.at(q[0]) > Bozuk.UP * 1.3 and q[2] > 3.0), "kasisler asfaltta ve ötekilerden yüksek")
	print("YÖN TAMAM" if bad == 0 else "YÖN BOZUK %d" % bad)
	get_tree().quit(int(bad > 0))
