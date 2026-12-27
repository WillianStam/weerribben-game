extends "res://tests/moods.gd"
## The choir of beasts: remember the row and tap it. With beeld: pictures, with staand upright.
var bad := 0


func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)


func _tick(n := 1) -> void:
	for i in n:
		main._physics_process(DT)
		main._process(DT)


## Plays with a finger on the glass until there is a row of this many, and then taps wrong.
func _play(until: int, shots := false) -> void:
	var k = main.koor
	var seen := {}
	for frame in 60 * 60 * 6:
		if not k.on or k.state == "klaar": break
		if frame % 14 == 0 and k.state == "na":
			k.touch(k.spot(k.row[k.at] if k.row.size() <= until else (k.row[k.at] + 1) % 4))
		_tick()
		if shots and k.on and k._heard >= 0 and k._loud[k._heard] > 0.2 and k._loud[k._heard] < 0.3:
			var now := "%s_%s" % ["dicht" if k.state == "voor" and k.blind() else k.state, k._heard]
			if not seen.has(now) and (k.state == "voor" or seen.size() < 3):
				seen[now] = 1
				await _shot("koor_" + now)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	Map.go("belt")
	if args.has("staand"): root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	seed(6)
	var k = main.koor
	main.outing = "koor"
	main._main_menu()
	main._page("vrij")
	check(main.hud.menus.page == "vrij" and is_instance_valid(main.hud.menus.panel), "het staat bij Vrij varen")
	main._begin("koor")
	check(k.on and main.fire.on and main.fire._folk.size() == 4, "vier beesten bij het vuur")
	_tick(2)
	var v: Vector2 = main.hud.menus.view
	check(k._size() > 34.0, "genoeg ruimte voor een duim: %.0f" % (k._size() * 2.0))
	check(range(4).all(func(i): return Rect2(Vector2(50, 170), v - Vector2(100, 260)).has_point(k.spot(i))), "iedereen zit in beeld: %s" % [range(4).map(func(i): return k.spot(i).round())])
	check(range(4).all(func(i): return main.sound.players.has(k.BEASTS[i][1])), "elk beest heeft een geluid")
	k.touch(k.spot(0))
	check(k.at == 0 and k.state == "voor", "voor je beurt tikken doet niets")
	if args.has("plaat"):
		k._box.visible = false
		k._wait = 99.0
		_tick(60)
		for n in 9:
			k._loud = [0.12, 0.12, 9.0, 0.12]
			_tick(2)
		await _shot("koor_plaat")
		quit()
		return
	if args.has("beeld"):
		await _play(6, true)
		_tick(30)
		await _shot("koor_klaar")
		quit()
		return
	await _play(9)
	check(k.state == "klaar" and k.best == 9 and k.stars == 2 and k.record() == 9 and k.spare == 0, "negen op een rij: %d sterren in %.0f s" % [k.stars, k.t])
	check(main.prizes.counts.get("koor", 0) >= 9, "het telt voor de medaille")
	k._again()
	await _play(99)
	check(k.best == k.MOST and k.stars == 3, "feilloos: %d op een rij in %.0f s" % [k.best, k.t])
	k._again()
	_tick(60 * 60)
	check(k.state == "klaar" and k.best == 0 and k.stars == 0, "niets doen: na %.0f s klaar" % k.t)
	var three := false
	for n in 60:
		k.row.clear()
		for z in 20: k._more()
		for z in 18: three = three or k.row[z] == k.row[z + 1] and k.row[z] == k.row[z + 2]
	check(not three, "nooit drie keer hetzelfde achter elkaar")
	k.done()
	check(not k.on and not main.fire.on and main.fire.band == main.band and main.hud.menus.page == "vrij", "klaar: terug naar het lijstje")
	main.turns.begin(main, 2, ["koor"])
	for who in 2:
		main.turns.go()
		_tick(5)
		check(k.on and main.fire._folk.size() == 4, "speler %d is aan de beurt" % [who + 1])
		await _play(5 - who)
		_tick(2)
		check(not k.on and not main.fire.on and main.hud.menus.page == "uitslag", "en daarna gaat de telefoon door")
	check(main.turns.had == [5, 4], "de langste rij wint: %s" % [main.turns.had])
	main._main_menu()
	main._begin("koor")
	_tick(100)
	main._main_menu()
	_tick(5)
	check(not k.on and not main.fire.on, "naar het menu: alles opgeruimd")
	main.play(false)
	check(main.started and not k._box.visible, "en daarna vaar je gewoon weer")
	# After a whole day, with whoever came along.
	main._main_menu()
	main.play_day()
	main.countdown = 0.0
	main.lesson.stop()
	main.day.group = [0, 1, 2]
	main.day.swimmer = 3
	main.day._evening()
	_tick(30)
	check(main.fire.on and k._ask.visible, "na een hele dag begint er iemand te kwaken: %d man" % main.fire._folk.size())
	k._ask.pressed.emit()
	_tick(10)
	check(k.on and not k._ask.visible and not main.band._ask.visible, "en je doet mee")
	await _play(6)
	k.done()
	_tick(10)
	check(not k.on and not k._ask.visible and main.hud.menus.visible and main.hud.menus.page != "", "daarna komen de foto's: %s" % main.hud.menus.page)
	print("KLAAR koor, fouten: ", bad)
	quit()
