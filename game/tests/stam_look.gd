extends SceneTree
## Pictures of sailing under the fallen trees, and of the chase screen while they look for you. -s tests/stam_look.gd -- [giethoorn] 0 5 zoek ...
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const DT := 1.0 / 60.0
var main: Node


func _init() -> void: _run.call_deferred()


func _shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/stam_%s.png" % name)
	print(name, ": ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " driehoeken")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if "giethoorn" in args: Map.go("giethoorn")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.waters = Map.place
	main.mood = "dag"
	main.set_process(false)
	for a in args:
		if a == "giethoorn": continue
		var hide := a == "zoek" or a == "rust"
		main._choose("boat", "console" if a == "7" else "boat")
		if hide: main.play_chase()
		else: main.play(false)
		main.set_physics_process(false)
		main.countdown = 0.0
		main.hud.hint = 0.0
		var l: Array = Map.trunks[3 if hide else int(a)]
		var d := Boat.dir(l[2])
		var side: Vector2 = Vector2(-d.y, d.x) * (-0.4 * l[3] if l[4] == 1.0 else 0.0)
		main.boat.place(Vector2(l[0], l[1]) + side - d * 24.0, d, 22.0)
		main.world.arrive(main.boat.pos)
		main.cam.position = Vector3(main.boat.pos.x - d.x * 7, 3, main.boat.pos.y - d.y * 7)
		if hide:
			main.pursuit.start(3)
			main.pursuit.met = true
			main.pursuit.unseen = 3.0
			main.pursuit.lost = 3.0
			if a == "rust": main.pursuit._lose_them(18.0)
		for i in 64:
			main.boat.step(DT)
			if hide:
				main.pursuit.unseen = 3.0
				main.pursuit.hiding()
			main._process(DT)
			if i % 4 == 0 or i > 26: await process_frame
			if i == 22 and not hide: await _shot(a + "a")
			if i == 48: await _shot(a + "b")
	quit()
