extends SceneTree
## New Year's Eve: the churns stand dry, bang when you pass, the ball can be caught, midnight comes once, and it costs little.
const Map = preload("res://scripts/map.gd")
const DT := 1.0 / 60.0
var bad := 0
var main: Node


func _init() -> void: _run.call_deferred()


func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("OK    " if good else "FOUT  ", what)


func _run() -> void:
	for a in OS.get_cmdline_user_args(): Map.go(a)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_physics_process(false)
	main.set_process(false)
	main.sound.on = false
	main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1}
	main.waters = Map.place
	main.all_boats = true
	var j = main.world.jaar
	check(not j.on and j.sites.is_empty(), "gewoon is er niets")
	main.mood = "oudjaar"
	main._choose("boat", "boat")
	main.mood = "oudjaar"
	main.play(false)
	main.lesson.stop()
	main.countdown = 0.0
	# The lap over the Beulakerwijde hardly comes near a dry bank.
	var least: int = 2 if Map.place == "beulaker" else 4
	check(j.on and j.sites.size() >= least, "genoeg melkbussen: %d" % j.sites.size())
	var apart := true
	for a in j.sites.size():
		for b in a: apart = apart and j.sites[a].p.distance_to(j.sites[b].p) > 30.0
	check(apart, "niet op een kluitje")
	check(j.sites.all(func(s): return Map.water_distance(s.p) > 1.0 and Map.water_distance(s.p) < 6.0), "op de kant, vlak bij het water")
	check(main._rockets() and not main.vissen.may(main), "een krat vuurpijlen, geen hengel")
	var seen := {"tel": 0, "nul": 0, "knal": 0, "kop": 0, "pijl": 0}
	j.counting.connect(func(_n): seen.tel += 1)
	j.midnight.connect(func(): seen.nul += 1)
	j.bang.connect(func(_f, _p): seen.knal += 1)
	j.header.connect(func(): seen.kop += 1)
	j.rocket.connect(func(): seen.pijl += 1)
	main._use()
	main._use()
	check(seen.pijl == 1, "een voor een")
	var boat = main.boat
	var most := 0
	var all := 0
	var n := 0
	# Once around, a minute and a half.
	for i in 60 * 90:
		var at: float = i * DT * 18.0 / 4.0 + 20.0
		var k := int(at) % Map.route.size()
		var p: Vector2 = Map.route[k].lerp(Map.route[(k + 1) % Map.route.size()], at - floorf(at))
		var d := Map.route[(k + 1) % Map.route.size()] - Map.route[k]
		boat.pos = p
		boat.y = 0.0
		boat.speed = 18.0
		boat.vel_yaw = atan2(-d.x, -d.y)
		var t0 := Time.get_ticks_usec()
		j.update(DT, i * DT, boat, true)
		var t1 := Time.get_ticks_usec() - t0
		most = maxi(most, t1)
		all += t1
		n += 1
	check(seen.tel == 10 and seen.nul == 1, "aftellen en een keer middernacht")
	check(seen.knal >= least / 2, "%d knallen, %d keer een kopbal" % [seen.knal, seen.kop])
	print("      gemiddeld %.0f us, hoogste %.1f ms" % [float(all) / n, most / 1000.0])
	check(float(all) / n < 250.0, "het kost weinig")
	# Hold still where it comes down.
	j._fly = {"from": Vector3(boat.pos.x + 9, 1, boat.pos.y), "to": Vector3(boat.pos.x, 0.3, boat.pos.y), "t": 0.0}
	var was: int = seen.kop
	for i in 120: j._flying(DT, boat)
	check(seen.kop == was + 1, "kopbal")
	main.world.mood("dag")
	check(not j.on and not j.visible, "en overdag is het voorbij")
	main.mood = "oudjaar"
	main.play(false)
	check(j.clock == 0.0, "opnieuw beginnen telt opnieuw af")
	print("KLAAR jaar, fouten: %d" % bad)
	quit()
