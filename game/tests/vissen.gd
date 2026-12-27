extends SceneTree
## A rod out of a boat that lies still: striking in time, too early and too late, every kind of fish, and sailing off again.
## Run: godot --headless --path game -s tests/vissen.gd
const DT := 1.0 / 60.0
var bad := 0
var main: Node


func _init() -> void: _run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func until(state: String, most := 12.0) -> float:
	var t := 0.0
	while t < most and main.vissen.state != state:
		main._physics_process(DT)
		t += DT
	return t


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main._choose("boat", "boat")
	main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1}
	main.play(false)
	main.lesson.stop()
	main.countdown = 0.0
	main.gear = 2
	for i in 60: main._physics_process(DT)
	var f = main.vissen
	check(not f.may(main), "op volle vaart geen hengel")
	main.gear = 0
	for i in 300: main._physics_process(DT)
	check(f.may(main), "stapvoets wel (%.1f m/s)" % main.boat.speed)
	main._use()
	check(f.state == "uit" and main.boat.anchored, "hengel uit, boot stil")
	until("wacht")
	main._use()
	check(f.state == "uit", "te vroeg: opnieuw")
	until("beet")
	check(f.state == "beet", "beet")
	until("uit", 3.0)
	check(f.state == "uit" and main.prizes.counts.get("vis", 0.0) == 0.0, "te laat: weg")
	check(main.boat.speed < 0.3, "de boot ligt stil")
	var seen := {}
	var points: int = main.score
	for i in 1000:
		until("beet")
		if f.state != "beet": break
		main._use()
		until("zie", 2.0)
		seen[f.kind] = maxi(seen.get(f.kind, 0), f.cm)
		main._process(DT)
		main._use()
		if seen.size() == f.FISH.size(): break
	check(seen.size() == f.FISH.size(), "alles komt voorbij: %s" % seen)
	check(main.score > points and main.prizes.counts.get("vissoort", 0.0) == 8.0, "punten en acht soorten geteld")
	check(int(main.prizes.counts.get("vis_snoek", 0.0)) == seen.get("snoek", -1), "grootste onthouden")
	# Off again.
	main.boat.anchored = false
	main.gear = 2
	for i in 120: main._physics_process(DT)
	check(not f.on() and not f.visible and main.boat.speed > 5.0, "wegvaren ruimt de hengel op")
	print("KLAAR vissen, fouten: ", bad)
	quit()
