extends "res://tests/hond.gd"
## Starlings over the reeds in the evening, and a balloon that comes down to the lake.
## Run: godot --headless --path game -s tests/lucht.gd   (without --headless: pictures)


func _run() -> void:
	seed(3)
	Map.go("beulaker")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"plank": 1, "varen": 1, "ogen": 1}
	main.waters = "beulaker"
	var s = main.sky
	main.mood = "avond"
	main.play(false)
	main.countdown = 0.0
	main.gear = 0
	await _go(1.0)
	check(s.flock == "" and s.fly < 0.0 and s._swarm == null and s._basket == null, "eerst een lege lucht, en nog niets gebouwd")
	s._wait = 0.0
	await _go(0.2)
	check(s.flock == "zwerm" and s.dots().size() == 1, "'s avonds komen de spreeuwen, op %.0f meter" % s.over.distance_to(main.boat.pos))
	var to: Vector2 = (s.over - main.boat.pos).normalized()
	for d in [120.0, 62.0]:
		main.boat.place(s.over - to * d, to, 0.0)
		main.world.arrive(main.boat.pos)
		await _go(1.5)
		await _see("lucht%d" % int(d))
	var had: float = main.prizes.counts.get("spreeuw", 0.0)
	main.boat.place(s.over - to * 20.0, to, 5.0)
	await _go(0.3)
	check(s.flock == "weg" and main.prizes.counts.get("spreeuw", 0.0) == had + 1.0, "eronderdoor: ze gaan ervandoor")
	var was: Vector2 = s.over
	await _go(25.0)
	check(s.flock == "zwerm" and s.over.distance_to(was) > 90.0, "en strijken %.0f meter verder neer" % s.over.distance_to(was))
	# The balloon.
	s._next = 0.0
	await _go(0.2)
	check(s.fly >= 0.0 and Map.water_distance(s.spot) < -8.0, "een ballon, boven open water")
	main.boat.place(s.spot + Vector2(0, 90), Vector2(0, -1), 0.0)
	main.world.arrive(main.boat.pos)
	s.fly = 24.0
	await _go(1.0)
	await _see("lucht_a")
	check(s.high() > 8.0 and s._told, "hij zakt: nog %.0f meter" % s.high())
	s.fly = s.DOWN + 1.0
	main.boat.place(s.ground() + Vector2(3, 30), Vector2(0, -1), 0.0)
	await _go(1.0)
	check(not s.touched and s.high() < 1.0, "de mand raakt het water, en van ver telt het niet")
	await _see("lucht_b")
	main.boat.place(s.ground() + Vector2(3, 12), Vector2(0, -1), 0.0)
	await _go(0.3)
	check(s.touched and main.prizes.counts.get("ballon", 0.0) > 0.0, "aangetikt")
	await _go(1.0)
	await _see("lucht_c")
	s.fly = s.DOWN + s.LOW + 131.0
	await _go(0.1)
	check(s.fly < 0.0 and not s._basket.visible and s._next > 100.0, "en weg is hij, voor een tijd")
	# Not by day, not in another game.
	main._main_menu()
	await _go(0.2)
	check(not s.visible and s.flock == "", "niet in het menu")
	main.mood = "dag"
	main.play(false)
	main.countdown = 0.0
	s._wait = 0.0
	await _go(0.5)
	check(s.flock == "", "overdag slapen ze niet hier")
	# In the story: too fast and the rope slips, the quiet gear brings her home.
	main._main_menu()
	s.lead("touw", [main.boat.pos + Vector2(0, -60)])
	check(s.task == "touw" and s.visible and s._rope.visible, "in het verhaal hangt hij er meteen")
	main.boat.place(s._pos + Vector2(0, 6), Vector2(0, -1), 0.0)
	s.work(DT)
	check(s.held, "het touw is vast")
	main.boat.speed = 25.0
	for i in 200: if s.held: s.work(DT)
	check(not s.held and s.lost == 1, "vol gas: het glipt weg")
	for i in 200: s.work(DT)
	main.boat.place(s._pos + Vector2(0, 6), Vector2(0, -1), 0.0)
	s.work(DT)
	main.boat.speed = 14.5
	for i in 600: s.work(DT)
	check(s.held and s.strain == 0.0, "rustig: het blijft heel")
	s.reset()
	check(s.task == "" and not s.visible, "en daarna is het weg")
	# The first look costs nothing: they are drawn while you wait for the start.
	for n in [s._swarm, s._basket]: n.free()
	s._swarm = null
	s._basket = null
	main.mood = "avond"
	main.play(false)
	main.countdown = 2.0
	s.update(DT)
	check(s._swarm != null and s._basket != null and s._swarm.visible, "alvast getekend")
	for i in 4: s.update(DT)
	check(not s._swarm.visible and not s._basket.visible, "en weer weg")
	print("KLAAR lucht, fouten: ", bad)
	quit()
