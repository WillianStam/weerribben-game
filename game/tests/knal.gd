extends "res://tests/race.gd"
## Midnight on the raft: tapping on the count, being a bit off, drumming, and doing nothing. And the ice that has to give way.


## off: seconds beside the count. every: drum so many times a second instead.
func _count(off: float, every := 0.0, help := 0) -> Array:
	var k = main.knal
	var got := [-1]
	k.begin(func(h): got[0] = h, help)
	var next := 0
	var beat := 0.0
	for i in 60 * 40:
		k.step(DT)
		if not k.on: break
		if k.state != "tel": continue
		if every > 0.0:
			beat += DT
			if beat > every:
				beat = 0.0
				k.press()
		elif off < 5.0 and next < k.CALLS.size() and k.clock >= k.due(next) + off:
			k.press()
			next += 1
	return [got[0], k.sharp]


func _run() -> void:
	Map.go("belt")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.world.mood("oudjaar")
	var many: int = main.knal.CALLS.size()
	var good := _count(0.02)
	check(good == [many, many], "op de tel: %s" % [good])
	var late := _count(0.20)
	check(late[0] == many and late[1] == 0, "een vijfde tel ernaast telt, maar is niet precies: %s" % [late])
	check(_count(0.40)[0] == 0, "te ver ernaast telt niet")
	var none := _count(9.0)
	check(none[0] == 0, "niks doen is nul, en het houdt vanzelf op")
	var drum := _count(0.0, 0.11)
	check(drum[0] < 5, "trommelen helpt niet: %s" % [drum])
	check(_count(0.32, 0.0, 2)[0] == many, "na twee keer verliezen mag het losser")
	# In the story the last night is white, in free roam it is not.
	main.world.late = 1.0
	main.world.mood("oudjaar")
	check(main.world.ijs.on, "in het verhaal ligt er sneeuw en ijs")
	main.world.late = 0.0
	main.world.mood("oudjaar")
	check(not main.world.ijs.on, "vrij varen op oudjaar niet")
	var ways: Array = main.Story.JOBS.filter(func(j): return j.type == "ijs")
	main.world.mood("winter")
	for j in ways:
		var ahead: int = main.world.ijs.fields.filter(func(f): return posmod(Map.nearest_route(f.p) - j.at, Map.route.size()) < 230).size()
		check(ahead >= j.need, "%s: %d velden ijs voor de boeg" % [j.name, ahead])
	print("KLAAR knal, fouten: ", bad)
	quit()
