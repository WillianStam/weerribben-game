extends SceneTree
## Sailing on from Belt-Schutsloot over the Beulakerwijde to Giethoorn and all the way back, without the menu. -s tests/doorvaar.gd
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Nav = preload("res://scripts/nav.gd")
const DT := 1.0 / 60.0
var main: Node
var bad := 0
var had := 0


func _init() -> void: _run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("OK    " if ok else "FOUT  ", what)
	if not ok: bad += 1


## Steps over the water to the goal, for every cell. Narrow water costs more.
func field(goal: Vector2) -> PackedInt32Array:
	var f := PackedInt32Array()
	f.resize(Nav.nx * Nav.nz)
	f.fill(-1)
	var list: Array[int] = [Nav.afloat(goal, 8)]
	f[list[0]] = 0
	var at := 0
	while at < list.size():
		var c := list[at]
		at += 1
		for w in Nav.WAYS:
			var n: int = c + w.x + w.y * Nav.nx
			if n < 0 or n >= f.size() or absi(n % Nav.nx - c % Nav.nx) > 1 or f[n] >= 0 or Nav._bytes[n * 4] == 0 or Nav.room(n) < 1.6: continue
			f[n] = f[c] + 1
			list.append(n)
	return f


func sail(to: String, limit: float) -> void:
	var goal := Vector2.ZERO
	for e in main.life.passage.exits:
		if e.to == to: goal = e.at + e.out * 12.0
	var f := field(goal)
	var falls := [0]
	main.boat.crashed.connect(func(w):
		falls[0] += 1
		if falls[0] < 6: print("      ", w, main.boat.pos.round(), " vaart ", snappedf(main.boat.speed, 0.1)))
	var t := 0.0
	while t < limit and main.started:
		var b = main.boat
		if not main.astray.is_empty():
			main._bring_back(DT)
			t += DT
			continue
		main._watch(DT)
		var c := Nav.afloat(b.pos, 8)
		var look := 3 + int(b.speed * 0.13)
		for k in look:
			var best := c
			for w in Nav.WAYS:
				var n: int = c + w.x + w.y * Nav.nx
				if n >= 0 and n < f.size() and f[n] >= 0 and (f[best] < 0 or f[n] < f[best]): best = n
			c = best
		var want: Vector2 = Nav.place(c) - b.pos if f[c] > 0 else goal - b.pos
		var turn := angle_difference(lerp_angle(b.yaw, b.vel_yaw, 0.35), atan2(-want.x, -want.y))
		b.steer = lerpf(b.steer, clampf(-turn * 2.4, -1.0, 1.0), 1.0 - exp(-14.0 * DT))
		b.brake = absf(turn) > 0.75
		main.life.step(DT, true)
		b.step(DT)
		had = main.score
		main.life.passage.step(b.pos)
		t += DT
		if int(t * 60) % 30 == 0:
			main._process(DT)
			await process_frame
	check(not main.started, "%s -> %s: %.0f s varen, %d keer om" % [Map.place, to, t, falls[0]])


func arrive(to: String, from: String) -> void:
	for i in 1500:
		await process_frame
		if current_scene and current_scene != main and current_scene.is_node_ready(): break
	check(current_scene != main and Map.place == to, "aangekomen: " + Map.PLACES[to].name)
	main = current_scene
	main.set_physics_process(false)
	main.set_process(false)
	var b = main.boat
	check(main.started and main.game == "vrij" and not main.menu_open, "vaart meteen door, %.0f km/u" % (b.speed * 3.6))
	check(Map.water_distance(b.pos) < -3.0 and b.pos.distance_to(main.life.passage.arrival(from)[0]) < 14.0, "op het water bij de goede ingang")
	check(main.score >= had and had > 0, "punten gaan mee")


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	for i in 5: await process_frame
	main = current_scene
	main.set_physics_process(false)
	main.set_process(false)
	main._choose("boat", "boat")
	main.play(false)
	main.boat.place(Map.route[320], Map.route[323] - Map.route[320], 14.0)
	var at := "belt"
	for to in ["zwartsluis", "belt", "beulaker", "kalenberg", "beulaker", "giethoorn", "beulaker", "belt"]:
		main.score = 1234
		await sail(to, 200.0)
		if main.started: break
		await arrive(to, at)
		at = to
	print("KLAAR doorvaar, fouten: ", bad)
	quit()
