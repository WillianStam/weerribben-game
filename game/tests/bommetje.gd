extends "res://tests/moods.gd"
## Cannonballs off the raft: the button, the run, the jump, every kind of landing, three turns and back to the boat.
## "beeld": pictures of a jump (add "staand" for upright).
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

var look := false
var bom: Node3D
var shots := 0

func _tick(n := 1) -> void:
	for i in n:
		main._physics_process(DT)
		main._process(DT)
		if look: await process_frame

## at: where on the board the tap comes. holds: [from, to] in seconds in the air.
func _leap(at: float, holds: Array) -> void:
	while bom.state != "sta" or bom.t < 0.3: await _tick()
	bom.press()
	var pics := 0
	while bom.state == "ren":
		if bom._z >= at: bom.press()
		await _tick()
		if look and bom._z > 2.5 and pics == 0:
			pics = 1
			await _pic()
	while bom.state == "lucht":
		var yes := false
		for h in holds: if bom.t >= h[0] and bom.t < h[1]: yes = true
		if yes != bom.held:
			if yes: bom.press()
			else: bom.release()
		await _tick()
		if look and bom.t > 0.35 * pics and pics < 4:
			pics += 1
			await _pic()
	if look:
		for k in [8, 25, 100]:
			await _tick(k)
			await _pic()

func _pic() -> void:
	await _shot("bom%02d" % shots)
	shots += 1

func _run() -> void:
	look = "beeld" in OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	if "staand" in OS.get_cmdline_user_args(): root.size = Vector2i(390, 844)
	main.set_process(false)
	main.play(false)
	main.world.mood("dag")
	main.set_physics_process(false)
	bom = main.bom
	var mid: Vector2 = main.life.feest.MID
	main.boat.place(mid + Vector2(-3, 14), Vector2(1, 0), 0.0)
	main.world.arrive(main.boat.pos)
	main.life._calm = 999.0
	for i in 60:
		main.boat.speed = 0.0
		main.boat.brake = true
		await _tick()
	check(bom._ask.visible, "bij het vlot staat de knop")
	if look: await _pic()
	var score: int = main.score + main.pending
	bom.begin()
	check(bom.on and not main.started and not main.hud.play_ui.visible, "het begint, de boot wacht")
	# Up to the edge and once round, rolled up in the water.
	await _leap(5.4, [[0.0, 0.42], [1.35, 9.0]])
	print("      %s %.1f m, hoek %.2f, kwaliteit %.2f, cijfers %s" % [bom.what, bom.metres, bom.angle, bom._quality, bom.marks])
	check(bom.what == "bom" and bom.metres > 3.5, "een goed bommetje")
	var good: float = bom.metres
	await _tick(140)
	bom.press()
	if not look:
		await _leap(9.0, [])
		check(bom.what == "laat" and bom.metres < good, "te laat: van de plank gevallen")
		await _tick(140)
		bom.press()
		await _leap(5.2, [])
		print("      %s %.1f m, hoek %.2f" % [bom.what, bom.metres, bom.angle])
		check(bom.metres < good, "gestrekt geeft minder plons")
		await _tick(140)
		bom.press()
		check(bom.state == "klaar" and bom.best == good and bom._end.get_child_count() == 2, "na drie sprongen de uitslag")
		bom.leave()
		check(main.started and main.hud.play_ui.visible and main.score + main.pending > score, "terug aan het roer, met punten")
		check(main.prizes.counts.bom == good, "record bewaard")
		await _tick(60)
		check(not bom._ask.visible, "de knop dringt zich niet op")
		# How high can it go?
		var top := 0.0
		for a in 40:
			bom.begin()
			await _leap(5.4, [[0.0, a * 0.03], [1.3, 9.0]])
			if bom.metres > top: top = bom.metres
			bom.leave()
		print("      hoogste plons %.1f m" % top)
		check(top >= 6.0 and top < 7.5, "zes meter kan, maar niet vanzelf")
	else:
		bom.turn = 3
		bom._on()
		await _tick(20)
		await _pic()
	print("KLAAR bommetje, fouten: ", bad)
	quit()
