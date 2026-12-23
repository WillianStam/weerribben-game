extends SceneTree
## Pictures of round twelve: crooked willow, ramps, a sign of the passage, sight cones, lying still. -s tests/twaalf_look.gd
var main: Node


func _init() -> void: _run.call_deferred()


func shot(name: String) -> void:
	for i in 4: await process_frame
	root.get_texture().get_image().save_png("res://../blender/preview/twaalf_%s.png" % name)


func see(p: Vector2, d: Vector2, back: float, name: String) -> void:
	main.boat.place(p - d * back, d, 14.0)
	main.hud.visible = false
	main.world.update(main.boat, [] as Array[Vector4], -1)
	main.life.step(0.016, true)
	main.cam.look_at_from_position(Vector3(p.x - d.x * back, 3.2, p.y - d.y * back), Vector3(p.x, 0.8, p.y))
	await shot(name)


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 5: await process_frame
	var Map = main.Map
	main.play(false)
	main.set_physics_process(false)
	main.set_process(false)
	main.world.mood("dag")
	for i in 3: await see(Map.crooked[[2, 3, 7][i]].p, Map.crooked[[2, 3, 7][i]].d, 13.0, "wilg%d" % i)
	await see(Map.ramps[1].p, Map.ramps[1].d, 12.0, "schans1")
	await see(Map.ramps[2].p, -Map.ramps[2].d, 12.0, "schans2")
	for s in main.life.passage.get_children().slice(0, 1):
		if s is Node3D:
			var q := Vector2(s.position.x, s.position.z)
			await see(q, Vector2(0.8, -0.6), 14.0, "bord")
	main.hud.visible = true
	main.play_chase()
	main.countdown = 0.0
	main.set_physics_process(true)
	main.set_process(true)
	main.pursuit.start(3, 5)
	for i in 260:
		await process_frame
		if i > 60: main.controls.touches = {}
	for u in main.pursuit.units: u.block = false
	await shot("jacht1")
	main.pursuit.unseen = 3.0
	for u in main.pursuit.units: u.pos += (u.pos - main.boat.pos).normalized() * 30.0
	for i in 3: await process_frame
	await shot("jacht2")
	quit()
