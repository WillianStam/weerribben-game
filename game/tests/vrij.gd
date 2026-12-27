extends SceneTree
## Free sailing for minutes on end in every place, with stunts: chases start, end, and you always sail on.
## godot --headless --path game -s tests/vrij.gd -- belt|beulaker|giethoorn
const Map = preload("res://scripts/map.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0


func _init() -> void: _run.call_deferred()


func _run() -> void:
	var where: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "belt"
	Map.go(where)
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.waters = where
	main._choose("boat", "boat")
	main.play(false)
	main.set_physics_process(false)
	var bad := 0
	var n := {"kort": 0, "los": 0, "gepakt": 0, "waarschuwing": 0}
	var was := false
	var moved := 0.0
	var spot: Vector2 = main.life.police.pos
	var dry := 0
	var last := ""
	var longest := 0.0
	for post in main.life.WAIT[where]:
		if main.pursuit.on: main._end_free()
		await process_frame
		main.boat.place(Map.route[post - 14], Map.route[post - 12] - Map.route[post - 14], 11.0)
		main.life.arrive()
		main.life._calm = 0.0
		var p := Pilot.new()
		p.at = post - 14
		for i in 60 * 50:
			if not main.pursuit.on:
				main.boat.speed = minf(main.boat.speed, 11.5)      # slow enough not to be flashed
				if i % 150 == 149: main._on_event("Over een bootje", 120)
			p.drive(main.boat, DT)
			main._physics_process(DT)
			# This test gets its input from the pilot, so the boat is steered again after the controls have been read.
			var at: Vector2 = main.life.police.pos
			if at.x > -9000.0 and at.distance_to(spot) < 3.0:
				moved += at.distance_to(spot)
				if Map.water_distance(at) > -0.8: dry += 1
			spot = at
			var m: String = main.hud.labels.message.text
			if m != last and m == "Wouter ziet je!": n.waarschuwing += 1
			if m != last and m == "Aangehouden!": n.gepakt += 1
			if m != last and m == "Ontsnapt!": n.los += 1
			last = m
			if main.pursuit.on and not was: n.kort += 1
			was = main.pursuit.on
			if main.racing: bad += 1      # no clock in free sailing
			if main.pursuit.on: longest = maxf(longest, main.pursuit.time)
			if not main.started or main.menu_open:
				bad += 1
				break
			if i % 60 == 0: await process_frame
	if n.kort == 0 or n.waarschuwing == 0 or dry > 30: bad += 1
	print("KLAAR vrij %s %s: %s, langste %.0f s, Wouter voer %.0f m, %d keer te dicht op de kant, fouten %d" % ["OK   " if bad == 0 else "FOUT ", where, n, longest, moved, dry, bad])
	quit()
