extends SceneTree
## Belt-Schutsloot from above, to lay beside the aerial photo, and a few side turnings and houses from the water.
## -s tests/kaart_look.gd -- boven x,z,half[;x,z,half…] | oog x,z,towards x,towards z,height[;…]   PLACE through "giethoorn" as last word
var main: Node
var cam := Camera3D.new()


func _init() -> void: _run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("giethoorn"): load("res://scripts/map.gd").go("giethoorn")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 3: await process_frame
	main.play(false)
	main.set_process(false)
	main.set_physics_process(false)
	for i in 5: await process_frame
	root.add_child(cam)
	main.world.mood("dag")
	var n := 0
	for spot in args[1].split(";"):
		var q := Array(spot.split(",")).map(func(s: String) -> float: return float(s))
		main.boat.pos = Vector2(q[0], q[1])
		main.world.arrive(main.boat.pos)
		if args[0] == "boven":
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = q[2] * 2
			cam.position = Vector3(q[0], 90, q[1])
			cam.rotation = Vector3(-PI / 2, 0, 0)
		else:
			cam.fov = 60
			cam.position = Vector3(q[0], q[4], q[1])
			cam.look_at(Vector3(q[2], 1.2, q[3]))
		cam.far = 500
		for i in 25:
			main.boat.pos = Vector2(q[0], q[1])
			main.world.update(main.boat, main.trail, 0)
			cam.make_current()
			await process_frame
		for c in root.find_children("*", "CanvasLayer", true, false): c.visible = false
		cam.make_current()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../blender/preview/kaart_%s%d.png" % [args[0], n])
		n += 1
	quit()
