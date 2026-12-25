extends "res://tests/moods.gd"
## The three speeds of the button at the bottom. At walking pace friends step on board and off again without ever braking. "beeld": pictures.
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _sail(to: Vector2, seconds: float, stop: Callable) -> bool:
	for i in int(seconds * 60):
		var way: Vector2 = to - main.boat.pos
		main.boat.steer = clampf(-angle_difference(main.boat.vel_yaw, atan2(-way.x, -way.y)) * 2.4, -1.0, 1.0)
		main.boat.brake = false
		main._throttle(DT)
		main.life.step(DT, true)
		main.boat.step(DT)
		main._watch(DT)
		if stop.call(): return true
		if i % 30 == 0: await process_frame
	return false


func _run() -> void:
	var look := "beeld" in OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.all_boats = true
	var g = main.life.guests
	for kind in g.SEATS:
		main._choose("boat", kind)
		main.play(false)
		main.set_physics_process(false)
		main.countdown = 0.0
		main.lesson.stop()
		main.life.mate.reset()
		main.life.mate._rest = 999.0
		var b = main.boat
		# On open water every gear is slower than the one before.
		var pace := []
		for n in 3:
			main._town = false
			b.place(Vector2(850, 150), Vector2(0, 1), 12.0)
			main.gear = 2 - n
			for i in 240:
				main._town_t = 9.0
				main._throttle(DT)
				b.steer = 0.0
				b.step(DT)
			pace.append(roundi(b.speed * 3.6))
		check(pace[0] > pace[1] * 1.4 and pace[1] > pace[2] * 1.8 and pace[2] <= 15 and pace[2] >= 9, "%s: drie standen, %d, %d en %d km/u" % [kind, pace[0], pace[1], pace[2]])
		# To somebody on the bank, twenty metres on, with the button on walking pace.
		var q: Vector2 = g._quays[0]
		for k in g._quays: if k.distance_to(Map.route[130]) < q.distance_to(Map.route[130]): q = k
		g.appear(q, g.SEATS[kind].size())
		var in_ := Map.to_bank(q)
		var along := in_.orthogonal()
		var side := q - in_ * 3.6
		b.place(side - along * 22.0, along, 12.0)
		main.world.arrive(b.pos)
		main.gear = 1
		main.hud.gas.emit()
		check(main.gear == 0, "%s: een tik verder is stapvoets" % kind)
		var got: bool = await _sail(side + along * 14.0, 14.0, func(): return g.state in ["in", "on"])
		check(got, "%s: vrienden stappen in zonder te remmen, bij %.1f km/u" % [kind, b.speed * 3.6])
		if look and kind == "boat":
			for i in 20: main._process(DT)
			await process_frame
			await _shot("standen")
		await _sail(b.pos + Boat.dir(b.yaw) * 40.0, 2.0, func(): return g.state == "on")
		check(main.astray.is_empty(), "%s: niet voor vastgelopen aangezien" % kind)
		# And off again where they want to be.
		g.to = b.pos + Boat.dir(b.yaw) * 25.0
		var off: bool = await _sail(g.to, 12.0, func(): return g.state not in ["in", "on"])
		check(off, "%s: en weer uit" % kind)
		g._clear()
	# On again, and in a chase the button is gone and so is the slow boat.
	main.hud.gas.emit()
	check(main.gear == 2, "nog een tik: weer vol gas")
	main.gear = 0
	main._throttle(DT)
	check(main.boat.crawl, "stapvoets staat aan")
	main.play_chase()
	main._throttle(DT)
	check(not main.boat.crawl, "in een achtervolging niet")
	print("KLAAR standen, fouten: ", bad)
	quit(1 if bad else 0)
