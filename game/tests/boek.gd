extends "res://tests/moods.gd"
## What you earn is on disk after a stop, not written while you sail, and back the next time.
const Book = preload("res://scripts/boek.gd")
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _run() -> void:
	Book._cfg = ConfigFile.new()      # like somebody who is here for the first time
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main._process(0.5)
	main.play(false)
	main.boat.speed = 20.0
	Book.write()
	var before: int = Book.written
	for i in 60 * 20:
		main.boat.speed = 20.0
		main.prizes.step(DT, main.boat)
		Book.tick(DT, false)
	check(Book.written == before, "20 seconden varen: niets geschreven")
	check(Book._due, "wel onthouden dat het nog moet")
	for i in 60 * 20:
		main.prizes.step(DT, main.boat)
		Book.tick(DT, false)
	check(Book.written == before + 1, "na een halve minuut een keer")
	main.prizes.add("vriend", 7)
	main._keep("story", "proef", {"3": 2})
	main._paused()
	main._process(0.5)
	main._process(0.5)
	check(not Book._due, "op pauze staat alles op schijf")
	var disk := ConfigFile.new()
	check(disk.load(Book.FILE) == OK and disk.get_value("prizes", "counts").get("vriend", 0) == 7 and disk.get_value("story", "proef") == {"3": 2}, "en het klopt")
	Book._cfg = null
	Map.go("belt")
	main.queue_free()
	await process_frame
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	check(main.prizes.counts.get("vriend", 0) == 7, "de volgende keer is het er weer")
	print("KLAAR boek, fouten: ", bad)
	quit()
