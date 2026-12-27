extends "res://tests/moods.gd"
## Over the ditch with a pole: running too slowly, climbing and letting go in time, waiting too long. In every village.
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
	await _shot("fl%02d" % shots)
	shots += 1

## taps: how many a second, running and climbing. at: the angle of the pole at which you let go.
func _jump(run: float, climb: float, at: float, pics := false) -> int:
	while s.state != "sta" or s.t < 0.35: await _tick()
	if pics: await _pic()
	var k := 0
	var next := 0.0
	var clock := 0.0
	var seen := 0
	while s.state in ["sta", "ren", "stok"]:
		clock += DT
		if clock >= next:
			next += 1.0 / (climb if s.state == "stok" else run)
			s.tap(k % 2)
			k += 1
		await _tick()
		if s.state == "stok" and s.angle > at: s.let_go()
		if pics and (seen == 0 and s.at_ > -4.0 or seen == 1 and s.state == "stok" and s.angle > -0.25 or seen == 2 and s.angle > 0.35):
			seen += 1
			await _pic()
	while s.state == "lucht":
		await _tick()
		if pics and seen == 3 and s.t > 0.2:
			seen = 4
			await _pic()
	print("      %.0f tikken, klimmen %.0f, los op %.2f: %s, %.1f m, %d punten" % [run, climb, at, s.what, s.metres, s.points])
	var got: int = s.points
	await _tick(110)
	if pics: await _pic()
	s.tap(0)
	await _tick(2)
	return got

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	look = "beeld" in a
	if "staand" in a: root.size = Vector2i(585, 1266)
	var where := "belt"
	for p in ["giethoorn", "zwartsluis", "kalenberg", "beulaker"]: if p in a: where = p
	Map.go(where)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.waters = where
	main.mood = "dag"
	main.play(false)
	main.countdown = 0.0
	s = main.fierljep
	var here: Array = s.berth()
	check(Map.water_distance(here[0]) < -1.5, "de boot ligt in het water (%.1f)" % Map.water_distance(here[0]))
	main.gear = 0
	main.boat.place(here[0], here[1], 0.0)
	main.world.arrive(main.boat.pos)
	await _tick(70)
	check(s._ask.visible, "de knop is er")
	for z in range(1, int(s.wide)): if Map.water_distance(s._flat(Vector3(0, 0, z))) > 0.0: check(false, "water op %d m" % z)
	for z: float in [-8.0, -3.0, s.wide + 1.5, s.wide + 6.0]: check(Map.water_distance(s._flat(Vector3(0, 0, z))) > 0.0, "land op %.1f m" % z)
	if look:
		main.hud.visible = false
		await _pic()
		main.hud.visible = true
	s._ask.pressed.emit()
	check(s.on and not main.started, "je staat klaar")
	var slow: int = await _jump(2.0, 5.0, 0.6)
	check(slow == 0, "te langzaam: de stok komt terug")
	var good: int = await _jump(6.5, 6.0, 0.75, true)
	check(good >= 100, "hard gerend en geklommen: droog")
	var late: int = await _jump(6.0, 3.0, 9.0)
	check(late > 0 and late < good, "te lang gewacht is minder")
	check(s.state == "klaar" and s.best == good and s.record() == good, "de beste telt")
	await _pic()
	# Ordinary thumbs.
	s._end.get_child(0).pressed.emit()
	check(s.turn == 1 and s.best == 0, "nog eens")
	var some := []
	for q in [[4.5, 4.0, 0.5], [5.5, 5.0, 0.8], [5.0, 2.0, 0.4]]: some.append(await _jump(q[0], q[1], q[2]))
	check(some.min() > 30, "met gewone duimen kom je ergens: %s" % [some])
	s.leave()
	check(main.started and main.boat_node.visible and not s._ask.visible, "en weer varen")
	main.play_still("fierljep")
	if where == "belt": check(s.on, "ook vanaf de kaart")
	print("KLAAR fierljep %s, fouten: %d" % [where, bad])
	quit()
