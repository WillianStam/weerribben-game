extends "res://tests/moods.gd"
## The slides behind the boat: up onto each of them, all the way over it, tricks on top, and off again on your feet. With beeld: pictures.
var bad := 0
var look := "beeld" in OS.get_cmdline_user_args()
var said: Array = []
var falls: Array = []


func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)


func _run() -> void:
	Map.go("belt")
	if "staand" in OS.get_cmdline_user_args(): root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"plank": true, "varen": true, "ogen": true}
	main.tow_where = "belt"
	main.mode = "board"
	main.mood = "dag"
	check(main.glij.rails.size() >= 4, "%d dingen om over te glijden" % main.glij.rails.size())
	var kinds := {}
	for r in main.glij.rails:
		kinds[r[2]] = 1
		if Map.water_distance(r[0]) > -3.0 or Map.ramps.any(func(q): return q.p.distance_to(r[0]) < 14.0): check(false, "%s ligt in de weg bij %s" % [r[2], r[0]])
	check(kinds.size() == 4, "alle vier de soorten")
	for plank in ["plank", "kneeboard", "wakeboard", "band", "deur"]:
		for k in 4:
			var r: Array = main.glij.rails[k]
			main.plank = plank
			main._set_player()
			main.play(true)
			main.set_physics_process(false)
			main.world.mood("dag")
			main.countdown = 0.0
			var b = main.boat
			said.clear()
			falls.clear()
			b.event.connect(func(a, n = 0, _c = 0): said.append([a, n]))
			b.crashed.connect(func(w): falls.append([w, Map.ramp(b.pos), b.pos.distance_to(r[0]), b.y, b.surface(b.pos), Map.ramps.map(func(q): return b.pos.distance_to(q.p)).min()]))
			# Forty metres in front of it.
			if plank == "plank": print("      bocht: ", main.slalom.slides[k / 2].bend, "  golven: ", main.slalom.gaps.size())
			var line: PackedVector2Array = Map.circuit
			var near := 0
			for i in line.size(): if line[i].distance_to(r[0]) < line[near].distance_to(r[0]): near = i
			b.from = fposmod(near * 4.0 - 55.0, line.size() * 4.0)
			b.place(Vector2.ZERO, Vector2.ZERO, 18.0)
			var most := 0.0
			var on_ := 0
			var swiped := 0
			var after := 0
			for i in 60 * 6:
				var off: float = (b.pos - r[0]).cross(r[1])
				var want: float = clampf(b.angle + 2.0 * off / 15.0, -0.6, 0.6) if on_ == 0 else b.angle
				b.steer = clampf((want / b.board.wide), -1.0, 1.0) if on_ == 0 else 0.0
				if b.deck > 0.0:
					on_ += 1
					if on_ in [10] and b.do_trick("left"): swiped += 1
				elif on_ > 0:
					after += 1
					if after > 60: break
				main._physics_process(DT)
				if i % 2 == 0: main._process(DT * 2.0)
				most = maxf(most, b.rail)
				if look and plank == "wakeboard" and on_ in [1, 30]: await _shot("glij_%d_%d" % [k, on_])
			var slid := said.filter(func(q): return q[0].begins_with("Glijden over"))
			var top := said.filter(func(q): return q[0].ends_with("erbovenop"))
			check(falls.is_empty() and plank == "band" or slid.size() == 1 and falls.is_empty() and most > main.glij.KINDS[r[2]][1] * 0.7, "%s over %s: %.0f m, %s%s" % [plank, r[2], most, slid, falls])
			check(swiped == 0 or plank == "band" or top.size() == 1, "   bovenop: %s" % [top])
	check(main.prizes.counts.get("glij", 0.0) >= 19.0, "ze tellen voor de medaille: %d" % main.prizes.counts.get("glij", 0.0))
	# A boat never meets them.
	main.mode = "boat"
	main._set_player()
	main.play(false)
	check(not main.glij.visible and main.glij.under(main.glij.rails[0][0]).is_empty(), "met de boot liggen ze er niet")
	print("KLAAR glij, fouten: ", bad)
	quit()
