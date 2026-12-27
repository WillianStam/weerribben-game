extends "res://tests/moods.gd"
## Backing the trailer into the water: somebody who knows how gets all three in, somebody who only holds one thumb folds it,
## and whoever forgets the handbrake loses the car. With beeld: pictures. With staand: those upright.
var bad := 0
var look := "beeld" in OS.get_cmdline_user_args()
var h


func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)


func _pic(name_: String) -> void:
	if not look: return
	for i in 3: await process_frame
	await _shot("hel_" + name_)


## Thumbs like a neighbour with thirty years of trailers. slow: how late he sees it.
var _pull := 0.0
func _hands() -> void:
	var c: Dictionary = h.car
	var a: Vector2 = h.axle(c, h.bar)
	var off: float = wrapf(c.g - c.h, -PI, PI)
	if _pull > 0.0:
		_pull -= DT
		h.hands = [true, true]
		return
	if h._stuck != "" or absf(off) > 0.95 or a.y > -5.0 and (absf(a.x) > 1.1 or absf(c.g) > 0.45):
		_pull = 2.2
		return
	var want := clampf(-a.x * 0.22, -0.9, 0.9)
	var bend := clampf(h.bar * 0.55 * wrapf(want - c.g, -PI, PI) / h.BACK, -0.62, 0.62)
	var dg: float = h.BACK * sin(off) / h.bar
	var dh := dg - 1.5 * (bend - off)
	var d := clampf(atan(dh * h.BASE / h.BACK), -h.LOCK, h.LOCK)
	h.hands = [d < c.d - 0.06 and d < 0.0 or d < -0.5, d > c.d + 0.06 and d > 0.0 or d > 0.5]


func _tick(n := 1) -> void:
	for i in n:
		main._physics_process(DT)
		main._process(DT)


func _run() -> void:
	Map.go("belt")
	if "staand" in OS.get_cmdline_user_args(): root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"varen": true, "ogen": true, "plank": true}
	main.waters = "belt"
	main.play(false)
	main.world.mood("dag")
	main.countdown = 0.0
	main.life._calm = 999.0
	h = main.helling
	const Parkeer := preload("res://scripts/parkeer.gd")
	check(Parkeer.SPOTS.belt.all(func(s): return Map.water_distance(s[0]) > 2.5 and Map.road_distance(s[0]) < 0.0), "de geparkeerde auto's staan op het asfalt, niet in het water")
	var there: Array = h.berth()
	check(Map.water_distance(there[0]) < -2.0, "je boot ligt ernaast in het water")
	main.boat.place(there[0], there[1], 0.0)
	main.boat.anchored = true
	main.gear = 0
	main.world.arrive(main.boat.pos)
	_tick(60)
	await _pic("vooraf")
	check(h._ask.visible, "de knop komt als je bij de helling ligt")
	h._ask.pressed.emit()
	check(h.on and not main.started and h.state == "rij", "je zit achter het stuur")
	for k in 3:
		_tick(3)
		await _pic("%d_a" % k)
		var n := 0
		while h.state == "rij" and n < 60 * 120:
			_hands()
			_tick()
			n += 1
			if n == 420: await _pic("%d_b" % k)
		check(h.state == "los", "%s: erin na %.0f s, %d keer vooruit, %d keer vast" % [h.JOBS[k][1], h.clock, h.pulls, h.jams])
		h.hands = [false, false]
		_tick(30)
		await _pic("%d_c" % k)
		h.press(0)
		check(h.state == "uit" and not h.drowned, "%d punten, %.0f graden scheef" % [h.points, rad_to_deg(h.car.g)])
		_tick(100)
		await _pic("%d_d" % k)
		h.press(0)
	check(h.state == "klaar" and h.total > 150 and main.prizes.counts.trailer == h.total, "alle drie: %d punten" % h.total)
	_tick(20)
	await _pic("eind")
	h._end.get_child(0).pressed.emit()
	check(h.state == "rij" and h.turn == 1 and h.total == 0, "nog eens")
	# One thumb and never look back.
	h.hands = [false, true]
	_tick(60 * 9)
	check(h.jams == 1 and h._stuck == "Geschaard!", "alleen maar rechts: geschaard (%s)" % h._stuck)
	await _pic("schaar")
	h.hands = [true, true]
	_tick(60 * 3)
	check(absf(h.fold(h.car)) < 0.8 and h.pulls == 1, "beide duimen trekken hem weer recht: %.2f" % h.fold(h.car))
	# Asleep at the handbrake.
	h.hands = [false, false]
	h.car = {"u": 0.0, "s": -3.5, "h": 0.0, "g": 0.0, "d": 0.0}
	var n := 0
	while h.state != "uit" and n < 1800:
		_tick()
		n += 1
	check(h.drowned and main.prizes.counts.get("trailer_nat", 0.0) == 1.0, "geen handrem: de auto ligt er ook in")
	_tick(60)
	await _pic("nat")
	# Fingers on the glass.
	h._next() if h.turn < 3 else null
	var size_: Vector2 = h._tap.size
	for q in [[0, 0.2, true], [1, 0.8, true]]:
		var e := InputEventScreenTouch.new()
		e.index = q[0]
		e.position = Vector2(size_.x * q[1], size_.y * 0.8)
		e.pressed = q[2]
		h._touch(e)
	check(h.hands == [true, true], "twee vingers: vooruit")
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = Vector2(size_.x * 0.7, 10)
	e.pressed = false
	h._touch(e)
	check(h.hands == [false, true], "een los, ook als hij verschoven is")
	h.leave()
	_tick(5)
	check(main.started and not h.on and main.boat_node.visible, "en weer varen")
	h._near = 1.0
	h.begin()
	main._main_menu()
	_tick(3)
	check(not h.on and h._folk.is_empty(), "naar het menu: alles opgeruimd")
	# Passing the phone round: the total counts, and your own record stays yours.
	var had: float = main.prizes.counts.trailer
	main.play_turns(2, ["helling"])
	main.turns.go()
	check(h.on, "om de beurt: speler een op de helling")
	h.total = 123
	h.state = "klaar"
	h.leave()
	check(main.turns.had[0] == 123 and main.turns.now == 1 and main.prizes.counts.trailer == had and not main.started, "en dan de volgende")
	print("KLAAR helling, fouten: ", bad)
	quit()
