extends SceneTree
## Can you shake off the police by turning into the ditches, and is it quiet after that? Also: the fallen trees.
## Run: godot --headless --path game -s tests/escape.gd
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Dodger = preload("res://tests/dodger.gd")
const DT := 1.0 / 60.0
var bad := 0
var main: Node


func _init() -> void: _run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func flee(level: String, kind: String, seconds: float, seed_: int) -> Dictionary:
	main._choose("boat", kind)
	main.pursuit.level = level
	main.play_chase()
	main.countdown = 0.0
	main.set_physics_process(false)
	main.pursuit.start(main.Pursuit.LEVELS[level].from)
	main.boat.speed = 14.0
	var p := Dodger.new()
	p.rng.seed = seed_
	var r := {"shaken": 0, "first": -1.0, "falls": 0, "calm": 0.0, "near": 0.0, "bonk": 0, "stars": 0, "why": {}}
	var shook := func():
		r.shaken += 1
		if r.first < 0.0: r.first = snappedf(main.pursuit.time, 0.1)
	var fall := func(w):
		r.falls += 1
		var k := "%s %s" % [w, main.boat.pos.snapped(Vector2(8, 8))]
		r.why[k] = r.why.get(k, 0) + 1
	main.pursuit.shaken.connect(shook)
	main.boat.crashed.connect(fall)
	for i in int(seconds * 60):
		p.drive(main.boat, DT, main.pursuit.units)
		if main.pursuit.wouter.state == "on": main.boat.steer = clampf(main.boat.steer + (0.9 if i % 48 < 24 else -0.9), -1.0, 1.0)
		main.life.step(DT, true)
		main.boat.step(DT)
		main.pursuit.step(DT)
		if main.pursuit.calm > 0.0: r.calm += DT
		if i % 20 == 0:
			main.route_at = Map.nearest_route(main.boat.pos)
			main.pursuit.update(DT * 20, i * DT, Vector3(main.boat.pos.x, 1, main.boat.pos.y))
		if OS.get_environment("SPOOR") != "" and i % 90 == 0:
			var q = main.pursuit
			var near: Array = q.units.map(func(u): return "%d%s%s" % [u.pos.distance_to(main.boat.pos), "!" if u.sees else "", "s" if u.ski else ""])
			print("%5.1f s  %s  %4.1f m/s  breed %.0f  ongezien %.1f  kwijt %.1f  greep %.2f  %s ster %d %s %s" % [q.time, main.boat.pos.round(), main.boat.speed, -Map.water_distance(main.boat.pos), q.unseen, q.lost, q.grip, near, q.stars, "heli" if q.heli.lit else "", q.wouter.state])
		r.stars = maxi(r.stars, main.pursuit.stars)
		if not main.started or not main.pursuit.on: break
	main.pursuit.shaken.disconnect(shook)
	main.boat.crashed.disconnect(fall)
	r.time = snappedf(main.pursuit.time, 0.1)
	r.calm = snappedf(r.calm, 0.1)
	r.caught = not main.pursuit.on
	return r


func _run() -> void:
	var want := OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var fell := [0]
	if want.is_empty() or "stam" in want:
		# Straight under every tree: fine. The same with a jump: a bump on the head.
		main._choose("boat", "boat")
		main.play(false)
		main.set_physics_process(false)
		var through := 0
		var bumped := 0
		for l in Map.trunks:
			for jump in [false, true]:
				var b = main.boat
				var d := Boat.dir(l[2])
				var side: Vector2 = Vector2(-d.y, d.x) * (-0.45 * l[3] if l[4] == 1.0 else 0.0)
				b.around = []
				b.place(Vector2(l[0], l[1]) + side - d * 8.0, d, 20.0)
				fell[0] = 0
				var count := func(why): fell[0] += 1 if why == "Hoofd stoten!" else 100
				b.crashed.connect(count)
				for i in 42:
					if jump and i == 8: b.jump()
					b.step(DT)
				b.crashed.disconnect(count)
				if not jump: through += int(fell[0] == 0)
				else: bumped += int(fell[0] == 1)
		check(through >= Map.trunks.size() * 0.97, "varend onder de stammen door: %d van %d" % [through, Map.trunks.size()])
		print("      springend tegen de stam: %d" % bumped)
		check(bumped > Map.trunks.size() * 0.6, "wie springt stoot zijn hoofd")
	var plan := [["dorp", "boat"], ["dorp", "punter"], ["nacht", "boat"], ["mist", "console"], ["wraak", "boat"], ["wraak", "console"], ["onweer", "boat"], ["sneeuw", "punter"]]
	for i in plan.size():
		if not want.is_empty() and not str(i) in want: continue
		var tot := {"shaken": 0, "caught": 0, "time": 0.0, "calm": 0.0}
		var firsts := []
		# At night it is a matter of luck: measured 1.3 times per two minutes, so look longer.
		var turns := 6 if plan[i][0] == "nacht" else 3
		for s in turns:
			var r := flee(plan[i][0], plan[i][1], 120.0, s + 1)
			print("      %s %s: %s" % [plan[i][0], plan[i][1], r])
			tot.shaken += r.shaken
			tot.caught += int(r.caught)
			tot.time += r.time
			tot.calm += r.calm
			if r.first > 0.0: firsts.append(r.first)
		check(tot.shaken >= (1 if plan[i][0] in ["mist", "wraak"] else 4 if turns == 6 else 3) or plan[i][0] == "wraak" and tot.caught < 3, "%s met %s: %d keer afgeschud in %.0f s, %.0f s rust, %d van %d gepakt" % [plan[i][0], plan[i][1], tot.shaken, tot.time, tot.calm, tot.caught, turns])
	print("KLAAR ontsnappen, fouten: ", bad)
	quit()
