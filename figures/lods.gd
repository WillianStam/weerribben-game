extends SceneTree
## Lighter versions of every part of a figure, for people further away. Run after make_person.py:
##   godot --headless --path game -s ../figures/lods.gd
## Writes game/figures/person_ver.bin: per part three lists of triangles, over the same points.
const EDGE := [0.012, 0.030, 0.070]


func _init() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://figures/person.json"))
	var raw := FileAccess.get_file_as_bytes("res://figures/person.bin").decompress(int(meta.size), FileAccess.COMPRESSION_DEFLATE)
	var out := {}
	var total := [0, 0, 0, 0]
	for name in meta.parts:
		var h: Array = meta.parts[name]
		var at := int(h[0])
		var m := int(h[1])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = raw.slice(at, at + m * 12).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL] = raw.slice(at + m * 12, at + m * 24).to_vector3_array()
		arr[Mesh.ARRAY_TEX_UV] = raw.slice(at + m * 24, at + m * 32).to_vector2_array()
		var full := raw.slice(at + m * 40, at + m * 40 + int(h[2]) * 12).to_int32_array()
		arr[Mesh.ARRAY_INDEX] = full
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
		im.generate_lods(60.0, 25.0, [])
		var list := []
		for k in 3:
			var best := full
			for i in im.get_surface_lod_count(0):
				if im.get_surface_lod_size(0, i) <= EDGE[k] * 1.15: best = im.get_surface_lod_indices(0, i)
			list.append(best)
			total[k + 1] += best.size() / 3
		total[0] += full.size() / 3
		out[name] = list
	var f := FileAccess.open("res://figures/person_ver.bin", FileAccess.WRITE)
	f.store_buffer(var_to_bytes(out).compress(FileAccess.COMPRESSION_DEFLATE))
	f.close()
	print("driehoeken ", total, ", ", var_to_bytes(out).size(), " bytes uitgepakt")
	quit()
