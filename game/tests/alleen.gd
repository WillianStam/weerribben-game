extends "res://tests/beurt.gd"
## The water games on your own: you play, your four friends have their numbers, and at the end the blocks.
## "beeld": pictures (add "staand" for upright).
var look := false
var shots := 0

func _pic() -> void:
	if not look: return
	await process_frame
	await _shot("al%02d" % shots)
	shots += 1

func _ticks(n: int) -> void:
	for i in n:
		main._physics_process(DT)
		main._process(DT)

func _all(mine: Dictionary) -> int:
	var t = main.turns
	for part in t.parts.size():
		await process_frame
		check(t.at == part and t.now == 0 and _words().contains("%d van %d" % [part + 1, t.parts.size()]), "%s: jij bent" % t.PARTS[t.parts[part]][0])
		if part < 3: await _pic()
		_button("Klaar voor de start").pressed.emit()
		_ticks(20)
		var p: String = t.parts[part]
		check(main.started or main.keil.on or main.bom.on or main.slinger.on or main.fierljep.on or main.helling.on or main.bak.on or main.koor.on or main.steek.on or main.mand.on, "het begint")
		for q in ["keil", "bom", "slinger", "helling", "bak", "koor", "steek", "fierljep", "mand"]:
			var g = main.get(q)
			if g.on:
				g.state = ""
				g.leave()
		main.started = false
		t.came(mine[p])
		check(t.had.all(func(h): return h != null), "allemaal een uitslag: %s" % [range(5).map(func(i): return t._show(i))])
		await process_frame
		if part in [0, 2]: await _pic()
		if part < t.parts.size() - 1:
			var all: Array = main.hud.menus.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Verder:") and not b.is_queued_for_deletion())
			all[-1].pressed.emit()
	# The blocks, and past them.
	check(main.cup.visible and main.scene.on, "drie blokken op het water")
	for i in 90: _ticks(1)
	await _pic()
	for i in 60 * 25:
		if not main.scene.on: break
		_ticks(1)
	await process_frame
	return range(5).filter(func(i): return t.sum[i] > t.sum[0]).size() + 1

func _run() -> void:
	look = "beeld" in OS.get_cmdline_user_args()
	if "staand" in OS.get_cmdline_user_args(): root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1, "plank": 1}
	main.outing = "kamp"
	main.players = 1
	main.plan = "zes"
	main._page("vrij")
	_ticks(2)
	check(_words().contains("Jij tegen Sproet"), "op de kaart staat tegen wie")
	await _pic()
	main._begin("kamp")
	var t = main.turns
	check(t.solo and t.who.size() == 5, "jij en vier vrienden")
	var good := {}
	for p in t.WORTH: good[p] = t.WORTH[p][2] + 1
	var place: int = await _all(good)
	check(place == 1 and _words().contains("gewonnen"), "alles goed gedaan: gewonnen")
	check(main.prizes.counts.get("spelen", 0.0) == 1.0, "en een medaille")
	await _pic()
	_button("Revanche").pressed.emit()
	var poor := {}
	for p in t.WORTH: poor[p] = t.WORTH[p][0] - 1
	place = await _all(poor)
	check(place == 5 and _words().contains("laatste") and _words().contains("Jij"), "niets gedaan: laatste, en patat halen")
	# In between: with ordinary numbers you come in somewhere in the middle, one time first and another time fourth.
	var seen := {}
	for k in 60:
		var pts := 0
		var sums := [0, 0, 0, 0, 0]
		for p in t.SEVEN:
			var had := [t.WORTH[p][1]]
			for n in [0, 1, 2, 4]: had.append(t._theirs(p, n))
			for i in 5: sums[i] += had.filter(func(q): return q <= had[i]).size()
		var at := range(5).filter(func(i): return sums[i] > sums[0]).size() + 1
		seen[at] = seen.get(at, 0) + 1
	check(seen.size() >= 3, "gewoon gespeeld wisselt het: %s" % seen)
	main._main_menu()
	check(not t.on and not main.cup.visible, "en dan is het klaar")
	print("KLAAR alleen, fouten: %d" % bad)
	quit()
