extends "res://tests/moods.gd"
## The buoys behind the boat: there are enough, they can be done on every board, and whoever does nothing gets nothing. "beeld": pictures.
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
	main.sound.on = false
	var s = main.slalom
	check(s.buoys.size() >= 20 and s.buoys.size() % 4 == 0, "%d boeien" % s.buoys.size())
	check(s.buoys.all(func(b): return Map.water_distance(b.p + b.o * 1.5) < -0.5), "ruimte om erbuiten langs te gaan")
	var shots := 0
	for board in ["kneeboard", "plank", "wakeboard", "band", "deur"]:
		for clever in ([true, false] if board == "plank" else [true]):
			main.mode = "board"
			main.plank = board
			main._set_player()
			main.play(true)
			var b = main.boat
			var passed := [0, 0]
			var count := func(_r): passed[0] += 1
			var knock := func(): passed[1] += 1
			s.passed.connect(count)
			s.hit.connect(knock)
			for i in 60 * 97:
				main._physics_process(DT)
				if not main.started: break
				var q = s.next(b.pos) if clever else null
				b.steer = 0.0
				if q != null:
					# Hang a bit further out than the buoy.
					var side: float = signf(q.o.dot(Vector2(-q.d.y, q.d.x)))
					b.steer = clampf((asin((s.OUT + 1.9) / 15.0) * side - b.angle) * 6.0, -1.0, 1.0)
				if look and board == "kneeboard" and i % 4 == 0:
					main._process(DT * 4.0)
					await process_frame
					if q != null and q.nr == 1 and shots < 2 and b.pos.distance_to(q.p) < 11.0:
						await _shot("sl%s%d" % ["t" if root.size.y > root.size.x else "", shots])
						shots += 1
			s.passed.disconnect(count)
			s.hit.disconnect(knock)
			if clever: check(s.sets >= 1, "%s: %d slaloms, %d boeien om, %d geraakt" % [board, s.sets, passed[0], passed[1]])
			else: check(s.sets == 0, "wie niets doet slalomt niet")
			if look: break
		if look: break
	print("KLAAR slalom, fouten: %d" % bad)
	quit()

