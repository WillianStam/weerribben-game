extends "res://tests/moods.gd"
## Pictures of the police duty. Run without --headless.
func _shift(name: String, at: int, who: Array, mood: String, secs: float) -> void:
	main.pursuit.level = "dienst"
	main.play_chase()
	main.world.mood(mood)
	main.countdown = 0.0
	await _go(at, 2)
	main.duty.start(who, false, 5)
	var p := Pilot.new()
	p.at = at
	for i in int(secs * 60):
		p.drive(main.boat, DT)
		if main.duty.it and main.boat.pos.distance_to(main.duty.it.pos) < 9.0: main.boat.brake = true
		main.life.step(DT, true)
		main.boat.step(DT)
		main.duty.step(DT)
		main.route_at = p.at
		main._process(DT)
		if i % 4 == 0 or i > secs * 60 - 4: await process_frame
	await _shot(name)

func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main._choose("boat", "boat")
	await _shift("dienst1", 100, ["siem"], "dag", 2.2)
	await _shift("dienst2", 350, ["gerrit"], "nacht", 5.5)
	await _shift("dienst3", 20, ["loes"], "avond", 4.5)
	await _shift("dienst5", 120, ["rinus"], "dag", 4.2)
	await _shift("dienst4", 180, ["bakker"], "dag", 3.0)
	quit()
