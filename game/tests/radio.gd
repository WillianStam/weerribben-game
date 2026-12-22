extends SceneTree
## The radio: unlocking, tuning, words, keeping. Run: godot --headless --path game -s tests/radio.gd
var bad := 0


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var keep := FileAccess.get_file_as_bytes("user://best.cfg") if FileAccess.file_exists("user://best.cfg") else PackedByteArray()
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var r: Node = main.radio
	r.total = 0
	r.tune(-1)
	main._next_station()
	check(r.now == -1 and r.text()[1] == "nog 5000 punten", "op slot: %s" % [r.text()])
	main.play(false)
	main.combo = 2
	main.pending = 2600
	main._bank()
	check(r.now == 0 and r.total == 5200, "vrijgespeeld en meteen aan: %s" % r.text()[0])
	main._process(0.1)
	check(r._player.playing and main.hud.radio_name.visible, "speelt, en de zender staat in beeld")
	r.time = 0.35 * r.stations[0].seconds
	check(r.text()[1].begins_with("IJsvogel! IJsvogel!"), "tekst loopt mee: %s" % r.text()[1])
	main._set_sound(false, false)
	main._process(0.1)
	check(not r._player.playing, "geluid uit is echt stil")
	main._set_sound(true, false)
	r.earn(200000)
	check(r.open() == 4, "alle zenders open")
	var seen := []
	for i in 5:
		main._next_station()
		main._process(0.1)
		seen.append(r.now)
	check(seen == [-1, 0, 1, 2, 3], "knop loopt alle zenders langs %s" % [seen])
	for s in r.stations:
		var a: AudioStream = load("res://sounds/radio_%s.ogg" % s.name)
		check(absf(a.get_length() - s.seconds) < 0.1, "%s duurt %.1f s" % [s.title, a.get_length()])
	var again: Node = load("res://scripts/radio.gd").new()
	root.add_child(again)
	check(again.total == r.total and again.now == 3, "onthouden voor de volgende keer")
	# Leave the records on this computer as they were.
	if keep.is_empty(): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://best.cfg"))
	else: FileAccess.open("user://best.cfg", FileAccess.WRITE).store_buffer(keep)
	print("KLAAR radio, fouten: ", bad)
	quit()
