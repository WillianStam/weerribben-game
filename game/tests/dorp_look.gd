extends "res://tests/ronde_look.gd"
## Pictures of what really stands there: -s tests/dorp_look.gd -- [giethoorn] straat molentje speel
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if "giethoorn" in args: Map.go("giethoorn")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.waters = Map.place
	main.set_process(false)
	main._choose("boat", "boat")
	main.play(false)
	main.set_physics_process(false)
	main.countdown = 0.0
	main.hud.visible = false
	for a in args:
		if a == "giethoorn": continue
		var list: Array = Map.real.filter(func(q): return q[0] == a)
		list.sort_custom(func(x, y): return _lap(x) < _lap(y))
		for k in mini(3, list.size()):
			var p := Vector2(list[k][1], list[k][2])
			var i := Map.nearest_route(p)
			var back := Map.route[posmod(i - 3, Map.route.size())]
			_go(back, Map.route[i] - back, 3.0)
			main._process(DT)
			var y := Map.ground(p)
			var from := p + (back - p).normalized() * minf(back.distance_to(p), 11.0)
			main.cam.fov = 55.0
			main.cam.h_offset = 0.0
			main.cam.v_offset = 0.0
			main.cam.look_at_from_position(Vector3(from.x, 2.6, from.y), Vector3(p.x, y + 1.7, p.y))
			for z in 3: await process_frame
			main.cam.look_at_from_position(Vector3(from.x, 2.6, from.y), Vector3(p.x, y + 1.7, p.y))
			await _shot("%s%d%s" % [a, k, "g" if "giethoorn" in args else ""])
	quit()


func _lap(q: Array) -> float:
	var p := Vector2(q[1], q[2])
	return Map.route[Map.nearest_route(p)].distance_to(p)
