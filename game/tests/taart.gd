extends "res://tests/moods.gd"
## The cake on the bow: whoever sails gently brings five layers, whoever does not brings the dish. With beeld: pictures.
var bad := 0


func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)


## A lap of the job, in that gear. wild: swing from left to right instead.
func _sail(gear: int, wild: bool, shots := false) -> int:
	var i: int = main.story.FIRST + 41
	main.play_job(i, false)
	main.set_physics_process(false)
	main.countdown = 0.02
	main.gear = gear
	var b = main.boat
	var p := Pilot.new()
	p.at = main.route_at
	var least := 5
	var worst := 0.0
	var knocks := [0]
	b.crashed.connect(func(_w): knocks[0] += 1)
	for k in 60 * 130:
		var to = main.story.target()
		var here := Map.nearest_route(b.pos)
		p.drive(b, DT, "clean")
		if to != null and main.story.count == 4 and b.pos.distance_to(to) < 75.0:
			var d: Vector2 = to - b.pos
			b.steer = clampf(-angle_difference(b.vel_yaw, atan2(-d.x, -d.y)) * 1.6, -1.0, 1.0)
		if wild: b.steer = signf(sin(k * DT * 2.2))
		main._physics_process(DT)
		if k % 3 == 0: main._process(DT * 3.0)
		if knocks[0] > 0 and OS.has_environment("LOG"): print("klap ", b.pos.round(), " ", here, " ", main.story.count)
		knocks[0] = mini(knocks[0], 0) if OS.has_environment("LOG") else knocks[0]
		if main.story._cake == null or not main.story.running and k > 30: break
		var c = main.story._cake
		if c.left < least and OS.has_environment("LOG"): print("      laag eraf bij ", b.pos.round(), " plek ", here, " ", snapped(b.speed, 0.1), " m/s, scheef ", c.lean, " stuur ", snapped(b.steer, 0.1), " rem ", b.brake, " lucht ", b.airborne)
		least = mini(least, c.left)
		worst = maxf(worst, c.danger)
		if shots and k == 60 * 7: await _shot("taart_1")
		if shots and c.left < 5 and c._loose.size() > 0 and c._loose[-1][2] > 0.2 and least > -5:
			await _shot("taart_2")
			shots = false
	print("      stand %d: %d lagen, scheefst %.2f, %d botsingen, %.0f s" % [gear, least, worst, knocks[0], main.story.time])
	return least


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	Map.go("belt")
	if args.has("staand"): root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	if args.has("beeld"):
		await _sail(1, false, true)
		await _sail(2, true, true)
		var all := {}
		for k in 43: all[k] = true
		for k in [40, 41, 42, 43]:
			var n := {}
			for q in k + 1: n[q] = true
			main.vlot.reveal(k, n, [], Callable())
			for i in 170:
				main._process(DT)
				main.vlot._process(DT)
			await _shot("taart_%d" % k)
			for i in 90:
				main._process(DT)
				main.vlot._process(DT)
			if k == 43: await _shot("taart_44")
			main.vlot.leave()
		quit()
		return
	seed(3)
	check(await _sail(1, false) >= 4, "rustig: de taart blijft staan")
	var some := await _sail(2, false)
	check(some >= 1, "vlot door de bocht: %d lagen" % some)
	check(await _sail(2, true) <= 2, "wild: bijna niets over")
	main._main_menu()
	check(main.story._cake == null and main.boat_node.get_children().all(func(n): return not n.has_method("bump")), "en daarna is hij van de boot")
	print("KLAAR taart, fouten: ", bad)
	quit()
