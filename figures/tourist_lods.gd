extends SceneTree
## Lighter versions of everybody on the bank, for further away. Run after mapdata/people.py and tourists.py:
##   godot --headless --path game -s ../figures/tourist_lods.gd
## Writes game/figures/tourists_ver.bin: name -> a small mesh of its own.
const EDGE := 0.110


func _init() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://figures/tourists.json"))
	var raw: PackedByteArray = preload("res://scripts/map.gd").unpack(FileAccess.get_file_as_bytes("res://figures/tourists.bin"), int(j.size))
	var out := {}
	var at := 0
	for h in j.meshes:
		var n := int(h[3])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = raw.slice(at, at + n * 12).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL] = raw.slice(at + n * 12, at + n * 24).to_vector3_array()
		arr[Mesh.ARRAY_TEX_UV] = raw.slice(at + n * 24, at + n * 32).to_vector2_array()
		arr[Mesh.ARRAY_COLOR] = raw.slice(at + n * 32, at + n * 48).to_color_array()
		at += n * 48
		var st := SurfaceTool.new()
		st.create_from_arrays(arr)
		st.index()
		arr = st.commit_to_arrays()
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
		im.generate_lods(60.0, 25.0, [])
		var best: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var steps := []
		for i in im.get_surface_lod_count(0):
			steps.append([snappedf(im.get_surface_lod_size(0, i), 0.001), im.get_surface_lod_indices(0, i).size() / 3])
			if im.get_surface_lod_size(0, i) <= EDGE: best = im.get_surface_lod_indices(0, i)
		# Only the points it still uses.
		var to := {}
		var small := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
		for v in best:
			if not to.has(v):
				to[v] = small[0].size()
				small[0].append(arr[Mesh.ARRAY_VERTEX][v])
				small[1].append(arr[Mesh.ARRAY_NORMAL][v])
				small[2].append(arr[Mesh.ARRAY_TEX_UV][v])
				small[3].append(arr[Mesh.ARRAY_COLOR][v])
			small[4].append(to[v])
		out[h[0]] = small
		print(h[0], " ", n / 3, " -> ", best.size() / 3, "  ", steps)
	var f := FileAccess.open("res://figures/tourists_ver.bin", FileAccess.WRITE)
	f.store_buffer(var_to_bytes(out).compress(FileAccess.COMPRESSION_DEFLATE))
	f.close()
	quit()
