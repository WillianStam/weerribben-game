extends "res://tests/moods.gd"
## Kite surfers, wind surfers and the barge: room to sail everywhere, close by, right into one, and both in the air.
## "beeld": pictures on the lake.
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _tick(n := 1) -> void:
	for i in n:
		main.life.step(DT, true)
		main.boat.time += DT
		main.life.surfers.update(DT, main.boat.time, Vector3(main.boat.pos.x, 0, main.boat.pos.y))

func _run() -> void:
	Map.go("beulaker")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.waters = Map.place
	main.lesson.known = {"varen": true, "ogen": true, "plank": true, "standen": true}
	main.play(false)
	main.world.mood("dag")
	main.countdown = 0.0
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	var s = main.life.surfers
	print("      ", s.riders.map(func(r): return "%s %s" % [r.kind, r.c.round()]))
	check(s.riders.size() >= 8 and not s.barge.is_empty(), "%d surfers en een tjalk op het meer" % s.riders.size())
	# A whole round of the barge, and everybody to and fro: never on land.
	var least := -99.0
	var dry := -99.0
	for k in 400:
		s.step(0.0, k * s.LAP / 400.0, null)
		dry = maxf(dry, Map.water_distance(s.barge.pos))
		for r in s.riders: least = maxf(least, Map.water_distance(r.pos))
	check(dry < -8.0, "de tjalk loopt nergens vast (%.1f m uit de kant)" % -dry)
	check(least < -5.0, "de surfers ook niet (%.1f m)" % -least)
	if "beeld" in OS.get_cmdline_user_args():
		await _look_at(s)
		quit()
		return
	var kites: Array = s.riders.filter(func(r): return r.kind == "vlieger")
	var had := {}
	s.passed.connect(func(k, _who): had[k] = true)
	s.together.connect(func(): had.samen = true)
	s.fell.connect(func(k, _at): had["plons " + k] = true)
	# In the air at the same time.
	var r: Dictionary = kites[0]
	main.boat.place(r.pos + Vector2(12, 0), Vector2(1, 0), 14.0)
	for k in 60 * 12:
		main.boat.pos = r.pos + Vector2(12, 0)
		main.boat.airborne = true
		main.boat.y = 1.5
		_tick()
		if had.has("samen"): break
	check(had.has("samen"), "samen in de lucht")
	main.boat.airborne = false
	main.boat.y = 0.0
	r = kites[1]
	main.boat.speed = 15.0
	for k in 60 * 10:
		main.boat.pos = r.pos + Vector2(5, 0)
		_tick()
		if had.has("vlieger"): break
	check(had.has("vlieger"), "rakelings langs een kitesurfer")
	for q in [kites[1], s.riders.filter(func(x): return x.kind == "surf")[0]]:
		for k in 60 * 12:
			main.boat.pos = q.pos
			_tick()
			if q.down > 0.0: break
		check(q.down > 0.0 and had.has("plons " + q.kind), "ertegenaan: %s ligt in het water" % q.kind)
		var there: Vector2 = q.pos
		main.boat.pos += Vector2(60, 0)
		_tick(120)
		check(q.pos == there, "en blijft daar liggen")
		_tick(60 * 9)
		check(q.down <= 0.0 and q.pos.distance_to(there) > 3.0, "en gaat dan verder")
	main.boat.pos = s.barge.pos + Vector2(9, 0)
	_tick(2)
	check(main.boat.around.any(func(b): return b[6] == s.BARGE), "door de tjalk vaar je niet heen")
	# What the story asks of them.
	var way: Vector2 = main.boat.dir(s.barge.yaw)
	check(absf(s.beside(s.barge.pos + way.orthogonal() * 6.0 + way * 5.0) - 6.0) < 0.1, "zes meter naast de tjalk is zes meter")
	var goal: Vector2 = s.barge.pos + Vector2(0, 0)
	s.meet(Map.route[234 % Map.route.size()], main.life.clock)
	check(s.barge.pos.distance_to(goal) > 1.0 and Map.water_distance(s.barge.pos) < -4.0, "de tjalk vaart langs waar je hem wilt, en op diep water")
	s.board(true)
	var all: int = s.barge.crew.size()
	s.board(false)
	check((not s.barge.node or all == 6) and s.barge.crew.size() in [0, 3], "je vrienden gaan aan boord, en weer eraf")
	s.met.clear()
	var one = s.next(main.boat.pos)
	for q in s.riders:
		if q.pos == one: s.met[q.id] = true
	check(one != null and s.next(main.boat.pos) != one, "wie je gehad hebt wijst hij niet meer aan")
	s.met.clear()
	s.away = true
	check(s.blocks(main.boat.pos).is_empty() and s.near(main.boat.pos, 200.0).is_empty(), "bij storm en in het donker is iedereen thuis")
	s.away = false
	var t := Time.get_ticks_usec()
	for k in 600: s.update(DT, k * DT, Vector3(kites[0].pos.x, 0, kites[0].pos.y))
	print("      ", (Time.get_ticks_usec() - t) / 600, " us per beeld")
	print("KLAAR surfers, fouten: ", bad)
	quit()

func _look_at(s) -> void:
	main.hud.visible = false
	var cam: Camera3D = main.cam
	var n := 0
	for r in [s.riders[0], s.riders[1], s.riders[2], s.riders[3], s.barge, s.barge]:
		for wait in 500:
			main.life.clock += DT
			s.step(DT, main.life.clock, null)
			if n > 3 or absf(r.go) > 0.7 and (r.kind == "surf" and wait > 60 or r.y > (3.6 if n == 2 else 0.0) and wait > 20): break
		main.boat.place(r.pos + Vector2(14, 12), Vector2(1, 0))
		main.world.arrive(main.boat.pos)
		for k in 50:
			main.boat.time += DT
			if n == 5: main.life.clock += 2.0
			s.step(0.0, main.life.clock, null)
			main.life.update(DT)
			main.world.update(main.boat, main.trail, -1)
			var at := Vector3(r.pos.x, 1.0, r.pos.y)
			var off: Vector3 = [Vector3(-7, 1.6, 9), Vector3(4, 1.4, 6), Vector3(9, 0.6, -16), Vector3(-26, 1.8, 24), Vector3(-19, 3.0, 15), Vector3(24, 2.2, -10)][n]
			cam.fov = 60.0
			cam.look_at_from_position(at + off, at + [Vector3(3, 5.5, 2), Vector3(0, 1.0, 0), Vector3(3, 6.0, 2), Vector3(3, 6, 2), Vector3(0, 3.5, 0), Vector3(0, 4.0, 0)][n])
			await process_frame
		await _shot("surf%d" % n)
		n += 1
