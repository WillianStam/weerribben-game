extends SceneTree
## After sunset you hear frogs instead of birds, and the fire on your own raft when you are near.
var bad := 0
func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)

func _init() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	for k in 24: main.story.done[68 + k] = 1
	main.lesson.known = {"varen": true, "ogen": true}
	main._main_menu()
	for m in ["dag", "avond", "nacht", "storm"]:
		main.mood = m
		main.play(false)
		main.boat.speed = 0.0
		main.countdown = 0.0
		for i in 60:
			main.boat.speed = 0.0
			main.life.step(1.0 / 60.0, true)
			main.vlot._process(1.0 / 60.0)
			main._process(1.0 / 60.0)
		var l: Dictionary = main.sound.level
		print("      %s: vogels %.2f, kikkers %.2f, vuur %.2f, regen %.2f" % [m, l.marsh, l.kikkers, l.vuur, l.regen])
		check((l.kikkers > 0.1) == (m in ["avond", "nacht"]) and (l.vuur > 0.1) == (m in ["avond", "nacht"]) and (l.marsh > 0.2) == (m == "dag"), m)
	main.boat.pos = main.vlot.MID + Vector2(120, 0)
	main.mood = "nacht"
	main.world.mood("nacht")
	for i in 120:
		main.life.step(1.0 / 60.0, true)
		main.cam.position = Vector3(main.boat.pos.x, 3, main.boat.pos.y)
		main.vlot._process(1.0 / 60.0)
		main._process(1.0 / 60.0)
	check(main.sound.level.vuur < 0.02, "verderop hoor je het vuur niet meer")
	print("KLAAR avond, fouten: %d" % bad)
	quit()
