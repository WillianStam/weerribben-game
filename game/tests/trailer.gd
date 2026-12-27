extends "res://tests/moods.gd"
## Films short scenes for a trailer, picture by picture, without buttons: SHOTS=dorp,laag MAAT=1920x1080 -s tests/trailer.gd
## The pictures go to blender/preview/trailer/; blender/trailer.sh turns them into a film.
const FPS := 30
var pilot
var where := ""
var n := 0
## LANG=3: three times as long, for a film of its own.
var long := maxf(1.0, OS.get_environment("LANG_").to_float())


func _save() -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://../blender/preview/trailer/%s_%04d.jpg" % [where, n], 0.93)
	n += 1


func _begin(shot: String, mood: String, at: int, speed := 22.0, kind := "boat", mode := "boat") -> void:
	where = shot
	n = 0
	main._choose(mode, kind)
	main.mood = mood
	main.play(false)
	main.world.mood(mood)
	main.countdown = 0.0
	main.set_physics_process(false)
	main.boat.place(Map.route[at], Map.route[(at + 2) % Map.route.size()] - Map.route[at], speed)
	main.route_at = at
	main.world.arrive(main.boat.pos)
	main.life.arrive()
	pilot = Pilot.new()
	pilot.at = at


## One picture further: two steps of the game.
func _tick(steer := true, slow := 1.0) -> void:
	for k in 2:
		if steer: pilot.drive(main.boat, DT * slow)
		main.life.step(DT * slow, true)
		main.boat.step(DT * slow)
		main.pursuit.step(DT * slow)
		main.route_at = pilot.at
	main._process(DT * 2.0 * slow)
	for c in main.find_children("*", "CanvasLayer", true, false): c.visible = false


func _look(from: Vector3, to: Vector3, fov := 55.0) -> void:
	main.cam.global_position = from
	main.cam.look_at(to)
	main.cam.fov = fov


func _flat(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)


func _run() -> void:
	var place := OS.get_environment("PLEK")
	if place != "": Map.go(place)
	seed(11)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../blender/preview/trailer"))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.sound.on = false
	for shot in OS.get_environment("SHOTS").split(","):
		await call(shot)
		print("KLAAR %s: %d beelden van %s" % [shot, n, root.get_texture().get_size()])
	quit()


## Behind the boat through the village.
func dorp() -> void:
	_begin("dorp", "dag", 146)
	for i in int(100 * long):
		_tick()
		await process_frame
		if i > 24: await _save()


## Low over the water beside the boat, in the evening.
func laag() -> void:
	_begin("laag", "avond", 112)
	for i in 100:
		_tick()
		var b = main.boat
		var f := Boat.dir(b.yaw)
		var s := Vector2(-f.y, f.x)
		var k := i / 100.0
		_look(_flat(b.pos + f * lerpf(5.5, 3.0, k) + s * 2.6, 0.75), _flat(b.pos - f * 0.6, 0.85), 62.0)
		await process_frame
		if i > 15: await _save()


## Over a ramp, seen from the side and slowed down in the air.
func schans() -> void:
	var r: Dictionary = {}
	for q in Map.ramps:
		if not q.has("cut") and Map.water_distance(q.p) < -5.0: r = q; break
	if r.is_empty(): r = Map.ramps[0]
	_begin("schans", "dag", Map.nearest_route(r.p))
	var d: Vector2 = r.d
	main.boat.place(r.p - d * 26.0, d, 25.0)
	main.world.arrive(main.boat.pos)
	var side := Vector2(-d.y, d.x)
	for i in 110:
		_tick(false, 0.45 if main.boat.airborne else 1.0)
		var b = main.boat
		_look(_flat(r.p + d * 9.0 + side * 8.0, 1.1), _flat(b.pos, b.y + 0.9), 58.0)
		await process_frame
		if i > 6: await _save()


## Behind the boat on a board.
func plank() -> void:
	_begin("plank", "dag", 420, 20.0, "boat", "board")
	main.racing = true
	var side := 1.0
	for i in 420:
		var b = main.boat
		if b.angle * side > 0.62: side = -side
		b.steer = side
		if b._since_slope < 0.05: b.jump()
		if b.airborne and b.air_time < 0.12: b.do_trick("up")
		b.step(DT)
		main._process(DT)
		for c in main.find_children("*", "CanvasLayer", true, false): c.visible = false
		if i % 2 == 0: await process_frame
		if i > 180 and i % 2 == 0: await _save()


