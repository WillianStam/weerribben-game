extends "res://tests/hond.gd"
## The goose of Harm: stands on a bank, comes after you, tires, and stays away where she does not belong.
## Run: godot --headless --path game -s tests/gans.gd   (without --headless: pictures)


func _ahead(from: Vector2) -> Vector2: return Map.route[(Map.nearest_route(from) + 5) % Map.route.size()]


## Along the lap with this much gas until it is over.
func _sail(fast: bool, sec := 26.0) -> void:
	main.gear = 2 if fast else 0
	var g = main.gans
	await _go(sec, func():
		var to: Vector2 = _ahead(main.boat.pos) - main.boat.pos
		main.boat.steer = clampf(-angle_difference(main.boat.vel_yaw, atan2(-to.x, -to.y)) * 2.4, -1.0, 1.0)
		return g.state in ["raak", "zat", "weg"])


func _beside() -> void:
	var g = main.gans
	var at: int = Map.nearest_route(g.pos)
	var n := Map.route.size()
	main.boat.place(Map.route[(at - 5 + n) % n], (Map.route[at] - Map.route[(at - 4 + n) % n]).normalized(), 16.0)


func _run() -> void:
	seed(9)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"plank": 1, "varen": 1, "ogen": 1}
	main.mood = "dag"
	var g = main.gans
	_start()
	main.gear = 0
	await _go(1.0)
	check(g.state == "weg" and not g.visible, "eerst is er geen gans")
	g._wait = 0.0
	await _go(0.2)
	check(g.state == "kant" and g.visible and g.pos.distance_to(main.boat.pos) > 60.0, "daar staat ze, op %.0f meter" % g.pos.distance_to(main.boat.pos))
	check(Map.water_distance(g.pos) > 0.5, "op het droge")
	_beside()
	await _go(0.05)
	await _see("g0")
	await _sail(false, 0.1)
	for i in 60:
		if g.state == "boos": break
		await _sail(false, 0.1)
	check(g.state == "boos", "te dichtbij: ze komt")
	await _sail(false, 1.6)
	await _see("g1")
	check(g.line().begins_with("Gans: nog ") and g.dots().size() == 1, "bovenaan staat hoe dichtbij: %s" % g.line())
	await _sail(false)
	check(g.state == "raak", "rustig aan varen: ze haalt je in (na %.0f s, %s)" % [g._t, g.state])
	await _go(0.5)
	await _see("g2")
	await _go(9.0)
	check(g.state == "weg" and not g.visible and g._wait > 100.0, "en dan is ze even weg")
	# Full throttle.
	var had: float = main.prizes.counts.get("gans", 0.0)
	var free := 0
	for i in 3:
		g.reset(0.0)
		await _go(0.3)
		if g.state != "kant": continue
		_beside()
		main.gear = 2
		await _sail(true, 1.5)
		await _sail(true)
		print("      %s na %.0f s, %.0f m, vaart %.1f, tegen %.1f" % [g.state, g._t, g.pos.distance_to(main.boat.pos), main.boat.speed, g._speed])
		if g.state == "zat": free += 1
	check(free >= 2 and main.prizes.counts.get("gans", 0.0) == had + free, "vol gas: %d van de 3 keer afgeschud" % free)
	g.reset(0.0)
	await _go(0.3)
	main.play_job(0, false)
	main.countdown = 0.0
	g._wait = 0.0
	await _go(0.5)
	check(g.state == "weg" and not g.visible, "niet in het verhaal")
	main._main_menu()
	await _go(0.2)
	check(not g.visible, "en niet in het menu")
	print("KLAAR gans, fouten: ", bad)
	quit()
