extends "res://tests/moods.gd"
## Off the bridge: which ones you can jump off, the button, counting down with two friends, together, too late and rolled up.
## "beeld": pictures (add "staand" for upright, or the name of a village).
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

var look := false
var bom: Node3D
var shots := 0
var seen := {}

func _tick(n := 1) -> void:
	for i in n:
		main._physics_process(DT)
		main._process(DT)
		if look: await process_frame

func _pic() -> void:
	if not look: return
	await _shot("brug%02d" % shots)
	shots += 1

## at: when the tap comes, in seconds of the count. holds: [from, to] in seconds in the air.
func _leap(at: float, holds: Array) -> void:
	while bom.state != "sta" or bom.t < 0.3: await _tick()
	await _pic()
	bom.press()
	var pics := 0
	while bom.state == "ren":
		if bom.t >= at: bom.press()
		await _tick()
		if bom.t > 1.0 and pics == 0:
			pics = 1
			await _pic()
	while bom.state == "lucht":
		var yes := false
		for h in holds: if bom.t >= h[0] and bom.t < h[1]: yes = true
		if yes != bom.held:
			if yes: bom.press()
			else: bom.release()
		await _tick()
		if bom.t > 0.35 * pics and pics < 4:
			pics += 1
			await _pic()
	for k in [8, 25, 100]:
		await _tick(k)
		await _pic()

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
	main.waters = Map.place
	main.play(false)
	main.world.mood("dag")
	main.set_physics_process(false)
	main.sound.on = false
	main.life._calm = 999.0
	bom = main.bom
	var spots: Array = Map.bridges.map(bom_edge).filter(func(e): return not e.is_empty())
	print("      %s: %d bruggen om vanaf te springen" % [where, spots.size()])
	check(where != "belt" or spots.size() >= 2, "er is een brug om vanaf te springen")
	for s in (spots.slice(0, 2) if look else spots.slice(0, 1)):
		main.boat.place(s[1] + s[2] * 5.0, s[2], 0.0)
		main.world.arrive(main.boat.pos)
		for i in 60:
			main.boat.speed = 0.0
			main.boat.brake = true
			await _tick()
		if not bom._ask.visible: print("      af %.1f, snelheid %.2f, near %s, aftellen %.1f, jacht %s, bruggen %s" % [main.boat.pos.distance_to(s[1]), main.boat.speed, bom._near, main.countdown, main.pursuit.on, bom._bridge_near()])
		check(bom._ask.visible and bom._ask.text == "Van de brug!", "bij de brug staat de knop (%s, %.1f m hoog)" % [s[0][6], s[0][5]])
		await _pic()
		bom.begin(bom._where(), bom._here)
		check(bom.on and bom.pals.size() == 2 and not main.started, "drie op de reling")
		# With them, and round once more: 0.9 s of rolling is a whole turn.
		await _leap(bom.NOW, [[0.0, 0.5], [1.2, 9.0]])
		print("      %s %.1f m, hoek %.2f, kwaliteit %.2f, tegelijk %s" % [bom.what, bom.metres, bom.angle, bom._quality, bom._together])
		check(bom.what in ["bom", "half"] and bom._together, "tegelijk en opgerold")
		check(bom.pals.all(func(p): return p.wet > 0.0), "je vrienden liggen er ook in")
		if look:
			bom.leave()
			await _tick(5)
			continue
		var good: float = bom.metres
		await _tick(140)
		bom.press()
		await _leap(99.0, [])
		check(bom.what == "laat" and bom.metres < good, "wie blijft staan, krijgt een duw")
		await _tick(140)
		bom.press()
		await _leap(1.3, [])
		check(not bom._together, "te vroeg is niet tegelijk (%s, %.1f m)" % [bom.what, bom.metres])
		await _tick(140)
		bom.press()
		check(bom.state == "klaar" and bom.best >= good, "na drie sprongen de uitslag")
		bom.leave()
		await _tick(5)
		check(main.started and main.boat_node.visible and bom.pals.is_empty() and main.prizes.counts.get("bruggen", 0.0) == 1.0 and main.prizes.counts.get("brugbom", 0.0) >= good, "terug in de boot, brug geteld")
	print("KLAAR brug, fouten: ", bad)
	quit()

func bom_edge(b: Array) -> Array: return preload("res://scripts/bommetje.gd").edge(b)
