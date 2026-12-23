extends SceneTree
## Pictures of everything new around the chase. -s tests/ronde_look.gd -- [giethoorn] brug schans klant stunt rand zink afgeschud bijna cut start
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const DT := 1.0 / 60.0
var main: Node


func _init() -> void: _run.call_deferred()


func _shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/r_%s%s.png" % ["t_" if root.size.y > root.size.x else "", name])


func _go(p: Vector2, d: Vector2, speed: float) -> void:
	main.boat.place(p, d, speed)
	main.world.arrive(p)
	main.cam.position = Vector3(p.x - d.x * 7, 3, p.y - d.y * 7)
	main._still = 0.0


func _sail(n: int, shots := {}) -> void:
	for i in n:
		main.boat.steer = 0.0
		main.controls.clear()
		main._physics_process(DT)
		main._process(DT)
		if i % 5 == 0: await process_frame
		if shots.has(i): await _shot(shots[i])


func _chase(level := "dorp", stars := 3) -> void:
	main.pursuit.level = level
	main.play_chase()
	main.countdown = 0.0
	main.pursuit.start(stars)
	main.hud.hint = 0.0


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if "giethoorn" in args: Map.go("giethoorn")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.waters = Map.place
	main.mood = "dag"
	main.set_process(false)
	main._choose("boat", "boat")
	for a in args:
		if a == "giethoorn": continue
		main.play(false)
		main.set_physics_process(false)
		main.countdown = 0.0
		main.hud.hint = 0.0
		var r: Array = Map.route
		match a:
			"brug":
				_go(r[258], r[260] - r[258], 9.0)
				main.world.bridges._open(main.world.bridges.list[0], true)
				await _sail(200, {90: "brug1", 118: "brug2", 135: "brug3"})
			"schans":
				_chase()
				for at in range(100, 800, 40):
					_go(r[at], r[at + 2] - r[at], 14.0)
					main.pursuit._barricade()
					if main.pursuit._gate.has("ramp") and Map.water_distance(main.pursuit._gate.ramp.p - main.pursuit._gate.ramp.d * 20.0) < -1.5: break
					main.pursuit._no_gate()
				var g: Dictionary = main.pursuit._gate
				if g.is_empty(): print("geen blokkade")
				else:
					var q: Dictionary = g.get("ramp", {"p": g.p, "d": g.d})
					print("schans: ", g.has("ramp"))
					_go(q.p - q.d * 20.0, q.d, 20.0)
					await _sail(100, {8: "schans1", 52: "schans2", 64: "schans3"})
			"klant":
				_chase("smokkel", 1)
				var g: Vector2 = main.pursuit.drop.goal
				var i := Map.nearest_route(g)
				_go(r[i - 12], r[i - 10] - r[i - 12], 14.0)
				await _sail(20, {2: "klant1", 18: "klant1b"})
				_go(r[i - 3], r[i] - r[i - 3], 10.0)
				await _sail(60, {30: "klant2", 58: "klant3"})
			"stunt", "bijna", "afgeschud":
				_chase("dorp", 2)
				_go(r[450], r[453] - r[450], 18.0)
				for k in main.pursuit.units.size():
					var u = main.pursuit.units[k]
					u.appear(main.boat.pos - Boat.dir(main.boat.vel_yaw).rotated(0.5 * k - 0.2) * 9.0, main.boat.vel_yaw, 16.0)
				main.pursuit.time = 20.0
				await _sail(8)
				if a == "stunt": main._on_event("Backflip", 300)
				elif a == "bijna": main.pursuit.grip = 0.75
				else:
					main.pursuit.prize = 1000
					main.pursuit.shakes = 1
					main.pursuit._lose_them(18.0)
					main.pursuit.shaken.emit()
				await _sail(24, {20: a})
			"rand":
				_go(r[352], Vector2(0, -1), 20.0)
				main.boat.pos = Vector2(Map.origin.x + 60.0, main.boat.pos.y)
				main.boat.vel_yaw = PI * 0.5
				main.boat.yaw = PI * 0.5
				main.world.arrive(main.boat.pos)
				await _sail(150, {5: "rand1", 85: "rand2", 145: "rand3"})
			"zink":
				_go(r[450], r[453] - r[450], 20.0)
				await _sail(10)
				main.leak()
				main.leak()
				await _sail(20, {18: "lek"})
				main.leak()
				await _sail(60, {50: "zink"})
			"cut":
				var c: Array = Map.ramps.filter(func(q): return q.has("cut"))
				if c.is_empty(): continue
				_go(c[0].p - c[0].d * 16.0, c[0].d, 20.0)
				await _sail(80, {10: "cut1", 62: "cut2"})
			"start":
				_chase("dorp", 1)
				await _sail(60, {55: "start"})
	quit()
