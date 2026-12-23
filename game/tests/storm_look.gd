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
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.play_job(33)
	main._process(DT)
	main.hud.menus._letters = 999.0
	for i in 20: await process_frame
	await shot("wim")
	for q in [[33, 70], [34, 40], [35, 40], [37, 330]]:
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
	quit()
