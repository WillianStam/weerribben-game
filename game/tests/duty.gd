extends SceneTree
## You as the water police. Run: godot --headless --path game -s tests/duty.gd
const Map = preload("res://scripts/map.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0
var bad := 0
var main: Node


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


## care: which part of the time the skipper pays attention.
func shift(care: float, seconds := 240.0, who := []) -> Dictionary:
	main.pursuit.level = "dienst"
	main.play_chase()
	main.countdown = 0.0
	main.set_physics_process(false)
	main.duty.start(who)
	main.boat.speed = 14.0
	var p := Pilot.new()
	p.at = main.route_at
	var r := {"falls": 0, "gone": 0, "jump": 0.0}
	var fall := func(_w): r.falls += 1
	main.boat.crashed.connect(fall)
	var had = null
	var last := Vector2.ZERO
	for i in int(seconds * 60):
		p.drive(main.boat, DT)
		var it = main.duty.it
		if it and main.boat.pos.distance_to(it.pos) < 16.0 and fmod(i * DT, 4.0) < care * 4.0:
			var to: Vector2 = it.pos - main.boat.pos
			main.boat.steer = clampf(-angle_difference(main.boat.vel_yaw, atan2(-to.x, -to.y)) * 2.0, -1.0, 1.0)
		for s in main.duty._soap:
			var rel: Vector2 = s.pos - main.boat.pos
			if care > 0.5 and rel.length() < 7.0: main.boat.jump()
		main.life.step(DT, true)
		main.boat.step(DT)
		main.duty.step(DT)
		main.route_at = Map.nearest_route(main.boat.pos, main.route_at)
		if it and it == had and main.duty.it == it: r.jump = maxf(r.jump, it.pos.distance_to(last))
		had = main.duty.it
		if had: last = had.pos
		if i % 20 == 0: main.duty.update(DT * 20, i * DT, Vector3(main.boat.pos.x, 1, main.boat.pos.y))
		if OS.has_environment("LOG") and i % 60 == 0 and main.duty.it: print("%d s gat %.0f voor %.0f ik %.0f hij %.0f greep %.2f flow %.1f" % [i / 60, main.boat.pos.distance_to(main.duty.it.pos), main.duty.ahead(), main.boat.speed, main.duty.it.speed, main.duty.grip, main.boat.flow])
		if not main.duty.on: break
	main.boat.crashed.disconnect(fall)
	r.count = main.duty.count
	r.time = main.duty.time
	return r


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._choose("boat", "boat")
	var best := 0
	for k in 3:
		var r := shift(1.0)
		print("      oplettend: ", r)
		best = maxi(best, r.count)
		check(r.jump < 1.5, "de vluchter verspringt niet (%.2f m per beeld)" % r.jump)
	check(best >= 4, "met opletten haal je twee sterren: %d aanhoudingen" % best)
	check(not main.started and main.hud.menus.page == "uitslag", "na de dienst komt de uitslag")
	check(main.jacht_medals.get("dienst", 0) > 0, "de sterren worden bewaard")
	# One careless shift can be lucky (1 to 10 arrests): judge the middle one of five.
	var lazy := []
	for k in 5: lazy.append(shift(0.0).count)
	lazy.sort()
	check(lazy[2] < 7, "zonder opletten meestal geen drie sterren: %s" % [lazy])
	# Afterwards your own boat is back, and the police leaves again.
	check(main.duty.aboard, "je vaart de politieboot")
	main._main_menu()
	check(not main.duty.aboard and main.boat.type.name == main.Boat.TYPES.boat.name and main.duty.it == null, "daarna weer je eigen boot")
	main._page("jacht")
	check(main.duty.aboard, "op de pagina Politie ligt de politieboot klaar")
	main.pursuit.level = "dorp"
	main._page("jacht")
	check(not main.duty.aboard, "bij een ander niveau niet")
	print("KLAAR dienst, fouten: ", bad)
	quit()
