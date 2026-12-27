extends SceneTree
## A sign with somebody's name along the lap, only when it is asked for.
const Bord = preload("res://scripts/bord.gd")
const Map = preload("res://scripts/map.gd")
var wrong := 0


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("OK    " if ok else "FOUT  ", what)
	if not ok: wrong += 1


func _run() -> void:
	check(Bord.clean("  Bootverhuur <b>De Vries</b>\n") == "Bootverhuur bDe Vriesb", "alleen letters: " + Bord.clean("  Bootverhuur <b>De Vries</b>\n"))
	check(Bord.clean("x".repeat(90)).length() == Bord.LONGEST and Bord.clean("$%^") == "", "niet te lang, en rommel is niets")
	check(Bord.clean("Café 't Otternest & Zn.") == "Café 't Otternest & Zn.", "een gewone winkelnaam blijft heel")
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	check(main.life.bord.get_child_count() == 0, "zonder naam staat er niets")
	Bord.name_ = "Bootverhuur De Kluft"
	for place in ["belt", "giethoorn", "kalenberg", "zwartsluis", "beulaker"]:
		Map.go(place)
		Map.setup()
		var b := Bord.new()
		root.add_child(b)
		b.setup(main.life.landmarks)
		check(b.spots.size() >= (1 if place == "beulaker" else 3), "%s: %d borden" % [place, b.spots.size()])
		check(b.spots.all(func(p): return Map.water_distance(p) > 0.5 and b._seen(p)), "en ze staan droog en in het zicht")
		b.free()
	Bord.name_ = ""
	print("KLAAR bord, fouten: ", wrong)
	quit()
