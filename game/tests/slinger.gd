extends "res://tests/moods.gd"
## The rope in the tree: the button, swinging, letting go too early, right and too late, a somersault, the tyre.
## "beeld": pictures (add "staand" for upright, or the name of a village).
var bad := 0
var look := false
var shots := 0
var s: Node3D

func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _tick(n := 1) -> void:
	for i in n:
		main._physics_process(DT)
		main._process(DT)
		if look: await process_frame

func _pic() -> void:
	if not look: return
	await _shot("sl%02d" % shots)
	shots += 1

## Let go at this angle on the way out, and roll up between these seconds of the flight.
func _swing(at: float, holds := [9.0, 9.0], pics := false) -> int:
	while s.state != "sta" or s.t < 0.3: await _tick()
	if pics: await _pic()
	s.press()
	var k := 0
	while s.state == "zwaai":
		await _tick()
		if pics and k == 0 and s.angle > -0.1:
			k = 1
			await _pic()
		if s.angle > at and s.speed > 0.0: s.release()
	k = 0
	while s.state == "lucht":
		await _tick()
		var want: bool = s.t > holds[0] and s.t < holds[1]
		if want != s.held:
			if want: s.press()
			else: s.release()
		if pics and k < 2 and s.t > 0.3 + 0.35 * k:
			k += 1
			await _pic()
	var got: int = s.points
	print("      los op %.2f: %s, %.1f m, %d salto, band op %.1f (%s): %d punten" % [at, s.what, s.metres, s.flips, s.ring, s.in_ring, got])
	await _tick(12)
	if pics: await _pic()
	await _tick(110)
	if pics: await _pic()
	s.press()
	await _tick(2)
	return got

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	look = "beeld" in a
	var where := "belt"
	for p in ["giethoorn", "zwartsluis", "kalenberg", "beulaker"]: if p in a: where = p
	Map.go(where)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	if "staand" in a: root.size = Vector2i(390, 844)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.waters = Map.place
	main.play(false)
	main.world.mood("dag")
	main.countdown = 0.0
	main.life._calm = 999.0
	s = main.slinger
	for place in s.SPOTS:
		if place != Map.place: continue
		for z in range(3, 18): if Map.water_distance(s.berth()[0] * 0.0 + Vector2(s._frame.origin.x, s._frame.origin.z) + Vector2.from_angle(s.SPOTS[place][1] * TAU / 12.0) * z) > -0.8: check(false, "op %d m van de kant is het te ondiep" % z)
	main.boat.place(s.berth()[0], s.berth()[1], 0.0)
	main.world.arrive(main.boat.pos)
	check(Map.water_distance(main.boat.pos) < -1.0, "de boot ligt ernaast op het water")
	for i in 60:
		main.boat.speed = 0.0
		main.boat.brake = true
		await _tick()
	check(s._ask.visible, "naast de boom staat de knop")
	await _pic()
	s.begin()
	check(s.on and not main.started, "je staat op het plankier")
	var early := await _swing(0.15, [9.0, 9.0], look)
	var right := await _swing(0.68, [0.05, 0.85], look)
	var late := await _swing(0.95, [9.0, 9.0], look)
	check(right > early and right > late, "op tijd loslaten is het meeste waard (%d, %d, %d)" % [early, right, late])
	check(s.state == "klaar" and s.best == maxi(right, maxi(early, late)), "de beste telt")
	await _tick(20)
	await _pic()
	s.leave()
	check(main.started and not s.on and main.boat_node.visible and main.prizes.counts.get("slinger", 0) >= right, "terug in de boot, en het staat in het boek")
	if not look:
		# Every moment to let go, with and without rolling up: what is it worth.
		s.begin()
		var most := 0
		var bands := 0
		for k in 24:
			s.turn = k % 3
			s._next()
			var got := await _swing(0.05 + 0.045 * (k / 2 * 2), [0.05, 0.62 + 0.03 * (k % 5)] if k % 2 else [9.0, 9.0])
			most = maxi(most, got)
			if s.state == "klaar": s.state = "sta"
		check(most >= 130 and most < 270, "hoogste zwaai %d punten" % most)
		# The tyre put just where you come down, and just beside it.
		for off: float in [0.6, 1.6]:
			s.turn = 0
			s._next()
			s.ring = 13.7 + off
			if await _swing(0.32) > 130: bands += 1
		check(bands == 1, "in de band telt, ernaast niet")
		# Holding on for ever, and on the way back.
		s.turn = 0
		s._next()
		await _tick(30)
		s.press()
		var n := 0
		while s.state == "zwaai" and n < 1800:
			await _tick()
			n += 1
		check(n < 1800, "wie nooit loslaat houdt het niet vol (%.1f s)" % (n * DT))
		while s.state == "lucht": await _tick()
		# A tap instead of holding: the second tap lets go.
		s._next()
		await _tick(30)
		s.press()
		await _tick(5)
		s.release()
		check(s.state == "zwaai", "even tikken is ook vasthouden")
		await _tick(20)
		s.press()
		check(s.state == "lucht", "nog een tik is loslaten")
		s.leave()
	print("KLAAR slinger, fouten: ", bad)
	quit()
