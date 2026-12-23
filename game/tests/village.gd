extends SceneTree
## Pictures of the village from fixed spots, to compare with photos.
## Run: godot --path game --position -3000,0 --resolution 1266x585 --disable-vsync -s tests/village.gd [-- name name]

const VIEWS := {  # eye x, y, z -> target x, y, z
	"regatta": [858, 3.0, 390, 900, 2.0, 420], "regatta2": [890, 2.0, 350, 878, 2.0, 385], "geul": [905, 2.6, 250, 860, 1.0, 295],
	"ophaalbrug": [556, 2.6, -214, 536, 3, -219], "ophaalbrug2": [-118, 2.6, -143, -140, 2.5, -141], "loopbrug": [463, 2.4, -212, 485, 2, -218],
	"vaart": [505, 2.6, -218, 470, 1, -214], "pad": [592, 3.2, -210, 570, 0.8, -222], "kade": [-60, 2.6, -146, -90, 0.8, -150],
	"huizen": [510, 9, -205, 490, 2, -190], "boven": [-90, 45, -90, -130, 0, -150], "beschoeiing": [600, 1.6, -213, 590, 0.2, -219], "houtbrug": [648, 2.6, -204, 664, 2, -199],
	"deur": [783, 2.0, -213, 786.5, 1.3, -206], "deur2": [-16, 2.2, -189, -13, 1.4, -181], "tuin": [470, 3.0, -206, 440, 0.6, -190], "tuin2": [575, 3.4, -224, 600, 0.5, -206], "dorp": [505, 16, -190, 440, 0, -225]}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	main._choose("boat", "boat")
	# MOOD=dag, nacht, winter ...
	if OS.has_environment("MOOD"): main.mood = OS.get_environment("MOOD")
	main.play(false)
	main.set_physics_process(false)
	main.set_process(false)
	var cam := Camera3D.new()
	cam.fov = 62
	cam.far = 900
	root.add_child(cam)
	for c in main.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	var only := OS.get_cmdline_user_args()
	# Low over the water along the banks outside the village.
	var views := VIEWS.duplicate()
	for i in [40, 90, 395, 655, 700, 770]:
		var a: Vector2 = main.Map.route[i]
		var d: Vector2 = (main.Map.route[i + 3] - a).normalized()
		var b: Vector2 = a + d * 14.0 + d.orthogonal() * (6.0 if i % 20 else -6.0)
		views["oever%d" % i] = [a.x, 2.4, a.y, b.x, 0.6, b.y]
	# AT="name x z, name x z": looks at that spot from the lap.
	for q in OS.get_environment("AT").split(",", false):
		var w := q.strip_edges().split(" ")
		var p := Vector2(float(w[1]), float(w[2]))
		var e: Vector2 = main.Map.route[main.Map.nearest_route(p)]
		e = p + (e - p).normalized() * minf(e.distance_to(p), 7.0)
		views[w[0]] = [e.x, 2.6 if w[0] != "stork" else 5.0, e.y, p.x, 0.7 if w[0] != "stork" else 6.5, p.y]
	var k := 0
	for n in main.life.landmarks.get_children():
		var p := Vector2(n.position.x, n.position.z)
		var e: Vector2 = main.Map.route[main.Map.nearest_route(p)]
		if n.name.begins_with("tjasker") or n.name.begins_with("molen") or n.name.begins_with("toren"): e = e + (e - p).normalized() * 3.0
		views["mark%d" % k] = [e.x, 2.4, e.y, p.x, 2.6 if k < 8 else 1.0, p.y]
		k += 1
	for name in views:
		if not only.is_empty() and not name in only:
			continue
		var v: Array = views[name]
		var eye := Vector3(v[0], v[1], v[2])
		main.world.arrive(Vector2(eye.x, eye.z))
		main.boat.pos = Vector2(eye.x, eye.z)
		var trail: Array[Vector4] = []
		main.world.update(main.boat, trail, -1)
		for i in 40:
			main.world.people.update(main.boat.pos, i / 30.0, 1.0 / 30.0)
			main.life.landmarks.update(main.boat.pos, 5.0, i / 30.0, 1.0 / 30.0)
			main.life.regatta.step(1.0 / 30.0, 40.0 + i / 30.0, main.boat.pos)
			main.life.regatta.update(1.0 / 30.0, i / 30.0, Vector3(eye.x, 1.0, eye.z))
		cam.look_at_from_position(eye, Vector3(v[3], v[4], v[5]))
		cam.make_current()
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../blender/preview/village_%s.png" % name)
		print("%s: %d driehoeken, %d tekenopdrachten" % [name, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
