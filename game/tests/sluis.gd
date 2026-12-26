extends SceneTree
## The lock at Zwartsluis: up and down, with a friend behind the boat, straight at a shut gate, and away from the police.
## Run: godot --headless --path game -s tests/sluis.gd
const Map = preload("res://scripts/map.gd")
const Sluis = preload("res://scripts/sluis.gd")
const DT := 1.0 / 60.0
var bad := 0
var main: Node


func _init() -> void: _run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


## Straight down the middle of the lock. Gives [seconds, falls, lowest, highest].
func through(from: float, to: float, limit := 60.0) -> Array:
	var b = main.boat
	var way: float = signf(to - from)
	b.place(Sluis.at(from, 0.0), Map.LOCK_D * way, 6.0)
	var falls := [0]
	var count := func(what):
		falls[0] += 1
		print("      ", what, " bij ", Sluis.along(b.pos))
	b.crashed.connect(count)
	var t := 0.0
	var ends := [9.0, -9.0]
	while t < limit and (Sluis.along(b.pos).x - to) * way < 0.0:
		var p := Sluis.along(b.pos)
		var want: Vector2 = Sluis.at(p.x + way * 9.0, 0.0) - b.pos
		b.steer = clampf(-angle_difference(b.yaw, atan2(-want.x, -want.y)) * 2.4, -1.0, 1.0)
		main.life.step(DT, true)
		b.step(DT)
		main._watch(DT)
		if not main.astray.is_empty(): falls[0] += 1
		if p.x > 3.0 and p.x < 30.0: ends = [minf(ends[0], b.y), maxf(ends[1], b.y)]
		t += DT
		if int(t * 60.0) % 20 == 0:
			main.life.sluis.update(DT * 20.0, t, b)
			await process_frame
	b.crashed.disconnect(count)
	return [t, falls[0], ends[0], ends[1]]


func _run() -> void:
	Map.go("zwartsluis")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main._choose("boat", "boat")
	main.waters = "zwartsluis"
	main.play(false)
	main.countdown = 0.0
	main.score = 500
	var lock = main.life.sluis
	check(Map.wave(Sluis.at(-15.0, 0.0), 0.0) < -0.45 and absf(Map.wave(Sluis.at(45.0, 0.0), 0.0)) < 0.25, "laag voor de sluis, hoog erachter")
	var dry := 0
	for i in range(-20, 50):
		for off in ([-2.2, 0.0, 2.2] if i >= 0 and i <= 33 else [0.0]):
			if Map.water_distance(Sluis.at(i, off)) > -0.8: dry += 1
	check(dry == 0, "ruimte genoeg in de sluis (%d te smal)" % dry)
	var up: Array = await through(-40.0, 60.0)
	check(up[0] < 32.0 and up[1] == 0, "omhoog in %.1f s, %d keer om" % [up[0], up[1]])
	check(up[2] < -0.45 and up[3] > -0.25, "het water tilt je op: van %.2f naar %.2f" % [up[2], up[3]])
	check(main.prizes.counts.get("schut", 0.0) == 1.0 and main.score >= 500 - 50, "tol betaald en geteld")
	var down: Array = await through(75.0, -40.0)
	check(down[0] < 40.0 and down[1] == 0, "omlaag in %.1f s, %d keer om" % [down[0], down[1]])
	check(main.prizes.counts.get("schut", 0.0) == 2.0, "ook terug geteld")
	# From the far side in a hurry: the gate is still shut.
	lock.reset()
	main.boat.place(Sluis.at(Map.LOCK_LONG + 14.0, 0.0), -Map.LOCK_D, 18.0)
	var deep := 99.0
	for i in 60:
		main.life.step(DT, true)
		main.boat.step(DT)
		deep = minf(deep, Sluis.along(main.boat.pos).x)
	check(deep > Map.LOCK_LONG, "dichte deur houdt je tegen (%.1f m)" % (deep - Map.LOCK_LONG))
	# The other boats fit as well.
	for k in main.Boat.TYPES:
		main._choose(k, "boat")
		lock.reset()
		var r: Array = await through(-40.0, 60.0)
		check(r[1] == 0 and r[0] < 34.0, "%s: %.1f s, %d keer om" % [k, r[0], r[1]])
	# With the police behind you the gates are the way out.
	lock.reset()
	main.pursuit.start(2, 4)
	var had: int = main.pursuit.shakes
	await through(-40.0, 60.0)
	check(main.pursuit.shakes == had + 1, "de politie blijft voor de deur liggen")
	print("KLAAR sluis, fouten: ", bad)
	quit()
