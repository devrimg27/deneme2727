extends Node
## Lunaparkın yolcuları: oturan, direksiyon tutan, kolları havada insanlar. İskeletsiz donuk kopya; ucuz çizilir.
## xvfb-run godot --path . res://tools/make_oturan.tscn -> models/lunapark/oturan_*.res (malzeme oyunda verilir)
const WHO := {"otur": ["y1", "y5", "y6", "y9"], "tut": ["y2", "y5", "y8", "y1"], "kol": ["y6", "y9", "y10"]}

func _ready() -> void:
	for pose in WHO:
		for who in WHO[pose]:
			var h := Human.new().build(who)
			add_child(h)
			h.stoop = 0.0
			if h.girl:
				h.ap.add_animation_library("e", Human._lib("erkek")) # kadınların oturma kaydı yok
			h.pose = "e/otur" if h.girl else "otur"
			for i in 12:
				h.step(0.1)
			for s in [["R", -1.0], ["L", 1.0]]:
				if pose == "tut":
					h._aim("Bip01 %s UpperArm" % s[0], "Bip01 %s Forearm" % s[0], Vector3(s[1] * 0.25, -0.75, 0.6))
					h._aim("Bip01 %s Forearm" % s[0], "Bip01 %s Hand" % s[0], Vector3(-s[1] * 0.25, 0.28, 1.0))
				elif pose == "kol":
					h._aim("Bip01 %s UpperArm" % s[0], "Bip01 %s Forearm" % s[0], Vector3(s[1] * 0.45, 1.0, 0.25))
					h._aim("Bip01 %s Forearm" % s[0], "Bip01 %s Hand" % s[0], Vector3(s[1] * 0.1, 1.0, 0.1))
			await get_tree().process_frame
			await get_tree().process_frame
			var out := ImporterMesh.new()
			var n := 0
			for m: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
				if m.skin == null:
					continue
				var b := m.bake_mesh_from_current_skeleton_pose()
				var xf := h.global_transform.affine_inverse() * m.global_transform
				for k in b.get_surface_count():
					var a := b.surface_get_arrays(k)
					for i in a[Mesh.ARRAY_VERTEX].size():
						a[Mesh.ARRAY_VERTEX][i] = xf * a[Mesh.ARRAY_VERTEX][i]
						a[Mesh.ARRAY_NORMAL][i] = (xf.basis * a[Mesh.ARRAY_NORMAL][i]).normalized()
					a[Mesh.ARRAY_BONES] = null
					a[Mesh.ARRAY_WEIGHTS] = null
					a[Mesh.ARRAY_TANGENT] = null
					out.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, m.mesh.surface_get_material(k).resource_name)
			out.generate_lods(60, 60, [])
			# İlk kademe de sadeleşir: yolcuya kimse iki metreden yakın bakmaz.
			var slim := ImporterMesh.new()
			for k in out.get_surface_count():
				var a := out.get_surface_arrays(k)
				var lods := {}
				var full: int = a[Mesh.ARRAY_INDEX].size()
				var base := a[Mesh.ARRAY_INDEX] as PackedInt32Array
				for i in out.get_surface_lod_count(k):
					var ix := out.get_surface_lod_indices(k, i)
					if ix.size() > full * 0.38:
						base = ix
					else:
						lods[out.get_surface_lod_size(k, i)] = ix
				a[Mesh.ARRAY_INDEX] = base
				n += base.size() / 3
				slim.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, null, out.get_surface_name(k))
			ResourceSaver.save(slim.get_mesh(), "res://models/lunapark/oturan_%s_%s.res" % [pose, who], ResourceSaver.FLAG_COMPRESS)
			print(pose, " ", who, " ", n, " üçgen ", slim.get_mesh().get_aabb())
			h.free()
	get_tree().quit()
