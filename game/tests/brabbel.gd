extends SceneTree
## In a conversation everybody mumbles along with the words, at a pitch of their own, and stops when the words are there.
var bad := 0
func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)

func _init() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var m = main.hud.menus
	var heard := []
	m.mumble.connect(func(who, letter, lift): heard.append([who, letter, lift]))
	for who in main.Story.NAMES:
		if who != "berta" and not main.sound.PITCH.has(who): check(false, "geen stem voor " + who)
	m.talk([["geert", "Dat, neef, is een begin."], ["lange", "Zeg. Zit er op die motor geen knopje?"]], func(): pass)
	for i in 90: m._process(1.0 / 60.0)
	var n := heard.size()
	check(n >= 3 and n <= 6 and heard.all(func(h): return h[0] == "geert"), "Geert zegt %d lettergrepen" % n)
	for i in 60: m._process(1.0 / 60.0)
	check(heard.size() == n, "en is dan stil")
	m._next_line()
	for i in 90: m._process(1.0 / 60.0)
	check(heard[-1][0] == "lange" and heard[-1][2] > 1.0, "Lange vraagt iets: het gaat omhoog")
	n = heard.size()
	m._end_talk()
	m.film(["", "Eind juni."], -1, [], func(): pass, func(): pass)
	for i in 60: m._process(1.0 / 60.0)
	check(heard.size() == n, "de verteller brabbelt niet")
	m.film(["sproet", "HET VLOT HEEFT EEN MOTOR!"], -1, [], func(): pass, func(): pass)
	for i in 60: m._process(1.0 / 60.0)
	check(heard.size() > n and heard[-1][0] == "sproet", "in een film wel: %d" % (heard.size() - n))
	print("KLAAR brabbel, fouten: %d" % bad)
	quit()
