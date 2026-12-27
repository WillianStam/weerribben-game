extends "res://tests/moods.gd"
## Ducklings in spring: they call, they follow at walking pace, they stay behind when you race off, and they come home.
## "beeld": pictures.
var bad := 0
var look := false
func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)


func _tick(n := 1) -> void:
	for i in n:
		main._physics_process(DT)
		main._process(DT)
		if look and i % 6 == 0: await process_frame


## Sails with the pilot until it is so, or until the time is up.
func _sail(p, secs: float, until: Callable) -> bool:
	for i in int(secs * 60.0):
		p.drive(main.boat, DT, "clean")
		await _tick()
		p.at = main.route_at
		if until.call(): return true
	return false


func _run() -> void:
	look = "beeld" in OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.sound.on = false
	main.set_process(false)
	main.set_physics_process(false)
	main.lesson.known = {"varen": true, "ogen": true, "plank": true}
	main.play(false)
	main.countdown = 0.0
	main.life._calm = 999.0
	var c = main.chicks
	main.world.mood("dag")
	await _tick(60)
	check(c.wait == c.FIRST and c.state == "", "alleen in de lente")
	main.world.mood("lente")
	main.boat.place(Map.route[60], Map.route[63] - Map.route[60], 6.0)
	main.route_at = 60
	main.world.arrive(main.boat.pos)
	c.wait = 0.05
	await _tick(8)
	check(c.state == "roept" and main.course.on and "kuikens" in c.line(), "ze roepen: %s" % c.line())
	var p := Pilot.new()
	p.at = main.route_at
	main.gear = 2
	var found: bool = await _sail(p, 40.0, func(): return main.boat.pos.distance_to(c.spot) < 30.0)
	check(found, "de vaarweg komt er langs (%.0f m)" % main.boat.pos.distance_to(c.spot))
	main.gear = 0
	var joined: bool = await _sail(p, 40.0, func(): return c.state == "volgt")
	check(joined, "stapvoets erheen en ze komen mee")
	await _sail(p, 9.0, func(): return false)
	print("      %.1f m/s, de voorste op %.1f m" % [main.boat.speed, main.boat.pos.distance_to(c._p[0])])
	check(c.state == "volgt" and main.boat.pos.distance_to(c._p[0]) < 9.0, "ze blijven bij")
	if look:
		await _shot("br1")
		main.cam.position = Vector3(c._p[5].x, 1.6, c._p[5].y) + Vector3(c._p[5].x - main.boat.pos.x, 0, c._p[5].y - main.boat.pos.y).normalized().rotated(Vector3.UP, 0.7) * 3.0
		main.cam.look_at(Vector3(c._p[1].x, 0.2, c._p[1].y))
		await process_frame
		await _shot("br2")
	main.gear = 2
	var lost: bool = await _sail(p, 25.0, func(): return c.state == "wacht")
	check(lost, "te hard: ze blijven achter")
	main.gear = 0
	main.boat.place(c._p[0] + Vector2(3, 0), main.boat.dir(main.boat.yaw), 2.0)
	await _tick(20)
	check(c.state == "volgt", "terug, en ze komen weer mee")
	var had: float = main.prizes.counts.get("kuiken", 0.0)
	p.at = Map.nearest_route(main.boat.pos)
	var t := 0.0
	var home: bool = await _sail(p, 150.0, func(): return c.state == "thuis")
	check(home and main.prizes.counts.get("kuiken", 0.0) == had + 1.0, "bij hun moeder")
	if look:
		await _tick(120)
		main.cam.position = Vector3(c.mother.x + 2.5, 1.6, c.mother.y + 2.5)
		main.cam.look_at(Vector3(c.mother.x, 0.2, c.mother.y))
		await process_frame
		await _shot("br3")
	await _tick(8 * 60)
	check(c.state == "" and not c.visible and c.wait > 40.0, "daarna is het even stil")
	print("KLAAR kuikens, fouten: ", bad)
	quit()
