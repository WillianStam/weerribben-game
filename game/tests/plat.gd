extends "res://tests/moods.gd"
## Tricks flat on the water behind the boat: the swipe is told from steering, they keep the combo going, and a jump stops them.
const Rider = preload("res://scripts/rider.gd")
const Controls = preload("res://scripts/controls.gd")
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


## The thumb goes from here to there in so many seconds.
func _thumb(from: Vector2, to: Vector2, sec: float, flat := true) -> Array:
	var c := Controls.new()
	c.size = Vector2(1558, 720)
	var got := []
	c.swipe.connect(func(w): got.append(w))
	c.press(0, from)
	for i in 12: c.read(DT)
	var n := maxi(1, roundi(sec / DT))
	for i in n:
		c.move(0, from.lerp(to, (i + 1.0) / n), false, flat)
		c.read(DT)
	return got


func _run() -> void:
	var here := Vector2(1100, 500)
	for w in {"left": Vector2(-260, 10), "right": Vector2(260, 0), "up": Vector2(0, -240), "down": Vector2(20, 200)}.keys():
		var d: Vector2 = {"left": Vector2(-260, 10), "right": Vector2(260, 0), "up": Vector2(0, -240), "down": Vector2(20, 200)}[w]
		check(_thumb(here, here + d, 0.12) == [w], "vegen naar %s" % w)
	check(_thumb(here, here + Vector2(0, 160), 0.8).is_empty() and _thumb(here, here + Vector2(-300, 0), 1.6).is_empty(), "rustig schuiven blijft sturen")
	check(_thumb(here, here + Vector2(-60, 0), 0.05).is_empty(), "een klein tikje ook")
	check(_thumb(here, here + Vector2(260, 0), 0.12, false).is_empty(), "in de boot doet het niets")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.mode = "board"
	for board in Rider.BOARDS:
		main.plank = board
		main._set_player()
		main.play(true)
		for i in 300: main._physics_process(DT)
		var b = main.boat
		var said := []
		b.event.connect(func(n, p): said.append([n, p]))
		var all: Dictionary = Rider.flat(Rider.BOARDS[board])
		for w in all:
			var turned := 0.0
			if not b.do_trick(w):
				for i in 200:
					main._physics_process(DT)
					if not b.airborne and b.do_trick(w): break
			while b.skim != "":
				turned = maxf(turned, absf(b.skim_yaw()))
				main._physics_process(DT)
				main._process(DT)
			if w != "up" and turned < 3.0: check(false, "%s draait maar %.1f" % [w, turned])
		var names := said.map(func(q): return q[0])
		check(all.values().filter(func(q): return q[0] in names).size() >= 3, "%s: %s" % [board, ", ".join(names)])
	main.plank = "plank"
	main._set_player()
	main.play(true)
	for i in 300: main._physics_process(DT)
	var r = main.boat
	for i in 200:
		main._physics_process(DT)
		if not r.airborne and r.skim == "" and r.do_trick("left"): break
	check(r.skim == "left" and not r.do_trick("right"), "een tegelijk")
	r.jump()
	r.vy = 6.0
	for i in 20:
		main._physics_process(DT)
		if r.airborne: break
	main._physics_process(DT)
	check(r.skim == "", "springen breekt hem af")
	var worth := []
	r.event.connect(func(n, p): if n == "Platte draai links": worth.append(p))
	for i in 60 * 14:
		if not r.airborne: r.do_trick("left")
		main._physics_process(DT)
	check(worth.size() > 3 and worth[-1] <= 30, "steeds hetzelfde levert steeds minder op: %s" % [worth])
	main._bank()
	main._on_event("Lekker sprongetje", 50)
	main._on_event("Backflip", 300)
	main.combo_left = 0.3
	main._on_event("Achterstevoren", 120)
	check(main.combo == 2 and main.combo_left > 2.0 and main.pending == 470, "je combo blijft lopen, maar groeit er niet van")
	main._on_event("Achterstevoren", 120)
	main.combo_left = 0.3
	main._on_event("Achterstevoren", 120)
	check(main.combo_left < 0.4, "na twee is het op")
	check(main.beside.done == 0, "telt niet als nagedane truc")
	print("KLAAR plat, fouten: ", bad)
	quit()
