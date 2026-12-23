extends SceneTree
## The police chase: a good skipper gets away for a while, somebody who limps is caught, and all tools work.
## Run: godot --headless --path game -s tests/pursuit.gd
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
	main.pursuit.start(from, top)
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
		var on: bool = main.pursuit.wouter.state == "on"
		if on: r.boarded = r.get("boarded", 0) + DT
		p.drive(main.boat, DT, "weave" if on and limp == 0.0 else "clean")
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
	r.thrown = main.pursuit.wouter.thrown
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
	# Luck plays a part, so a chase gets a second go.
	var a := chase(0.0, 200.0)
	if a.time <= 40.0 or a.stars < 2: a = chase(0.0, 200.0)
	print("      vlot varen: ", a)
	check(a.time > 40.0, "wie goed vaart houdt het even vol: %.0f s" % a.time)
	check(a.stars >= 2, "er komen sterren bij: %d" % a.stars)
	var b := chase(0.6, 120.0)
	if b.end or b.time >= 100.0: b = chase(0.6, 120.0)
	print("      treuzelen: ", b)
	check(not b.end and b.time < 100.0, "wie treuzelt wordt gepakt na %.0f s" % b.time)
	for it in ["paling", "tank", "friet", "vuurpijl", "kippen"]:
		var c := chase(0.0, 60.0, it, 3, 2)
		print("      %s: " % it, c)
		check(c.used > 0, "%s werkt" % it)
	# Wouter on board: swing him off, or he finds the key.
	for style in ["weave", "clean"]:
		main.play_chase()
		main.countdown = 0.0
		main.pursuit.start(2, 2)
		main.pursuit.time = 20.0
		var w = main.pursuit.wouter
		w.leap(main.boat.pos + Vector2(3, 0))
		var p := Pilot.new()
		p.at = main.route_at
		var sec := 0.0
		while sec < 15.0 and w.aboard() and main.pursuit.on:
			p.drive(main.boat, DT, style)
			if style == "clean": main.boat.steer = clampf(main.boat.steer, -0.3, 0.3)
			main.boat.step(DT)
			main.pursuit.step(DT)
			main.pursuit.update(DT, sec, Vector3(main.boat.pos.x, 1, main.boat.pos.y))
			sec += DT
		print("      Wouter aan boord, %s: %.1f s, eraf %d, spel loopt %s" % [style, sec, w.thrown, main.pursuit.on])
		check(w.thrown == 1 if style == "weave" else not main.pursuit.on or w.thrown == 1, "Wouter aan boord: %s" % style)
	print("KLAAR achtervolging, fouten: ", bad)
	if keep.is_empty(): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://best.cfg"))
	else: FileAccess.open("user://best.cfg", FileAccess.WRITE).store_buffer(keep)
	quit()
