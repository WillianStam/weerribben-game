extends SceneTree
## A copy of your progress: out, spoiled, and back again.
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _init() -> void:
	_run()


func _fresh() -> Node:
	for i in 4: await process_frame
	return current_scene


func _run() -> void:
	const Book = preload("res://scripts/boek.gd")
	var keep := FileAccess.get_file_as_bytes(Book.FILE) if FileAccess.file_exists(Book.FILE) else PackedByteArray()
	Book.open().clear()
	change_scene_to_file("res://main.tscn")
	var main: Node = await _fresh()
	main.story.done["proef"] = 1
	main.prizes.counts["eend"] = 77.0
	main.radio.total = 4321
	main._page("opties")
	main._page("kopie")
	check(main.hud.menus.page == "kopie", "de pagina gaat open")
	main._copy_out()
	var text := FileAccess.get_file_as_string("user://weerribben-spel.txt")
	check(text.begins_with(Book.MARK) and Book.look_in(text).get("stars", -1) == main.story.total(), "een kopie van %d tekens" % text.length())
	check(Book.look_in("zomaar een tekst").is_empty() and Book.look_in("").is_empty() and Book.look_in(text + "\nx=Resource(\"res://main.tscn\")\n").is_empty(), "iets anders wordt niet aangenomen")
	main._copy_came("onzin")
	check(main.hud.menus.page == "kopie", "en dan blijf je op de pagina")
	main.prizes.counts["eend"] = 1.0
	main.radio.total = 5
	main.prizes.save()
	main.radio.save()
	main._copy_came(text)
	var button: Button = main.hud.menus.find_children("*", "Button", true, false).filter(func(b): return b.text == "Terugzetten")[-1]
	button.pressed.emit()
	for i in 90:
		await process_frame
		if current_scene and current_scene != main: break
	main = await _fresh()
	check(main.prizes.counts.get("eend", 0.0) == 77.0 and int(main.radio.total) == 4321, "alles is terug: %s eenden, %d punten" % [main.prizes.counts.get("eend", 0.0), main.radio.total])
	Book.write()
	check(FileAccess.get_file_as_string(Book.FILE).contains("77"), "en staat op schijf")
	DirAccess.remove_absolute("user://weerribben-spel.txt")
	if keep.is_empty(): DirAccess.remove_absolute(Book.FILE)
	else:
		var f := FileAccess.open(Book.FILE, FileAccess.WRITE)
		f.store_buffer(keep)
		f.close()
	print("KLAAR kopie, fouten: ", bad)
	quit()
