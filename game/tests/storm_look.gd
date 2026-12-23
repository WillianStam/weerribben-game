extends SceneTree
## Pictures of the storm part of the story. Run like cow_look.gd.
const Map = preload("res://scripts/map.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0
var main: Node


func _init() -> void: _run.call_deferred()


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/code_%s.png" % name)


func _run() -> void:
	var place := "giethoorn" if "giethoorn" in OS.get_cmdline_user_args() else "belt"
	Map.go(place)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.play_job(33 if place == "belt" else 38)
	main._process(DT)
	main.hud.menus._letters = 999.0
	for i in 20: await process_frame
	await shot("wim")
	if place == "giethoorn":
		for i in 6: main.hud.menus._next_line()
		main.play_job(41)
		main.hud.menus._letters = 999.0
	for q in [[33, 70], [34, 40], [35, 40], [37, 330]] if place == "belt" else [[39, 80], [40, 620], [42, 330]]:
		main.play_job(q[0], false)
		main.set_physics_process(false)
		main.countdown = 0.0
		main.story.go()
		main.hud.hint = 0.0
		main.boat.speed = 20.0
		main.world.arrive(main.boat.pos)
		var p := Pilot.new()
		p.at = main.route_at
		for i in q[1]:
			p.drive(main.boat, DT)
			main.life.step(DT, true)
			main.boat.step(DT)
			main.story.step(DT)
			main.route_at = p.at
			main._process(DT)
			if i % 4 == 0 or i > q[1] - 4: await process_frame
		await shot(str(q[0]))
	if place == "giethoorn":
		main.play_job(40, false)
		main.countdown = 0.0
		main.story.go()
		main.hud.visible = false
		var cam := Camera3D.new()
		root.add_child(cam)
		var h: Vector2 = main.story.target()
		cam.position = Vector3(h.x + 3.4, 2.0, h.y + 3.4)
		cam.look_at(Vector3(h.x, 0.8, h.y))
		cam.make_current()
		main.world.arrive(h)
		for i in 10: await process_frame
		await shot("hoorn")
	quit()
