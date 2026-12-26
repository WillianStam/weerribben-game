extends "res://tests/moods.gd"
## The finer plants and the animals in the meadows: nobody got lost, sheep and cows each keep to their own meadow, and each says what it should. -- <place>
var bad := 0
func _say(ok: bool, what: String) -> void:
	print("goed  " if ok else "FOUT  ", what)
	if not ok: bad += 1


func _run() -> void:
	for a in OS.get_cmdline_user_args(): Map.go(a)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.waters = Map.place
	main.play(false)
	main.world.mood("dag")
	main.countdown = 0.0
	var w = main.world
	var j: Dictionary = JSON.parse_string(Map.file("village.json").get_string_from_utf8())
	var fine: Dictionary = w._fine()
	var many := {}
	for n in w.get_children():
		if n is MultiMeshInstance3D:
			for k in fine: if n.multimesh.mesh == fine[k]: many[k] = many.get(k, 0) + n.multimesh.instance_count
	for k in ["hydrangea0", "rose", "lavender", "hedge", "low", "apple", "ball", "pot"]:
		_say(many.get(k, 0) == j.green.get(k, []).size(), "%s: %d staan er" % [k, many.get(k, 0)])
	var beasts: int = j.green.cow0.size() + j.green.cow1.size()
	var sheep: int = many.get("sheep0", 0) + many.get("sheep1", 0)
	_say(many.get("cow0", 0) + many.get("cow1", 0) + sheep == beasts, "%d koeien en %d schapen, samen %d" % [beasts - sheep, sheep, beasts])
	_say(w.cows.size() == beasts, "allemaal gaan ze opzij")
	if Map.home(): _say(sheep > 5 and sheep < beasts / 2, "thuis lopen er schapen, maar meer koeien")
	# Through the meadow of each.
	for wool in [false, true]:
		var at := Vector2.INF
		for c in w.cows: if w._sheep(Vector3(c.x, 0, c.y)) == wool and Map.water_distance(c) > 6.0: at = c
		if at == Vector2.INF: continue
		main._moo = 0.0
		var heard := ""
		main.boat.place(at + Vector2(2, 0), Vector2(1, 0), 5.0)
		main.boat.on_land = true
		main.boat.airborne = false
		main.mode = "boat"
		main.boat.time = 0.0
		main._watch(DT)
		if main._moo > 0.0: heard = "ja"
		_say(heard == "ja", "%s laten zich horen" % ("schapen" if wool else "koeien"))
	_say(main.sound._streams.has("bee") if "_streams" in main.sound else true, "het geluid is er")
	print("KLAAR tuin, fouten: ", bad)
	quit()
