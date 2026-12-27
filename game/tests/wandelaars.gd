extends "res://tests/moods.gd"
## Only who can be seen is drawn (with a window also what the graphics card holds): compares what the walkers are with what is in the lists, all the way round. -- <place>


func _run() -> void:
	for a in OS.get_cmdline_user_args(): Map.go(a)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.waters = Map.place
	main.play(false)
	var p = main.world.people
	var c := main.get_viewport().get_camera_3d() as Camera3D
	var wrong := 0
	var why := [0, 0, 0, 0, 0]
	var most := 0
	var least := 999
	var ms := 0
	for k in 40:
		await _go(k * Map.route.size() / 40, 1)
		for i in 60:
			main.boat.step(DT)
			c.rotation.y = k * 0.7 + i * 0.02
			c.global_position = Vector3(main.boat.pos.x, 3.0, main.boat.pos.y)
			var t := Time.get_ticks_usec()
			p.update(main.boat.pos, i * DT, DT, 18.0)
			ms += Time.get_ticks_usec() - t
		var drawn := 0
		for mm in p._rows:
			var r: Array = p._rows[mm]
			drawn += r[1]
			if mm.visible_instance_count != r[1]: why[0] += 1
			for i in r[0].size():
				var f: Dictionary = r[0][i]
				if f.i != i: why[1] += 1
				if i < r[1] and DisplayServer.get_name() != "headless" and mm.get_instance_transform(i).origin.distance_to(f.form.origin) > 0.01: why[2] += 1
				# Everybody close by and in front is there.
		for f in p.folk:
			var on: bool = f.i < p._rows[f.mm][1]
			var off: bool = f.thin.i < p._rows[f.thin.mm][1]
			if f.edge >= 0 and not on and not off and c.is_position_in_frustum(f.at) and Vector2(f.at.x, f.at.z).distance_to(main.boat.pos) < 60.0: why[3] += 1
			# In one of the two lists, never in both.
			if on and off: why[4] += 1
		most = maxi(most, drawn)
		least = mini(least, drawn)
	# Whoever is in sight keeps walking: the step goes on in what is drawn.
	if DisplayServer.get_name() != "headless":
		var f: Dictionary = p.folk.filter(func(q): return not q.bike)[0]
		for i in 5:
			f.phase += 0.7
			f.seen = true
			f.look = Color(f.coat.r, f.coat.g, f.coat.b, f.phase)
			p._draw(f, true)
		if absf(f.mm.get_instance_custom_data(f.i).a - f.phase) > 0.05: wrong += 1
	for w in why: wrong += w
	# A dog barks at who comes past fast, once, and not at who drifts by.
	var woofs := [0]
	p.barked.connect(func(_at): woofs[0] += 1)
	var dog: Dictionary = p.folk.filter(func(f): return f.dog)[0]
	dog.at = Vector3(main.boat.pos.x + 6.0, 0, main.boat.pos.y)
	dog.woof = 0.0
	p._show(dog, main.boat.pos, 4.0, DT, 0.0)
	var slow: int = woofs[0]
	for i in 60: p._show(dog, main.boat.pos, 15.0, DT, 0.0)
	var good: bool = slow == 0 and woofs[0] == 1
	if not good: wrong += 1
	print("OK    " if good else "FOUT  ", "de hond blaft: %d rustig, %d snel" % [slow, woofs[0]])
	print("OK    " if wrong == 0 and most > 8 else "FOUT  ", "%s fout, %d tot %d van de %d getekend, %.0f us per beeld" % [why, least, most, p.folk.size(), ms / 2400.0])
	print("KLAAR wandelaars, fouten: %d" % (0 if wrong == 0 and most > 8 else 1))
	quit()
