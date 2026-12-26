extends "res://tests/moods.gd"
## Three friends on one phone: everybody a run, the phone goes round, one wins. "beeld": pictures.
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _button(text: String) -> Button:
	var all: Array = main.hud.menus.find_children("*", "Button", true, false).filter(func(b): return b.text == text and not b.is_queued_for_deletion())
	return all[-1] if not all.is_empty() else null


func _words() -> String:
	return " | ".join(main.hud.menus.find_children("*", "Label", true, false).filter(func(l): return not l.is_queued_for_deletion()).map(func(l): return l.text))


func _run() -> void:
	var look := "beeld" in OS.get_cmdline_user_args()
	if "staand" in OS.get_cmdline_user_args(): root.size = Vector2i(390, 844)
	if "dorp" in OS.get_cmdline_user_args(): preload("res://scripts/map.gd").go("kalenberg")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	if "dorp" in OS.get_cmdline_user_args(): main.tow_where = "kalenberg"
	main._page("plank")
	var record: float = main.best
	main.players = 3
	main._page("plank")
	main._begin("run")
	var t = main.turns
	check(t.on and t.who.size() == 3 and not main.started, "eerst de telefoon doorgeven")
	var seen := []
	for i in 3:
		await process_frame
		if look: await _shot("beurt%d" % (i * 2))
		check(_words().contains(t.name_(i) + " is aan de beurt"), "%s is aan de beurt" % t.name_(i))
		_button("Klaar voor de start").pressed.emit()
		check(main.game == "run" and main.beside.friend not in t.who if "friend" in main.beside else main.game == "run", "daar gaat hij")
		seen.append(main.crew.who.mesh)
		var ticks := 0
		main.score = 0
		while main.turns.now == i and ticks < 90 * 60:
			main.boat.steer = signf(sin(ticks * DT * (1.2 + i * 0.3)))
			main._physics_process(DT)
			if ticks % 4 == 0: main._process(DT * 4)
			ticks += 1
			if look and ticks == 900: await _shot("beurt%d" % (i * 2 + 1))
			if ticks == 1500: main._on_event("Proef", 1000 * [2, 9, 5][i])
		check(ticks < 90 * 60 and ticks > 60 * 60, "na %d s klaar met %d punten" % [ticks / 60, t.had[i]])
	await process_frame
	if look: await _shot("beurt6")
	var best: Array = t.order()
	print("      ", _words())
	check(t.had[best[0]] >= t.had[best[1]] and t.had[best[1]] >= t.had[best[2]] and _words().contains(t.name_(best[0]) + " wint!"), "%s wint" % t.name_(best[0]))
	check(seen[0] != seen[1] and seen[1] != seen[2], "iedereen ziet er anders uit")
	check(main.best == record, "je eigen record blijft staan")
	_button("Revanche").pressed.emit()
	check(t.on and t.now == 0 and t.had == [null, null, null], "revanche")
	main._main_menu()
	check(not t.on and main.run_time() == main.RUN_TIME, "in het menu is het voorbij")
	print("KLAAR beurt, fouten: ", bad)
	quit()
