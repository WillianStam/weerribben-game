extends SceneTree
## The story keeps to the point: animals, medals and stations wait until the job is over, and friends stay where they belong.
const Map = preload("res://scripts/map.gd")
const DT := 1.0 / 60.0
var bad := 0
var main: Node


func _init() -> void: _run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _begin(i: int) -> void:
	main.play_job(i, false)
	main.set_physics_process(false)
	main.countdown = 0.0
	main.story.go()


func _tick(n: int) -> void:
	for i in n:
		main.life.step(DT, true)
		main.story.step(DT)


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	_begin(4)
	main.hud.say("", "")
	var score: int = main.score + main.pending
	for kind in ["zeearend", "otter"]: main.life.nature.spotted.emit(kind)
	main.life.nature.scared.emit("reiger")
	main.prizes.won.emit("Medaille: Proef", "tekst", 500)
	check(main.score + main.pending == score and main.hud.labels.message.text == "", "dieren en medailles storen de opdracht niet")
	check(main.held.any(func(h): return h.begins_with("Medaille: Proef")), "ze staan klaar voor de uitslag: %s" % [main.held])
	main._job_done(true, 2, 1800.0, "")
	main.hud.menus._end_talk()
	await process_frame
	check(_texts(main.hud.menus).any(func(t): return t.begins_with("Onderweg:")), "en je leest ze daarna")
	# Friends on the bank, also when you sail on without them.
	_begin(48)
	var g = main.life.guests
	main.story.update(DT, 0.0, Vector3.ZERO)
	check(g.state == "wait" and g._who.size() == 3 and main.story._bags.size() == 3, "drie vrienden en drie koffers op de kant")
	check(main.story.target() == g.at, "de pin wijst naar ze")
	var there: Vector2 = g.at
	main.boat.pos = Map.route[600]
	_tick(3)
	check(g.state == "wait" and g.at == there, "voorbijgevaren: ze staan er nog")
	g.board()
	_tick(60)
	check(g.state == "on" and main.course.on, "aan boord, en er is een route")
	main.boat.pos = g.to + Vector2(2, 0)
	main.boat.speed = 0.0
	_tick(3)
	check(main.story.now == 48 and not main.story.running, "afgezet is gehaald")
	# The one on the rope has to come along.
	_begin(51)
	main.story.update(DT, 0.0, Vector3.ZERO)
	_tick(2)
	g.board()
	_tick(60)
	main.boat.pos = g.to
	main.boat.speed = 0.0
	_tick(5)
	check(main.story.running and g.state == "on", "zonder Lange mag niemand van boord")
	main.life.mate.state = "tow"
	main.life.mate.pos = main.boat.pos + Vector2(4, 0)
	_tick(3)
	check(not main.story.running, "met Lange erbij wel")
	main.play(false)
	check(g.state == "" and main.life.mate.state == "" and not main.course.on and main.story._bags.is_empty(), "daarna is het water weer leeg")
	var mute: Array = main.Story.JOBS.filter(func(j): return j.type in ["trip", "deliver"] and not main.Story.COUNTED.has(j.name)).map(func(j): return j.name)
	check(mute.is_empty(), "elke opdracht zegt wat je telt %s" % [mute])
	print("KLAAR verhaal, fouten: ", bad)
	quit()


func _texts(n: Node) -> Array:
	var out := []
	if n is Label: out.append(n.text)
	for c in n.get_children(): out.append_array(_texts(c))
	return out
