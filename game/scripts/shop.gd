class_name Shop
extends RefCounted
## Alet ve cihazların 3B görünüşü: dükkân rafında ve garajdaki dolapta aynı model durur.

static func item(n: Node3D, id: String) -> void:
	var dark := Car.mat(Color("23272a"), 0.6)
	var steel := Car.mat(Color("c3c8cb"), 0.25, 0.9)
	var red := Car.mat(Color("c4261d"), 0.4, 0.1)
	var yellow := Car.mat(Color("f2b518"), 0.45)
	var blue := Car.mat(Color("1d5fae"), 0.45)
	match id:
		"far_kit", "jant_kit":
			var c := blue if id == "far_kit" else red
			Car.box(n, Vector3(0.34, 0.24, 0.16), Vector3(0, 0.12, 0), c)
			Car.box(n, Vector3(0.345, 0.07, 0.165), Vector3(0, 0.15, 0), Car.mat(Color("fdfaf0"), 0.7))
			_name(n, "FAR KİTİ" if id == "far_kit" else "JANT KİTİ", Vector3(0, 0.15, 0.085), 0.0006, Color("17262b"))
			_up(n, 0.045, 0.2, Vector3(0.25, 0.1, 0), Car.mat(Color("f4f4f0"), 0.4))
			_up(n, 0.02, 0.05, Vector3(0.25, 0.22, 0), c)
		"boyaolcer":
			Car.box(n, Vector3(0.13, 0.24, 0.06), Vector3(0, 0.13, 0), yellow)
			Car.box(n, Vector3(0.1, 0.09, 0.062), Vector3(0, 0.18, 0.001), Car.mat(Color("b9d6b0"), 0.3))
			_name(n, "110", Vector3(0, 0.18, 0.034), 0.0007, Color("17262b"))
			_up(n, 0.025, 0.08, Vector3(0.16, 0.04, 0.02), steel)
			Car.box(n, Vector3(0.12, 0.012, 0.012), Vector3(0.1, 0.05, 0.02), dark)
		"obd":
			Car.box(n, Vector3(0.24, 0.3, 0.06), Vector3(0, 0.16, 0), dark)
			var s := Car.mat(Color("2fb7e8"), 1.0)
			s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			Car.box(n, Vector3(0.19, 0.13, 0.062), Vector3(0, 0.22, 0.001), s)
			_name(n, "P0301", Vector3(0, 0.22, 0.034), 0.0008, Color.WHITE)
			for i in 4:
				Car.box(n, Vector3(0.03, 0.03, 0.065), Vector3(-0.07 + i * 0.047, 0.08, 0.002), yellow)
			Car.box(n, Vector3(0.09, 0.05, 0.05), Vector3(0.22, 0.03, 0.03), blue)
		"anahtar":
			Car.box(n, Vector3(0.62, 0.05, 0.34), Vector3(0, 0.03, 0), red)
			Car.box(n, Vector3(0.62, 0.36, 0.04), Vector3(0, 0.2, -0.17), red)
			Car.box(n, Vector3(0.56, 0.3, 0.02), Vector3(0, 0.2, -0.145), dark)
			for i in 9:
				_up(n, 0.014 + i * 0.0018, 0.05, Vector3(-0.24 + i * 0.06, 0.08, 0.08), steel)
				Car.box(n, Vector3(0.014, 0.1 + i * 0.012, 0.012), Vector3(-0.24 + i * 0.06, 0.2, -0.13), steel)
		"kriko":
			Car.box(n, Vector3(0.62, 0.1, 0.24), Vector3(0, 0.09, 0), red)
			_up(n, 0.06, 0.05, Vector3(-0.24, 0.17, 0), dark)
			Car.box(n, Vector3(0.05, 0.62, 0.05), Vector3(0.3, 0.38, 0), Car.mat(Color("e9e2cf"), 0.5)).rotation.z = -0.35
			for x in [-0.24, 0.24]:
				for z in [-0.14, 0.14]:
					Car.cyl(n, 0.045, 0.04, Vector3(x, 0.045, z), steel).rotation.x = PI / 2
		"tamir_kit":
			Car.box(n, Vector3(0.4, 0.17, 0.2), Vector3(0, 0.1, 0), red)
			Car.box(n, Vector3(0.41, 0.03, 0.21), Vector3(0, 0.19, 0), dark)
			for x in [-0.09, 0.09]:
				Car.box(n, Vector3(0.02, 0.07, 0.02), Vector3(x, 0.235, 0), steel)
				Car.box(n, Vector3(0.035, 0.05, 0.012), Vector3(x * 1.3, 0.17, 0.105), steel)
			Car.box(n, Vector3(0.22, 0.025, 0.03), Vector3(0, 0.275, 0), dark)
			_name(n, "TAMİR ÇANTASI", Vector3(0, 0.1, 0.104), 0.0005, Color.WHITE)
		"tabanca":
			Car.box(n, Vector3(0.36, 0.2, 0.22), Vector3(-0.1, 0.16, 0), blue)
			for x in [-0.22, 0.02]:
				Car.cyl(n, 0.05, 0.05, Vector3(x, 0.05, 0.1), dark).rotation.x = PI / 2
			_up(n, 0.045, 0.12, Vector3(-0.1, 0.3, 0), dark)
			Car.box(n, Vector3(0.16, 0.05, 0.04), Vector3(0.24, 0.2, 0), steel)
			Car.box(n, Vector3(0.04, 0.13, 0.04), Vector3(0.28, 0.12, 0), dark)
			_up(n, 0.045, 0.1, Vector3(0.2, 0.28, 0), Car.mat(Color("e8e4da"), 0.4))
		"pompa":
			Car.box(n, Vector3(0.24, 0.42, 0.22), Vector3(0, 0.26, 0), yellow)
			Car.box(n, Vector3(0.245, 0.12, 0.225), Vector3(0, 0.36, 0), dark)
			for x in [-0.13, 0.13]:
				var w := Car.cyl(n, 0.07, 0.04, Vector3(x, 0.07, -0.06), dark)
				w.rotation = Vector3(0, 0, PI / 2)
			Car.box(n, Vector3(0.03, 0.46, 0.03), Vector3(0.2, 0.26, 0.05), dark).rotation.z = 0.12

static func _up(n: Node3D, r: float, h: float, p: Vector3, m: Material) -> void:
	Car.cyl(n, r, h, p, m)

static func _name(n: Node3D, t: String, p: Vector3, px: float, c: Color) -> void:
	var l := Label3D.new()
	l.text = t
	l.font = preload("res://fonts/Baloo2.ttf")
	l.font_size = 96
	l.pixel_size = px
	l.outline_size = 0
	l.modulate = c
	l.position = p
	n.add_child(l)
