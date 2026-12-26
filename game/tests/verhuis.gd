extends "res://tests/moods.gd"
## Moving house through a village: what falls off at which speed, fetching it, unloading. "beeld": pictures.
var bad := 0

func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


## Sails the whole trip. top: how fast at most; fetch: go back for what floats.
func _trip(top: float, fetch: bool, look := "") -> Dictionary:
	main.play_moving(Map.place)
	main.countdown = 0.0
	var s = main.sjouw
	var p := Pilot.new()
	p.at = main.route_at
	var hardest := 0.0
	var gone := []
	var i := 0
	while main.started and i < 60 * 300:
		i += 1
		p.drive(main.boat, DT)
		var want := top
		var left: float = main.boat.pos.distance_to(s.end())
		if left < 45.0: want = 9.0
		var goal = s.target()
		if fetch and goal != null and goal != s.end():
			var to: Vector2 = goal - main.boat.pos
			# Only what lies near and not behind: this one never turns round.
			if to.length() < 40.0: want = 8.0
		main.boat.brake = main.boat.brake or main.boat.speed > want
		main.life.step(DT, true)
		main.boat.step(DT)
		s.step(DT, main.boat)
		main.route_at = Map.nearest_route(main.boat.pos, main.route_at)
		main._watch(DT)
		if s.there(main.boat): main._moved()
		if i % 6 == 0: main._process(DT * 6)
		hardest = maxf(hardest, s._push.length())
		for g in s.goods:
			if g.state == "fly" and g.t < DT * 1.5: gone.append(s.GOODS[g.i][0])
			if look != "" and g.state == "fly" and absf(g.t - 0.35) < DT * 0.6:
				main._process(DT)
				await process_frame
				await _shot("sjouw_val")
		if look != "" and i in [240, 900, 1500]:
			main._process(DT)
			await process_frame
			await _shot("sjouw_%s%d" % [look, i])
	return {"left": s.aboard(), "time": s.time, "hard": hardest, "gone": gone, "stars": s.stars(), "score": main.score, "done": not main.started}


func _run() -> void:
	var look := "beeld" in OS.get_cmdline_user_args()
	for place in ["belt", "giethoorn", "kalenberg"]:
		Map.go(place)
		main = load("res://main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		main.set_process(false)
		main.set_physics_process(false)
		main.sound.on = false
		main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1, "plank": 1}
		main.all_boats = true
		main.kind = "boat"
		main._set_player()
		if place == "belt":
			main.outing = "sjouw"
			main._page("vrij")
			if look:
				for i in 30: main._process(DT)
				await process_frame
				await _shot("sjouw_blad")
		for top in ([13.0, 30.0] if look else [11.0, 13.0, 15.0, 17.0, 30.0]):
			var r: Dictionary = await _trip(top, true, place if look and top > 20.0 else "")
			print("      %s, hoogstens %d: %s" % [place, top, r])
			check(r.done, "%s: aangekomen" % place)
			if top == 11.0: check(r.left >= 5, "rustig varen: hooguit een botsing kost iets (%d)" % r.left)
			if top == 30.0: check(r.gone.size() >= 2, "volgas: er gaat iets overboord (%d)" % r.gone.size())
		if look: await _shot("sjouw_klaar_" + place)
		# Something in the water: too fast does not work, slowly it comes back on board.
		main.play_moving(place)
		main.countdown = 0.0
		var s = main.sjouw
		s._over(s.goods[2])
		for i in 200: s.step(DT, main.boat)
		check(s.goods[2].state in ["swim", "climb", "on"], "de piano drijft")
		s.goods[2].state = "swim"
		main.boat.speed = 18.0
		for i in 30: s.step(DT, main.boat)
		check(s.goods[2].state == "swim" and s.aboard() == 5, "te hard: hij blijft liggen")
		main.boat.speed = 5.0
		for i in 80: s.step(DT, main.boat)
		check(s.goods[2].state == "on" and s.aboard() == 6, "gas los: hij staat er weer op")
		s._push = Vector2(7.0, 0.0)
		s.step(DT, main.boat)
		check(s.strain > 0.9 and s.strain < 1.3, "de klok heeft het zwaar: %.2f" % s.strain)
		for i in 120: s.step(DT, main.boat)
		check(s.strain < 0.6 and not "schuift" in s.line(), "daarna is het weer rustig: %.2f" % s.strain)
		main.hud.say("Nog van net")
		main.play(false)
		check(main.hud._message <= 0.0, "een nieuw spel begint zonder oude meldingen")
		main._main_menu()
		check(not main.sjouw.visible and not main.sjouw.on, "daarna is de schuit weg")
		main.free()
		await process_frame
	print("KLAAR verhuis, fouten: ", bad)
	quit()
