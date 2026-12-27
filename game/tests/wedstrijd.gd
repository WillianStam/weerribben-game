extends "res://tests/race.gd"
## The sailing race: whoever zigzags and rides the gusts wins, whoever steers straight into the wind does not.
const Boat := preload("res://scripts/boat.gd")


## One race. smart: 0 straight at the buoy, 1 zigzags, 2 rides the gusts as well.
func _go(smart: int) -> Dictionary:
	main.play_sailing()
	main.countdown = 0.0
	var s = main.wedstrijd
	var tack := 1.0
	var into := atan2(Map.WIND.x, Map.WIND.y)
	var w: Vector2 = Map.WIND.normalized()
	var steps := 0
	var close := 99.0
	var legs := []
	while s.on and steps < 60 * 240:
		steps += 1
		var b = main.boat
		var to: Vector2 = s.goal() - b.pos
		var want := atan2(-to.x, -to.y)
		if smart > 0 and to.length() > 42.0 and absf(angle_difference(into, want)) < 0.86:
			var aside: float = -to.dot(w.orthogonal())
			var carries := signf(Boat.dir(into + 0.92 * tack).dot(w.orthogonal()))
			if aside * carries > 9.0 + 0.16 * to.length(): tack = -tack
			want = into + 0.92 * tack
		var steer := clampf(-angle_difference(b.yaw, want) * 2.2, -1.0, 1.0)
		if smart == 2 and b.gust > 0.0: steer = b.windward * 0.5
		b.steer = lerpf(b.steer, steer, 0.2)
		var was: int = s.leg
		main._physics_process(DT)
		if s.leg != was: legs.append(snappedf(s.time, 0.1))
		if steps % 6 == 0: main._process(DT * 6)
		for f in s.foes: if s.time > 3.0: close = minf(close, -Map.water_distance(f.r.pos))
	return {"place": s.place, "time": s.time, "done": s.leg >= s.total(), "legs": legs, "close": close, "homes": s.foes.map(func(f): return snappedf(f.home, 0.1)), "order": s.order(), "caught": main.boat.caught}


func _run() -> void:
	seed(5)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.kind = "boat"
	var got := []
	for smart in 3:
		var r := _go(smart)
		print("      ", ["recht", "schuin", "met vlagen"][smart], "  ", r)
		check(r.done and main.hud.menus.page == "klaar" or r.done, "de wedstrijd komt af")
		check(r.close > 1.5, "niemand vaart de kant op")
		check(r.order.size() == 4 and r.order[r.place - 1] == "Jij", "de uitslag klopt met je plek")
		got.append(r)
	check(got[1].time < got[0].time - 3.0, "om en om is sneller dan recht erin (%.1f tegen %.1f)" % [got[1].time, got[0].time])
	check(got[2].time < got[0].time - 5.0, "ook wie vooral vlagen pakt is veel sneller (%.1f)" % got[2].time)
	# The others have their luck as well: now and then one of them is a few tenths faster.
	var first: float = got[2].homes.filter(func(h): return h > 0.0).reduce(func(a, b): return minf(a, b), INF)
	check(got[0].place >= 3 and got[2].place <= 2 and got[2].time < first + 1.5, "slim zeilen vecht om de winst, recht varen niet")
	check(main.wedstrijd.record() > 0.0, "het record is bewaard")
	# After two wins somebody of standing takes part, and she goes straight into the wind.
	main.Book.open().set_value("race", "zeil_winst", 2)
	var lady := _go(1)
	print("      met de barones  ", lady)
	check("De barones" in lady.order and not "Slof" in lady.order and lady.done, "de barones vaart mee")
	check(lady.homes[2] == 0.0 or lady.homes[2] > lady.time - 8.0, "maar te verslaan is ze")
	main._main_menu()
	check(main.kind == "boat" and not main.wedstrijd.visible, "je eigen boot terug, boeien weg")
	print("KLAAR wedstrijd, fouten: %d" % bad)
	quit()
