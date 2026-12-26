extends SceneTree
## Behind the boat through a village: whoever stays behind the boat comes through whole, whoever swings wide goes over the grass,
## and every board can do it. Run: godot --path game -s tests/dorptocht.gd   ("beeld": pictures)
const Map = preload("res://scripts/map.gd")
const Doelen = preload("res://scripts/doelen.gd")
const DT := 1.0 / 60.0
var bad := 0
var main

func _init() -> void: _run.call_deferred()

func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _shot(n: String) -> void:
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/dt%s.png" % n)

func _run() -> void:
	var look := "beeld" in OS.get_cmdline_user_args()
	var place := "giethoorn" if "giethoorn" in OS.get_cmdline_user_args() else "kalenberg"
	Map.go(place)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.tow_where = place
	var pics := 0
	var slides := 0
	Doelen.Book.open().set_value("doelen", place, [])
	var yard = main.gardens
	for way in (["tuin"] if look else ["recht", "wild", "tuin"]):
		for board in (["kneeboard"] if look else ["plank", "kneeboard", "wakeboard", "band"] if way == "wild" else ["plank", "band", "surf"] if way == "recht" else ["plank", "band"]):
			main.mode = "board"
			main.plank = board
			main._set_player()
			main.play(true)
			main.countdown = 0.01
			var b = main.boat
			var fell := {}
			var said := {}
			b.crashed.connect(func(r): fell[r] = fell.get(r, 0) + 1)
			b.event.connect(func(k, _p): said[k.get_slice(",", 0)] = said.get(k.get_slice(",", 0), 0) + 1)
			var dry := 0
			var ways := ["left", "right", "up", "down"]
			var n := 0
			while (main.started or main.countdown > 0.0) and n < 60 * 100:
				n += 1
				main._physics_process(DT)
				if Map.water_distance(b.tow_pos) > -0.8: dry += 1
				b.steer = 0.0
				if way == "wild":
					b.steer = signf(sin(n * DT * 1.4))
					if not b.airborne and absf(absf(sin(b.angle)) * 15.0 - b.crest()) < 0.4: b.jump()
					if b.airborne and b.air_time > 0.06 and b.trick == "" and b.tricks_in_air == 0: b.do_trick(ways[n % 4])
				elif way == "tuin":
					# From one garden to the next.
					b.steer = 0.0
					var near = null
					for q in yard.list:
						var gap: Vector2 = q.p - b.tow_pos
						var ahead := gap.dot(Vector2(-sin(b.tow_yaw), -cos(b.tow_yaw)))
						if q.t < 0.0 and ahead > -14.0 and ahead < 34.0 and (near == null or ahead < near[0]): near = [ahead, gap.dot(Vector2(-cos(b.tow_yaw), sin(b.tow_yaw)))]
					if near != null: b.steer = clampf((asin(clampf(-near[1] / 15.0, -0.95, 0.95)) - b.angle) * 5.0, -1.0, 1.0) if near[0] < 24.0 else 0.0
				if n % 4 == 0: main._process(DT * 4.0)
				if look and board == "kneeboard" and way == "tuin" and pics < 8:
					for q in yard.list:
						if q.t > (0.45 if pics % 2 == 0 else 0.1) and q.t < 1.0 and not q.has("shot"):
							q.shot = true
							await _shot(str(pics))
							pics += 1
			print("      ", way, " ", board, ": ", main.score, " punten, gevallen ", fell, ", ", said, ", eind op ", int(b.tow_at), ", tuinspul ", yard.list.filter(func(q): return q.t >= 0.0).map(func(q): return q.kind), ", doelen ", main.goals.got)
			if way == "wild": slides += said.get("Glijden over een steiger", 0) + said.get("Glijden over een bootje", 0)
			check(dry == 0, "de boot blijft in het water (%d)" % dry)
			if way == "recht": check(fell.is_empty() or board == "band" and fell.size() == 1, "wie achter de boot blijft valt niet")
			if way == "tuin": check(yard.list.any(func(q): return q.t >= 0.0), "er gaat iets om in de tuinen")
			if way == "tuin": check(said.has("Door de tuin"), "door de tuin")
	check(yard.list.size() >= 8 and ["laundry", "trampoline", "zwembad", "terrace"].all(func(k): return yard.list.any(func(q): return q.kind == k)), "%d dingen in de tuinen" % yard.list.size())
	if not look:
		if place == "kalenberg": check(slides > 0, "%d keer over een steiger of bootje gegleden" % slides)
		check(Doelen.count(place) >= 4 and main.goals.got.size() <= 3, "%d van de 9 doelen: %s" % [Doelen.count(place), Doelen.kept(place)])
	print("KLAAR dorptocht, fouten: ", bad)
	quit()
