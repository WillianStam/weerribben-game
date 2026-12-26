extends SceneTree
## Every road block leaves a way through that is really free, and there are enough places for one. -- <place>
const Map = preload("res://scripts/map.gd")
var bad := 0


func _init() -> void: _run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args(): Map.go(a)
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_physics_process(false)
	main.set_process(false)
	var q = main.pursuit
	var tried := 0
	var made := 0
	var shut := 0
	for i in range(0, Map.route.size(), 12):
		var at: Vector2 = Map.route[i]
		main.boat.place(at, Map.route[(i + 2) % Map.route.size()] - at, 15.0)
		tried += 1
		q._barricade()
		if q._gate.is_empty(): continue
		made += 1
		if not q.way_through(q._gate.open, q._gate.d): shut += 1
		q._no_gate()
		for u in q.units: u.queue_free()
		q.units.clear()
	# Straight into it: they spin aside, you go on slower, and never twice into the same one.
	main.play_chase()
	main.countdown = 0.0
	main.set_physics_process(false)
	q.start(3, 5)
	for i in range(0, Map.route.size(), 12):
		q._no_gate()
		for u in q.units: u.queue_free()
		q.units.clear()
		var at: Vector2 = Map.route[i]
		main.boat.place(at, Map.route[(i + 2) % Map.route.size()] - at, 15.0)
		q._barricade()
		if not q._gate.is_empty() and not q._gate.has("ramp"): break
	if q._gate.is_empty(): bad += 1
	else:
		var mid: Vector2 = q.units[0].pos
		main.boat.place(mid - q._gate.d * 12.0, q._gate.d, 18.0)
		main.boat.immune = 0.0
		var falls := [0]
		main.boat.crashed.connect(func(_w): falls[0] += 1)
		var slowest := 99.0
		for i in 150:
			main.boat.steer = 0.0
			main.life.step(1.0 / 60.0, true)
			main.boat.step(1.0 / 60.0)
			q.step(1.0 / 60.0)
			slowest = minf(slowest, main.boat.speed)
			if (main.boat.pos - mid).dot(main.boat.dir(main.boat.vel_yaw)) > 8.0: break
		var ok: bool = falls[0] == 0 and q.blocks_passed == 1 and slowest < 11.0 and main.boat.pos.distance_to(mid) > 6.0 and q.units.all(func(u): return not u.block)
		print("%s dwars door de blokkade: %d keer om, traagst %.1f, %.0f m verder" % ["OK   " if ok else "FOUT ", falls[0], slowest, main.boat.pos.distance_to(mid)])
		if not ok: bad += 1
	print("      %s: %d keer geprobeerd, %d blokkades, %d dicht" % [Map.place, tried, made, shut])
	if shut > 0: bad += 1
	if made < (4 if Map.place in ["beulaker", "zwartsluis"] else 12): bad += 1
	print("KLAAR blokkade, fouten: %d" % bad)
	quit()
