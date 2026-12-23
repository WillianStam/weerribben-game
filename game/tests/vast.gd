extends SceneTree
## Bumping into the houses of Blauwe Hand over and over: the game has to help you out. The whole game runs here, not only the boat.
const Map = preload("res://scripts/map.gd")
const DT := 1.0 / 60.0


func _init() -> void: _run.call_deferred()


func _run() -> void:
	Map.go("beulaker")
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.waters = "beulaker"
	await process_frame
	main._choose("boat", "boat")
	main.play(false)
	main.set_physics_process(false)
	main.countdown = 0.0
	var bad := 0
	for way in 8:
		main.boat.place(Vector2(738, 528), Vector2.from_angle(way * TAU / 8), 12.0)
		main.astray = {}
		var helped := false
		var far := 0.0
		for i in 25 * 60:
			main._physics_process(DT)
			if not main.astray.is_empty(): helped = true
			far = maxf(far, main.boat.pos.distance_to(Vector2(738, 528)))
		var ok := helped or far > 60.0
		if not ok: bad += 1
		print("OK    " if ok else "FOUT  ", "richting %d: hulp %s, %d m weg" % [way, helped, far])
	print("KLAAR vast, fouten: ", bad)
	quit()
