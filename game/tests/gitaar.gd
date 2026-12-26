extends "res://tests/moods.gd"
## The guitar at the fire: the songs fit, whoever plays in time gets everybody to sing, and whoever does not gets the gulls.
## With beeld: pictures. With staand: those upright.
const Gitaar = preload("res://scripts/gitaar.gd")
var bad := 0


func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)


func _tick(n := 1) -> void:
	for i in n:
		main._physics_process(DT)
		main._process(DT)


## Plays the song: off is how many seconds beside the note, miss every so many notes one not at all.
func _play(off: float, miss := 0, shots := false) -> void:
	var b = main.band
	var k := 0
	var seen := {}
	for frame in 60 * 200:
		if b.state != "speel": break
		for n in b.notes:
			if n.t > b.clock + 0.3: break
			if n.done or not n.yours or seen.has(n.t) or b.clock < n.t + (off if k % 2 == 0 or off < 0.05 else -off * 0.8): continue
			seen[n.t] = true
			k += 1
			if miss > 0 and k % miss == 0: continue
			if n.side != 1: b.press(0)
			if n.side != 0: b.press(1)
		_tick()
		if shots and frame in [70, 400, 900, 1500]:
			for i in 3: await process_frame
			await _shot("gitaar%d" % frame)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	Map.go("belt")
	if args.has("staand"): root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = args.has("geluid")
	var b = main.band
	for i in Gitaar.SONGS.size():
		var s: Dictionary = Gitaar.SONGS[i]
		b.read(i)
		var fits := true
		for l in s.lines:
			var beats := 0.0
			var chords := 0.0
			for q in l[0].split(" "): beats += float(q.split(":")[1])
			for q in l[2].split(" "): chords += float(q.split(":")[1])
			var words: int = l[1].replace("-", " -").split(" ", false).size()
			if absf(beats - chords) > 0.01 or words != l[0].split(" ").size():
				fits = false
				print("      ", l[1], ": ", words, " lettergrepen, ", beats, " tellen, akkoorden ", chords)
		var mine: Array = b.notes.filter(func(n): return n.yours)
		var close := INF
		for k in range(1, mine.size()): close = minf(close, mine[k].t - mine[k - 1].t)
		var left: int = mine.filter(func(n): return n.side == 0).size()
		check(fits and close >= Gitaar.GAP - 0.01 and b.end > 15.0 and b.end < 75.0 and left > mine.size() * 0.2 and left < mine.size() * 0.8, "%s: %d noten, %d zelf, %.0f s, kleinste gat %.2f s, links %d" % [s.name, b.notes.size(), mine.size(), b.end, close, left])
	main.outing = "gitaar"
	main._main_menu()
	main._page("vrij")
	check(main.hud.menus.page == "vrij", "het staat bij Vrij varen")
	main.hud.menus.choose_mood.emit("vlot")
	check(b.song == 2, "je kiest een liedje")
	main.hud.menus.choose_mood.emit("tank")
	main._begin("gitaar")
	check(b.on and main.fire.on and main.fire._folk.size() == 5, "je zit met zijn vijven bij het vuur")
	await _play(0.02, 0, args.has("beeld"))
	check(b.state == "klaar" and b.stars == 3 and b.longest == b.need and b.warm >= 17.0, "op de maat: 3 sterren, %d%%, %d achter elkaar" % [roundi(b.score() * 100.0), b.longest])
	check(b._joined.size() == 3, "en iedereen zingt mee")
	check(Gitaar.record("tank") == 3 and Gitaar.next_song() == 1, "dat blijft staan, en het volgende liedje ligt klaar")
	if args.has("beeld"):
		_tick(30)
		for i in 3: await process_frame
		await _shot("gitaar_eind")
	b.begin(1, 0, b._after)
	await _play(0.13)
	check(b.stars in [1, 2], "dan weer laat, dan weer vroeg: %d sterren, %d%%" % [b.stars, roundi(b.score() * 100.0)])
	b.begin(2, 0, b._after)
	b.lag = 0.0
	for frame in 60 * 60:
		if b.state != "speel": break
		for n in b.notes:
			if n.done or not n.yours or n.has("tik") or b.clock < n.t + 0.12: continue
			n.tik = true
			if n.side != 1: b.press(0)
			if n.side != 0: b.press(1)
		_tick()
	check(b.stars == 3 and b.lag > 0.06, "een telefoon die 0,12 s achterloopt: daar went het spel aan (%.2f), %d%%" % [b.lag, roundi(b.score() * 100.0)])
	b.lag = 0.0
	b.begin(4, 0, b._after)
	await _play(0.0, 5)
	check(b.stars in [1, 2], "een op de vijf gemist: %d sterren, %d%%" % [b.stars, roundi(b.score() * 100.0)])
	b.begin(0, 0, b._after)
	for frame in 60 * 60:
		if b.state != "speel": break
		# Drumming on the glass.
		if frame % 9 == 0: b.press(frame / 9 % 2)
		_tick()
	check(b.stars == 0, "trommelen helpt niet: %d%%" % roundi(b.score() * 100.0))
	b.begin(3, 0, b._after)
	_tick(60 * 60)
	check(b.state == "klaar" and b.stars == 0 and b.warm < 1.0, "niets doen: het liedje gaat voorbij en niemand zingt")
	b.done()
	check(not b.on and not main.fire.on and main.hud.menus.page == "vrij", "klaar: terug naar het lijstje")
	# At the end of a whole day.
	main._begin("dag")
	main.lesson.stop()
	if not main.day.on: main.play_day()
	main.countdown = 0.0
	main.day.group = [0, 1, 2]
	main.day.swimmer = 3
	main.day._evening()
	_tick(30)
	check(main.fire.on and b._ask.visible, "na een hele dag ligt de gitaar naast het vuur")
	b._ask.pressed.emit()
	_tick(10)
	check(b.on and not b._ask.visible, "en je pakt hem")
	_tick(60 * 30)
	check(main.fire.on and b.on, "het vuur blijft branden zolang je speelt")
	b.done()
	check(main.hud.menus.page == "dagboek" and not b.on, "daarna komen de foto's van de dag: %s" % main.hud.menus.page)
	main._main_menu()
	main.play(false)
	check(main.started and not main.fire.on, "en daarna vaar je gewoon weer")
	# On your own raft, with the four of you and whoever drops by.
	for k in 20: main.story.done[main.story.FIRST + k] = 3
	main.vlot.show_up(main.story.summer())
	main.boat.place(main.vlot.MID + main.vlot.MOOR, Vector2(1, 0), 0.0)
	main.vlot.sit()
	var there: int = main.vlot._folk.size()
	main.vlot.music()
	_tick(20)
	check(b.on and b.seat == -1 and main.vlot._folk.size() == there + 1 and main.vlot.sitting, "ook op het vlot: jij met de gitaar, %d man erbij" % there)
	await _play(0.02)
	check(b.stars == 3, "daar gaat het net zo goed")
	b.done()
	_tick(5)
	check(main.vlot.sitting and main.hud.menus.page == "film" and main.vlot._folk.size() == there, "en daarna zit je er gewoon nog")
	main.vlot.music()
	_tick(20)
	main._main_menu()
	_tick(5)
	check(not b.on and not main.vlot.sitting and main.vlot._you == null, "naar het menu: gitaar weg (%s %s %s)" % [b.on, main.vlot.sitting, main.vlot._you])
	print("KLAAR gitaar, fouten: ", bad)
	quit()
