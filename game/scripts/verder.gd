extends RefCounted
## Where you were on the water. A phone throws the game away as soon as you do something else for a while; this way you
## go on where you left off, in the middle of a day with your friends too.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Book = preload("res://scripts/boek.gd")


## Only written down in memory; the book itself is saved when you pause or look away.
static func note(main: Node) -> void:
	if not main.started or not main.astray.is_empty() or main.game != "vrij" or main.lesson.on or main.pursuit.on: return
	if main.mode != "boat" and not main.day.on: return
	if main.day.on and (main.day.over or main.day.part < 0): return
	var b = main.boat
	var guests = main.life.guests
	var n := {"place": Map.place, "at": b.pos, "yaw": b.vel_yaw, "score": main.score + main.pending, "mood": main.mood}
	if main.day.on: n.day = main.day.kept()
	elif guests.state == "on": n.guests = [guests._who.size(), guests.to, guests.where]
	Book.open().set_value("last", "verder", n)


static func forget() -> void:
	if Book.open().get_value("last", "verder", {}).is_empty(): return
	Book.open().set_value("last", "verder", {})
	Book.keep()


## What it says on the button; nothing when there is nothing worth going back to.
static func line(main: Node) -> String:
	var n: Dictionary = Book.open().get_value("last", "verder", {})
	if n.is_empty() or not Map.PLACES.has(n.place): return ""
	if n.has("day"): return "Je dag: " + main.day.PARTS[clampi(n.day.part, 0, 4)][0].to_lower().trim_suffix("!")
	return "Vrij varen: " + Map.PLACES[n.place].name


static func go(main: Node) -> void:
	var n: Dictionary = Book.open().get_value("last", "verder", {})
	if line(main) == "":
		main.play(false)
		return
	main.mode = "boat"
	main._set_player()
	main.waters = n.place
	if main._sail_to(n.place, "go_on", []): return
	if n.has("day"): main.play_day(n.day)
	else:
		if main._mood_open(n.mood): main.mood = n.mood
		main.play(false)
	var at: Vector2 = n.at
	if Map.water_distance(at) > -1.6: at = Map.route[Map.nearest_route(at)]
	var way := Boat.dir(n.yaw)
	# With the bow to open water.
	for turn in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
		if range(2, 14, 2).all(func(m): return Map.water_distance(at + way.rotated(turn) * m) < -0.8):
			way = way.rotated(turn)
			break
	main.boat.place(at, way, 6.0)
	main._wet = at
	main.score = n.score
	main.route_at = Map.nearest_route(at)
	main.trail.clear()
	main.world.arrive(at)
	main.life.arrive()
	main.cam.position = Vector3(at.x - way.x * 8.0, 3.6, at.y - way.y * 8.0)
	if n.has("guests"):
		var g = main.life.guests
		g.appear(at, n.guests[0])
		g.board()
		g.to = n.guests[1]
		g.where = n.guests[2]
	if not n.has("day"): main.hud.say("Daar was je weer", Map.PLACES[Map.place].name)
