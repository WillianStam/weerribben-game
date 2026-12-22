extends SceneTree
## Fast simulation without a screen. Run: godot --headless --path game -s tests/sim.gd

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0
var failed := 0


func check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FOUT  ") + what)
	if not ok:
		failed += 1


func fresh(p: Vector2, heading: Vector2) -> Dictionary:
	var b := Boat.new()
	b.place(p, heading, Boat.CRUISE)
	var log := {"b": b, "events": [], "crashes": []}
	b.event.connect(func(k, _p): log.events.append(k))
	b.crashed.connect(func(r): log.crashes.append("%s %s" % [r, b.pos.round()]))
	return log


func lap(style: String, seconds: float) -> Dictionary:
	var r := fresh(Map.route[4], Map.route[6] - Map.route[4])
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


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	Map.setup()
	print("kaart laden: %d ms, %d poorten" % [Time.get_ticks_msec() - t0, Map.gates.size()])
	var lake := Vector2(1000, 150)

	var r := fresh(lake, Vector2(0, 1))
	r.b.speed = 0.0
	for i in 150: r.b.step(DT)
	check(r.b.speed >= 19.5, "vaart vanzelf op kruissnelheid (%.0f km/u)" % (r.b.speed * 3.6))
	for i in 600: r.b.step(DT)
	check(r.b.flow > 0.8 and r.b.speed > 26.0, "rustig rechtdoor bouwt flow op (%.0f km/u)" % (r.b.speed * 3.6))

	r = fresh(lake, Vector2(0, 1))
	r.b.jump()
	var tried := false
	for i in 60:
		r.b.step(DT)
		tried = r.b.do_trick("up") or tried
	check(r.events.is_empty() and r.b.boost == 0.0 and not tried, "hopje op vlak water: geen trick, punten of boost")

	for which in Boat.TRICKS:
		var q: Dictionary = Map.ramps[4]
		r = fresh(q.p - q.d * 10.0, q.d)
		var air := 0.0
		for i in 110:
			r.b.step(DT)
			air += DT if r.b.airborne else 0.0
			if r.b.airborne and r.b.launched and air < 0.1: r.b.do_trick(which)
		check(r.events.size() == 1 and r.crashes.is_empty(), "schans: %s, %.2f s in de lucht %s" % [which, air, r.crashes])

	var l: Array = Map.logs[0]
	var d := Boat.dir(l[2])
	r = fresh(Vector2(l[0], l[1]) - d * 12.0, d)
	for i in 50: r.b.step(DT)
	check(r.crashes.size() == 1, "botst op boomstam zonder sprong")
	r = fresh(Vector2(l[0], l[1]) - d * 7.0, d)
	r.b.jump()
	for i in 40: r.b.step(DT)
	check(r.events == ["Over de boomstam"], "hopje haalt de boomstam %s %s" % [r.events, r.crashes])

	for q in Map.ramps.slice(-2):
		r = fresh(q.p - q.d * 10.0, q.d)
		for i in 100: r.b.step(DT)
		check("Over de brug" in r.events, "schans over de brug bij %s %s %s" % [q.p, r.events, r.crashes])

	var c := lap("clean", 220.0)
	check(c.metres >= Map.route.size() * 4.0 and c.crashes.is_empty() and c.land < 1.0, "ronde: %.0f m in %.0f s, top %.0f km/u, flow %.2f, land %.1f s, riet %.1f s, %s %s" % [c.metres, c.time, c.top * 3.6, c.flow, c.land, c.reeds, c.events, c.crashes])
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
