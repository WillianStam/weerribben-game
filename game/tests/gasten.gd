extends "res://tests/moods.gd"
## Friends on the bank: they turn up, hop in when you lie still, sit in every boat, and get off where they want to go.
## "beeld": pictures of the bank and of every boat full.
var bad := 0
func check(ok: bool, what: String) -> void:
	if not ok: bad += 1
	print("OK " if ok else "FOUT ", what)

func _calm() -> void:
	main.life.rap = 0.0
	main.life._calm = 99.0
	if main.pursuit.on: main.pursuit.stop()

func _still(n: int) -> void:
	for i in n:
		_calm()
		main.boat.speed = 0.0
		main.life.step(DT, true)
		if look:
			main._process(DT)
			await process_frame

var look := false
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	look = "beeld" in OS.get_cmdline_user_args()
	var Guests = load("res://scripts/guests.gd")
	main.all_boats = true
	for kind in Guests.SEATS:
		main._choose("boat", kind)
		if kind == "boat":
			main.play(false)
			main.world.mood("dag")
			main.set_physics_process(false)
		var g = main.life.guests
		if kind == "boat":
			print("kades: ", g._quays.size())
			check(g._quays.size() > 20, "genoeg plekken op de kant")
		await _go(130, 4)
		main.life.mate.reset()
		main.life.mate._rest = 999.0
		var q: Vector2 = g._quays[0]
		for k in g._quays: if k.distance_to(Map.route[130]) < q.distance_to(Map.route[130]): q = k
		g.appear(q, Guests.SEATS[kind].size())
		var in_ := Map.to_bank(q)
		var along := in_.orthogonal()
		main.boat.place(q - in_ * 3.0, along, 0.0)
		main.world.arrive(main.boat.pos)
		if look and kind in ["boat", "ton"]:
			g._rest = 9.0
			main._process(DT)
			await _view(kind + "_kant", q, 6.0)
		await _still(30)
		check(g.state in ["in", "on"], "%s: stapt in als je stilligt (%s)" % [kind, g.state])
		await _still(60)
		check(g.state == "on" and g._who.size() == Guests.SEATS[kind].size() and g._who[0].get_parent() == g._model, "%s: %d aan boord" % [kind, g._who.size()])
		check(main.course.on, "%s: er staat een pin" % kind)
		if look:
			await _view(kind, main.boat.pos, 4.2)
			continue
		main._on_event("Mooie drift", 200)
		check(g.fun > 0.05, "%s: sfeer stijgt" % kind)
		var had: float = main.prizes.counts.get("gast", 0)
		main.boat.pos = g.to + Vector2(3, 0)
		await _still(3)
		check(g.state == "out" and main.prizes.counts.get("gast", 0) > had, "%s: afgezet" % kind)
		await _still(90)
		await process_frame
		await process_frame
		check(g.state == "" and g.get_child_count() == 0, "%s: en weg zijn ze" % kind)
	if not look:
		await _wishes()
		main._choose("boat", "boat")
		main.play(false)
		main.set_physics_process(false)
		var g = main.life.guests
		await _go(20, 4)
		g._rest = 0.0
		var p := Pilot.new()
		p.at = 20
		for i in 3000:
			_calm()
			p.drive(main.boat, DT)
			main.life.step(DT, true)
			main.boat.step(DT)
			main.route_at = p.at
			if g.state == "wait": break
		check(g.state == "wait", "er staat vanzelf iemand op de kant")
		g.board()
		main._choose("boat", "sloep")
		await process_frame
		main.life.step(DT, true)
		check(g.state == "", "andere boot gekozen: niemand blijft achter")
	print("KLAAR gasten, fouten: %d" % bad)
	quit()

## Every wish can be granted, and only by doing it.
func _wishes() -> void:
	main._choose("boat", "boat")
	await _go(430, 4)
	var g = main.life.guests
	g.appear(main.boat.pos + Vector2(3, 0), 3)
	g.board()
	await _still(50)
	for w in g.WISH.size():
		g.fun = 0.2
		g._wish = w
		g._wish_t = 24.0
		g._done = 0.0
		g._spin = 0.0
		g._was_yaw = main.boat.yaw
		_calm()
		main.boat.speed = 8.0
		main.boat.steer = 0.0
		main.boat.slip = 0.0
		g._want(DT, main.boat, false)
		var early: bool = g._wish < 0
		for i in 200:
			match w:
				0: main.boat.airborne = true
				1: main.boat.slip = 0.5
				2: main.boat.speed = 20.0
				3: main.boat.speed = 0.0
				4: main.boat.in_reeds = true
				5: main.boat.yaw += 0.035
				6: main.vissen.catches = i
			g._want(DT, main.boat, false)
			if g._wish < 0: break
		main.boat.airborne = false
		main.boat.in_reeds = false
		check(not early and g._wish < 0 and g.fun > 0.4, "wens %s" % g.WISH[w])
	g._wish = 0
	g._wish_t = 0.1
	for i in 20: g._want(DT, main.boat, false)
	check(g._wish < 0 and g.state == "on", "wens niet gedaan: niks aan de hand")


func _view(name: String, p: Vector2, far: float) -> void:
	main.hud.visible = false
	var f := Boat.dir(main.boat.yaw).rotated(0.7) * far
	var side := Map.to_bank(main.boat.pos)
	if f.dot(side) > 0.0: f = Boat.dir(main.boat.yaw).rotated(-0.7) * far
	main.cam.global_position = Vector3(p.x + f.x, 2.4, p.y + f.y)
	main.cam.look_at(Vector3(p.x, 0.8, p.y))
	main.cam.fov = 55
	main.cam.h_offset = 0
	main.cam.v_offset = 0
	await process_frame
	await _shot("gast_" + name)
	main.hud.visible = true
