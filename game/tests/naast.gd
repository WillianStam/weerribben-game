extends "res://tests/moods.gd"
## The friend beside you in the trick run: shows a trick, waits for yours, on every kind of board. "beeld": pictures.
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _run() -> void:
	var look := "beeld" in OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	if "staand" in OS.get_cmdline_user_args(): root.size = Vector2i(390, 844)
	main.set_process(false)
	main.set_physics_process(false)
	var shots := 0
	for board in ["kneeboard", "plank", "wakeboard", "band", "deur"]:
		main.mode = "board"
		main.plank = board
		main._set_player()
		main.play(true)
		var n = main.beside
		check(n.on and n._crew != null, "%s: %s hangt ernaast" % [board, n.name_()])
		var b = main.boat
		var seen := {}
		var near := INF
		var high := 0.0
		var k := 0
		while main.racing or main.countdown > 0.0:
			k += 1
			if k > 60 * 110: break
			main._physics_process(DT)
			if not main.started: break
			b.steer = signf(sin(k * DT * 1.6))
			if n.state != "": seen[n.state] = true
			near = minf(near, n._pos.distance_to(b.pos))
			high = maxf(high, n.y)
			# Copies everything, except every fourth: that one runs out.
			if n.state == "jij" and n.asked % 4 != 0:
				if not b.airborne and b.immune <= 0.0 and k % 40 == 0:
					b.jump()
					b.vy = 7.5
					b.launched = true      # as if from a wave: the test is about copying, not about finding one
				elif b.airborne and b.trick == "" and b.moves.is_empty() and b._air_left() > 0.6: main._trick(n.key)
			if look and k % 6 == 0:
				main._process(DT * 6.0)
				await process_frame
				var now: bool = n._show and n._air_t > 0.35 and n._air_t < 0.46 or n.state == "jij" and n.left > 11.2 and n.left < 11.3 or n._good > 1.8 and n._good < 1.9
				if now and shots < 8:
					await _shot("naast%d" % shots)
					shots += 1
			elif k % 15 == 0:
				main._process(DT * 15.0)
				await process_frame
		check(seen.has("toon") and seen.has("jij"), "%s: doet voor en wacht" % board)
		check(n.asked >= 3 and n.done >= 2 and n.done <= n.asked, "%s: %d van de %d nagedaan" % [board, n.done, n.asked])
		check(near > 2.5 and high > 1.0 and high < 6.0, "%s: nooit in elkaar (%.1f m), hoogte %.1f m" % [board, near, high])
		if look: break
	main._main_menu()
	check(not main.beside.on, "in het menu is de vriend weg")
	print("KLAAR naast, fouten: ", bad)
	quit()
