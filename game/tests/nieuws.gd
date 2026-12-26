extends SceneTree
## What is new, and where free sailing starts.
const Map = preload("res://scripts/map.gd")
const Nieuws = preload("res://scripts/nieuws.gd")
const Book = preload("res://scripts/boek.gd")
var bad := 0
var main: Node


func _init() -> void: _run.call_deferred()


func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)


func _words(n: Node) -> String:
	var out := ""
	for c in n.find_children("*", "", true, false):
		if (c is Label or c is Button) and c.is_visible_in_tree(): out += c.text + "|"
	return out


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var m = main.hud.menus
	check(not Nieuws.fresh(), "wie voor het eerst speelt krijgt geen nieuws")
	Book.open().set_value("last", "nieuws", 0)
	check(Nieuws.fresh(), "wie al speelde wel")
	main._page("home")
	await process_frame
	var before: int = m._box.get_child_count()
	if OS.get_cmdline_user_args().has("plaat"):
		for i in 12: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../blender/preview/page_nieuwthuis%s.png" % ("_t" if root.size.y > root.size.x else ""))
	main._page("nieuw")
	await process_frame
	check(m.page == "nieuw" and "Sjaak is verliefd" in _words(m) and "Aanhaken" in _words(m), "de pagina staat er")
	check(not Nieuws.fresh(), "gezien is gezien")
	var cut: Array = m._box.find_children("*", "Label", true, false).filter(func(l): return l.get_parent() is Control and l.position == Vector2(102, 54) and l.position.y + l.get_minimum_size().y > l.get_parent().size.y)
	check(cut.is_empty(), "elke tekst past op zijn kaart (%s)" % [cut.map(func(l): return l.text.left(20))])
	main._page("home")
	await process_frame
	check(m._box.get_child_count() < before, "en het kaartje is weg van het beginscherm")
	main._news("verhaal")
	for i in 4: await process_frame
	check(m.page == "verhaal" and m.panel.scroll_vertical > 3000, "het nieuws brengt je bij deel 16: %d" % m.panel.scroll_vertical)
	main._news("sjaak")
	await process_frame
	check("Bijna" in _words(m) and main.story.now < 0, "Sjaak wacht tot je kunt varen")
	main.story.done = {0: 1, 1: 1, 2: 1, 3: 1}
	var i: int = main.Story.JOBS.find_custom(func(j): return j.name == "Eén klomp")
	check(main.story.open(i) and not main.story.open(i + 1) and main.story.next_old() == 4, "daarna mag het, en het verhaal zelf gaat gewoon verder")
	main.outing = "vrij"
	main._page("vrij")
	m.choose_place.emit("giethoorn")
	await process_frame
	check(main.waters == "giethoorn" and main.begin_at == "giethoorn" and m.page == "vrij", "vertrekken uit Giethoorn")
	main._begin("vrij")
	check(Map.errand.size() == 2 and Map.errand[0] == "play" and Map.luggage.waters == "giethoorn", "de reis begint")
	Map.errand = []
	main._news("thuis")
	await process_frame
	check(m.page == "verhaal", "zonder vlot brengt het nieuws je naar het verhaal")
	for k in 7: main.story.done[main.Story.FIRST + k] = 1
	main._news("thuis")
	await process_frame
	check(main.started and main.mode == "boat" and main.boat.pos.distance_to(main.vlot.MID) < 12.0, "en met een vlot lig je ernaast (%.0f m)" % main.boat.pos.distance_to(main.vlot.MID))
	main._news("brug")
	main.countdown = 0.0
	for k in 80:
		main._physics_process(1.0 / 60.0)
		main._process(1.0 / 60.0)
	check(main.started and main.bom._ask.visible and main.bom._ask.text == "Van de brug!", "je ligt meteen bij een brug om vanaf te springen")
	for w in ["varen", "ogen"]: main.lesson.known[w] = true
	main._news("hitte")
	check(main.day.on and main.day.sort == "hitte" and main.day.asked == "", "de hittedag begint")
	main._main_menu()
	main._news("stil")
	check(main.day.on and main.day.sort == "stil", "de windstille dag begint")
	check(Nieuws.LIST.all(func(n): return n[2].length() <= 115 and n[3].length() <= 9), "elk bericht past staand op zijn kaart")
	print("KLAAR nieuws, fouten: %d" % bad)
	quit()
