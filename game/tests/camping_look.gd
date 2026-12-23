extends SceneTree
## Pictures of the campings. -s tests/camping_look.gd
var main: Node


func _init() -> void: _run.call_deferred()


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 5: await process_frame
	main.play(false)
	main.set_physics_process(false)
	main.set_process(false)
	main.world.mood("dag")
	main.hud.visible = false
	var k := 0
	for q in [[-610, -5, -560, 20], [-505, 62, -500, 20], [-520, 5, -545, 40], [-590, 120, -600, 170], [-330, -170, -260, -150], [-480, -230, -505, -300]]:
		var a := Vector2(q[0], q[1])
		var d := (Vector2(q[2], q[3]) - a).normalized()
		main.boat.place(a, d, 0.0)
		main.world.update(main.boat, [] as Array[Vector4], -1)
		var up := 3.0 if main.Map.water_distance(a) < 0.0 else 7.0
		main.cam.look_at_from_position(Vector3(a.x, up, a.y), Vector3(q[2], 1.5, q[3]))
		for i in 8: await process_frame
		root.get_texture().get_image().save_png("res://../blender/preview/kamp_%d.png" % k)
		k += 1
	quit()
