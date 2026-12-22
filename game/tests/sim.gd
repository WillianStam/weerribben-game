extends SceneTree
## Fast simulation without a screen. Run: godot --headless --path game -s tests/sim.gd

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const DT := 1.0 / 60.0
var failed := 0


func check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FOUT  ") + what)
	if not ok:
		failed += 1


func fresh(p: Vector2, yaw := 0.0) -> Boat:
	var b := Boat.new()
	b.pos = p
	b.yaw = yaw
	b.vel_yaw = yaw
	b.speed = Boat.CRUISE
	return b


func _init() -> void:
	var b := fresh(Vector2(0, 8))
	b.speed = 0.0
	for i in 150: b.step(DT)
	check(absf(b.speed - Boat.CRUISE) < 0.5, "vaart vanzelf op kruissnelheid (%.1f)" % b.speed)

	var log := []
	b = fresh(Vector2(0, -40))
	b.crashed.connect(func(r): log.append(r))
	for i in 100: b.step(DT)
	check(log == ["Boomstam!"], "botst op boomstam zonder sprong %s" % [log])

	var got := []
	b = fresh(Vector2(0, -52))
	b.event.connect(func(k, _p): got.append(k))
	b.jump()
	for i in 60: b.step(DT)
	check(got == ["Over de boomstam"], "springt over boomstam %s" % [got])

	for data in [["weg", Vector2(0, -120), 0.0], ["schans", Vector2(2, -85), 0.0], ["schans terug", Vector2(-118, -115), PI]]:
		b = fresh(data[1], data[2])
		var air := 0.0
		var top := 0.0
		var hit := []
		b.crashed.connect(func(r): hit.append(r))
		for i in 130:
			b.step(DT)
			air += DT if b.airborne else 0.0
			top = maxf(top, b.y)
		check(air > 0.3 and hit.is_empty(), "%s: %.2f s in de lucht, hoogste punt %.1f m" % [data[0], air, top])

	for which in Boat.TRICKS:
		got = []
		b = fresh(Vector2(0, -28))
		b.event.connect(func(k, _p): got.append(k))
		b.jump()
		for i in 70:
			b.step(DT)
			b.do_trick(which) if i == 6 else null
		check(got.size() == 1 and b.boost > 0.0, "trick %s landt en geeft boost %s" % [which, got])

	log = []
	b = fresh(Vector2(0, -28))
	b.crashed.connect(func(r): log.append(r))
	b.jump()
	for i in 70:
		b.step(DT)
		if i > 40: b.do_trick("up")
	check(log == ["Plons!"], "te late trick is een val %s" % [log])

	got = []
	b = fresh(Vector2(4.2, -30))
	b.event.connect(func(k, _p): got.append(k))
	for i in 65: b.step(DT)
	check("Dwars door het riet" in got, "vaart door het riet %s" % [got])

	b = fresh(Vector2(10, -29), -PI / 2)
	var nearest := 99.0
	for i in 200:
		b.step(DT)
		nearest = minf(nearest, b.pos.distance_to(Map.HOUSES[3]))
	check(nearest > Map.HOUSE_R - 0.1, "vaart niet door een huis heen (%.1f m)" % nearest)

	# Autopilot over the whole lap, jumping the logs.
	b = fresh(Vector2(0, 0))
	log = []
	b.crashed.connect(func(r): log.append("%s bij %s" % [r, b.pos.round()]))
	var gate := 0
	var t := 0.0
	var land := 0.0
	while gate <= Map.GATES.size() and t < 120.0:
		var to: Vector2 = Map.GATES[gate % Map.GATES.size()] - b.pos
		b.steer = clampf(-angle_difference(b.yaw, atan2(-to.x, -to.y)) * 3.0, -1, 1)
		for l in Map.LOGS:
			var ahead: float = (l - b.pos).dot(Boat.dir(b.vel_yaw))
			if ahead > 0.0 and ahead < 7.0 and absf(b.pos.x - l.x) < 8.0: b.jump()
		b.step(DT)
		t += DT
		land += DT if b.on_land else 0.0
		if to.length() < Map.GATE_R: gate += 1
	check(gate > Map.GATES.size(), "rondje is te varen: %.1f s, %.1f s op land, botsingen %s" % [t, land, log])

	# Random steering must never break the state or leave the map.
	seed(3)
	b = fresh(Vector2(0, 0))
	var ok := true
	for i in 60 * 300:
		if i % 40 == 0:
			b.steer = randf_range(-1, 1)
			b.jump()
			b.brake = randf() < 0.2
		if i % 40 == 12: b.do_trick(Boat.TRICKS.keys().pick_random())
		b.step(DT)
		ok = ok and is_finite(b.y) and b.y > -3.0 and b.y < 12.0 and b.speed < 30.0 and Rect2(Map.MIN, Map.MAX - Map.MIN).has_point(b.pos)
	check(ok, "5 minuten willekeurig varen blijft heel")
	print("KLAAR, fouten: %d" % failed)
	quit(1 if failed else 0)
