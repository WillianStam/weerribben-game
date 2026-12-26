extends SceneTree
## Surfing behind the boat: finding the wave, letting go, staying on it, losing it. Three kinds of thumbs. "beeld": pictures.
const Map = preload("res://scripts/map.gd")
const Rider = preload("res://scripts/rider.gd")
const DT := 1.0 / 60.0
var bad := 0
var main: Node
var n := 0


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _init() -> void:
	_run.call_deferred()


func _pic() -> void:
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/mood_go%02d.png" % n)
	n += 1


func _run() -> void:
	var look := "beeld" in OS.get_cmdline_user_args()
	if "staand" in OS.get_cmdline_user_args(): root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"plank": true, "varen": true, "ogen": true}
	main.mode = "board"
	main.plank = "surf"
	main.tow_where = "belt"
	main._set_player()
	var got := {}
	for style in ["precies", "traag", "vast", "niets"]:
		main.play(true)
		var b = main.boat
		check(not b.loose and absf(b.reach - Rider.SHORT_ROPE) < 0.01 and main.rope.visible, "%s: aan een kort touw" % style)
		var lost := [0]
		var fell := [0]
		var on_lost := func(): lost[0] += 1
		var on_fell := func(_w): fell[0] += 1
		b.lost_wave.connect(on_lost)
		b.crashed.connect(on_fell)
		var best := 0.0
		var free := 0.0
		var close := 99.0
		var steer := 0.0
		var seen: Array = []
		for i in 60 * 93:
			var off: float = absf(sin(b.angle)) * b.reach - b.pocket()
			seen.append(off)
			if style == "precies": steer = clampf(b.pocket() / b.reach / b.board.wide - off * 0.5, 0.06, 1.0)
			elif style == "traag" and i % 15 == 0:
				# Sees it a third of a second late, and has two places for the thumb.
				var old: float = seen[maxi(0, seen.size() - 20)]
				steer = 0.0 if old > 0.6 else 0.62 if old < -0.6 else 0.3
			elif style == "vast": steer = 0.3
			b.steer = steer
			var had: bool = b.loose
			main.boat.steer = steer
			main._physics_process(DT)
			if i % 4 == 0 and look or i % 30 == 0: main._process(DT * (4.0 if look else 30.0))
			if b.loose: free += DT
			best = maxf(best, b.surfed)
			if b.loose: close = minf(close, b.reach)
			if look and style == "precies" and (b.loose and not had or i in [200, 620, 900, 1300]): await _pic()
			if look and style == "precies" and i == 1000: b.do_trick("up")
			if look and style == "precies" and i == 1030: await _pic()
			if look and style == "precies" and i == 1500:
				b.jump()
			if look and style == "precies" and i == 1510: b.do_trick("left")
			if look and style == "precies" and i == 1524: await _pic()
			if not main.started: break
		b.lost_wave.disconnect(on_lost)
		b.crashed.disconnect(on_fell)
		got[style] = best
		print("      %s: %.0f s zonder touw, langste rit %.0f s, %d keer kwijt, %d keer gevallen, dichtst bij %.1f m, %d punten" % [style, free, best, lost[0], fell[0], close, main.score + main.pending * main.combo])
		main._main_menu()
		main.mode = "board"
		main.plank = "surf"
		main._set_player()
	check(got.precies > 30.0, "wie de golf volgt, blijft erop")
	check(got.traag > 9.0, "ook met trage duimen surf je een stuk")
	check(got.niets < 6.0, "niets doen is geen surfen")
	print("KLAAR golf, fouten: ", bad)
	quit()
