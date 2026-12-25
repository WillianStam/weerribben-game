extends "res://tests/moods.gd"
## Where does a hitch come from? Sails a while and names every step that takes far longer than usual, with the part that did it.
## -s tests/hapering.gd -- [belt|giethoorn] [ms]

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: Map.go(a[0])
	var most: float = float(a[1]) if a.size() > 1 else 6.0
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	main.set_process(false)
	main.set_physics_process(false)
	for i in 400:
		main._process(DT)
		if i % 20 == 0: await process_frame
	print("nog klaar te zetten: ", main.ready_.left())
	main.play(false)
	var p := Pilot.new()
	p.at = main.route_at
	var worst := 0
	for k in 60 * 100:
		p.drive(main.boat, DT, "clean")
		var parts := {}
		var t0 := Time.get_ticks_usec()
		var b = main.boat
		var l = main.life
		var me := Vector3(b.pos.x, b.y + 1.0, b.pos.y)
		# The heavy ones first and by themselves, so that you see which one it was; the rest is what is left over.
		for q in [
			["verkeer", func(): l.traffic.step(DT, l.clock, b.pos)], ["regatta", func(): l.regatta.step(DT, l.clock, b.pos)], ["gasten", func(): l.guests.step(DT, b, true, false)], ["maat", func(): l.mate.step(DT, b, true)], ["visser", func(): l.fisher.step(DT, b)], ["wouter", func(): l.police.step(DT, b)], ["wacht", func(): l._guard(b)], ["golf stap", func(): l.party.step(DT, l.clock, b.pos, true)], ["feest stap", func(): l.feest.step(DT, b, true)], ["snack", func(): l.snack.step(DT, b)], ["beulake", func(): l.beulake.step(DT, b)], ["fuik", func(): l._fykes(b)], ["langs", func(): for t in l.traffic.near(b.pos, 26.0): l._pass(t, l.Traffic.KINDS[t.kind], b)], ["regatta kijk", func(): l.regatta.look(b)],
			["leven", func(): l.step(DT, true)], ["boot", func(): b.step(DT)], ["jacht", func(): main.pursuit.step(DT)], ["prijzen", func(): main.prizes.step(DT, b)], ["route", func(): main.route_at = Map.nearest_route(b.pos, main.route_at)],
			["spoor", func(): main._trail()], ["wereld", func(): main.world.update(b, main.trail, -1)], ["verkeer beeld", func(): l.traffic.update(DT, b.time, me)], ["vogels", func(): l.birds.update(b, b.time, DT)], ["natuur", func(): l.nature.update(b.time, DT, b.pos)], ["huizen", func(): l.real.update(DT, b.pos, 0.0)], ["feest", func(): l.feest.update(DT, b.time, me)], ["golf", func(): l.party.update(DT, b.time, me)], ["regatta beeld", func(): l.regatta.update(DT, b.time, me)], ["maat beeld", func(): l.mate.update(DT, b)], ["gasten beeld", func(): l.guests.update(DT, b)], ["omslaan", func(): l.capsize.update(DT, b.time)], ["bakens", func(): l.landmarks.update(b.pos, b.speed, b.time, DT)], ["oever", func(): l.shore.update(main.world._env.fog_light_color)], ["beulake beeld", func(): l.beulake.update(DT, b.time)], ["roep", func(): l.shout.update(DT)], ["snack beeld", func(): l.snack.update(DT, b.time, b)], ["wouter beeld", func(): l.police.update(DT, b.time, me, 190.0)], ["visser beeld", func(): l.fisher.update(DT, b.time, me, 150.0)], ["leven beeld", func(): l.update(DT)], ["album", func(): main.hud.album.settle() if b.speed < 5.0 and main.hud.album.waiting() else null], ["bom", func(): main.bom.offer(DT)], ["geluid", func(): main.sound.update(DT, b, "boat", false, true, false, false)], ["radio", func(): main.radio.update(DT, true)],
			["rest", func(): main._process(DT)]]:
			var t := Time.get_ticks_usec()
			q[1].call()
			parts[q[0]] = Time.get_ticks_usec() - t
		var all := Time.get_ticks_usec() - t0
		if all > most * 1000.0:
			worst += 1
			var big: String = parts.keys().reduce(func(x, y): return x if parts[x] > parts[y] else y)
			print("%6.2f s  %5.1f ms  %s %.1f ms  plek %d gasten %s maat %s" % [k * DT, all / 1000.0, big, parts[big] / 1000.0, main.route_at, main.life.guests.state, main.life.mate.state])
		if k % 60 == 0: await process_frame
	print("KLAAR hapering: %d keer boven %.0f ms" % [worst, most])
	quit()
