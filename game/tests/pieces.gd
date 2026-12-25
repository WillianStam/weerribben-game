extends SceneTree
## How many draw calls each model takes: meshes, surfaces, different materials, triangles. godot --headless --path game -s tests/pieces.gd
func _init() -> void:
	var rows := []
	for f in DirAccess.get_files_at("res://models"):
		if not f.ends_with(".glb"): continue
		var n: Node = load("res://models/" + f).instantiate()
		var meshes := 0; var parts := 0; var tris := 0; var kinds := {}; var plain := 0; var skin := 0
		for m in n.find_children("*", "MeshInstance3D", true, false):
			meshes += 1
			if m.skin: skin += 1
			for i in m.mesh.get_surface_count():
				parts += 1
				var mat = m.mesh.surface_get_material(i)
				kinds[mat] = true
				if mat is StandardMaterial3D and mat.albedo_texture == null and mat.transparency == 0 and not mat.emission_enabled: plain += 1
				var a: Array = m.mesh.surface_get_arrays(i)
				tris += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[0].size()) / 3
		rows.append([parts, "%-16s %3d meshes %3d vlakken %3d materialen %3d effen %3d skin %6d driehoeken" % [f, meshes, parts, kinds.size(), plain, skin, tris]])
		n.free()
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for r in rows: print(r[1])
	quit()
