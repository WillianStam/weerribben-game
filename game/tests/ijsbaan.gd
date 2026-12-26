extends SceneTree
## The rink: only there in winter, on dry land and clear of everything; you slide on it, you can turn all the way round,
## somebody jumps aside, and you always get back in the water.
## godot --headless --path game -s tests/ijsbaan.gd
const Map = preload("res://scripts/map.gd")
const DT := 1.0 / 60.0
var main: Node
var bad := 0


func _init() -> void: _run.call_deferred()


func _say(ok: bool, what: String) -> void:
	print("OK    " if ok else "FOUT  ", what)
	if not ok: bad += 1


func _run() -> void:
	for place in ["belt", "giethoorn", "kalenberg", "zwartsluis", "beulaker"]:
		if main: main.queue_free()
		await process_frame
		Map.go(place)
		main = load("res://main.tscn").instantiate()
		root.add_child(main)
		main.set_physics_process(false)
		main.set_process(false)
		main.sound.on = false
		main.lesson.known = {"varen": true}
		main._choose("boat", "boat")
		if place != "belt": main.waters = place
		main.play(false)
		main.countdown = 0.0
		main.racing = true
		var w = main.world
		w.mood("winter")
		var b = w.baan
		if place == "beulaker":
			_say(not b.visible and Map.rink.is_empty(), "op het meer ligt er geen")
			continue
		_say(b.visible and not Map.rink.is_empty(), "%s: hij ligt er in de winter, %s" % [place, b.mid.round()])
		if not b.visible: continue
		var dry := 99.0
		for i in 24:
			var p: Vector2 = b._round(i * TAU / 24.0)
			dry = minf(dry, Map.water_distance(b.mid + b._d * p.x + b._o * p.y))
		_say(dry > 0.4, "%s: overal droog, krapste punt %.1f m van het water" % [place, dry])
		_say(w.cows_near(b.mid, 999.0) == 0, place + ": de koeien staan op stal")
		if place in ["belt", "kalenberg"]: _slide(b, place)
		w.mood("dag")
		_say(not b.visible and Map.rink.is_empty(), place + ": in de zomer is het gewoon wei")
	print("KLAAR ijsbaan, fouten: %d" % bad)
	quit(1 if bad else 0)


func _slide(b, place: String) -> void:
	var boat = main.boat
	var said := []
	b.entered.connect(func(): said.append("in"))
	b.turned.connect(func(): said.append("rond"))
	b.dodged.connect(func(_at): said.append("opzij"))
	boat.place(b.mid - b._o * (b.HALF.y + 5.5) - b._d * 9.0, b._o + b._d * 0.6, 15.0)
	var on := 0.0
	var fast := 0.0
	var t := 0.0
	var least := 99.0
	while t < 20.0:
		t += DT
		main.controls.clear()
		if t > 0.7 and t < 5.0: main.controls.press(0, main.controls.size * Vector2(0.12, 0.8))
		# Straight at whoever sits on the ice.
		main._physics_process(DT)
		b.update(boat, boat.time, DT)
		if Map.icy(boat.pos) and boat.on_land:
			on += DT
			fast = maxf(fast, boat.speed)
		if boat.bank < -1.5 and on > 0.5: break
	_say("in" in said and on > 1.5, "%s: %.1f s op het ijs, topsnelheid %d km/u" % [place, on, int(fast * 5.0)])
	_say("rond" in said, place + ": een hele pirouette kan")
	_say(t < 20.0, "%s: na %.1f s weer in het water" % [place, t])
	for s in b.skaters: least = minf(least, (s.p as Vector2).length())
	# Head on into somebody: they slide off on their back, get up and skate on.
	said.clear()
	var who: Dictionary = b.skaters[6]
	var at: Vector2 = b._round(who.u, who.lane)
	var spot: Vector2 = b.mid + b._d * at.x + b._o * at.y
	boat.place(spot - b._d * 7.0, b._d, 8.0)
	for i in 240:
		main.controls.clear()
		main._physics_process(DT)
		b.update(boat, boat.time, DT)
	_say("opzij" in said, place + ": wie in de weg zit glijdt opzij")
	boat.place(Map.route[0], Map.route[3] - Map.route[0], 5.0)
	for i in 200: b.update({"pos": b.mid, "speed": 0.0, "vel_yaw": 0.0, "yaw": 0.0, "on_land": false}, i * DT, DT)
	_say(b.skaters.all(func(s): return s.down <= 0.0), place + ": en iedereen staat weer")
