extends SceneTree
## The name on the stern: on every boat, in the shed, kept, and now and then somebody reads it aloud.
## Run: godot --headless --path game -s tests/naam.gd
const Naam = preload("res://scripts/naam.gd")
const Book = preload("res://scripts/boek.gd")
const Boat = preload("res://scripts/boat.gd")
var bad := 0
var main: Node


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _stern() -> Array: return main.body.find_children("naam*", "Label3D", true, false).map(func(l): return l.text)


func _run() -> void:
	check(Naam.NAMES.all(func(n): return n.split(" ").size() == 2 and Array(n.split(" ")).all(func(w): return w.length() <= 8)), "twee korte woorden per naam")
	check(Boat.TYPES.keys().all(func(k): return Naam.SPOTS.has(k)), "op elke boot is er plaats voor")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	check(main.life.shout.boat_name == main.boat_name, "op de kant kennen ze je boot")
	main._main_menu()
	main._news("naam")
	await process_frame
	check(main.tab == "bouw" and main.slot == "naam" and main.workshop.stern, "het nieuwtje brengt je naar de achterkant van je boot")
	main._choose_item("Dikke Dirk")
	await process_frame
	check(_stern() == ["DIKKE", "DIRK"], "gekozen: %s" % [_stern()])
	check(Book.open().get_value("last", "naam", "") == "Dikke Dirk", "en bewaard")
	for l in main.body.find_children("naam*", "Label3D", true, false):
		var half: float = l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * l.pixel_size * 0.5
		check(absf(l.position.x) - half > 0.08, "vrij van de motor: %.2f" % (absf(l.position.x) - half))
	main._choose_item("")
	await process_frame
	check(_stern().is_empty(), "liever geen naam mag ook")
	for t in [["  de  Rooie   Rosie ", "de Rooie Rosie", ["DE ROOIE", "ROSIE"]], ["Hendrika", "Hendrika", ["HENDRIKA", "BELT"]], ["<b>Jan</b> 😀 7", "bJanb 7", ["BJANB", "7"]],
			["Zeeslepershavenmeester", "Zeeslepers", ["ZEESLEPERS", "BELT"]], ["  ", "", []], ["ons kleine groene bootje", "ons kleine groene boo", ["ONS KLEINE", "GROENE BOO"]]]:
		main._call_her(t[0])
		await process_frame
		check(main.boat_name == t[1] and _stern() == t[2], "zelf verzonnen: %s wordt %s, %s" % [t[0], main.boat_name, _stern()])
	main._choose_item("Zatte Zwaan")
	main.waters = "belt"
	main.play(false)
	await process_frame
	check(_stern() == ["ZATTE", "ZWAAN"] and not main.workshop.stern or main.slot == "naam", "je vaart ermee weg")
	var heard := []
	for i in 40:
		main.life.shout.call_out("kant", Vector3(i * 20.0, 2.0, 0.0))
		for p in main.life.shout._pool: if "Zatte Zwaan" in p[0].text and not p[0].text in heard: heard.append(p[0].text)
	check(heard.size() >= 3, "op de kant lezen ze hem voor: %s" % [heard])
	print("KLAAR naam, fouten: ", bad)
	quit(1 if bad else 0)
