extends "res://tests/ronde_look.gd"
## Every animal in its place, seen from the water, and the card itself.
func _run() -> void:
	seed(5)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main._choose("boat", "boat")
	main.play(false)
	main.set_physics_process(false)
	main.countdown = 0.0
	main.hud.visible = false
	main.world.mood("dag")
	var had := {}
	for a in main.life.nature.list:
		if had.has(a.kind): continue
		had[a.kind] = true
		var i := Map.nearest_route(a.at)
		var r: Vector2 = Map.route[posmod(i - 2, Map.route.size())]
		_go(r, a.at - r, 3.0)
		main._process(DT)
		main.body.visible = false
		main.life.nature.update(5.0, DT, r)
		var to: Vector3 = a.node.position
		if a.kind in ["ree", "ooievaar", "roerdomp"]: to.y += 0.8
		if a.kind == "ijsvogel": to.y += 1.2
		var flat := Vector3(r.x, 1.9, r.y)
		var from := to + (flat - to).normalized() * minf(flat.distance_to(to), 9.0)
		main.cam.fov = 38.0
		for z in 3:
			await process_frame
			main.cam.look_at_from_position(from, to)
		await _shot("dier_%s" % a.kind)
	main.hud.visible = true
	for k in ["eend", "zwaan", "otter", "ijsvogel", "ree", "vuurvlinder"]: main.prizes.counts["dier_" + k] = 3.0
	main.started = false
	for page in ["prijzen", "natuur"]:
		main._page(page)
		for z in 30: await process_frame
		await _shot("kaart_%s" % page)
	quit()
