extends SceneTree
## Pictures of what is new in the chase: rope, crates, rocket, chickens, customer.
var main: Node


func _init() -> void: _run.call_deferred()


func shot(name: String, from: Vector3, to: Vector3) -> void:
	main.hud.visible = name.begins_with("spel")
	var here := Vector2(from.x, from.z)
	var had: Vector2 = main.boat.pos
	main.boat.pos = here
	main.world.update(main.boat, [] as Array[Vector4], -1)
	main.boat.pos = had
	main.boat_node.position = Vector3(had.x, 0, had.y)
	main.cam.look_at_from_position(from, to)
	for i in 4: await process_frame
	root.get_texture().get_image().save_png("res://../blender/preview/chase_%s.png" % name)


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 5: await process_frame
	main.pursuit.level = "smokkel"
	main.play_chase()
	main.countdown = 0.0
	main.set_physics_process(false)
	main.set_process(false)
	main.world.mood("dag")
	var p = main.pursuit
	p.start(4, 5)
	var b = main.boat
	b.speed = 18.0
	var d: Vector2 = (main.Map.route[208] - main.Map.route[205]).normalized()
	for i in 30: p.step(1.0 / 60.0)
	var u = p.units[0]
	u.pos = b.pos - d * 9.0
	u.yaw = b.yaw
	u.speed = 0.0
	p.item = "kippen"
	p.use()
	var me := Vector3(b.pos.x, 1.0, b.pos.y)
	p.update(0.016, 1.0, me)
	var h := Vector3(u.pos.x, 1.0, u.pos.y)
	var f := Vector3(d.x, 0, d.y)
	var s := Vector3(-d.y, 0, d.x)
	await shot("kippen", h + f * 4.5 + s * 3.0 + Vector3(0, 2.0, 0), h)
	p._next_rope = 0.0
	p._stretch()
	if not p._rope.is_empty():
		var r: Vector2 = p._rope.p
		var e: Vector2 = p._rope.d
		p.update(0.016, 1.2, Vector3(r.x, 1, r.y))
		main.world.arrive(r)
		await shot("touw", Vector3(r.x - e.x * 12.0, 3.4, r.y - e.y * 12.0), Vector3(r.x, 0.3, r.y))
	main.world.arrive(b.pos)
	for k in p.GOODS.size():
		var kind: String = p.GOODS.keys()[k]
		var n: Node3D = p._crate(kind)
		var at: Vector2 = b.pos + d * 10.0 + Vector2(-d.y, d.x) * (k - 2) * 2.6
		n.position = Vector3(at.x, 0.1, at.y)
	await shot("kratten", me + f * 2.0 + Vector3(0, 2.2, 0), me + f * 10.0 + Vector3(0, -0.5, 0))
	p.item = "vuurpijl"
	p.use()
	p._burst(me + f * 16.0 + Vector3(0, 8, 0))
	await create_timer(0.35).timeout
	await shot("vuurwerk", me - f * 6.0 + Vector3(0, 2.0, 0), me + f * 14.0 + Vector3(0, 5, 0))
	var c: Vector2 = p.drop.goal
	var q: Vector2 = p.drop.p
	main.world.arrive(c)
	main.story.update(0.016, 1.0, Vector3(c.x, 1, c.y))
	p.update(0.016, 1.0, Vector3(c.x, 1, c.y))
	var away: Vector2 = (c - q).normalized()
	await shot("klant", Vector3(c.x + away.x * 3.0, 3.0, c.y + away.y * 3.0), Vector3(q.x, 1.0, q.y))
	print("KLAAR chase_look")
	quit()
