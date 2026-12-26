extends SceneTree
## Every lesson can be done by somebody who does what the thumbs show, and leaves the game as it was.
## godot --headless --path game -s tests/lesson.gd     With -- look (not headless): also pictures in blender/preview.
const Map = preload("res://scripts/map.gd")
const DT := 1.0 / 60.0
var main: Node
var look := false


func _init() -> void: _run.call_deferred()


func _thumbs(list: Array) -> void:
	var s: Vector2 = main.controls.size
	for side in 2:
		if side in list and not main.controls.touches.has(side): main.controls.press(side, s * Vector2(0.88 if side else 0.12, 0.8))
		elif not side in list: main.controls.release(side)
	if list.is_empty(): main.controls.clear()


func _shot(name: String) -> void:
	if not look: return
	main._process(0.0)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/les_%s.png" % name)


func _run() -> void:
	look = "look" in OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	main.set_process(false)
	main.sound.on = false
	main._choose("boat", "punter")
	var bad := 0
	for id in main.Lesson.LIST:
		var ended := [0]
		main.lesson.begin(id, func(): ended[0] += 1)
		var last := -1
		var n := 0
		var said := 0
		while ended[0] == 0 and n < 60 * 45:
			n += 1
			var what: String = main.lesson._what()
			var air: bool = main.boat.airborne
			var here: float = main.lesson._t
			match what:
				"links": _thumbs([0] if here > 0.5 else [])
				"rechts": _thumbs([1])
				"uit": _thumbs([0] if here > 0.6 else [])
				"golf", "draai":
					# Somebody who is a little late with the second thumb.
					if air:
						_thumbs([])
						if what == "draai" and main.boat.trick == "" and main.boat.tricks_in_air == 0 and main.boat.air_time > 0.1: main._trick("left")
					elif main.lesson._now() and absf(main.lesson._out()) < 0.7: _thumbs([0, 1])
					else: _thumbs([1] if main.boat.angle < 0.0 else [0])
				"spring", "tik", "gezien":
					var may: bool = what != "gezien" or main.life.seen()
					if what == "tik" and air: main._toss()
					elif not air and n % 40 == 0 and here > 0.3 and may: _thumbs([0, 1])
					elif n % 40 == 8: _thumbs([])
				"stil", "rustig": _thumbs([0, 1] if here > 0.6 else [0] if here > 0.1 else [])
				"weg":
					_thumbs([])
					if here > 0.6: main.boat.anchored = false
				_:
					_thumbs([])
					var to = main._spot()
					if to != null:
						var d: Vector2 = to - main.boat.pos
						var off := clampf(-angle_difference(main.boat.vel_yaw, atan2(-d.x, -d.y)) * 2.4, -1.0, 1.0)
						if what != "veeg" and absf(off) > 0.12 and not air: main.controls.touches = {0: {"pos": main.controls.size * Vector2(0.88 if off > 0 else 0.12, lerpf(0.55, 0.8, absf(off))), "flick": Vector2.ZERO, "t": 0.0, "pair": false}}
					if what == "veeg" and air and main.boat.trick == "" and main.boat._air_left() > 0.6: main._trick("left")
			main._physics_process(DT * Engine.time_scale)
			if OS.has_environment("LOG") and what in ["veeg", "spuit"] and n % 30 == 0: print("  ", what, " ", main._spot(), " ", main.boat.pos.round(), " v ", int(main.boat.speed), " y ", snappedf(main.boat.y, 0.1), " t ", main.boat.trick, " st ", snappedf(main.boat.steer, 0.1), " ", main.pursuit.on)
			if n % 3 == 0: main._process(DT * 3)
			if main.lesson.on and main.lesson.step_ != last:
				last = main.lesson.step_
				said = n
			if main.lesson.on and n == said + (24 if what != "gezien" else 60): await _shot("%s_%d" % [id, last])
			if what in ["veeg", "tik", "draai"] and air and main.boat.air_time > 0.15 and said > 0:
				said = -99999
				await _shot("%s_lucht" % id)
			if main.lesson._done > 1.95 and main.lesson._done < 2.0: await _shot("%s_klaar" % id)
			if n % 60 == 0: await process_frame
		var ok: bool = ended[0] == 1 and main.kind == "punter" and Engine.time_scale == 1.0 and not main.lesson.on and not main.pursuit.on and main.lesson.known.has(id)
		if not ok: bad += 1
		print("%s %s: %.1f s, %d keer opnieuw, stap %d" % ["OK   " if ok else "FOUT ", id, n * DT, main.lesson._tries, main.lesson.step_])
		main.controls.clear()
	# Whoever goes behind the boat for the first time gets the lesson, and then the run itself.
	main.lesson.known = {}
	main.best = 0.0
	main._page("plank")
	main._begin("run")
	var first: bool = main.lesson.on and main.lesson.id == "plank"
	main.lesson._finish()
	var then: bool = main.mode == "board" and main.game == "run" and main.countdown > 2.0 and not main.lesson.on and main.goals.on
	main._begin("run")
	if not (first and then and not main.lesson.on): bad += 1
	print("%s eerste keer achter de boot: les %s, dan de rit %s" % ["OK   " if first and then else "FOUT ", first, then])
	print("KLAAR lesjes, fouten: ", bad)
	quit()
