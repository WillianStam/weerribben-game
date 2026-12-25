extends "res://tests/moods.gd"
## A friend behind the boat: picked up, towed all the way round, thrown off and fetched again. With "beeld": pictures too.
var bad := 0
func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FOUT ", what)
	else: print("OK ", what)

func _tick(p, n: int, style := "clean", slow := false) -> void:
	for i in n:
		main.life.rap = 0.0
		main.life._calm = 99.0
		if main.pursuit.on: main.pursuit.stop()
		p.drive(main.boat, DT, style)
		main.life.step(DT, true)
		main.boat.step(DT)
		if slow: main.boat.speed = minf(main.boat.speed, 7.0)
		main.route_at = p.at
		if look:
			main._process(DT)
			await process_frame

var look := false
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	look = "beeld" in OS.get_cmdline_user_args()
	if not look: main.set_process(false)
	main.set_process(false)
	main.play(false)
	main.world.mood("dag")
	var mate = main.life.mate
	print("plekken: ", mate._spots.size())
	check(mate._spots.size() > 8, "genoeg plekken waar een vriend ligt")
	main.set_physics_process(false)
	# Somebody turns up by themselves.
	await _go(20, 10)
	var p := Pilot.new()
	p.at = 20
	for k in 40:
		if mate.state != "": break
		await _tick(p, 30)
	check(mate.state == "wait", "er ligt vanzelf iemand te wachten: %s" % mate.state)
	var tot := {"tow": 0.0, "falls": 0, "trucs": 0, "gras": 0, "opgehaald": 0}
	var worst := 0.0
	var why := {}
	for at in ([100, 400] if look else [30, 100, 160, 230, 330, 420, 520, 600]):
		await _go(at, 10)
		p.at = at
		var before: float = main.prizes.counts.get("vriend", 0)
		mate.appear(main.boat.pos + Boat.dir(main.boat.yaw) * 14.0, tot.falls % 5)
		if look:
			await _tick(p, 20, "clean", true)
			await _shot("maat%d_wacht" % at)
		await _tick(p, 130, "clean", true)
		if mate.state == "tow": tot.opgehaald += 1
		var got := false
		for i in 1500:
			await _tick(p, 1)
			if look and i in [60, 150, 240, 330]: await _shot("maat%d_%d" % [at, i])
			if look and mate._air and not mate._trick.is_empty() and mate._air_t > 0.25 and not got:
				got = true
				await _shot("maat%d_truc" % at)
			if mate.state != "tow":
				if mate.state == "fly":
					why[main.hud.labels.message.text] = why.get(main.hud.labels.message.text, 0) + 1
					if look:
						await _tick(p, 12)
						await _shot("maat%d_val" % at)
					tot.falls += 1
				break
			tot.tow += DT
			worst = maxf(worst, Vector2(mate.pos).distance_to(main.boat.pos))
		tot.trucs += int(main.prizes.counts.get("vriend", 0) - before)
	print(tot, "  verste ", worst, "  ", why)
	if not look:
		check(tot.opgehaald >= 7, "rustig langsvaren is genoeg om iemand op te halen: %d van 8" % tot.opgehaald)
		check(tot.tow > 8 * 9.0, "blijft er gemiddeld lang genoeg achter hangen: %.0f s" % (tot.tow / 8.0))
		check(worst < 14.0, "het touw rekt niet: %.1f m" % worst)
		check(tot.trucs >= 4, "doet onderweg trucs: %d" % tot.trucs)
		# Too fast past somebody does not work.
		await _go(100, 30)
		mate.appear(main.boat.pos + Boat.dir(main.boat.yaw) * 10.0)
		p.at = 100
		await _tick(p, 60)
		check(mate.state == "wait", "te hard langs: geen touw")
		# After a fall you can fetch them.
		mate.state = "tow"
		mate.fall("Bonk!")
		await _tick(p, 90)
		check(mate.state == "swim", "ligt na een val in het water: %s" % mate.state)
		check(Map.water_distance(mate.pos) < -0.3, "en niet op het gras")
		mate._t = 2.0
		main.boat.place(mate.pos + Vector2(3, 0), Vector2(1, 0), 5.0)
		main.life.step(DT, true)
		check(mate.state == "tow", "en is weer op te halen")
		main.pursuit.on = true
		main.life.mate.step(DT, main.boat, false)
		check(mate.state != "tow", "laat los als de politie komt")
	print("KLAAR maat, fouten: %d" % bad)
	quit()
