extends "res://tests/moods.gd"
## Your friends by their own names, everywhere, and nothing else changes.

const Namen = preload("res://scripts/namen.gd")
const Look = preload("res://scripts/look.gd")
var bad := 0


func check(ok: bool, what: String) -> void:
	print("OK    " if ok else "FOUT  ", what)
	if not ok: bad += 1


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	for w in Namen.WHO: Namen.give(w, "")
	check(Namen._on == null and main.tr("Slof heeft honger") == "Slof heeft honger", "zonder eigen namen is er geen vertaler")
	main._page("opties")
	var there: Array = main.hud.menus.find_children("*", "Button", true, false).map(func(b): return b.text)
	check("Vrienden" in there, "de knop staat bij de opties")
	main._page("vrienden")
	check(main.hud.menus.page == "vrienden", "vijf vrienden op een pagina")
	if DisplayServer.get_name() != "headless": await _shot("namen0")
	main._renamed("Slof", "  jan-willem de derde")
	main._renamed("Lange", "Bo!!<b>")
	check(Namen.of("Slof") == "Jan-willem" and Namen.of("Lange") == "Bob", "opgeschoond: %s, %s" % [Namen.of("Slof"), Namen.of("Lange")])
	check(main.tr("Slof: \"Waar is Lange?\" Sproet lacht.") == "Jan-willem: \"Waar is Bob?\" Sproet lacht.", "geruild: %s" % main.tr("Slof: \"Waar is Lange?\" Sproet lacht."))
	check(main.tr("Lange mensen vallen langer.") == "Lange mensen vallen langer.", "een gewoon woord blijft staan")
	check(main.tr("Een sloffend geluid") == "Een sloffend geluid" and main.tr("") == "", "een stuk van een woord ook")
	Namen.give("Bob", "x")
	Namen.give("Bolle", "Slof")
	check(main.tr("Bolle en Slof") == "Slof en Jan-willem", "namen door elkaar gaat goed")
	Namen.give("Bolle", "")
	# On a label as well: what it says changes, what it knows does not.
	var l := Look.label("Slof", 30)
	main.hud.add_child(l)
	var wide := l.get_minimum_size().x
	var before: float = Look.body().get_string_size("Slof", HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	check(wide > before * 1.5 and l.text == "Slof", "en op een bordje: %.0f breed in plaats van %.0f" % [wide, before])
	l.queue_free()
	# Through the whole story.
	var swapped := 0
	for p in main.Story.JOBS:
		for part in ["name", "goal"]:
			if main.tr(p.get(part, "")) != p.get(part, ""): swapped += 1
	check(swapped > 3, "in het verhaal %d keer" % swapped)
	if DisplayServer.get_name() != "headless": await _shot("namen1")
	for w in Namen.WHO: Namen.give(w, "Wwwwwwwwww")
	main._page("vrienden")
	for i in 3: await process_frame
	var glass: Rect2 = root.get_visible_rect()
	check(main.hud.menus.find_children("*", "Button", true, false).all(func(b): return glass.grow(1.0).encloses(b.get_global_rect())), "met de breedste namen past het nog")
	for w in Namen.WHO: Namen.give(w, w)
	check(Namen._on == null and Namen.of("Slof") == "Slof", "leeg of de oude naam: alles weer gewoon")
	# Lemonade in the crate: in what is said, in the bottle, and on the radio.
	var radio = main.radio
	radio.total = 999999
	main._option("limonade", 1.0)
	check(main.tr("Mijn bier!") == "Mijn limonade!" and main.tr("Wie at het bier op?") == "Wie at de limonade op?" and main.tr("Verschrikkelijk. Biertje?") == "Verschrikkelijk. Limonaadje?", "limonade in de krat")
	check(main.tr("Bier") == "Bier" and main.tr("Bitterballen") == "Bitterballen", "de keuze zelf blijft leesbaar")
	var left := {}
	for f in DirAccess.get_files_at("res://scripts"):
		if not f.ends_with(".gd"): continue
		for hit in RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"").search_all(FileAccess.get_file_as_string("res://scripts/" + f)):
			var word := main.tr(hit.get_string(1))
			if RegEx.create_from_string("(?i)\\b(bier|biertje|pils|wijn)\\b").search(word) and not f in ["namen.gd"]: left[word] = f
	check(left.size() <= 4, "wat er nog van bier over is: %s" % [left])
	check(Namen.glass().albedo_color.r > 0.5 and not Namen.dry("Mijn bier!") and Namen.dry("WOEHOE!"), "oranje flesjes, en niemand roept om bier")
	var heard := []
	radio.tune(-1)
	for i in radio.stations.size() + 1:
		radio.next()
		if radio.now < 0: break
		heard.append(radio.now)
	check(heard.size() >= 3 and heard.size() < radio.stations.size() and heard.all(func(k): return radio.fits(k)), "%d van de %d zenders" % [heard.size(), radio.stations.size()])
	main._page("opties")
	if DisplayServer.get_name() != "headless":
		for i in 20: await process_frame
		await _shot("namen2")
	Namen.give("Slof", "Bob")
	check(main.tr("Slof: \"Mijn bier!\"") == "Bob: \"Mijn limonade!\"", "samen met eigen namen")
	Namen.give("Slof", "")
	main._option("limonade", 0.0)
	check(Namen._on == null and main.tr("Mijn bier!") == "Mijn bier!" and Namen.glass().albedo_color.g > 0.3, "en weer terug")
	print("KLAAR namen, fouten: ", bad)
	quit()
