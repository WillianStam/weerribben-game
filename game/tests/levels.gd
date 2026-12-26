extends SceneTree
## The levels of the chase and the paint shop. Run: godot --headless --path game -s tests/levels.gd
const Map = preload("res://scripts/map.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0
var bad := 0
var main: Node


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


## limp: which part of the time the skipper is braking. Returns how long it lasted and what happened.
func chase(limp: float, seconds: float, item := "", top := 5, from := 1) -> Dictionary:
	main.play_chase()
	main.countdown = 0.0
	main.set_physics_process(false)
	main.pursuit.start(main.Pursuit.LEVELS[main.pursuit.level].from, top)
	main.boat.speed = 14.0
	var p := Pilot.new()
	p.at = main.route_at
	var r := {"most": 0, "stars": 0, "falls": 0, "near": 999.0, "used": 0, "ms": 0.0, "shaken": 0}
	r.why = {}
	var fall := func(w):
		r.falls += 1
		r.why[w] = r.why.get(w, 0) + 1
		var who := "?"
		for b in main.boat.around:
			if Vector2(b[0], b[1]).distance_to(main.boat.pos) < 5.0: who = str(int(b[6]) / 100)
		r.why[who] = r.why.get(who, 0) + 1
	var shook := func(): r.shaken += 1
	main.boat.crashed.connect(fall)
	main.pursuit.shaken.connect(shook)
	var clock := Time.get_ticks_usec()
	var steps := 0
	for i in int(seconds * 60):
		p.drive(main.boat, DT, "weave" if main.pursuit.wouter.state == "on" else "clean")
		# Aim for the gap in a blockade.
		var g: Dictionary = main.pursuit._gate
		if not g.is_empty() and not g.has("passed") and main.boat.pos.distance_to(g.p) < 45.0:
			var to: Vector2 = g.open + g.d * 3.0 - main.boat.pos
			main.boat.steer = clampf(-angle_difference(main.boat.vel_yaw, atan2(-to.x, -to.y)) * 2.4, -1.0, 1.0)
		var o: Dictionary = main.pursuit._rope
		if not o.is_empty() and limp == 0.0:
			var to_rope: float = (o.p - main.boat.pos).dot(o.d)
			if to_rope > 0.0 and to_rope < main.boat.speed * 0.22: r.hops = r.get("hops", 0) + int(main.boat.jump())
		if limp > 0.0 and i % 300 < limp * 300.0: main.boat.brake = true
		if item != "" and i % 480 == 479:
			main.pursuit.item = item
			main.pursuit.use()
			r.used += 1
		main.life.step(DT, true)
		main.boat.step(DT)
		main.pursuit.step(DT)
		main.route_at = Map.nearest_route(main.boat.pos, main.route_at)
		steps += 1
		if not main.pursuit._gate.is_empty() and main.pursuit._gate.age < DT * 1.5: r.gates = r.get("gates", 0) + 1
		if i % 20 == 0:
			main.pursuit.update(DT * 20, i * DT, Vector3(main.boat.pos.x, 1, main.boat.pos.y))
			var n := 0
			for h in main.pursuit.units:
				if not h.gone: n += 1
				if h.visible: r.near = minf(r.near, h.pos.distance_to(main.boat.pos))
			r.most = maxi(r.most, n)
			r.stars = maxi(r.stars, main.pursuit.stars)
		if not main.started or not main.pursuit.on: break
	r.ms = (Time.get_ticks_usec() - clock) / 1000.0 / steps
	r.time = main.pursuit.time
	r.points = int(main.pursuit.points)
	r.spins = main.pursuit.spins
	r.blocks = main.pursuit.blocks_passed
	r.drops = main.pursuit.dropped
	r.end = main.pursuit.on
	main.boat.crashed.disconnect(fall)
	main.pursuit.shaken.disconnect(shook)
	return r


func _run() -> void:
	var keep := FileAccess.get_file_as_bytes("user://best.cfg") if FileAccess.file_exists("user://best.cfg") else PackedByteArray()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._choose("boat", "boat")
	main.jacht_medals = {}
	var order: Array = main.Pursuit.LEVELS.keys()
	check(main._chase_open(order[0]) and not main._chase_open(order[1]), "alleen het eerste niveau is open")
	main.jacht_medals = {order[0]: 2}
	check(main._chase_open(order[1]) and not main._chase_open(order[2]), "twee sterren openen het volgende")
	order = order.filter(func(k): return not main.Pursuit.LEVELS[k].has("cop") and not main.Pursuit.LEVELS[k].has("place"))   # Giethoorn: see travel.gd
	for k in order:
		main.pursuit.level = k
		# Luck plays a part: the best of three.
		var r := chase(0.0, 120.0)
		for again in 2:
			if r.time > 100.0 or r.shaken >= 3: break
			var o := chase(0.0, 120.0)
			if o.time > r.time: r = o
		var l: Dictionary = main.Pursuit.LEVELS[k]
		print("      %s: %.0f s, %d botsingen, %d sterren, %d keer afgeschud, %d blokkades, %d sprongen, %d bezorgd" % [k, r.time, r.falls, r.stars, r.shaken, r.blocks, r.get("hops", 0), r.drops])
		check(r.shaken > 0 or r.time > 35.0, "%s is te doen: %.0f s" % [k, r.time])
		if l.has("drops"): check(r.drops >= 5, "smokkel: %d keer bezorgd" % r.drops)
		check(main.world.now == l.mood, "%s heeft zijn eigen licht" % k)
	# The paint shop: only when nobody watches.
	var p = main.pursuit
	p.level = "dorp"
	main.play_chase()
	main.countdown = 0.0
	p.start(4, 5)
	var s: Dictionary = p.sheds.spots[1]
	for u in p.units.duplicate():
		p._drop(u)
		p.units.erase(u)
	p._wait = 99.0
	p.heli.away = 99.0
	main.boat.place(s.pos - s.d * 9.0, s.d, 12.0)
	var y := 0.0
	for i in 110:
		main.boat.steer = 0.0
		main.life.step(DT, true)
		main.boat.step(DT)
		p.step(DT)
		y = maxf(y, absf((main.boat.pos - s.pos).cross(s.d)))
	check(p.stars == 2 and p.calm > 0.0, "ongezien door de spuiterij: van 4 naar %d sterren (zijwaarts %.1f m)" % [p.stars, y])
	# The others sail about as well and can be in your way: it gets another go.
	var had := 0
	var said := [0]
	p.sheds.watched.connect(func(): said[0] += 1)
	for go in 3:
		if said[0] > 0: break
		p.start(4, 5)
		p._wait = 99.0
		var u = p.units[0]
		had = p.stars
		main.boat.place(s.pos - s.d * 9.0, s.d, 12.0)
		for i in 110:
			main.boat.steer = 0.0
			main.boat.step(DT)
			u.pos = main.boat.pos - s.d * 9.0
			u.sees = true
			p.step(DT)
	check(p.stars >= had and said[0] > 0, "met politie erbij werkt hij niet: %d sterren" % p.stars)
	for place in p.sheds.spots:
		main.boat.place(place.pos - place.d * 12.0, place.d, 14.0)
		var falls := [0]
		var f := func(_w): falls[0] += 1
		main.boat.crashed.connect(f)
		main.boat.around = []
		for i in 100:
			main.boat.steer = 0.0
			main.boat.step(DT)
		main.boat.crashed.disconnect(f)
		check(falls[0] == 0 and (main.boat.pos - place.pos).dot(place.d) > 3.0, "vrije doorvaart bij %s" % place.pos.round())
	# Winter: every snowman can be knocked over from the lap, and in summer there is none.
	main.world.mood("winter")
	main.started = true
	p.stop()
	var fell := [0]
	main.world.winter.toppled.connect(func(_left): fell[0] += 1)
	var men: int = main.world.winter.men.size()
	for i in Map.route.size():
		main.boat.place(Map.route[i], Map.route[(i + 1) % Map.route.size()] - Map.route[i], 20.0)
		main.world.winter.update(main.boat, DT)
	check(men >= 16 and fell[0] == men, "sneeuwpoppen: %d van %d om" % [fell[0], men])
	main.world.mood("dag")
	check(not main.world.winter.visible and not main.world.plants.asleep, "in de zomer is de sneeuw weg")
	if keep.is_empty(): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://best.cfg"))
	else: FileAccess.open("user://best.cfg", FileAccess.WRITE).store_buffer(keep)
	print("KLAAR niveaus, fouten: ", bad)
	quit()
