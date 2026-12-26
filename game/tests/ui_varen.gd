extends "res://tests/ui_art.gd"
## The pictures of the page Vrij varen, from the game itself. Run like ui_art.gd.

func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1, "plank": 1}
	main._choose("boat", "boat")
	var up := Vector3(0, 1, 0)
	# Friends on board.
	main.mood = "dag"
	main.play(false)
	main.countdown = 0.0
	var p := _start(262, "boat", 14.0)
	main.life.guests.appear(main.boat.pos, 3)
	main.life.guests.board()
	await _go(p, 60, func(_i): main.boat.speed = 14.0)
	var b := Vector3(main.boat.pos.x, main.boat.y, main.boat.pos.y)
	var f := Boat.dir(main.boat.yaw)
	var go := Vector3(f.x, 0, f.y)
	var side := Vector3(-f.y, 0, f.x)
	_look(b + go * 5.2 + side * 2.4 + up * 2.0, b + up * 0.8, 46)
	await _card("dag")
	main._main_menu()
	# The barge with the piano.
	main.play_moving("belt")
	main.countdown = 0.0
	main.world.mood("dag")
	p = _start(120, "boat", 11.0)
	main.sjouw._put_behind(main.boat)
	await _go(p, 70, func(_i):
		main.boat.speed = 11.0
		main.sjouw.step(DT, main.boat))
	f = Boat.dir(main.sjouw.yaw)
	go = Vector3(f.x, 0, f.y)
	side = Vector3(-f.y, 0, f.x)
	b = Vector3(main.sjouw.pos.x, 0, main.sjouw.pos.y)
	_look(b - go * 5.6 + side * 2.7 + up * 2.5, b + go * 0.6 + up * 0.75, 52)
	await _card("sjouw")
	main._main_menu()
	# The banana: everybody on it, and everybody off it.
	main.play_banana()
	main.countdown = 0.0
	main.world.mood("dag")
	var ban = main.banaan
	var turn := func(i):
		main.boat.speed = 18.0
		main.boat.steer = 0.75 if i % 200 < 100 else -0.75
		ban.step(DT, main.boat)
	await _go(null, 130, turn)
	f = Boat.dir(ban._yaw)
	go = Vector3(f.x, 0, f.y)
	side = Vector3(-f.y, 0, f.x)
	b = Vector3(ban.pos.x, ban.y, ban.pos.y)
	_look(b + go * 3.9 + side * 3.0 + up * 1.7, b + up * 0.75, 46)
	await _card("banaan")
	for q in ban.folk:
		if q.state == "on": ban._off(q)
	await _go(null, 24, turn)
	var mid := Vector3.ZERO
	for q in ban.folk: mid += Vector3(q.pos.x, q.y, q.pos.y) * 0.25
	_look(mid - go * 5.0 + side * 2.4 + up * 0.8, mid + up * 0.1, 42)
	await _card("kamp")
	print("klaar")
	quit()
