extends "res://tests/maat.gd"
## A full boat with somebody on a plank behind it: what the screen looks like. "staand" for a phone held upright.
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	look = true
	main.set_process(false)
	main.play(false)
	main.world.mood("dag")
	main.set_physics_process(false)
	main.hud.chores.hide_now()
	var name := "druktev" if "staand" in OS.get_cmdline_user_args() else "drukte"
	await _go(430, 10)
	var p := Pilot.new()
	p.at = 430
	main.life.guests.appear(main.boat.pos + Vector2(3, 0), 3)
	main.life.guests.board()
	main.life.mate.appear(main.boat.pos + Boat.dir(main.boat.yaw) * 12.0, 0)
	await _tick(p, 60, "clean", true)
	await _shot(name + "0")
	await _tick(p, 130, "clean", true)
	await _tick(p, 60)
	await _shot(name + "1")
	main._on_event("Mooie drift", 200)
	main.boat.jump()
	await _tick(p, 24)
	await _shot(name + "2")
	quit()
