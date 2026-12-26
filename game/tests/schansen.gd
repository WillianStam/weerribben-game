extends "res://tests/moods.gd"
## The five kinds of ramps: every village has them, you take off from each, and every kind counts once.
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _run() -> void:
	Map.go(OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else "belt")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.waters = Map.place
	main.play(false)
	main.world.mood("dag")
	main.countdown = 0.0
	main.life._calm = 999.0
	main.gear = 2
	var b = main.boat
	var seen := {}
	var flew := 0
	var many := 0
	for r in Map.ramps:
		if not r.has("look"): continue
		seen[r.look] = seen.get(r.look, 0) + 1
		many += 1
		b.place(r.p - r.d * 16.0, r.d, 17.0)
		b.immune = 0.0
		var got := [""]
		var on_ := func(q): got[0] = q.look
		b.off_ramp.connect(on_)
		var top := 0.0
		for k in 100:
			main._physics_process(DT)
			top = maxf(top, b.y)
		b.off_ramp.disconnect(on_)
		if got[0] == r.look and top > 1.7: flew += 1
		else: print("      %s bij %s: %s, %.1f m" % [r.look, r.p, got[0], top])
	check(seen.size() == 5, "vijf soorten: %s" % seen)
	check(flew >= many - 2, "%d van de %d schansen gooien je de lucht in" % [flew, many])
	# Both thumbs at the top of every one of them: always answered, and always a good deal higher.
	var refused := 0
	var low := 99.0
	var weak := 0
	for r in Map.ramps:
		if not r.has("look"): continue
		b.place(r.p - r.d * 16.0, r.d, 17.0)
		b.immune = 0.0
		var top := 0.0
		var pressed := false
		for k in 110:
			main._physics_process(DT)
			if not pressed and not b.airborne and (b.pos - r.p).dot(r.d) > 1.2:
				pressed = true
				if not b.jump() or not b.launched: refused += 1
			top = maxf(top, b.y)
		if top < 2.9:
			weak += 1
			print("      laag bij %s %s: %.1f m, gedrukt %s, gebotst %s" % [r.look, r.p, top, pressed, b.immune > 0.0])
		low = minf(low, top)
	check(refused == 0 and weak <= 2, "op tijd drukken werkt altijd: %d geweigerd, %d te laag (laagste %.1f m)" % [refused, weak, low])
	# Too early, by as much as thumbs are: it waits for the slope, or for the water.
	var early := 0
	var asked := 0
	for r in Map.ramps:
		if not r.has("look"): continue
		b.place(r.p - r.d * 16.0, r.d, 17.0)
		b.immune = 0.0
		var pressed := false
		var top := 0.0
		for k in 110:
			main._physics_process(DT)
			if not pressed and not b.airborne and (b.pos - r.p).dot(r.d) > -5.4:
				pressed = true
				asked += 1
				main._jump()
			top = maxf(top, b.y)
		if top > 2.9: early += 1
		else: print("      te vroeg bij %s %s: %.1f m" % [r.look, r.p, top])
	check(early >= asked - 2, "een tel te vroeg voor de schans: %d van de %d keer toch goed" % [early, asked])
	var again := 0
	for i in 12:
		b.place(Map.route[i * 7], Map.route[i * 7 + 2] - Map.route[i * 7], 14.0)
		b.immune = 0.0
		main._physics_process(DT)
		main._jump()
		var pressed := false
		var twice := false
		for k in 90:
			main._physics_process(DT)
			if not pressed and b.airborne and b.vy < 0.0 and b.y < 0.55:
				pressed = true
				main._jump()
			elif pressed and b.vy > 2.0: twice = true
		if twice: again += 1
		else: print("      landing %d: gedrukt %s bij %s" % [i, pressed, b.pos])
	check(again >= 10, "vlak voor de landing drukken: %d van de 12 keer meteen weer omhoog" % again)
	check(main.prizes.counts.get("schansen", 0.0) == 5.0, "elke soort telt een keer: %s" % main.prizes.counts.get("schansen", 0.0))
	print("KLAAR schansen, fouten: ", bad)
	quit()
