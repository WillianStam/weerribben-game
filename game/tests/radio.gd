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
	check(r.now == 0 and r.open() == 1 and r.text()[0].begins_with("Hillbilly FM"), "het themanummer is er meteen: %s" % [r.text()])
	r.tune(-1)
	main.play(false)
	main.combo = 2
	main.pending = 1300
	main._bank()
	check(r.now == 1 and r.total == 2600, "vrijgespeeld en meteen aan: %s" % r.text()[0])
	# What stands in the middle of the screen goes first, then the station.
	for k in 80:
		main._process(0.1)
		if main.hud.radio_name.visible: break
	check(r._player.playing and main.hud.radio_name.visible, "speelt, en de zender staat in beeld")
	check(not r.chat.is_empty() and r.text()[1] == r.chat.text, "eerst de presentator: %s" % r.text()[1])
	r._player.stop()
	r._process(0.1) if r.has_method("_process") else main._process(0.1)
	check(r.chat.is_empty() and r._player.playing, "daarna het nummer")
	var lines := {}
	for i in 40:
		r.time = i / 40.0 * r.stations[1].seconds
		lines[r.text()[1]] = true
	check(lines.size() >= 6, "tekst loopt mee, %d regels: %s" % [lines.size(), lines.keys()[2]])
	main._set_sound(false, false)
	main._process(0.1)
	check(not r._player.playing, "geluid uit is echt stil")
	main._set_sound(true, false)
	r.earn(200000)
	check(r.open() == r.stations.size(), "alle zenders open")
	var seen := []
	for i in r.stations.size() + 1:
		main._next_station()
		main._process(0.1)
		seen.append(r.now)
	check(seen == [-1] + range(r.stations.size()), "knop loopt alle zenders langs %s" % [seen])
	for s in r.stations:
		var a: AudioStream = load("res://sounds/radio_%s.ogg" % s.name)
		check(absf(a.get_length() - s.seconds) < 0.1, "%s duurt %.1f s" % [s.title, a.get_length()])
		for c in s.talk: check(absf(load("res://sounds/radio_%s.ogg" % c.file).get_length() - c.seconds) < 0.1, "praatje %s" % c.file)
	for c in r.ads: check(absf(load("res://sounds/radio_%s.ogg" % c.file).get_length() - c.seconds) < 0.1, "reclame %s" % c.file)
	var again: Node = load("res://scripts/radio.gd").new()
	root.add_child(again)
	check(again.total == r.total and again.now == r.stations.size() - 1, "onthouden voor de volgende keer")
	# Leave the records on this computer as they were.
	if keep.is_empty(): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://best.cfg"))
	else: FileAccess.open("user://best.cfg", FileAccess.WRITE).store_buffer(keep)
	print("KLAAR radio, fouten: ", bad)
	quit()
