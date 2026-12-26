extends "res://tests/moods.gd"
## The tilting: a steady hand throws all five off, a shaky one some of them, and whoever does nothing swims. With beeld: pictures.
var bad := 0
var seen := {}


func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)


func _tick(n := 1) -> void:
	for i in n:
		main._physics_process(DT)
		main._process(DT)


## hand: how quickly the finger follows (0: not at all). feet: how many ticks late you push back (-1: never).
func _play(hand: float, feet: int, shots := false) -> void:
	var s = main.steek
	var late := []
	for frame in 60 * 240:
		if s.state in ["klaar", ""]: break
		match s.state:
			"praat": if s.t > 1.6: s.press(1)
			"aan":
				if hand > 0.0 and s.t > 0.35:
					# Every so often a tug, like a thumb does.
					if frame % 5 == 0: s.drag(Vector2(-s.aim.x, s.aim.y) * 150.0 * hand)
			"wankel":
				if feet >= 0:
					late.append(s.tilt + 0.25 * s._lean)
					if late.size() > feet:
						var was: float = late.pop_front()
						s._side = 0 if absf(was) < 0.04 else -1 if was > 0.0 else 1
			_: late.clear()
		_tick()
		var now: String = "%s_%s" % [s.state, s.fell] if s.state == "plons" else s.state
		var when: float = {"praat": 0.8, "aan": 2.7, "klap": 0.15, "wankel": 0.7, "plons": 0.45}.get(s.state, 0.0)
		if shots and s.t > when and not seen.has(now):
			seen[now] = 1
			await _shot("steek_%d%s" % [seen.size(), now])


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	Map.go("belt")
	if args.has("staand"): root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	seed(7)
	var s = main.steek
	main.outing = "steek"
	main._main_menu()
	main._page("vrij")
	main._begin("steek")
	check(s.on and s.state == "praat" and not main.started, "je staat op de plank, tegenover %s" % s.foe()[1])
	if args.has("beeld"):
		await _play(0.22, 8, true)
		main.steek.leave()
		main._begin("steek")
		await _play(0.0, -1, true)
		_tick(30)
		await _shot("steek_9eind")
		quit()
		return
	await _play(0.22, 8)
	check(s.won == 5 and s.stars() == 3, "vaste hand: %d van de 5, %d broeken over, %d punten" % [s.won, s.lives, s.points])
	check(s.record() == s.points and main.prizes.counts.get("steken", 0.0) >= 5.0, "en dat blijft staan")
	var most: int = s.points
	var some := []
	for k in 3:
		s.leave()
		main._begin("steek")
		await _play(0.07, 13)
		some.append(s.won)
	check(some.max() >= 1 and some.min() < 5, "gewone hand: %s van de 5" % [some])
	s.leave()
	main._begin("steek")
	await _play(0.0, -1)
	check(s.won == 0 and s.lives == 0 and s.stars() == 0, "niets doen: drie natte broeken, %d punten" % s.points)
	check(s.record() == most, "je beste blijft je beste")
	s.leave()
	check(not s.on and main.started and main.boat_node.visible, "klaar: weer varen")
	main.turns.begin(main, 2, ["steek"])
	for who in 2:
		main.turns.go()
		_tick(3)
		check(s.on, "speler %d staat op de plank" % [who + 1])
		await _play(0.22 if who == 0 else 0.0, 8 if who == 0 else -1)
		s.leave()
	check(main.turns.had[0] > main.turns.had[1] and s.record() == most, "de telefoon rond: %s" % [main.turns.had])
	main._main_menu()
	main._begin("steek")
	_tick(200)
	main._main_menu()
	_tick(5)
	check(not s.on, "naar het menu: alles opgeruimd")
	# The button beside the raft.
	main.play(false)
	main.countdown = 0.0
	main.boat.place(preload("res://scripts/feest.gd").MID + Vector2(0, 9.5), Vector2(1, 0), 0.0)
	for i in 90:
		main.boat.speed = 0.0
		_tick()
	check(s._ask.visible and not s._ask.get_rect().intersects(main.bom._ask.get_rect()), "de knop ligt naast het vlot")
	print("KLAAR steken, fouten: ", bad)
	quit()
