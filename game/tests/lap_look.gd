extends "res://tests/moods.gd"
## Pictures along the lap as you see them while playing. Run without --headless: -s tests/lap_look.gd -- 20 60 [mood=nacht]
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main._choose("boat", "boat")
	main.play(false)
	var mood := "dag"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("mood="): mood = a.trim_prefix("mood=")
	main.world.mood(mood)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("mood="): continue
		await _go(int(a), 40)
		await _shot("lap_" + a)
	quit()
