extends SceneTree
## Races through the whole game: gates, record, ghost and sound. Puts the saved scores back afterwards.

const Map = preload("res://scripts/map.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0
var bad := 0
var main: Node


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _init() -> void:
	_run.call_deferred()


func _lap(limp: float) -> Dictionary:
	main.play(true)
	main.countdown = 0.0
	main.set_physics_process(false)
	main.boat.speed = 14.0
	var p := Pilot.new()
	p.at = 2
	var far := 0.0
	var splits := []
	var falls := [0]
	var count := func(_why): falls[0] += 1
	main.boat.crashed.connect(count)
	for i in 60 * 200:
		p.drive(main.boat, DT)
		if limp > 0.0 and i % 240 < limp * 240.0: main.boat.brake = true
		main.boat.step(DT)
		main.route_at = Map.nearest_route(main.boat.pos, main.route_at)
		var gate: int = main.next_gate
		main._race(DT)
		if main.next_gate != gate and not is_nan(main.split): splits.append(main.split)
		if main.racing and main.ghost.total > 0.0 and main.race_time < main.ghost.total:
			far = maxf(far, main.ghost.spot(main.race_time).distance_to(Vector3(main.boat.pos.x, main.boat.y, main.boat.pos.y)))
		if not main.started: break
		if i % 30 == 0:
			main._process(DT * 30)
			main.boat_node.force_update_transform()
	main.boat.crashed.disconnect(count)
	return {"falls": falls[0], "done": not main.started, "time": main.race_time, "far": far, "splits": splits}


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	var keep := {}
	main._choose("boat", "punter")
	for f in [main.Book.FILE, main.ghost.path(main._key())]:
		keep[f] = FileAccess.get_file_as_bytes(f) if FileAccess.file_exists(f) else null
	DirAccess.remove_absolute(main.ghost.path(main._key()))
	main.best = 0.0
	main.ghost.total = 0.0

	var a := _lap(0.25)
	check(a.done and a.splits.is_empty(), "eerste race gehaald in %.1f s, nog geen geest" % a.time)
	check(FileAccess.get_file_as_bytes(main.ghost.path(main._key())).size() > 5000, "race bewaard als geest (%d bytes)" % FileAccess.get_file_as_bytes(main.ghost.path(main._key())).size())
	var b := _lap(0.25)
	check(absf(main.ghost.total - a.time) < 0.01 and b.splits.size() == Map.gates.size() - 1, "geest vaart mee, %d tussentijden" % b.splits.size())
	# The waves differ a little every time, so the laps do too: the distance must fit the time difference.
	# Hitting a log in only one of the two laps costs up to three seconds.
	var late: float = b.splits.map(func(v): return absf(v)).max()
	check(b.far < late * 34.0 + 4.0 and late < 1.5 + 3.0 * absf(a.falls - b.falls), "zelfde vaart blijft bij de geest (hooguit %.1f m, %.2f s)" % [b.far, b.splits[-1]])
	var c := _lap(0.0)
	check(c.time < a.time and c.splits[-1] < -2.0, "snellere race loopt voor: %.1f s bij de laatste poort" % c.splits[-1])
	main.to_start()
	check(absf(main.ghost.total - c.time) < 0.01, "snelste race is de nieuwe geest")
	var d := _lap(0.4)
	main.to_start()
	check(d.time > c.time and absf(main.ghost.total - c.time) < 0.01, "langzamere race vervangt hem niet")

	# Afterwards you hear what cost you the most, and only that.
	var lost = main.lost
	lost.begin()
	for i in 600: lost.step(DT, {"flow": 0.9, "on_land": false, "airborne": false, "in_reeds": false})
	check(lost.tip() == "", "goed gevaren: geen preek")
	lost.hit("Bonk!")
	for i in 3: lost.hit("Boomstam!")
	check(lost.tip().contains("3 boomstammen") and lost.tip().contains("Spring"), lost.tip())
	for i in 900: lost.step(DT, {"flow": 0.2, "on_land": true, "airborne": false, "in_reeds": false})
	check(lost.tip().contains("gras"), lost.tip())
	check(main.Tijd.next(50.0, 1, 46.0) == "Nog 4,0 s tot twee sterren" and main.Tijd.next(30.0, 3, 0.0) == "", "wat er nog bij moet")

	var s: Node = main.sound
	check(s.LOOPS.all(func(n): return s.players[n].stream.loop_mode == 1 and s.players[n].stream.loop_end > 20000), "lussen lopen rond")
	s.switch(true)
	var boat = main.boat
	var hear := func(set_up: Callable, driving: bool) -> Dictionary:
		boat.speed = 24.0
		boat.slip = 0.0
		boat.airborne = false
		boat.in_reeds = false
		boat.on_land = false
		set_up.call()
		for i in 120: s.update(DT, boat, "punter", false, driving, false, false)
		return s.level.duplicate()
	var l: Dictionary = hear.call(func(): pass, true)
	var normal: float = s.players.motor_punter.pitch_scale
	check(l.motor_punter > 0.3 and l.water > 0.3 and l.motor_boat < 0.01 and l.slide < 0.01 and l.reeds < 0.01, "varen: juiste motor en water")
	l = hear.call(func(): boat.slip = 0.6, true)
	check(l.slide > 0.4, "drift hoor je")
	l = hear.call(func(): boat.in_reeds = true, true)
	check(l.reeds > 0.5, "riet hoor je")
	l = hear.call(func(): boat.airborne = true, true)
	check(l.water < 0.01 and s.players.motor_punter.pitch_scale > normal + 0.2, "in de lucht: geen water, motor giert")
	l = hear.call(func(): pass, false)
	check(l.motor_punter < 0.01 and l.marsh > 0.4, "menu: alleen het moeras")
	s.switch(false)
	hear.call(func(): pass, true)
	check(s.players.values().all(func(p): return not p.playing), "geluid uit is echt stil")

	for f in keep:
		if keep[f] == null: DirAccess.remove_absolute(f)
		else:
			var w := FileAccess.open(f, FileAccess.WRITE)
			w.store_buffer(keep[f])
	print("KLAAR race, fouten: ", bad)
	quit()
