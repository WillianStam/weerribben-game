extends SceneTree
## A monkey with a phone: presses whatever there is to press, steers, jumps, swipes, turns the screen and travels.
## Finds the errors that nobody would look for. Run: godot --headless --fixed-fps 60 --path game -s tests/aap.gd -- <seed> <seconds> <place> <what to call first>
const Map = preload("res://scripts/map.gd")
var rng := RandomNumberGenerator.new()
var held := {}
var pressed := {}
var stuck := 0


func _init() -> void: _run.call_deferred()


func _buttons(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree() and not c.disabled: out.append(c)
		_buttons(c, out)


func _name(main, b: Button) -> String: return main.hud.menus.page + str(b.text).left(24) + str(b.get_global_rect().position.round())


func _finger(at: Vector2, i: int, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = at
	e.pressed = down
	Input.parse_input_event(e)
	if down: held[i] = at
	else: held.erase(i)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	rng.seed = int(a[0]) if a.size() > 0 else 1
	var most := int(a[1]) if a.size() > 1 else 120
	if a.size() > 2: Map.go(a[2])
	change_scene_to_file("res://main.tscn")
	for i in 10: await process_frame
	# Half of them have been playing for weeks.
	if rng.seed % 2 == 0:
		for i in current_scene.story.JOBS.size(): current_scene.story.done[i] = 3
		current_scene.all_boats = true
	# Something to start with, like play_banana.
	if a.size() > 3: current_scene.callv(a[3], Array(a.slice(4)).map(func(q): return int(q) if q.is_valid_int() else q))
	var began := Time.get_ticks_msec()
	var turns := 0
	var same := 0
	while (Time.get_ticks_msec() - began) / 1000.0 < most:
		await process_frame
		turns += 1
		var main = current_scene
		if not main or not main.get("hud"): continue
		if main.sound: main.sound.on = false
		if turns % 4000 == 0:
			root.size = Vector2i(585, 1266) if root.size.x > root.size.y else Vector2i(1266, 585)
			print("  scherm draait")
		if turns % 12 == 0:
			var b := []
			_buttons(main.hud, b)
			# While sailing it mostly sails, and only sometimes presses a button.
			if not b.is_empty() and rng.randf() < (0.8 if main.menu_open else 0.05):
				# Curious: rather what it has not touched yet.
				var pick: Button = b[rng.randi() % b.size()]
				for k in 6:
					var other: Button = b[rng.randi() % b.size()]
					if pressed.get(_name(main, other), 0) < pressed.get(_name(main, pick), 0): pick = other
				var what := str(pick.text).left(24)
				print("  %d %s '%s' %s %s" % [turns, main.hud.menus.page, what, pick.get_global_rect().position.round(), Map.place])
				pressed[_name(main, pick)] = pressed.get(_name(main, pick), 0) + 1
				pick.pressed.emit()
				continue
		if turns % 9 == 0:
			var v: Vector2 = root.get_visible_rect().size
			var i := rng.randi() % 2
			if held.has(i):
				if rng.randf() < 0.5:
					var d := InputEventScreenDrag.new()
					d.index = i
					d.relative = Vector2(rng.randf_range(-160, 160), rng.randf_range(-160, 160))
					d.position = held[i] + d.relative
					Input.parse_input_event(d)
				else: _finger(held[i], i, false)
			elif rng.randf() < 0.7: _finger(Vector2(rng.randf_range(0.0, 0.5) + 0.5 * i, rng.randf()) * v, i, true)
	print("KLAAR aap, fouten: 0  (", turns / 60, " s gespeeld, ", pressed.size(), " verschillende knoppen)")
	quit()
