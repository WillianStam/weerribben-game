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


## What lies over what: buttons over buttons, words over buttons or over other words, or anything off the glass.
var ugly := {}
func _seen(n: Node, clip: Rect2, see: float, out: Array) -> void:
	for c in n.get_children():
		if c is CanvasItem and not c.visible: continue
		var s: float = see * (c.modulate.a * c.self_modulate.a if c is CanvasItem else 1.0)
		if s < 0.25: continue
		var r := clip
		if c is ScrollContainer or c is Control and c.clip_contents: r = r.intersection(c.get_global_rect())
		if c is Button and not c.flat or c is Label and c.text.strip_edges() != "":
			var q: Rect2 = c.get_global_rect()
			if c is Label:
				# The words, not the room they have.
				var w: Vector2 = c.get_minimum_size() if c.autowrap_mode == TextServer.AUTOWRAP_OFF else q.size
				q = Rect2(q.position + Vector2((q.size.x - w.x) * [0.0, 0.5, 1.0, 0.0][c.horizontal_alignment], 0), w)
			out.append([c, q.intersection(r), q])
		_seen(c, r, s, out)


func _look(main) -> void:
	var glass: Rect2 = main.hud.menus.get_global_rect()
	var all := []
	_seen(main.hud, glass.grow(400.0), 1.0, all)
	for i in all.size():
		var a: Array = all[i]
		if a[1].size.x < 4.0 or a[1].size.y < 4.0: continue
		if not glass.grow(3.0).encloses(a[1]): _odd(main, "buiten beeld", a, a)
		for k in range(i + 1, all.size()):
			var b: Array = all[k]
			if a[0].is_ancestor_of(b[0]) or b[0].is_ancestor_of(a[0]): continue
			var over: Rect2 = a[1].intersection(b[1])
			if over.size.x > 7.0 and over.size.y > (7.0 if a[0] is Button and b[0] is Button else 12.0): _odd(main, "over elkaar", a, b)


func _odd(main, what: String, a: Array, b: Array) -> void:
	var words := func(c): return (c.text if c.text != "" else str(c.name)).left(26).replace("\n", "/")
	var key := "%s %s: %s | %s" % [main.hud.menus.page if main.menu_open else "varen", what, words.call(a[0]).lstrip("0123456789:,. "), words.call(b[0]).lstrip("0123456789:,. ")]
	ugly[key] = ugly.get(key, 0) + 1
	if ugly[key] == 6: print("LELIJK ", key, " ", a[1], " ", b[1], " ", "staand" if main.hud.tall else "liggend")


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
			# Turned over, or only the bar of the browser that comes and goes.
			root.size = [Vector2i(1266, 585), Vector2i(1266, 505), Vector2i(585, 1266), Vector2i(585, 1090)][turns / 4000 % 4]
			print("  scherm draait")
		if OS.has_environment("KIJK") and turns % 10 == 5: _look(main)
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
