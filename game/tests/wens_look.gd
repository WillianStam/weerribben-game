extends "res://tests/drukte_look.gd"
## A wish on the screen, just asked and just granted. "staand" for a phone held upright.
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	look = true
	main.set_process(false)
	main.play(false)
	main.world.mood("dag")
	main.set_physics_process(false)
	main.hud.chores.hide_now()
	var name := "wensv" if "staand" in OS.get_cmdline_user_args() else "wens"
	await _go(200, 10)
	var p := Pilot.new()
	p.at = 200
	var g = main.life.guests
	g.appear(main.boat.pos + Vector2(3, 0), 3)
	g.board()
	main.life.mate._rest = 99.0
	g.to = Map.route[275]
	main.course.begin(g.to)
	await _tick(p, 150, "clean", true)
	g._wish_t = 0.0
	await _tick(p, 20, "clean", true)
	await _shot(name + "0")
	if g._wish >= 0: g._done = 9.0
	g._wish = 0
	main.boat.jump()
	await _tick(p, 14, "clean", true)
	await _shot(name + "1")
	quit()
