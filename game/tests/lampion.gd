extends "res://tests/race.gd"
## The eleventh of November: singing at the door, and the parade that has to stay lit.


func _ready_job(k: int) -> void:
	main.story.clear()
	main.game = "story"
	main.play_job(k)
	main.hud.menus._end_talk()
	if main.scene.on: main.scene.skip()
	main.hud.menus._end_talk()
	main.countdown = 0.0
	main.started = true


## Sails the parade at one speed; hush: slower when it blows. How many are still lit.
func _parade(fast: float, hush: bool, seconds: float) -> int:
	seed(7)
	_ready_job(main.story.FIRST + 46)
	var l = main.story._lights
	l.line_up()
	var at: float = main.route_at * 4.0
	var wet := -99.0
	for k in int(seconds / DT):
		var v := 7.5 if hush and l.gust() else fast
		at += v * DT
		var i := int(at / 4.0)
		main.boat.pos = Map.route[i % Map.route.size()].lerp(Map.route[(i + 1) % Map.route.size()], at / 4.0 - i)
		main.boat.speed = v
		if not l.parade(DT): return 0
		for r in l._boats: wet = maxf(wet, Map.water_distance(r.pos))
	check(wet < 0.0, "de stoet blijft op het water (%.1f)" % wet)
	return l.lit()


func _run() -> void:
	Map.go("belt")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"varen": true, "ogen": true}
	for k in 46: main.story.done[main.story.FIRST + k] = 3
	var good := _parade(14.8, true, 60.0)
	check(good == 5, "rustig aan en stil bij wind: alle vijf (%d)" % good)
	var bold := _parade(14.8, false, 60.0)
	check(bold > 0 and bold < 5, "rustig aan maar niet stil bij wind: je raakt er kwijt (%d)" % bold)
	var wild := _parade(24.0, false, 40.0)
	check(wild == 0, "vol gas: alles uit (%d)" % wild)
	# A bump costs nobody their light at once, three in a row do.
	_ready_job(main.story.FIRST + 46)
	var l = main.story._lights
	l.bump()
	check(l.lit() == 5, "één klap mag")
	l.bump()
	l.bump()
	check(l.lit() == 0, "drie achter elkaar niet")
	check(is_instance_valid(l._row) and main.lamp != null, "je ziet hoe ze branden")
	main.story.clear()
	check(not main.lamp.glows.has("lampion"), "daarna is het licht weg")
	# The song: sail away halfway and you start again.
	_ready_job(main.story.FIRST + 45)
	l = main.story._lights
	var done := false
	for k in 100: done = done or l.sing(DT, true, 1.0)
	check(not done and l.sung > 1.0, "halverwege het liedje")
	l.sing(DT, false, 1.0)
	check(l.sung == 0.0, "wegvaren is opnieuw beginnen")
	var n := 0
	while not l.sing(DT, true, 1.0) and n < 999: n += 1
	check(absf(n * DT - l.SONG) < 0.1, "het liedje duurt %.1f s" % (n * DT))
	check(main.story.job.treats.size() == main.story._spots.size(), "bij elke deur iets anders")
	print("KLAAR lampion, fouten: ", bad)
	quit()
