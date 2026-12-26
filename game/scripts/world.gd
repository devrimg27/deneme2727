class_name World
extends Node3D
## Garaj ve sokak sahneleri. Kameraya ters düşen garaj duvarları gizlenir.

var walls := []

func _wall(pos: Vector3, normal: Vector3, width: float, color: Color) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	n.rotation.y = atan2(normal.x, normal.z)
	Car.box(n, Vector3(width, 4.2, 0.1), Vector3(0, 2.1, -0.05), Car.mat(color, 0.95))
	Car.box(n, Vector3(width, 1.1, 0.04), Vector3(0, 0.55, 0.02), Car.mat(Color("1f5a63"), 0.8))
	Car.box(n, Vector3(width, 0.07, 0.05), Vector3(0, 1.13, 0.025), Car.mat(Color("f2b21b"), 0.7))
	walls.append([n, normal])
	return n

func garage() -> World:
	var floor_m := Car.mat(Color("6d6f6a"), 0.55)
	Car.box(self, Vector3(60, 0.1, 60), Vector3(0, -0.05, 0), floor_m)
	for i in 4:
		Car.box(self, Vector3(11, 0.004, 0.03), Vector3(0, 0.003, -4.4 + i * 2.9), Car.mat(Color("6a6d6a")))
	for z in [-1.35, 1.35]:
		for i in 9:
			Car.box(self, Vector3(0.3, 0.006, 0.1), Vector3(-2.4 + i * 0.6, 0.006, z), Car.mat(Color("f2b21b") if i % 2 == 0 else Color("22282a")))
	var cream := Color("c9b995")
	var back := _wall(Vector3(0, 0, -5.5), Vector3(0, 0, 1), 11, cream)
	var left := _wall(Vector3(-5.5, 0, 0), Vector3(1, 0, 0), 11, cream)
	var right := _wall(Vector3(5.5, 0, 0), Vector3(-1, 0, 0), 11, cream)
	var front := _wall(Vector3(0, 0, 5.5), Vector3(0, 0, -1), 11, cream)
	_shelf(back, -2.6)
	_shelf(back, 2.7)
	_sign(back, "USTA GARAJ", Vector3(0, 3.3, 0.12))
	_tools(left)
	_shelf(right, 0.0)
	for k in 3:
		_tires(right, Vector3(-3.4 + k * 0.8, 0, 0.5), 2 + k % 2 * 2)
	_tires(left, Vector3(3.6, 0, 0.6), 4)
	Car.box(front, Vector3(5, 3.2, 0.08), Vector3(0, 1.6, 0.05), Car.mat(Color("9aa5a8"), 0.6, 0.2))
	for i in 9:
		Car.box(front, Vector3(5, 0.03, 0.04), Vector3(0, 0.35 + i * 0.35, 0.1), Car.mat(Color("7b8689")))
	return self

func _sign(p: Node3D, text: String, pos: Vector3) -> void:
	Car.box(p, Vector3(3.6, 0.75, 0.08), pos, Car.mat(Color("c4402c"), 0.6))
	var l := Label3D.new()
	l.text = text
	l.font = preload("res://fonts/Baloo2.ttf")
	l.font_size = 110
	l.pixel_size = 0.0045
	l.outline_size = 0
	l.modulate = Color("fff3da")
	l.position = pos + Vector3(0, 0, 0.05)
	p.add_child(l)

func _shelf(p: Node3D, x: float) -> void:
	var wood := Car.mat(Color("8a5a33"))
	var cols := ["c4402c", "f2b21b", "2b8f95", "3c4a4d", "d9d2c0", "2f6650"]
	for y in [0.5, 1.3, 2.1]:
		Car.box(p, Vector3(2.1, 0.07, 0.5), Vector3(x, y, 0.35), wood)
		for i in 5:
			var h := 0.2 + fmod(absf(x) * 3.7 + i * 1.7 + y, 0.35)
			var m := Car.mat(Color(cols[(i + int(y * 3) + int(absf(x))) % 6]))
			if (i + int(y * 2)) % 3 == 0:
				Car.cyl(p, 0.13, h, Vector3(x - 0.8 + i * 0.4, y + 0.035 + h / 2, 0.35), m, -1, 14)
			else:
				Car.box(p, Vector3(0.3, h, 0.3), Vector3(x - 0.8 + i * 0.4, y + 0.035 + h / 2, 0.35), m)
	for sx in [-1.05, 1.05]:
		Car.box(p, Vector3(0.07, 2.4, 0.5), Vector3(x + sx, 1.2, 0.35), Car.mat(Color("3c4a4d")))

