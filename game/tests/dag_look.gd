extends SceneTree
## Pictures of the race of the day: the page and the start. -s tests/dag_look.gd
func _init() -> void: _run.call_deferred()


func _run() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 5: await process_frame
	var Daily = load("res://scripts/daily.gd")
	var day: int = main.Prizes.today()
	while Daily.card(day).place != "belt": day += 1
	main.TRACKS.dag = Daily.card(day)
	main.lap = "dag"
	main._page("race")
	main.TRACKS.dag = Daily.card(day)
	main._page("race")
	for k in 4:
		if k == 1:
			main.TRACKS.dag = Daily.card(day)
			main.game = "race"
			main.play(true)
			main.countdown = 0.0
		for i in [30, 30, 150, 200][k]: await process_frame
		root.get_texture().get_image().save_png("res://../blender/preview/dag_%d.png" % k)
	quit()
