extends SceneTree
## Fast simulation without a screen. Run: godot --headless --path game -s tests/sim.gd

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Rider = preload("res://scripts/rider.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0
var failed := 0


func check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FOUT  ") + what)
	if not ok:
		failed += 1


func fresh(p: Vector2, heading: Vector2, kind := "boat") -> Dictionary:
	var b := Boat.new()
	b.type = Boat.TYPES[kind]
	b.place(p, heading, b.type.cruise)
	var log := {"b": b, "events": [], "crashes": []}
	b.event.connect(func(k, _p): log.events.append(k))
	b.crashed.connect(func(r): log.crashes.append("%s %s" % [r, b.pos.round()]))
	return log


func lap(style: String, seconds: float, kind := "boat") -> Dictionary:
	var r := fresh(Map.route[4], Map.route[6] - Map.route[4], kind)
	var b: Boat = r.b
	var p := Pilot.new()
	p.at = 4
	var flow := 0.0
	r.land = 0.0
	r.reeds = 0.0
	r.top = 0.0
	var n := 0
	while n * DT < seconds and p.travelled < Map.route.size():
		p.drive(b, DT, style)
		b.step(DT)
		n += 1
		flow += b.flow
		r.top = maxf(r.top, b.speed)
		r.land += DT if b.on_land else 0.0
		r.reeds += DT if b.in_reeds else 0.0
	r.time = n * DT
	r.metres = p.travelled * 4.0
	r.avg = r.metres / r.time
	r.flow = flow / n
	return r


func _rider() -> void:
	var h := Rider.new()
	h.place()
	for i in 240: h.step(DT)
	h.steer = 1.0
	var quick := 0.0
	for i in 240:
		h.step(DT)
		quick = maxf(quick, absf(h.swing) * Rider.ROPE)
	var out: float = h.angle
	var move := 0.0
	for i in 180:
		h.step(DT)
		move = maxf(move, absf(h.angle - out))
	check(out > 0.8 and move < 0.06, "plank: buiten blijven hangen zolang je stuurt (%.2f rad, schuift %.2f)" % [out, move])
	check(quick < 10.0, "plank: zijwaarts hooguit %.1f m/s" % quick)
	h.steer = 0.0
	var least := 9.0
	for i in 300:
		h.step(DT)
		least = minf(least, h.angle)
	check(least > 0.0 and h.angle < out, "plank: loslaten schiet niet naar de andere kant (na 5 s %.2f rad)" % h.angle)
	for pair in [["boat", "plank"], ["punter", "plank"], ["console", "plank"], ["boat", "kneeboard"], ["boat", "wakeboard"], ["console", "wakeboard"], ["boat", "band"], ["punter", "band"], ["boat", "deur"], ["boat", "surf"], ["sloep", "surf"]]:
		var kind: String = pair[0]
		for style in ["stil", "zwaaien", "tricks"]:
			var b := Rider.new()
			b.type = Boat.TYPES[kind]
			b.board = Rider.BOARDS[pair[1]]
			b.place()
			var log := {"points": 0, "jumps": 0, "crash": 0, "air": 0.0}
			b.event.connect(func(_k, p):
				log.points += p
				log.jumps += 1)
			b.crashed.connect(func(_r): log.crash += 1)
			var side := 1.0
			var ok := true
			for i in 60 * 60:
				if style != "stil":
					if b.angle * side > 0.62: side = -side
					b.steer = side
					if style == "tricks" and b._since_slope < 0.05: b.jump()
					if style == "tricks" and b.airborne and b.air_time < 0.12 and b.trick == "": b.do_trick("up")
				b.step(DT)
				log.air = maxf(log.air, b.air_time)
				ok = ok and is_finite(b.y) and b.y < 9.0 and absf(b.pos.distance_to(b.tow_pos) - b.reach) < 0.1 and Map.water_distance(b.pos) < 0.0
			print("      %s achter %s, %s: %d punten, %d keer, %d vallen, langste sprong %.2f s, %.0f km/u" % [pair[1], kind, style, log.points, log.jumps, log.crash, log.air, b.tow_speed * 3.6])
			if pair[1] == "surf": check(ok and log.crash == 0 and (log.points < 700 if style != "tricks" else log.jumps > 10), "surfen: niets doen levert bijna niets op")
			elif style == "stil": check(ok and log.points == 0 and log.crash == 0, "niets doen geeft geen punten en geen val")
			else: check(ok and log.jumps > 4, "zwaaien over de hekgolf geeft sprongen")


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	Map.setup()
	print("kaart laden: %d ms, %d poorten" % [Time.get_ticks_msec() - t0, Map.gates.size()])
	var lake := Vector2(1000, 150)

	var r := fresh(lake, Vector2(0, 1))
	r.b.speed = 0.0
	for i in 150: r.b.step(DT)
	check(r.b.speed >= 17.5, "vaart vanzelf op kruissnelheid (%.0f km/u)" % (r.b.speed * 3.6))
	for i in 600: r.b.step(DT)
	check(r.b.flow > 0.8 and r.b.speed > 24.5, "rustig rechtdoor bouwt flow op (%.0f km/u)" % (r.b.speed * 3.6))

	r = fresh(lake, Vector2(0, 1))
	r.b.jump()
	var tried := false
	for i in 60:
		r.b.step(DT)
		tried = r.b.do_trick("up") or tried
	check(r.events.is_empty() and r.b.boost == 0.0 and not tried, "hopje op vlak water: geen trick, punten of boost")

	for which in Boat.TRICKS:
		var q: Dictionary = Map.ramps.filter(func(q): return q.has("park"))[3]
		r = fresh(q.p - q.d * 10.0, q.d)
		var air := 0.0
		for i in 110:
			r.b.step(DT)
			air += DT if r.b.airborne else 0.0
			if r.b.airborne and r.b.launched and air < 0.1 and r.b.trick == "": r.b.do_trick(which)
		check(r.events.size() >= 1 and r.b.is_trick(r.events[0]) and r.crashes.is_empty(), "schans: %s, %.2f s in de lucht %s" % [which, air, r.crashes])

	# Swiped just above the water: a small move, and you stay upright.
	for which in ["left", "up", "down_right"]:
		var q: Dictionary = Map.ramps.filter(func(q): return q.has("park"))[3]
		r = fresh(q.p - q.d * 10.0, q.d)
		var done := false
		for i in 110:
			r.b.step(DT)
			if r.b.airborne and r.b.launched and not done and r.b.vy < 0.0 and r.b._air_left() < 0.22: done = r.b.do_trick(which)
		check(done and r.crashes.is_empty() and r.events.has(r.b.SMALL[which]) and not r.events.any(func(e): return r.b.is_trick(e)), "te laat geveegd (%s): %s, en je blijft varen" % [which, r.events])

	var l: Array = Map.logs[0]
	var d := Boat.dir(l[2])
	r = fresh(Vector2(l[0], l[1]) - d * 12.0, d)
	for i in 50: r.b.step(DT)
	check(r.crashes.size() == 1, "botst op boomstam zonder sprong")
	r = fresh(Vector2(l[0], l[1]) - d * 7.0, d)
	r.b.jump()
	for i in 40: r.b.step(DT)
	check(r.events == ["Over de boomstam"], "hopje haalt de boomstam %s %s" % [r.events, r.crashes])

	for q in Map.ramps.filter(func(q): return Map.near(q.p + q.d * 14.0, "bridge").any(func(b): return Vector2(b[0], b[1]).distance_to(q.p) < 16.0)):
		r = fresh(q.p - q.d * 10.0, q.d)
		for i in 100: r.b.step(DT)
		check("Over de brug" in r.events, "schans over de brug bij %s %s %s" % [q.p, r.events, r.crashes])

	for kind in Boat.TYPES:
		var c := lap("clean", 220.0, kind)
		check(c.metres >= Map.route.size() * 4.0 and c.crashes.size() <= {"console": 1, "ton": 1, "speed": 2}.get(kind, 0) and c.land < 1.5, "ronde %s: %.0f s, top %.0f km/u, flow %.2f, land %.1f s, %d bochten beloond %s" % [kind, c.time, c.top * 3.6, c.flow, c.land, c.events.filter(func(e): return e in ["Strakke bocht", "Mooie drift"]).size(), c.crashes])
	var drift := {}
	for kind in Boat.TYPES:
		r = fresh(lake, Vector2(0, 1), kind)
		for i in 60: r.b.step(DT)
		var from: float = r.b.vel_yaw
		var n := 0
		var most := 0.0
		r.b.steer = 1.0
		while absf(angle_difference(from, r.b.vel_yaw)) < PI / 2 and n < 400:
			r.b.step(DT)
			n += 1
			most = maxf(most, absf(r.b.slip))
		drift[kind] = most
		print("      %s: haakse bocht in %.2f s, drifthoek %.0f graden, nog %.0f km/u" % [kind, n * DT, rad_to_deg(most), r.b.speed * 3.6])
		check(n * DT < 0.95, "stuurt scherper dan de eerste kaartversie (gemeten 1,08 s)")
	check(drift.boat > drift.console and drift.console > drift.punter * 1.5, "lichte boot drift het meest, punter het minst")
	_rider()
	var h := lap("hop", 60.0)
	var w := lap("weave", 60.0)
	var c60 := lap("clean", 60.0)
	check(c60.avg > h.avg * 1.03 and c60.avg > w.avg * 1.03, "strak %.1f m/s is sneller dan steeds hoppen %.1f en slingeren %.1f" % [c60.avg, h.avg, w.avg])

	# Random steering must never break the state or leave the map.
	seed(3)
	r = fresh(Map.route[0], Vector2(1, 0))
	var ok := true
	for i in 60 * 240:
		if i % 40 == 0:
			r.b.steer = randf_range(-1, 1)
			r.b.jump()
			r.b.brake = randf() < 0.2
		if i % 40 == 12: r.b.do_trick(Boat.TRICKS.keys().pick_random())
		r.b.step(DT)
		ok = ok and is_finite(r.b.y) and r.b.y > -3.0 and r.b.y < 12.0 and r.b.speed < 40.0 and Rect2(Map.origin, Map.size).has_point(r.b.pos)
	check(ok, "4 minuten willekeurig varen blijft heel")
	print("KLAAR, fouten: %d, %d ms" % [failed, Time.get_ticks_msec() - t0])
	quit(1 if failed else 0)
