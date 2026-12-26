extends "res://tests/moods.gd"
## What the scripts cost: average and worst time per picture of every script, while sailing. -s tests/cpu.gd [-- giethoorn] [vol: a full boat and a friend on a plank]
var time := {}
var missing := {}


func _call(o: Object, f: String, a: Array, name := "") -> void:
	var t := Time.get_ticks_usec()
	o.callv(f, a)
	t = Time.get_ticks_usec() - t
	var k: String = name if name != "" else o.get_script().resource_path.get_file() + "." + f
	if not time.has(k): time[k] = [0.0, 0.0, 0]
	time[k][0] += t
	time[k][1] = maxf(time[k][1], t)
	time[k][2] += 1


func _run() -> void:
	var where: String = "giethoorn" if "giethoorn" in OS.get_cmdline_user_args() else "zwartsluis" if "zwartsluis" in OS.get_cmdline_user_args() else "kalenberg" if "kalenberg" in OS.get_cmdline_user_args() else "belt"
	if where != "belt": Map.go(where)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	main.waters = Map.place
	main.play(false)
	main.world.mood("dag")
	await _go(100, 30)
	main.set_physics_process(true)
	var all := [main] + main.find_children("*", "", true, false).filter(func(n): return n.get_script() != null)
	var steps := []; var draws := []
	for n in all:
		if n.is_physics_processing(): steps.append(n)
		if n.is_processing(): draws.append(n)
	for n in all:
		n.set_physics_process(false)
		n.set_process(false)
	time.clear()
	if "vol" in OS.get_cmdline_user_args(): _full()
	var p := Pilot.new()
	p.at = 100
	var frames := 900
	for i in frames:
		p.drive(main.boat, DT)
		for n in steps:
			if is_instance_valid(n): _call(n, "_physics_process", [DT])
		for n in draws:
			if is_instance_valid(n): _call(n, "_process", [DT])
		if not "kort" in OS.get_cmdline_user_args():
			# What is inside those, once more by itself.
			var l = main.life
			_call(l, "step", [DT, true])
			_call(l, "update", [DT])
			for sub in [l.traffic, l.birds, l.party, l.regatta, l.nature, l.passage, main.world.people, main.world.bridges, main.world.plants, main.world.night]:
				if sub == null: continue
				for f in ["step", "update"]:
					if not sub.has_method(f): continue
					var info: Array = sub.get_method_list().filter(func(m): return m.name == f)
					var args := []
					for a in info[0].args:
						args.append(Vector3(main.boat.pos.x, 1.0, main.boat.pos.y) if a.type == TYPE_VECTOR3 else {"dt": DT, "clock": l.clock, "t": l.clock, "time": main.boat.time, "me": main.boat.pos, "at": main.boat.pos, "pos": main.boat.pos, "boat": main.boat, "p": main.boat.pos}.get(a.name, null))
					if null in args: missing[sub.get_script().resource_path.get_file() + "." + f + str(info[0].args.map(func(a): return a.name))] = true
					else: _call(sub, f, args)
		if i % 30 == 0: await process_frame
	var rows := time.keys()
	rows.sort_custom(func(a, b): return time[a][0] > time[b][0])
	print("%s: per beeld gemiddeld, ergste (microseconden)" % where)
	for k in rows.slice(0, 26): print("%8.0f %8.0f  %s x%d" % [time[k][0] / frames, time[k][1], k, time[k][2] / frames])
	print("niet apart gemeten: ", missing.keys())
	quit()
