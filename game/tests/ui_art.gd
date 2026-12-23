extends SceneTree
## Makes the pictures in the menus from the game itself. The faces come from figures/cut.py. Run after changing models:
## godot --path game --position -3000,0 --resolution 1280x720 --disable-vsync -s tests/ui_art.gd [-- cards]
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0
var main: Node


func _init() -> void:
	_run.call_deferred()


func _card(name: String, size := Vector2i(560, 280)) -> void:
	main.hud.visible = false
	for l in main.hud.find_children("*", "CanvasLayer", true, false): l.visible = false
	main.hud.root.visible = false
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var k := maxf(float(size.x) / img.get_width(), float(size.y) / img.get_height())
	img.resize(int(img.get_width() * k), int(img.get_height() * k), Image.INTERPOLATE_LANCZOS)
	img = img.get_region(Rect2i((img.get_size() - size) / 2, size))
	img.save_jpg("res://ui/%s.jpg" % name, 0.84)


func _go(p: Pilot, n: int, each := Callable()) -> void:
	for i in n:
		if p: p.drive(main.boat, DT)
		if each.is_valid(): each.call(i)
		main.life.step(DT, true)
		main.boat.step(DT)
		main.pursuit.step(DT)
		if p: main.route_at = p.at
		main._process(DT)
		if i % 4 == 0 or i > n - 4: await process_frame


func _start(at: int, kind := "boat", speed := 20.0) -> Pilot:
	main.set_physics_process(false)
	main.route_at = at
	main.boat.place(Map.route[at], Map.route[at + 2] - Map.route[at], speed)
	main.world.arrive(main.boat.pos)
	main.life.arrive()
	var f := Boat.dir(main.boat.yaw)
	main.cam.position = Vector3(main.boat.pos.x - f.x * 7, 3, main.boat.pos.y - f.y * 7)
	var p := Pilot.new()
	p.at = at
	return p


func _look(from: Vector3, to: Vector3, fov := 55.0) -> void:
	main.cam.position = from
	main.cam.look_at(to)
	main.cam.fov = fov


func _run() -> void:
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or "cards" in only:
		main = load("res://main.tscn").instantiate()
		root.add_child(main)
		main.set_process(false)
		main._choose("boat", "boat")
		main.mood = "dag"
		main.play(false)
		var p := _start(118)
		await _go(p, 40)
		var b := Vector3(main.boat.pos.x, main.boat.y, main.boat.pos.y)
		var f := Boat.dir(main.boat.yaw)
		var side := Vector3(-f.y, 0, f.x)
		_look(b + Vector3(f.x, 0, f.y) * 4.6 + side * 2.6 + Vector3(0, 1.7, 0), b + Vector3(0, 1.0, 0) - side * 0.9, 50)
		await _card("verhaal", Vector2i(760, 300))
		p = _start(250, "boat", 24.0)
		await _go(p, 30)
		await _card("race")
		main._choose("boat", "punter")
		main.play(false)
		p = _start(300, "punter", 6.0)
		await _go(p, 30, func(_i): main.boat.speed = 5.0)
		await _card("vrij")
		main._choose("boat", "boat")
		main.play_chase()
		main.countdown = 0.0
		p = _start(126)
		main.pursuit.start(4, 5)
		await _go(p, 150)
		b = Vector3(main.boat.pos.x, main.boat.y, main.boat.pos.y)
		f = Boat.dir(main.boat.yaw)
		for i in mini(3, main.pursuit.units.size()):
			var u = main.pursuit.units[i]
			u.pos = main.boat.pos - f * (6.0 + 2.5 * i) + Vector2(-f.y, f.x) * [-2.2, 2.4, 0.4][i]
			u.yaw = main.boat.yaw
			u.update(DT, 1.0, b, 200.0)
			for l in u.lamps: l.emission_energy_multiplier = 6.0
		main.life.traffic.visible = false
		_look(b + Vector3(f.x, 0, f.y) * 5.0 + Vector3(-f.y, 0, f.x) * 0.8 + Vector3(0, 2.2, 0), b + Vector3(0, 0.9, 0) - Vector3(f.x, 0, f.y) * 5.0, 50)
		await _card("jacht")
		main.pursuit.stop()
		main.plank = "wakeboard"
		main._choose("board", "boat")
		main.play(false)
		main.set_physics_process(false)
		var s := [1.0]
		await _go(null, 200, func(_i):
			var r = main.boat
			if r.angle * s[0] > 0.6: s[0] = -s[0]
			r.steer = s[0])
		await _card("plank")
	print("klaar")
	quit()
