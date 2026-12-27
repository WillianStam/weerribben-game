extends "res://tests/race.gd"
## The canoe: no engine, faster in rhythm, quiet, and somebody in it who holds the paddle in both hands.
const Boat := preload("res://scripts/boat.gd")
func _lake() -> Boat:
	var b := Boat.new()
	b.type = Boat.TYPES.kanadees
	b.place(Vector2(900, 900), Vector2(0, 1), 0.0)
	return b


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	# The same water for all three: straight on, in time, and with one thumb.
	var gone := []
	var kinds := []
	for how in 3:
		var b := _lake()
		b.pos = main.boat.pos
		var at := b.pos
		b.event.connect(func(k, _p): if how == 1: kinds.append(k))
		var path := 0.0
		var steer := 0.0
		for i in 60 * 12:
			var t := i * DT
			var want := 0.0
			if how == 1: want = (1.0 if int(t / 0.42) % 2 else -1.0) if fmod(t, 0.42) < 0.20 else 0.0
			steer = lerpf(steer, want, 1.0 - exp(-14.0 * DT))
			b.steer = steer
			if how == 2: b.steer = 1.0
			b._drive(DT)
			path += b.speed * DT
		gone.append(path)
		if how == 1: check(b.stroke > 0.9 and b.beats > 10, "op de maat: %.2f, %d slagen" % [b.stroke, b.beats])
		else: check(b.stroke == 0.0, "zonder maat geen extra vaart")
		check(at == b.pos, "alleen de aandrijving gemeten")
	check(gone[1] > gone[0] * 1.15, "peddelen loont: %.0f m tegen %.0f m, en rondjes %.0f m" % [gone[1], gone[0], gone[2]])
	check("Op de maat" in kinds, "en het telt: %s" % [kinds])
	# In the shed, on the water, and somebody in the bow.
	main.story.done = {}
	main.all_boats = false
	main._main_menu()
	main._news("kano")
	await process_frame
	check(main.hud.menus.page == "schuur" and main.wish == "kanadees" and main.kind != "kanadees", "nog niet verdiend, wel te bekijken")
	main.all_boats = true
	main._news("kano")
	await process_frame
	check(main.kind == "kanadees" and main.wish == "", "verdiend: kiezen maar")
	main._page("plank")
	check(main.kind == "boat", "geen plank achter een kano")
	main._choose("boat", "kanadees")
	main.play(false)
	main.countdown = 0.0
	var apart := 0.0
	var reach := 0.0
	var low := 9.0
	for i in 60 * 14:
		main.boat.steer = 0.0
		main._physics_process(DT)
		main._process(DT)
		if i > 60:
			var w = main.crew.who
			apart = maxf(apart, (w.now.hl as Vector3).distance_to(w.now.hr))
			reach = maxf(reach, (w.now.hip as Vector3).distance_to(w.now.hl))
			var blade: Vector3 = main.crew.oar.position + main.crew.oar.basis * Vector3(0, -1.48, 0)
			low = minf(low, blade.y)
	check(main._oars_told == 1, "de uitleg is geweest")
	check(apart < 1.1 and apart > 0.3 and reach < 1.3, "twee handen aan de peddel (%.2f m uit elkaar, %.2f m ver)" % [apart, reach])
	check(low < -0.05 and low > -0.9, "het blad gaat het water in (%.2f)" % low)
	check(main.crew.oar != null and main.crew.motor == null, "geen motor")
	main.boat.stroke = 1.0
	main._process(DT)
	check(main._oars_told == 2, "wie het kan hoeft het niet nog eens te horen")
	check(load("res://scripts/guests.gd").SEATS.has("kanadees"), "voorin is een plaats")
	# A whole lap.
	var r := _lap(0.0)
	check(r.done, "en een ronde is te doen: %.1f s" % r.time)
	print("KLAAR kano, fouten: %d" % bad)
	quit()
