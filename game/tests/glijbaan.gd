extends "res://tests/bommetje.gd"
## The slide beside your own raft: a choice instead of the board, with the same splash to earn. "beeld": pictures.
func _run() -> void:
	look = "beeld" in OS.get_cmdline_user_args()
	if "staand" in OS.get_cmdline_user_args(): root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	for k in 24: main.story.done[68 + k] = 1
	main.lesson.known = {"varen": true, "ogen": true, "plank": true}
	main.vlot.flag = "piraat"
	main.vlot.beside = ""
	main.play(false)
	main.countdown = 0.0
	main.world.mood("dag")
	bom = main.bom
	await _tick(5)
	bom.begin(main.vlot.MID)
	check(not bom.chute() and bom._end.get_child_count() == 0, "zonder glijbaan geen keus")
	bom.leave()
	main.vlot._change("ernaast", "glijbaan")
	bom.begin(main.vlot.MID)
	await _tick()
	check(bom.chute() and not bom.slide, "met glijbaan mag je kiezen, en je begint op de plank")
	bom._pick.pressed.emit()
	await _tick(30)
	check(bom.slide and bom._z == bom.TOP and bom._y > 1.6, "je zit boven op de glijbaan")
	if look: await _pic()
	var low := 9.0
	await _leap(5.35, [[0.15, 9.0]])
	check(bom._quality > 0.8, "goed getimed: %.2f" % bom._quality)
	check(bom.metres > 0.4 and bom.what != "laat", "plons: %s, %.1f m" % [bom.what, bom.metres])
	low = bom.metres
	while bom.state == "nat":
		await _tick(10)
		bom.press()
	check(bom.slide and bom.state == "sta", "de volgende gaat weer van de glijbaan")
	await _leap(99.0, [])
	check(bom.what == "laat" and bom.metres < 3.0, "niet springen telt weinig: %.1f m" % bom.metres)
	while bom.state == "nat":
		await _tick(10)
		bom.press()
	# Every moment to let go: somewhere there has to be a really good one.
	var best := 0.0
	for from in [0.05, 0.25, 0.4, 0.55, 0.7]:
		bom.turn = 1
		bom._next()
		await _tick(30)
		await _leap(5.4, [[from, 9.0]])
		best = maxf(best, bom.metres)
		print("      oprollen na %.2f s: %s %.1f m" % [from, bom.what, bom.metres])
		if look: break
	if not look: check(best > 4.0, "met oefenen kan het hoger: %.1f m" % best)
	bom.leave()
	check(main.started and not bom.on, "en weer in de boot")
	print("KLAAR glijbaan, fouten: ", bad)
	quit()