func _tools(p: Node3D) -> void:
	Car.box(p, Vector3(3.2, 1.3, 0.06), Vector3(-0.3, 2.2, 0.05), Car.mat(Color("c79a62")))
	for i in 9:
		var h := 0.35 + (i * 7 % 4) * 0.13
		Car.box(p, Vector3(0.07, h, 0.04), Vector3(-1.65 + i * 0.34, 2.65 - h / 2, 0.1), Car.mat(Color("aab2b4"), 0.35, 0.6))
		Car.box(p, Vector3(0.17, 0.12, 0.05), Vector3(-1.65 + i * 0.34, 2.62, 0.1), Car.mat(Color("c4402c") if i % 2 else Color("3c4a4d")))
	Car.box(p, Vector3(2.8, 0.1, 0.8), Vector3(-0.3, 0.95, 0.5), Car.mat(Color("8a5a33")))
	Car.box(p, Vector3(1.0, 0.8, 0.6), Vector3(-1.1, 0.45, 0.5), Car.mat(Color("c4402c"), 0.5))
	for i in 3:
		Car.box(p, Vector3(0.9, 0.03, 0.03), Vector3(-1.1, 0.25 + i * 0.24, 0.82), Car.mat(Color("d8dcdc"), 0.3, 0.6))

func _tires(p: Node3D, pos: Vector3, n: int) -> void:
	for i in n:
		var t := MeshInstance3D.new()
		var m := TorusMesh.new()
		m.inner_radius = 0.17
		m.outer_radius = 0.36
		m.rings = 20
		m.ring_segments = 8
		t.mesh = m
		t.material_override = Car.mat(Color("202325"), 0.9)
		t.position = pos + Vector3(0, 0.1 + i * 0.19, 0)
		p.add_child(t)

func street() -> World:
	Car.box(self, Vector3(60, 0.1, 60), Vector3(0, -0.12, 0), Car.mat(Color("77805a"), 1.0))
	Car.box(self, Vector3(60, 0.1, 7), Vector3(0, -0.05, 0.5), Car.mat(Color("565b5e"), 0.95))
	for i in 12:
		Car.box(self, Vector3(1.4, 0.01, 0.12), Vector3(-22 + i * 4, 0.004, 2.2), Car.mat(Color("e9e6dc")))
	for z in [-4.2, 5.2]:
		Car.box(self, Vector3(60, 0.24, 2.4), Vector3(0, 0.0, z), Car.mat(Color("98917f"), 0.95))
	var cols := ["d98b5f", "c9b17c", "6f9691", "b3543f", "c4b89f", "8d9870"]
	for side in [-1, 1]:
		for i in 7:
			var h := 4.5 + float((i * 5 + side + 1) % 4) * 1.3
			_house(Vector3(-18 + i * 6, 0, side * 17.0), h, Color(cols[(i * 2 + side + 1) % 6]), side, i)
		for i in 6:
			_tree(Vector3(-15.5 + i * 6.2, 0.1, 0.5 + side * 11.5))
	return self

func _house(pos: Vector3, h: float, c: Color, side: int, i: int) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = PI if side > 0 else 0.0
	add_child(n)
	Car.box(n, Vector3(5.4, h, 5), Vector3(0, h / 2, 0), Car.mat(c, 0.95))
	Car.box(n, Vector3(5.7, 0.25, 5.3), Vector3(0, h + 0.1, 0), Car.mat(Color("8f3f2d")))
	Car.box(n, Vector3(4.2, 1.9, 0.08), Vector3(0, 1.1, 2.52), Car.mat(Color("2b3a40"), 0.2, 0.3))
	Car.box(n, Vector3(4.8, 0.1, 1.1), Vector3(0, 2.3, 2.9), Car.mat(Color("c4402c") if i % 2 else Color("1f5a63")))
	for y in range(1, int((h - 2.2) / 1.5) + 1):
		for x in [-1.6, 0.0, 1.6]:
			Car.box(n, Vector3(0.85, 0.95, 0.06), Vector3(x, 1.95 + y * 1.4, 2.52), Car.mat(Color("f3ecdc")))
			Car.box(n, Vector3(0.68, 0.78, 0.08), Vector3(x, 1.95 + y * 1.4, 2.53), Car.mat(Color("35505a"), 0.15, 0.3))

func _tree(pos: Vector3) -> void:
	Car.cyl(self, 0.11, 1.5, pos + Vector3(0, 0.75, 0), Car.mat(Color("6d4a30")), 0.08, 8)
	for k in [[0, 2.1, 0, 0.85], [0.4, 1.8, 0.2, 0.55], [-0.35, 1.9, -0.25, 0.6]]:
		var s := MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = k[3]
		m.height = k[3] * 1.8
		m.radial_segments = 9
		m.rings = 5
		s.mesh = m
		s.material_override = Car.mat(Color("55803f"), 1.0)
		s.position = pos + Vector3(k[0], k[1], k[2])
		add_child(s)

func cull(cam: Vector3) -> void:
	for w in walls:
		w[0].visible = (cam - w[0].position).dot(w[1]) > 0
