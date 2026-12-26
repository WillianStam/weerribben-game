extends SceneTree
## The floating chip shop: it lies free in both villages, serves once, fills the boost and stops a boat.
## Run: godot --path game -s tests/snack.gd  (with a window it also takes pictures)
const Map = preload("res://scripts/map.gd")
const DT := 1.0 / 60.0
var bad := 0

func _init() -> void: _run.call_deferred()

func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _run() -> void:
	for place in ["belt", "giethoorn", "beulaker", "zwartsluis", "kalenberg"]:
		Map.go(place)
		var main = load("res://main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		main.set_process(false)
		main.set_physics_process(false)
		main._choose("boat", "boat")
		main.waters = place
		main.play(false)
		main.countdown = 0.0
		var snack = main.life.snack
		var at: Vector2 = snack.at
		var dry := 0
		for i in 32:
			if Map.water_distance(at + Vector2(9, 0).rotated(i * TAU / 32)) > -1.0: dry += 1
		check(dry == 0, "%s: rondom water" % place)
		var gap: float = Map.route[Map.nearest_route(at)].distance_to(at)
		check(gap > 14.0 and gap < 40.0, "%s: %.0f m naast het rondje" % [place, gap])
		var had := [0]
		snack.served.connect(func(): had[0] += 1)
		var way := Vector2(-sin(snack._yaw), -cos(snack._yaw))
		var side := way.orthogonal()
		main.boat.place(at + side * 8.0 - way * 26.0, way)
		main.boat.speed = 15.0
		var full := 0.0
		for i in 200:
			main.life.step(DT, true)
			main.boat.step(DT)
			full = maxf(full, main.boat.flow)
			if i == 95 and DisplayServer.get_name() != "headless": await _shot(main, place)
		check(had[0] == 1, "%s: een keer bediend (%d)" % [place, had[0]])
		check(full > 0.95 and main.prizes.counts.get("hap", 0.0) >= 1.0, "%s: boost vol en geteld" % place)
		# Straight at it: the boat may not end up inside.
		main.boat.place(at + side * 25.0, -side)
		main.boat.speed = 14.0
		var near := 99.0
		for i in 150:
			main.life.step(DT, true)
			main.boat.step(DT)
			near = minf(near, absf((main.boat.pos - at).dot(side)))
		check(near > 2.8, "%s: je vaart er niet doorheen (%.1f m)" % [place, near])
		main.queue_free()
		await process_frame
	Map.go("belt")
	print("KLAAR snackbar, fouten: ", bad)
	quit()

func _shot(main, place: String) -> void:
	main.hud.visible = false
	main.world.arrive(main.boat.pos)
	var cam := Camera3D.new()
	root.add_child(cam)
	var at: Vector2 = main.life.snack.at
	var p := main.life.snack.node.to_global(Vector3(11.5, 4.6, 9.5)) as Vector3
	cam.position = p
	cam.look_at(Vector3(at.x, 2.4, at.y))
	cam.make_current()
	for i in 12:
		main.life.update(0.02)
		main._process(0.0)
		cam.make_current()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/snack_%s.png" % place)
	cam.queue_free()
