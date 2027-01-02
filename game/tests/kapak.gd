extends Node
## Bütün arabaların kapıları, kaputu ve bagajı açılmalı; hepsi kapanınca araba eski hâline (tek parça, ucuz) dönmeli.
const NO_REAR := ["cekirge", "poyraz", "fistik", "atmaca", "akbaba", "firtina", "kasirga", "simsek", "yirtici", "keci"]

func _ready() -> void:
	var bad := 0
	var slow := 0
	for id: String in Data.MODELS:
		var c := Game.make_car()
		c.model = id
		var car := Car.new()
		add_child(car)
		car.build(c)
		var before := seen(car)
		for p in ["hood", "trunk", "doorl", "doorr", "rearl", "rearr"]:
			if not car.can_open(p):
				if not (p.begins_with("rear") and id in NO_REAR or p == "trunk" and id == "kervan"): # kasanın arkası iki kanat
					bad += 1
					print("HATA: ", id, " açılmıyor: ", p)
				continue
			var t := Time.get_ticks_msec()
			car.open_part(p, true, 0.05)
			slow = maxi(slow, Time.get_ticks_msec() - t)
		await get_tree().create_timer(0.3).timeout
		for p in car.opened:
			var n: Node3D = car.parts[p]
			if n.rotation.length() + n.position.distance_to(n.get_meta("home")) < 0.2:
				bad += 1
				print("HATA: ", id, " yerinden oynamadı: ", p)
		if not car.bays.has(car.bay) and not CarMeta.M[id].has("hood") and seen(car) == before:
			bad += 1
			print("HATA: ", id, " açılınca hiçbir şey değişmedi")
		# Açıkken gövdenin hiçbir parçası kaybolmamalı: her ağın yerine geçen parçalar en az onun kadar üçgen taşır.
		for w: MeshInstance3D in car.whole:
			if String(w.name) == "hood_paint":
				continue # eski ayrı kaput, kesilirken gövdeye katıldı
			var have := 0
			for q: MeshInstance3D in car.pieces:
				if q.get_meta("from") == w and q.is_visible_in_tree():
					have += tris(q)
			if have < tris(w) * 0.9 and not String(w.get_parent().name).begins_with("kit"):
				bad += 1
				print("HATA: ", id, " açılınca eksik kalıyor: ", w.name, " ", have, "/", tris(w))
		car.close_all()
		await get_tree().create_timer(1.4).timeout
		if seen(car) != before:
			bad += 1
			print("HATA: ", id, " kapanınca eski hâline dönmedi")
		car.queue_free()
		await get_tree().process_frame
	print("araba ", Data.MODELS.size(), "  en uzun hazırlık ", slow, " ms  hata ", bad)
	print("KAPAKLAR SAĞLAM" if bad == 0 else "KAPAK BOZUK")
	get_tree().quit(1 if bad else 0)

static func tris(m: MeshInstance3D) -> int:
	var n := 0
	for i in m.mesh.get_surface_count():
		n += (m.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
	return n

## Görünen ağların adları ve sayısı.
func seen(car: Car) -> Array:
	var l := []
	for m: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		if m.is_visible_in_tree():
			l.append(m.get_instance_id())
	l.sort()
	return l
