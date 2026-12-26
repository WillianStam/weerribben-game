extends "res://tests/race.gd"
## A shower blows over on a free ride, and after it there is a rainbow that pays.


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"varen": true, "ogen": true}
	main.mood = "dag"
	main.play(false)
	var s = main.shower
	check(s.wait > 100.0 and s.t < 0.0, "eerst een tijd droog")
	s.wait = 0.5
	var rained := 0.0
	var bolts := 0
	main.world.storm.struck.connect(func(_a): bolts += 1)
	var top := 0.0
	for i in 60 * 200:
		if s.t < 0.0 and s.wait > 1.0: break
		if s.bow > 0.4:
			var to: Vector2 = main.world.bow_way()
			main.boat.place(Vector2(1000, 330), to, 14.0)
		main._physics_process(DT)
		if i % 30 == 0: main._process(DT * 30)
		if main.world.storm.on: rained += DT
		top = maxf(top, s.bow)
	check(rained > 18.0 and rained < 40.0, "het regent %.0f s" % rained)
	check(bolts == 0, "geen onweer")
	check(top > 0.95 and s._paid, "een regenboog, en je vaart eropaf")
	check(s.t < 0.0 and s.wait > 200.0 and s.bow == 0.0, "daarna weer lang droog")
	check(main.world.now == "dag" and not main.world._between and Map.swell == 1.0, "het is weer gewoon dag")
	s.wait = 0.1
	for i in 60 * 14: main._physics_process(DT)
	check(main.world.storm.on, "nog een buitje")
	main._pause()
	main.play(false)
	main._physics_process(DT)
	check(not main.world.storm.on and s.t < 0.0, "een nieuwe rit begint droog")
	print("KLAAR buitje, fouten: %d" % bad)
	quit()
