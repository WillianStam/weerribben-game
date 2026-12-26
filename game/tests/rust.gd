extends "res://tests/moods.gd"
## Small points must not wipe away what matters. "beeld": a picture upright and one lying down.
var bad := 0
func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)

func _run() -> void:
	var look := "beeld" in OS.get_cmdline_user_args()
	if look: root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.sound.on = false
	main.lesson.known = {"varen": true, "ogen": true, "plank": true}
	main.play(false)
	main.countdown = 0.0
	main.set_process(false)
	main.set_physics_process(false)
	for i in 30: main._process(DT)
	var l: Dictionary = main.hud.labels
	main.hud.say("Geflitst: 48 waar 6 mag!", "Schud ze af")
	main._on_event("Kano om!", 200)
	main._process(DT)
	check(l.message.text.begins_with("Geflitst") and l.message.visible, "een belangrijk bericht blijft staan")
	check(l.gain.visible and l.gain.text == "Kano om!  +200", "de punten staan onderaan: %s" % l.gain.text)
	if look: await _shot("rust_staand")
	main._on_event("Halve draai", 180)
	check(l.message.text.begins_with("Geflitst"), "ook een truc wacht even")
	for i in 200: main._process(DT)
	check(not l.gain.visible and not l.message.visible, "en dan is het beeld weer leeg")
	if look:
		root.size = Vector2i(844, 390)
		for i in 5: await process_frame
		main._on_event("Rakelings langs de fluisterboot", 50)
		main._process(DT)
		await _shot("rust_liggend")
	main._on_event("Over de brug", 400)
	check(main.hud.praise.busy(), "iets groots krijgt nog steeds een bord")
	main._main_menu()
	main.play(false)
	check(main.hud._gain <= 0.0, "een nieuw spel begint leeg")
	# Shouting right beside the camera.
	var s = main.life.shout
	check(s.fit(4.0, 2.0) < 0.5 and s.fit(4.0, 60.0) == 1.0, "wie vlakbij roept vult niet het hele beeld (%.2f)" % s.fit(4.0, 2.0))
	# Jobs for the skipper do not show behind the boat.
	main.prizes.chores = [[0, 0.0], [1, 0.0], [2, 0.0]]
	main._choose("board", "boat")
	main.play(false)
	check(main.hud.chores.mine() == [1, 2], "achter de boot geen klusje voor de schipper")
	main._choose("boat", "boat")
	main.play(false)
	check(main.hud.chores.mine().size() == 3, "in de boot alle drie")
	print("KLAAR rust, fouten: ", bad)
	quit()
