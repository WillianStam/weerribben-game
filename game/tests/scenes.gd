extends SceneTree
## Pictures of what happens on the water. Run: godot --path game --position -3000,0 --resolution 1266x585 --disable-vsync -s tests/scenes.gd [-- name name]

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0
var main: Node


func _init() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/scene_%s.png" % name)
	print("%s: %d driehoeken, %d tekenopdrachten" % [name, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])


func _go(p: Pilot, n: int, each := Callable()) -> void:
	for i in n:
		if p: p.drive(main.boat, DT)
		if each.is_valid(): each.call(i)
		main.life.step(DT, true)
		main.boat.step(DT)
		if p: main.route_at = p.at
		main._process(DT)
		if i % 4 == 0 or i > n - 4: await process_frame


func _start(at: int, kind := "boat", speed := 20.0) -> Pilot:
	main._choose("boat", kind)
	main.play(false)
	main.set_physics_process(false)
	main.hud.hint = 0.0
	main.route_at = at
	main.boat.place(Map.route[at], Map.route[at + 2] - Map.route[at], speed)
	main.world.arrive(main.boat.pos)
	main.life.arrive()
	var f := Boat.dir(main.boat.yaw)
	main.cam.position = Vector3(main.boat.pos.x - f.x * 7, 3, main.boat.pos.y - f.y * 7)
	var p := Pilot.new()
	p.at = at
	return p


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	var only := OS.get_cmdline_user_args()
	var want := func(n): return only.is_empty() or n in only
	for kind in ["fluister", "sloep", "kano", "sup", "rondvaart"]:
		if not want.call(kind): continue
		# Sail up behind the first one of this kind.
		var b: Dictionary = main.life.traffic.boats.filter(func(b): return b.kind == kind)[0]
		main.life.clock = 0.0
		main.life.traffic.step(0.0, 0.0, Vector2.ZERO)
		var at := Map.nearest_route(b.pos)
		_start(maxi(at - 6, 3), "punter" if kind == "kano" else "boat", 5.0)
		main.boat.pos = b.pos - Boat.dir(b.yaw) * 9.0 + Boat.dir(b.yaw).orthogonal() * 2.5
		main.boat.yaw = b.yaw - 0.15
		main.boat.vel_yaw = main.boat.yaw
		var f := Boat.dir(main.boat.yaw)
		main.cam.position = Vector3(main.boat.pos.x - f.x * 7, 3, main.boat.pos.y - f.y * 7)
		await _go(null, 30, func(_i): main.boat.speed = 3.0)
		await _shot(kind)
	if want.call("politie"):
		var p := _start(140)
		main.life._calm = 99.0
		await _go(p, 12)
		await _shot("politie_post")
		main.life._calm = 0.0
		await _go(p, 90)
		await _shot("politie_flits")
		await _go(p, 60, func(_i): main.boat.brake = true)
		# Look back at them.
		main.cam.position = Vector3(main.boat.pos.x, 3.0, main.boat.pos.y) + Vector3(Boat.dir(main.boat.yaw).x, 0, Boat.dir(main.boat.yaw).y) * 7.0
		main.cam.look_at(main.life.police.body.position + Vector3(0, 0.8, 0))
		await process_frame
		await _shot("politie_jacht")
	if want.call("vlot"):
		var p := _start(470)
		main.boat.place(Vector2(884, 216) + Vector2(34, 6), Vector2(-1, 0.1), 8.0)
		main.life.clock = 0.0
		await _go(null, 90, func(_i): main.boat.speed = 5.0)
		await _shot("vlot")
	if want.call("vogels"):
		var g: Array = main.life.birds.groups.filter(func(g): return g.birds[0].kind == "drake" or g.birds[0].kind == "hen")
		var at := Map.nearest_route(g[2].at)
		var p := _start(at - 6, "punter", 8.0)
		await _go(p, 14, func(_i): main.boat.speed = 6.0)
		await _shot("eenden")
		await _go(p, 60)
		await _shot("eenden_op")
	if want.call("fuiken"):
		var p := _start(256, "console")
		await _go(p, 14, func(_i): main.boat.speed = 8.0)
		await _shot("fuiken")
	for b in ["plank", "kneeboard", "wakeboard", "band", "deur"]:
		if not want.call(b): continue
		main.plank = b
		main._choose("board", "boat")
		for i in 3: main._process(DT)
		await process_frame
		await _shot("menu_" + b)
		main.play(false)
		main.set_physics_process(false)
		main.hud.hint = 0.0
		var side := [1.0]
		var ride := func(i):
			var r = main.boat
			if r.angle * side[0] > 0.6: side[0] = -side[0]
			r.steer = side[0]
			if r._since_slope < 0.05: r.jump()
		await _go(null, 150, ride)
		await _shot(b)
		var got := false
		for i in 400:
			ride.call(i)
			if main.boat.airborne and main.boat.launched and main.boat.air_time < 0.15 and main.boat.trick == "": main.boat.do_trick("left" if b != "band" else "up")
			main.boat.step(DT)
			main._process(DT)
			if i % 4 == 0: await process_frame
			if main.boat.trick != "" and main.boat.trick_t > 0.35: break
		await _shot(b + "_trick")
	quit()
