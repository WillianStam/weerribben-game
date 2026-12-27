extends "res://tests/moods.gd"
## The walls of courses and chases: every card has its picture and its words, the length of a course is right,
## the best time of all your boats is on it, and tapping one brings you to it.

var wrong := 0


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FOUT  ", what)
	if not ok: wrong += 1


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.sound.on = false
	var L: Dictionary = main.Pursuit.LEVELS
	check(L.keys() == main.Pursuit.CARDS.keys(), "elke achtervolging heeft een kaart")
	check(main.TRACKS.keys() == main.RACE_CARDS.keys(), "elke baan heeft een kaart")
	check(L.keys().all(func(k): return ResourceLoader.exists("res://ui/jacht_%s.jpg" % k)), "met een plaatje")
	check(main.TRACKS.keys().all(func(k): return ResourceLoader.exists("res://ui/baan_%s.jpg" % k)), "de banen ook")
	for k in ["rond", "dorp", "wijde", "riet"]:
		var t: Dictionary = main.TRACKS[k]
		var far: float = Map.route.size() * 4.0 if k == "rond" else (posmod(t.to - t.from - 1, Map.gates.size()) + 1) * Map.GATE_STEP * 4.0
		check(absf(far - t.far) < 1.0, "%s is %d meter" % [k, far])
	var cfg = main.Book.open()
	for q in [["boat_dorp", 100.0], ["console_dorp", 40.0], ["boat", 170.0]]: cfg.set_value("race", main.TRACK + "boat_" + q[0], q[1])
	var top: Array = main._top_time("dorp")
	check(top[0] == 40.0 and top[1] == "console" and top[2] >= 1, "de snelste boot telt: %s" % [top])
	check(main._top_time("rond")[0] == 170.0 and main._top_time("riet")[2] == 0, "het rondje, en wat je nog niet voer")
	main._main_menu()
	var m = main.hud.menus
	main._page("races")
	check(m.page == "races" and m.panel.get_child_count() == main.TRACKS.size() + 1, "elf banen en de cup op de wand")
	check(ResourceLoader.exists("res://ui/baan_cup.jpg"), "de cup heeft een plaatje")
	m.choose_level.emit("cup")
	check(m.page == "cup", "een tik, en je staat bij de cup")
	main._page("races")
	m.choose_level.emit("wijde")
	check(m.page == "race" and main.lap == "wijde", "een tik, en je staat bij de baan")
	main._page("jachten")
	var cards: Array = m.panel.get_children()
	check(cards.size() == L.size() and cards.filter(func(b): return b.disabled).size() == 3, "drie achtervolgingen nog op slot")
	m.choose_level.emit("giethoorn")
	check(m.page == "jacht" and main.pursuit.level == "giethoorn", "een tik, en je staat bij de achtervolging")
	print("KLAAR wand, fouten: %d" % wrong)
	quit()
