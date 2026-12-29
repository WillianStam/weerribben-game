extends "res://tests/moods.gd"
## Every copy of the big paint carries only the materials it needs (World.only): does every mesh still find its own?
func _run() -> void:
	var bad := 0
	for place in ["belt", "giethoorn", "beulaker", "zwartsluis", "kalenberg"]:
		Map.go(place)
		main = load("res://main.tscn").instantiate()
		root.add_child(main)
		main.set_process(false)
		main.set_physics_process(false)
		main.sound.on = false
		await process_frame
		var seen := {}
		var sorts := {}
		for n in main.find_children("*", "GeometryInstance3D", true, false):
			if not n is MeshInstance3D and not n is MultiMeshInstance3D: continue
			var mesh: Mesh = n.mesh if n is MeshInstance3D else n.multimesh.mesh if n.multimesh else null
			if not mesh: continue
			for s in mesh.get_surface_count():
				var m = n.material_override if n.material_override else n.get_active_material(s) if n is MeshInstance3D else mesh.surface_get_material(s)
				if not m is ShaderMaterial or not m.shader.code.contains("kind == 20") or seen.has([mesh, s, m]): continue
				seen[[mesh, s, m]] = true
				var colours = mesh.surface_get_arrays(s)[Mesh.ARRAY_COLOR]
				if not colours: continue
				var need := {}
				for c in colours:
					var k := int(c.a * 25.5 + 0.5)
					if k == 10 and (Vector3(c.r, c.g, c.b).distance_to(Vector3(0.36, 0.50, 0.20)) < 0.012 or Vector3(c.r, c.g, c.b).distance_to(Vector3(0.40, 0.55, 0.22)) < 0.012): k = 20
					need[k] = true
				for k in need:
					if k == 0 or k > 24: continue
					sorts[k] = true
					var at: int = m.shader.code.find("(kind == %d) {\n" % k)
					var rest: String = m.shader.code.substr(at).split("\n")[1] if at >= 0 else ""
					if at < 0 or rest.begins_with("\t}"):
						bad += 1
						print("FOUT %s: materiaal %d ontbreekt bij %s" % [place, k, n.get_path()])
		print("%s: %d meshes, %d materialen in gebruik" % [place, seen.size(), sorts.size()])
		main.free()
		await process_frame
	print("KLAAR verf" if bad == 0 else "FOUT verf: %d" % bad)
	quit()
