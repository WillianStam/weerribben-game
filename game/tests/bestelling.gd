extends "res://tests/moods.gd"
## The errand for the raft: they ask when you get up, you fetch it at the chip shop, and it is warm or cold when it comes.
## "beeld": pictures on an upright phone.
var bad := 0
var look := false
func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)

func _tick(n := 1) -> void:
	for i in n:
		main._physics_process(DT)
		main._process(DT)
		if look: await process_frame


func _run() -> void:
	look = "beeld" in OS.get_cmdline_user_args()
	if look: root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.sound.on = false
	main.set_process(false)
	main.set_physics_process(false)
	for k in 24: main.story.done[68 + k] = 1
	main.lesson.known = {"varen": true, "ogen": true, "plank": true}
	main.play(false)
	main.countdown = 0.0
	main.life._calm = 999.0
	var o = main.order
	await _tick(5)
	main.vlot.sit()
	await _tick(5)
	main.vlot.rise()
	check(o.state == "vraag", "wie opstaat van de bank krijgt een bestelling")
	await _tick(200)
	check(o.state == "haal" and main.course.on and main.course.goal.distance_to(o.Snack.at) < 25.0 and "halen" in o.line(), "de pijl wijst naar De Natte Hap: %s" % o.line())
	if look: await _shot("be0")
	# There and back, by hand: put near the shop, the shop throws, and back.
	main.boat.place(o.Snack.at + Vector2(9, 0), Vector2(0, 1), 12.0)
	for i in 60:
		main.boat.speed = 10.0
		await _tick()
		if o.state == "breng": break
	check(o.state == "breng" and o.warm > 60.0 and main.course.goal.distance_to(main.vlot.MID) < 25.0, "in de boot, en de pijl wijst terug: %s" % o.line())
	await _tick(30)
	if look: await _shot("be1")
	var had: float = main.prizes.counts.get("bestel", 0.0)
	var points: int = main.score + main.pending
	main.boat.place(main.vlot.MID + main.vlot.MOOR + Vector2(-14, 0), Vector2(1, 0), 10.0)
	for i in 120:
		await _tick()
		if o.state == "": break
	check(o.state == "" and main.prizes.counts.get("bestel", 0.0) == had + 1 and main.score + main.pending > points + 400 and not main.course.on, "warm bezorgd, met punten")
	if look:
		await _tick(20)
		await _shot("be2")
	# Not every time.
	main.vlot.sit()
	main.vlot.rise()
	check(o.state == "", "de volgende keer heeft niemand honger")
	main.vlot.sit()
	main.vlot.rise()
	check(o.state == "vraag", "en daarna weer wel")
	await _tick(200)
	o._got()
	for i in 75: o.step(1.0)
	check(o.state == "breng" and ("koud" in o.line() or "gesmolten" in o.line()), "te laat is koud: %s" % o.line())
	main._set_pin(Vector2(675, 600))
	check(o.state == "" and main.course.on, "een eigen pin gaat voor")
	main.vlot.sit()
	main.vlot.rise()
	main.vlot.sit()
	main.vlot.rise()
	main._main_menu()
	check(o.state == "", "in het menu vraagt niemand iets")
	print("KLAAR bestelling, fouten: ", bad)
	quit()
