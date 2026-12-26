extends SceneTree
## Losing makes the next try a little kinder, until you have won once.
## Run: godot --headless --path game -s tests/mild.gd
const Story = preload("res://scripts/story.gd")
var bad := 0
var main: Node


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _texts(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is Label and c.is_visible_in_tree(): out.append(c.text)
		out.append_array(_texts(c))
	return out


func _lose(i: int, why := "De tijd is om") -> void:
	main.play_job(i, false)
	main.countdown = 0.0
	main.story.go()
	main.story._lose(why)
	await process_frame


func _run() -> void:
	# Every job, every step: never harder than the one before, and always something left to do.
	var wrong := []
	for j in Story.JOBS:
		var was: Dictionary = j
		for n in range(1, Story.KINDEST + 1):
			var k: Dictionary = Story.kinder(j, n)
			if j.type == "chase":
				if k.limit > was.limit or k.limit < 20.0 or "seconden" in j.goal and not "%d seconden" % k.limit in k.goal: wrong.append([j.name, n, k.limit, k.goal])
			elif j.has("limit") and k.limit < was.limit: wrong.append([j.name, n, "tijd"])
			for r in k.get("rivals", []).size():
				if k.rivals[r][1] >= was.rivals[r][1] or k.rivals[r][1] < 12.0: wrong.append([j.name, n, k.rivals[r][1]])
			if j.unit == "punten" and j.type != "chase" and j.stars[0] > 0 and (k.stars[0] >= was.stars[0] or k.stars[0] < 100): wrong.append([j.name, n, k.stars])
			if j.type == "glij" and (k.need > was.need or n == Story.KINDEST and k.need >= j.need): wrong.append([j.name, n, k.need])
			if j.type == "move" and k.stars[0] < 1: wrong.append([j.name, n, k.stars])
			if j.has("force") and (k.force[0] < 1 or k.force[1] < k.force[0]): wrong.append([j.name, n, k.force])
			was = k
	check(wrong.is_empty(), "elke opdracht wordt per poging milder: %s" % [wrong])
	check(Story.kinder(Story.JOBS[5], 0) == Story.JOBS[5], "de eerste keer is het echte werk")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.story.done = {}
	main.story.tries = {}
	var real: float = Story.JOBS[5].rivals[0][1]
	await _lose(5, "Rinus Reuring was eerder")
	check(main.story.tries.get(5, 0) == 1 and _texts(main.hud.menus).has("Volgende keer vaart Rinus Reuring wat rustiger"), "verloren: je leest dat het milder wordt")
	main.play_job(5, false)
	check(main.story.rivals[0].pace < real and Story.JOBS[5].rivals[0][1] == real, "Rinus vaart rustiger, %.1f in plaats van %.1f" % [main.story.rivals[0].pace, real])
	main.story._mine = 9999.0
	main.story._win()
	await process_frame
	check(main.story.done.get(5, 0) == 2, "zo haal je hoogstens twee sterren: %s" % main.story.done.get(5, 0))
	main.play_job(5, false)
	check(main.story.rivals[0].pace == real, "eenmaal gewonnen: weer het echte werk, voor de derde ster")
	main.story._lose("Rinus Reuring was eerder")
	await process_frame
	check(main.story.tries[5] == 1 and not _texts(main.hud.menus).any(func(t): return t.begins_with("Volgende keer")), "en daar wordt niets milder van")
	for q in 9: await _lose(1)
	check(main.story.job.limit == 135.0, "na veel pogingen niet eindeloos: %s" % main.story.job.limit)
	await _lose(10, "Gepakt!")
	check(_texts(main.hud.menus).has("Volgende keer komt er minder politie"), "gepakt: minder politie")
	main.story.tries = {64: 2, 87: 2}
	main.play_job(64, false)
	check(main.sjouw.firm > 1.3 and main.story.job.goal == "Breng minstens twee stukken huisraad over", "op het ponton staat alles vaster: %.2f" % main.sjouw.firm)
	main.play_job(87, false)
	check(main.sjouw.wind < Story.JOBS[87].wind and main.sjouw.wind > 0.0, "en het waait minder hard: %.1f" % main.sjouw.wind)
	main._main_menu()
	main.play_move() if main.has_method("play_move") else main.sjouw.begin(main.boat)
	check(main.sjouw.firm == 1.0, "buiten het verhaal is er niets veranderd")
	print("KLAAR mild, fouten: ", bad)
	quit(1 if bad else 0)
