extends SceneTree
## Makes the pictures in the menus from the game itself: faces and cards. Run after changing models or people:
## godot --path game --position -3000,0 --resolution 1280x720 --disable-vsync -s tests/ui_art.gd [-- faces | cards]
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Person = preload("res://scripts/person.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0
## Outfit, paint, colour behind, turn of the head, hands.
const FACES := {
	"geert": ["skipper", {0: Color(0.72, 0.46, 0.34), 1: Color(0.20, 0.34, 0.24), 4: Color(0.72, 0.70, 0.66), 5: Color(0.16, 0.24, 0.42), 6: Color(0.80, 0.78, 0.70)}, Color(0.34, 0.55, 0.50), Vector3(0.0, 0.25, 0.06)],
	"truus": ["woman", {0: Color(0.86, 0.62, 0.50), 1: Color(0.78, 0.22, 0.20), 2: Color(0.92, 0.90, 0.84), 4: Color(0.78, 0.42, 0.14)}, Color(0.95, 0.72, 0.35), Vector3(0.05, 0.2, -0.05)],
	"rinus": ["tourist", {0: Color(0.88, 0.52, 0.32), 1: Color(0.92, 0.35, 0.62), 2: Color(0.95, 0.94, 0.90), 4: Color(0.92, 0.76, 0.32), 5: Color(0.95, 0.93, 0.86), 6: Color(0.75, 0.20, 0.42)}, Color(0.45, 0.72, 0.88), Vector3(-0.08, -0.25, 0.08)],
	"wouter": ["officer", {0: Color(0.80, 0.56, 0.44), 1: Color(0.10, 0.16, 0.32), 2: Color(0.07, 0.09, 0.15), 3: Color(0.06, 0.06, 0.07), 4: Color(0.42, 0.24, 0.12), 8: Color(0.90, 0.74, 0.20)}, Color(0.62, 0.70, 0.84), Vector3(0.0, -0.2, 0.0)],
	"siem": ["fisher", {0: Color(0.68, 0.45, 0.33), 1: Color(0.42, 0.44, 0.40), 2: Color(0.22, 0.30, 0.20), 4: Color(0.62, 0.60, 0.57), 5: Color(0.80, 0.68, 0.42)}, Color(0.52, 0.58, 0.40), Vector3(0.08, -0.3, -0.06)],
	"loes": ["woman", {0: Color(0.74, 0.54, 0.44), 1: Color(0.14, 0.20, 0.36), 2: Color(0.20, 0.22, 0.28), 4: Color(0.30, 0.30, 0.33)}, Color(0.80, 0.86, 0.94), Vector3(0.10, -0.2, 0.0)],
	"barones": ["woman", {0: Color(0.90, 0.72, 0.62), 1: Color(0.42, 0.16, 0.42), 2: Color(0.88, 0.86, 0.80), 4: Color(0.88, 0.86, 0.82)}, Color(0.86, 0.74, 0.46), Vector3(-0.12, 0.25, 0.10)],
	"schipper": ["fisher", {0: Color(0.62, 0.92, 0.78), 1: Color(0.42, 0.74, 0.62), 2: Color(0.36, 0.62, 0.52), 4: Color(0.80, 1.0, 0.90), 5: Color(0.34, 0.60, 0.50)}, Color(0.05, 0.13, 0.15), Vector3(0.12, -0.3, -0.10)],
	"harm": ["skipper", {0: Color(0.84, 0.50, 0.40), 1: Color(0.24, 0.36, 0.60), 4: Color(0.66, 0.42, 0.20), 5: Color(0.24, 0.42, 0.22), 6: Color(0.90, 0.76, 0.24)}, Color(0.62, 0.74, 0.42), Vector3(0.06, 0.28, -0.08)],
	"wim": ["man", {0: Color(0.86, 0.64, 0.52), 1: Color(0.96, 0.78, 0.12), 2: Color(0.20, 0.24, 0.34), 4: Color(0.80, 0.79, 0.76)}, Color(0.46, 0.42, 0.62), Vector3(-0.05, -0.22, 0.12)],
	"gijs": ["tourist", {0: Color(0.82, 0.58, 0.44), 1: Color(0.12, 0.48, 0.40), 2: Color(0.90, 0.88, 0.80), 4: Color(0.72, 0.36, 0.12), 5: Color(0.12, 0.48, 0.40), 6: Color(0.92, 0.80, 0.30)}, Color(0.94, 0.62, 0.42), Vector3(-0.10, -0.25, -0.12)],
	"oma": ["woman", {0: Color(0.86, 0.66, 0.56), 1: Color(0.36, 0.30, 0.62), 2: Color(0.36, 0.30, 0.62), 4: Color(0.94, 0.94, 0.95)}, Color(0.96, 0.80, 0.52), Vector3(0.06, 0.24, 0.10)],
	"berta": ["koe", {}, Color(0.56, 0.78, 0.90), Vector3.ZERO],
	"jij": ["man", {0: Color(0.80, 0.57, 0.43), 1: Color(0.95, 0.52, 0.12), 2: Color(0.25, 0.30, 0.42), 4: Color(0.36, 0.21, 0.11)}, Color(0.60, 0.80, 0.78), Vector3(0.0, 0.22, 0.0)],
}
var main: Node


func _init() -> void:
	_run.call_deferred()


func _face(name: String) -> void:
	var d: Array = FACES[name]
	var v := SubViewport.new()
	v.size = Vector2i(512, 512)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_8X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = d[2]
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.80, 0.90)
	env.environment.ambient_light_energy = 0.62
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment.tonemap_exposure = 1.0
	v.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-16, 205, 0)
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	v.add_child(sun)
	var who := Person.new()
	if d[0] == "koe": v.add_child(load("res://models/berta.glb").instantiate())
	else:
		v.add_child(who)
		who.wear(d[0], d[1])
		for i in 60: who.pose({"look": d[3], "hl": Vector3(-0.32, 0.95, -0.1), "hr": Vector3(0.32, 0.95, -0.1)}, 0.05)
	var cam := Camera3D.new()
	v.add_child(cam)
	cam.fov = 24.0
	cam.position = Vector3(0.10, 1.66, -1.62)
	cam.look_at(Vector3(0, 1.58, 0))
	if d[0] == "koe":
		cam.position = Vector3(0.75, 2.42, -2.1)
		cam.look_at(Vector3(0, 2.18, 0.2))
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var img := v.get_texture().get_image()
	img.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	img.adjust_bcs(1.0, 0.92, 0.80)
	img.save_jpg("res://ui/%s.jpg" % name, 0.88)
	v.queue_free()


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
	if only.is_empty() or "faces" in only:
		for n in FACES:
			if OS.get_environment("FACE") in ["", n]: await _face(n)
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
