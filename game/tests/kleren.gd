extends SceneTree
## What a new outfit costs the first time, and whether the quick way gives exactly the same triangles as the plain one.
const Person = preload("res://scripts/person.gd")
const Guests = preload("res://scripts/guests.gd")
const Mate = preload("res://scripts/mate.gd")

func _init() -> void:
	Person._load()
	var sets := []
	for f in Mate.FRIENDS: sets.append(f.parts)
	for l in Guests.LOOKS: sets.append(l)
	var bad := 0
	for s in sets:
		var t := Time.get_ticks_usec()
		var m: ArrayMesh = Person._dress("", s)
		t = Time.get_ticks_usec() - t
		var got: PackedInt32Array = m.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
		var want := PackedInt32Array()
		var base := 0
		for part in Person.BASE + s:
			var h: Array = Person._meta.parts[part]
			var at := int(h[0])
			var n := int(h[1])
			for i in Person._raw.slice(at + n * 40, at + n * 40 + int(h[2]) * 12).to_int32_array(): want.append(i + base)
			base += n
		if got != want: bad += 1
		print("%5.1f ms  %d punten %d hoeken  %s" % [t / 1000.0, base, got.size(), "OK" if got == want else "FOUT"])
	print("KLAAR kleren, fouten: ", bad)
	quit()
