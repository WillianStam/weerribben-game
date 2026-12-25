extends "res://tests/moods.gd"
## Which part of the life around you takes how long per picture, on average and at worst; and is the reed there in time?
## -s tests/deeltjes.gd -- [belt|giethoorn]
func _run() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: Map.go(a[0])
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.waters = Map.place
	main.play(false)
	main.set_process(false)
	main.set_physics_process(false)
	main.countdown = 0.0
	var p := Pilot.new()
	var w = main.world
	var l = main.life
	var b = main.boat
	var parts := {"planten": func(): w.plants.grow(b.pos), "mensen": func(): w.people.update(b.pos, b.time, DT, b.speed), "winter": func(): w.winter.update(b, DT),
		"verkeer": func(): l.traffic.update(DT, b.time, _me()), "vogels": func(): l.birds.update(b, b.time, DT), "bakens": func(): l.landmarks.update(b.pos, b.speed, b.time, DT), "natuur": func(): l.nature.update(b.time, DT, b.pos),
		"huizen": func(): l.real.update(DT, b.pos, 0.0), "golf": func(): l.party.update(DT, b.time, _me()), "maat": func(): l.mate.update(DT, b), "gasten": func(): l.guests.update(DT, b), "vlot": func(): l.feest.update(DT, b.time, _me()),
		"regatta": func(): l.regatta.update(DT, b.time, _me()), "beulake": func(): l.beulake.update(DT, b.time), "snack": func(): l.snack.update(DT, b.time, b), "politie": func(): l.police.update(DT, b.time, _me(), 190.0),
		"leven stap": func(): l.step(DT, true), "natuur stap": func(): l.nature.step(DT, b, l.birds.groups), "kaartje": func(): l.dots(), "prijzen": func(): main.prizes.step(DT, b)}
	var sum := {}
	var top := {}
	var over := {}
	while w.plants.grow(Map.route[0]): pass
	b.place(Map.route[0], Map.route[3] - Map.route[0])
	p.at = 0
	var late := 0
	for i in 60 * 100:
		p.drive(b, DT)
		b.step(DT)
		for k in parts:
			var t := Time.get_ticks_usec()
			parts[k].call()
			var d := Time.get_ticks_usec() - t
			sum[k] = sum.get(k, 0) + d
			top[k] = maxi(top.get(k, 0), d)
			if d > 1500: over[k] = over.get(k, 0) + 1
		if i % 10 == 0:
			var C: float = w.plants.CHUNK
			var c := Vector2i(floori(b.pos.x / C), floori(b.pos.y / C))
			for z in range(-3, 4): for x in range(-3, 4): for kind in 4:
				if ((Vector2(c.x + x, c.y + z) + Vector2(0.5, 0.5)) * C - b.pos).length() < w.plants.VIEW[kind] * 0.7 and not w.plants._chunks.has(Vector3i(c.x + x, c.y + z, kind)): late += 1
		if i % 30 == 0: await process_frame
	var names := parts.keys()
	names.sort_custom(func(x, y): return top[x] > top[y])
	for k in names: print("DEEL %-12s gemiddeld %4d us, ergste %5d us, boven 1,5 ms: %d" % [k, sum[k] / 6000, top[k], over.get(k, 0)])
	print("DEEL riet te laat: ", late)
	print("KLAAR deeltjes, fouten: ", int(late > 0))
	quit()


func _me() -> Vector3: return Vector3(main.boat.pos.x, main.boat.y + 1.0, main.boat.pos.y)
