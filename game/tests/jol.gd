extends "res://tests/race.gd"
## The sailing dinghy: fastest across the wind, gusts you can ride, and a mast that comes down at every bridge.
const Boat := preload("res://scripts/boat.gd")


func _sails(way: Vector2, turn := 0.0, long := 9.0) -> Boat:
	var b := Boat.new()
	b.type = Boat.TYPES.jol
	b.place(Map.route[404], way.normalized(), 10.0)
	b.open = 1.0
	for i in int(60 * long):
		b.bank = -30.0
		b.yaw = atan2(-way.x, -way.y) if turn == 0.0 else b.yaw
		b.steer = turn * b.windward if b.gust > 0.0 else 0.0
		b._drive(DT)
	return b


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	var w: Vector2 = Map.WIND.normalized()
	var across := Vector2(-w.y, w.x)
	var fast := _sails(across, 0.0, 4.5).speed
	var after := _sails(w, 0.0, 4.5).speed
	var against := _sails(-w, 0.0, 4.5).speed
	check(fast > after and after > against and against > 7.0, "dwars %.1f, voor de wind %.1f, ertegenin %.1f" % [fast, after, against])
	check(_sails(across).windward == -_sails(-across).windward, "de wind komt op de terugweg van de andere kant")
	var good := _sails(across, 0.8)
	check(good.caught == 1 and good.boost > 0.0, "in de vlaag naar de wind sturen geeft vaart")
	var bad_ := _sails(across, -0.8, 7.0)
	check(bad_.caught == 0 and bad_.boost <= 0.0, "ervan af sturen niet")
	main.story.done = {}
	main.all_boats = false
	main._main_menu()
	main._news("jol")
	await process_frame
	check(main.wish == "jol" and main.kind != "jol", "eerst verdienen")
	main.all_boats = true
	main._news("jol")
	await process_frame
	check(main.kind == "jol", "dan kiezen")
	main._page("plank")
	check(main.kind == "boat", "geen plank achter een zeil")
	main._choose("boat", "jol")
	main.play(false)
	main.countdown = 0.0
	check(main.zeil.mast != null and main.zeil.sail.get_parent() == main.zeil.mast, "het tuig zit aan de mast")
	# A whole lap: at the middle of every bridge the mast must be flat.
	var most := 1.0
	var under := 0
	var up := 0.0
	var reach := 0.0
	var pilot := Pilot.new()
	for i in 60 * 100:
		pilot.drive(main.boat, DT)
		main._physics_process(DT)
		main._process(DT)
		reach = maxf(reach, minf((main.crew.who.now.hl as Vector3).distance_to(main.crew.who.now.hip), (main.crew.who.now.hr as Vector3).distance_to(main.crew.who.now.hip)))
		var b := Map.bridge_at(main.boat.pos)
		if not b.is_empty() and main.boat.y < 1.0:
			under += 1
			most = minf(most, main.zeil.fold)
		up = maxf(up, 1.0 - main.zeil.fold)
	check(under > 0 and most > 0.75, "onder %d beelden brug ligt de mast plat (minst %.2f)" % [under, most])
	check(up > 0.97, "daarna staat hij weer")
	check(main._wind_told == 1, "de uitleg over de wind is geweest")
	check(reach < 1.1, "een hand aan de helmstok, dichtbij genoeg (%.2f)" % reach)
	print("KLAAR jol, fouten: %d" % bad)
	quit()
