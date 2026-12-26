extends "res://tests/moods.gd"
## The barbecue: whoever taps in time feeds everybody, whoever sleeps makes coal. With beeld: pictures, with staand upright.
var bad := 0


func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)


func _tick(n := 1) -> void:
	for i in n:
		main._physics_process(DT)
		main._process(DT)


## Taps with a finger on the glass, each as soon as a side is this far.
func _cook(at: float, fires := true, shots := false) -> void:
	var b = main.bak
	var seen := {}
	for frame in 60 * 150:
		if b.state != "bak": break
		if frame % 6 == 0:
			if fires:
				for s in b.flames.keys():
					if b.flames[s] > 0.5: b.touch(b._on_screen(b.place(s)))
				if b.duck_slot >= 0 and b._duck_t > 0.8: b.touch(b._on_screen(b._duck.position))
			for q in b.food.duplicate():
				if q.fly < 0.0 and q.turn >= 1.0 and q.done[q.down] >= at and b.duck_slot != q.slot and not b.flames.has(q.slot): b.touch(b._on_screen(b.place(q.slot)))
		_tick()
		var now := "vlam" if not b.flames.is_empty() and b.flames.values()[0] > 0.4 else "eend" if b.duck_slot >= 0 and b._duck_t > 0.7 else "vol" if b.food.size() > 5 else "begin" if frame == 300 else ""
		if shots and now != "" and not seen.has(now):
			seen[now] = 1
			if OS.get_cmdline_user_args().has("plaat"):
				b._box.visible = false
				if now == "vol": _tick(18)
			await _shot("bak_%d%s" % [seen.size(), now])


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	Map.go("belt")
	if args.has("staand"): root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	seed(4)
	var b = main.bak
	main.outing = "bak"
	main._main_menu()
	main._page("vrij")
	check(main.hud.menus.page == "vrij" and is_instance_valid(main.hud.menus.panel), "het staat bij Vrij varen")
	if args.has("beeld"): await _shot("bak_0kaart")
	main._begin("bak")
	check(b.on and main.fire.on and main.fire._folk.size() == 4, "vier hongerige vrienden bij het vuur")
	_tick(2)
	var close := INF
	for s in 8: for z in s: close = minf(close, b._on_screen(b.place(s)).distance_to(b._on_screen(b.place(z))))
	var view_: Vector2 = main.hud.menus.view
	check(close > 70.0, "genoeg ruimte voor een duim: %.0f" % close)
	check(range(8).all(func(s): return Rect2(Vector2(30, 60), view_ - Vector2(60, 120)).has_point(b._on_screen(b.place(s)))), "alles ligt in beeld")
	await _cook(0.95, true, args.has("beeld"))
	check(b.state == "klaar" and b.stars == 3 and b.lost == 0, "op tijd: %d van de %d, %d goudbruin, %.0f%%, %d sterren in %.0f s" % [b.served, b.MANY, b.perfect, b.score() * 100.0, b.stars, b.t])
	check(b.record() >= 88 and main.prizes.counts.get("bak", 0.0) >= 18.0, "en dat blijft staan: %d" % b.record())
	if args.has("plaat"):
		quit()
		return
	if args.has("beeld"):
		_tick(20)
		await _shot("bak_9eind")
		quit()
		return
	b._again()
	await _cook(0.62)
	check(b.stars == 1 and b.served == b.MANY, "steeds te vroeg: %d sterren, %.0f%%" % [b.stars, b.score() * 100.0])
	b._again()
	await _cook(0.95, false)
	check(b.lost > 0 and b.stars < 3, "vlammen en de eend laten begaan: %d kwijt, %.0f%%" % [b.lost, b.score() * 100.0])
	b._again()
	_tick(60 * 90)
	check(b.state == "klaar" and b.lost == b.MANY and b.stars == 0, "niets doen: %d stuks houtskool" % b.lost)
	b._again()
	_tick(60)
	for k in 8:
		b.touch(b._on_screen(b.place(b.food[0].slot)))
		_tick(3)
	check(b.food[0].down == 0 and b.good == 0.0, "te vroeg tikken kost niets")
	b.done()
	check(not b.on and not main.fire.on and main.fire.band == main.band and main.hud.menus.page == "vrij", "klaar: terug naar het lijstje")
	# With the phone going round.
	main.turns.begin(main, 2, ["bak"])
	for who in 2:
		main.turns.go()
		_tick(5)
		check(b.on and main.fire._folk.size() == 4, "speler %d staat aan het vat" % [who + 1])
		await _cook(0.95 if who == 0 else 0.62)
		_tick(2)
		check(not b.on and not main.fire.on and main.hud.menus.page == "uitslag", "en daarna gaat de telefoon door")
	check(main.turns.had[0] > main.turns.had[1], "de beste wint: %s" % [main.turns.had])
	main._main_menu()
	main._begin("bak")
	_tick(200)
	main._main_menu()
	_tick(5)
	check(not b.on and not main.fire.on, "naar het menu: alles opgeruimd")
	main.play(false)
	check(main.started and not b.visible, "en daarna vaar je gewoon weer")
	print("KLAAR bakken, fouten: ", bad)
	quit()
