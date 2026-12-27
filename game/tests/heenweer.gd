extends "res://tests/travel.gd"
## Back and forth between the villages: every time the whole world is built again, and the old one has to be gone completely.
func _now() -> Array:
	return [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0]

func _run() -> void:
	Map.go("belt")
	change_scene_to_packed(load("res://main.tscn"))
	await arrive("belt")
	var seen := []
	for k in 6:
		for to in (["kalenberg", "belt"] if k < 5 else ["giethoorn", "beulaker", "zwartsluis", "belt"]):
			main.sound.on = false
			main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1, "plank": 1}
			main.waters = to
			main.mode = "boat"
			main.play(false)
			await arrive(to)
		for i in 20:
			main._physics_process(DT)
			main._process(DT)
			await process_frame
		seen.append(_now())
		print("      ", seen[-1])
	var a: Array = seen[1]
	for i in range(2, 6):
		var b: Array = seen[i]
		check(absi(b[0] - a[0]) < 400 and b[2] - a[2] < 60 and b[3] <= a[3] and b[4] - a[4] < 6.0, "na %d keer heen en weer: nodes %+d, dingen %+d, bronnen %+d, wezen %+d, %+.1f MB" % [i + 1, b[0] - a[0], b[1] - a[1], b[2] - a[2], b[3] - a[3], b[4] - a[4]])
	print("KLAAR heenweer, fouten: %d" % bad)
	quit()