## Police in the village.
func jacht() -> void:
	main._choose("boat", "boat")
	main.play_chase()
	where = "jacht"
	n = 0
	main.set_physics_process(false)
	main.countdown = 0.0
	main.pursuit.start(4, 5)
	var at := 110
	main.boat.place(Map.route[at], Map.route[at + 2] - Map.route[at], 24.0)
	main.world.arrive(main.boat.pos)
	main.life.arrive()
	pilot = Pilot.new()
	pilot.at = at
	for i in int(150 + 80 * long):
		_tick()
		if i > 140:
			# From the bow, looking back: them behind you.
			var f := Boat.dir(main.boat.yaw)
			_look(_flat(main.boat.pos + f * 6.5 + Vector2(-f.y, f.x) * 1.4, 1.7), _flat(main.boat.pos - f * 6.0, 1.0), 60.0)
		if i % 3 == 0 or i > 140: await process_frame
		if i > 150: await _save()


## From high up down to the boat.
func drone() -> void:
	_begin("drone", "dag", 180, 16.0)
	for i in int(120 * long):
		_tick()
		var b = main.boat
		var f := Boat.dir(b.yaw)
		var k := smoothstep(0.0, 1.0, i / (120.0 * long))
		_look(_flat(b.pos - f * lerpf(46.0, 13.0, k) + Vector2(-f.y, f.x) * lerpf(26.0, 3.0, k), lerpf(34.0, 5.0, k)), _flat(b.pos + f * 8.0, 1.0), 55.0)
		await process_frame
		if i > 8: await _save()


func winter() -> void:
	_begin("winter", "kerstnacht", 292)
	for i in int(80 * long):
		_tick()
		await process_frame
		if i > 20: await _save()


## Waves on the open lake, from close to the water.
func storm() -> void:
	_begin("storm", "storm", 420)
	var d := Vector2(-0.7, -0.7).normalized()
	main.boat.place(Vector2(1150, 420), d, 22.0)
	main.world.arrive(main.boat.pos)
	for i in int(110 * long):
		main.boat.steer = 0.18 * sin(i * 0.05)
		_tick(false)
		var b = main.boat
		var f := Boat.dir(b.yaw)
		var s := Vector2(-f.y, f.x)
		var far := 1.55 if root.size.y > root.size.x else 1.0
		_look(_flat(b.pos + (f * 4.6 + s * 4.4) * far, 2.3 * far), _flat(b.pos + f * 0.3, b.y + 0.9), 56.0)
		await process_frame
		if i > 40: await _save()


## Bread from the balloon, from beside the basket: you see their faces and the village below.
func ballon() -> void:
	where = "ballon"
	n = 0
	main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1, "plank": 1}
	main.play_air("belt")
	main.world.mood("dag")
	main.set_physics_process(false)
	main._physics_process(DT)
	main.mand.state = "vaar"
	main.countdown = 0.0
	var far := 1.35 if root.size.y > root.size.x else 1.0
	for i in 860:
		main.mand._key = main.mand.high < 15.0
		if i in [772, 832]: main.mand.throw()
		main._physics_process(DT)
		main._process(DT)
		for c in main.find_children("*", "CanvasLayer", true, false): c.visible = false
		main.mand._ring.visible = false
		if i % 8 == 0 and i < 750: await process_frame
		if i < 750: continue
		var b: Vector3 = main.mand._ball.position
		var f: Vector2 = main.mand._way(main.mand.turn)
		var go := Vector3(f.x, 0, f.y)
		var side := Vector3(-f.y, 0, f.x)
		_look(b + (go * 4.3 + side * 1.9) * far + Vector3(0, 2.9, 0), b + go * 0.4 + Vector3(0, 0.75, 0), 56.0)
		await process_frame
		if i > 754 and i % 2 == 0 or i > 772: await _save()


## The last picture: the sun goes down and the boat sails away.
func weg() -> void:
	_begin("weg", "avond", 210, 14.0)
	var from := Vector3.INF
	for i in 165:
		_tick()
		var b = main.boat
		var f := Boat.dir(b.yaw)
		if i == 12: from = _flat(b.pos - f * 3.0, 1.6)
		if i < 12: continue
		_look(from + Vector3(0, i * 0.03, 0), _flat(b.pos + f * 6.0, 1.2 + i * 0.02), 52.0)
		await process_frame
		if i > 14: await _save()
