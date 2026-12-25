extends Node
## A whole day on the water, the way it goes in summer: fetch your friends, somebody on the plank, chips at De Natte Hap,
## off the board of the raft, and home with the low sun. The light moves along with the day. No clock and nothing to lose;
## at the end there are the photos, and a mark.

const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/map.gd")
const Feest = preload("res://scripts/feest.gd")
const Snack = preload("res://scripts/snack.gd")
## name, what to do, how late it is by then (0: early morning, 1: the sun is nearly down)
const PARTS := [
	["Ochtend", "Haal je vrienden op", 0.10],
	["Het water op", "Trek er een %d meter achter de boot" % TOW, 0.32],
	["Trek!", "Leg aan bij De Natte Hap", 0.50],
	["Middag", "Doe een bommetje van het grote vlot", 0.68],
	["Naar huis", "Breng iedereen naar huis, voor het donker is", 1.0],
]
const TOW := 500
## Seconds that you hang behind the boat yourself, halfway through the day.
const RIDE := 45.0
const PACE := 0.0085      # of the day, per second
const SAYS := [
	[9.0, "Zo'n dag, daar teer je een hele winter op."], [7.5, "Zand in de boot, zon op je neus. Goed gedaan."],
	[6.0, "Iedereen is weer thuis. Dat is het belangrijkste."], [0.0, "Nat, moe en een blauwe plek. Een echte zomerdag."],
]

var main: Node
var on := false
## Everybody is ashore; the page with the photos is on its way.
var over := false
var part := 0
var hour := 0.0
var towed := 0.0
var wishes := 0
var bumps := 0
var splash := 0.0
var prints: Array = []
## You are on the board and your friends are in the boat.
var riding := false
var ridden := 0.0
var tricks := 0
## The cloth that comes across when you change places: seconds, and what to do when it covers everything.
var _cloth: ColorRect
var _cloth_t := -1.0
var _under: Callable
var _plank := ""
var _home := Vector2.ZERO
var _last := Vector2.ZERO
var _swim := Vector2.ZERO
var _t := 0.0
var _still := 0.0
var _look := 0.0
var _been := false
var _had: Array = []
var _shown := -1.0


func setup(new_main: Node) -> void:
	main = new_main
	_cloth = ColorRect.new()
	_cloth.color = Look.TEAL
	_cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloth.visible = false
	_cloth.set_anchors_preset(Control.PRESET_FULL_RECT)
	var word := Look.label("Wisselen!", 64)
	word.set_anchors_preset(Control.PRESET_FULL_RECT)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cloth.add_child(word)
	main.hud.add_child(_cloth)


func begin() -> void:
	on = true
	over = false
	part = -1
	hour = 0.0
	towed = 0.0
	wishes = 0
	bumps = 0
	splash = 0.0
	ridden = 0.0
	tricks = 0
	riding = false
	_shown = -1.0
	var album = main.hud.album
	album.settle()
	_had = album.photos.map(func(q): return q.file)
	var guests = main.life.guests
	var ahead: Vector2 = Map.route[(main.route_at + 38) % Map.route.size()]
	_home = _nearest(guests._quays, func(q): return q.distance_to(ahead))
	# At the end of the day the first houses you come to, with the sun over the lake behind you.
	_last = _nearest(guests._quays, func(q): return q.distance_to(Map.route[364]))
	# Somewhere on the way to the chips there is somebody in the water.
	_swim = _nearest(main.life.mate._spots, func(q): return q.distance_to(_home) + q.distance_to(Snack.at) + (900.0 if q.distance_to(_home) < 130.0 or q.distance_to(Snack.at) < 160.0 else 0.0) + (0.0 if Map.water_distance(q) < -4.0 else 400.0))
	main.life._calm = 9999.0
	main.hud.chores.hide_now()
	_light()
	_next()


func stop() -> void:
	if not on: return
	on = false
	_cloth.visible = false
	_cloth_t = -1.0
	if riding:
		# Stopped while you were still behind the boat: that was only for today.
		riding = false
		main.beside.stop()
		main.plank = _plank
		main.mode = "boat"
		main._set_player()
	main.life._calm = 0.0


static func _nearest(list: Array, far: Callable) -> Vector2:
	var best: Vector2 = list[0]
	var least := INF
	for q in list:
		var d: float = far.call(q)
		if d < least:
			least = d
			best = q
	return best


func _next() -> void:
	part += 1
	_t = 0.0
	_still = 0.0
	_been = false
	main.course.stop()
	var guests = main.life.guests
	if part == 0: guests.appear(_home, 3)
	if part == 1: main.life.mate.appear(_swim)
	guests.to = place()
	guests.where = ["", "", "De Natte Hap", "het grote vlot", "huis"][part]
	main.hud.praise.praise(PARTS[part][0], PARTS[part][1], [Color(0.96, 0.62, 0.20), Look.TEAL, Look.ORANGE, Color(0.16, 0.52, 0.72), Color(0.86, 0.36, 0.24)][part], 24)
	main.sound.one("finish" if part > 0 else "beep", 1.25, 0.5)


## Where the arrow points.
func place() -> Vector2:
	match part:
		1: return main.life.mate.pos if main.life.mate.state in ["wait", "swim", "fly"] else Snack.at
		2: return Snack.at
		3: return Feest.MID + Vector2(0.0, 13.0)
	return _home if part < 4 else _last


## Only at the very end does everybody get off.
func may_land() -> bool: return part == 4


func bump() -> void: bumps += 1
func wish() -> void: wishes += 1


## Back from the diving board.
func jumped(metres: float) -> void:
	if not on: return
	splash = maxf(splash, metres)
	if part == 3: _next()


func step(dt: float) -> void:
	if not on or over: return
	_t += dt
	hour = move_toward(hour, PARTS[part][2], PACE * dt)
	_look -= dt
	if _look <= 0.0:
		_look = 0.4
		_light()
		_way()
	_pull_cloth(dt)
	if riding:
		_behind(dt)
		return
	var boat = main.boat
	var guests = main.life.guests
	var mate = main.life.mate
	if part > 0 and guests.state == "":
		# Whoever fell out is simply back: today nobody is left behind.
		guests.appear(boat.pos, 3)
		guests.board()
	match part:
		0:
			if guests.state == "on": _next()
			elif guests.state == "": guests.appear(_home, 3)
		1:
			if mate.state == "" and _cloth_t < 0.0: mate.appear(_swim)
			if mate.state == "tow":
				towed += maxf(boat.speed, 0.0) * dt
				if towed >= TOW and _cloth_t < 0.0 and not boat.airborne: _change(_get_on)
		2:
			if mate.state == "tow": towed += maxf(boat.speed, 0.0) * dt
			if boat.pos.distance_to(Snack.at) < 18.0 and absf(boat.speed) < 8.0:
				_still += dt
				if _still > 0.5 and not _been:
					_been = true
					guests.caption = "Vijf keer patat en een kroket."
					guests._photo(boat)
				if _still > 2.4: _eat()
		3:
			var d: float = boat.pos.distance_to(Feest.MID)
			if d < 26.0: _been = true
			# Not in the mood for a swim: that is fine too.
			if _been and d > 75.0: _next()
		4:
			if not _been and hour > 0.84 and guests.state == "on" and boat.speed > 5.0 and Map.water_distance(boat.pos) < -5.0:
				_been = true
				guests.caption = "Niemand wilde naar huis."
				guests._photo(boat)


func _change(what: Callable) -> void:
	_under = what
	_cloth_t = 0.0
	main.sound.one("whoosh", 0.8, 0.8)


func _pull_cloth(dt: float) -> void:
	if _cloth_t < 0.0: return
	var was := _cloth_t
	_cloth_t += dt
	_cloth.visible = true
	_cloth.modulate.a = smoothstep(0.0, 0.30, _cloth_t) * (1.0 - smoothstep(0.75, 1.15, _cloth_t))
	# Everything is covered: now it may take a moment.
	if was < 0.36 and _cloth_t >= 0.36: _under.call()
	if _cloth_t > 1.15:
		_cloth_t = -1.0
		_cloth.visible = false


## Your turn. Whoever you pulled hangs beside you, and the others sit in your boat with one of them at the helm.
func _get_on() -> void:
	var mate = main.life.mate
	var friend: int = mate.who
	if mate.state != "": mate.reset()
	main.course.stop()
	_plank = main.plank
	var here: Vector2 = main.boat.pos
	main.plank = "kneeboard"
	main.mode = "board"
	main.trail.clear()
	main._set_player()
	var near := 0
	for i in Map.circuit.size():
		if Map.circuit[i].distance_squared_to(here) < Map.circuit[near].distance_squared_to(here): near = i
	main.boat.from = near * 4.0
	main.boat.place(Vector2.ZERO, Vector2.ZERO, 11.0)
	_move()
	riding = true
	ridden = 0.0
	tricks = 0
	_been = false
	main.race_time = 0.0
	main.beside.begin(friend)
	main.life.guests.appear(main.boat.pos, 3)
	main.life.guests.board()
	main.hud.praise.praise("Nu jij!", "Stuur over de golf, spring en veeg", Look.ORANGE, 24)


## And back to the helm, where the boat happens to be.
func _get_off() -> void:
	var at: Vector2 = main.boat.tow_pos
	var way: float = main.boat.tow_yaw
	tricks = main.beside.done
	riding = false
	main.beside.stop()
	main.plank = _plank
	main.mode = "boat"
	main.trail.clear()
	main._set_player()
	main.boat.place(at, Vector2(-sin(way), -cos(way)))
	main.boat.skill = main._skill()
	main._wet = at
	_move()
	main.life.guests.appear(at, 3)
	main.life.guests.board()
	_next()


func _move() -> void:
	var b = main.boat
	main.world.arrive(b.pos)
	var f := Vector2(-sin(b.vel_yaw), -cos(b.vel_yaw))
	main.cam.position = Vector3(b.pos.x - f.x * 7.0, 3.0, b.pos.y - f.y * 7.0)
	main.route_at = Map.nearest_route(b.pos)


func _behind(dt: float) -> void:
	var b = main.boat
	main.beside.step(dt)
	ridden += dt
	if _cloth_t < 0.0 and not _been and ridden > 8.0 and b.airborne and b.y > 1.1 and b.immune <= 0.0:
		_been = true
		var from: Vector3 = main.tow_node.global_transform * ((b.type.tow as Vector3) + Vector3(0.6, 1.1, 0.0))
		main.sound.one("click", 0.7)
		main.hud.album.take(from, Vector3(b.pos.x, b.y + 0.8, b.pos.y), 24.0, "Heel even los van het water.")
	if ridden > RIDE and _cloth_t < 0.0 and not b.airborne and b.immune <= 0.0: _change(_get_off)


func _eat() -> void:
	var mate = main.life.mate
	var name: String = mate.name_()
	if mate.state != "": mate.reset()
	main._on_event("Patat voor iedereen", 400)
	_next()
	main.hud.say("Dat ging erin!", "%s neemt er nog een en komt zwemmend naar het vlot" % name)


func _way() -> void:
	if riding or main.course.on: return
	var to := place()
	if to.distance_to(main.boat.pos) > 40.0: main.course.begin(to)


## Where the swimmer is changes, and then where they want to go: the line follows.
func again() -> void: main.course.stop()


func _light() -> void:
	# In small steps: the eye does not see them and the phone does not feel them.
	var k := snappedf(hour, 0.0125)
	if k == _shown: return
	_shown = k
	if k < 0.3: main.world.between("ochtend", "dag", k / 0.3)
	elif k < 0.6: main.world.between("dag", "dag", 0.0)
	else: main.world.between("dag", "avond", (k - 0.6) / 0.4)


func line() -> String:
	if part < 0: return ""
	if riding: return "Achter de boot  nog %d s" % maxi(0, ceili(RIDE - ridden))
	match part:
		1: return "Achter de boot  %d / %d m" % [mini(int(towed / 10.0) * 10, TOW), TOW] if main.life.mate.state == "tow" else PARTS[1][1]
	return PARTS[part][1]


func mark() -> float:
	return snappedf(clampf(5.0 + 0.5 * mini(wishes + tricks, 4) + minf(towed / 1000.0, 1.0) + 2.0 * minf(splash / 6.0, 1.0) - 0.25 * mini(bumps, 8), 1.0, 10.0), 0.1)


## Everybody is home.
func done() -> void:
	if over: return
	over = true
	var k := mark()
	var best: float = main.prizes.counts.get("dagcijfer", 0.0) / 10.0
	main.prizes.add("dag")
	main.prizes.most("dagcijfer", roundi(k * 10.0))
	main._on_event("Een hele dag", int(k * 100.0))
	main._bank()
	main.prizes.save()
	# A moment to see them jump off, and the last print come by.
	await get_tree().create_timer(1.6).timeout
	if not on or main.menu_open: return
	main.hud.album.settle()
	main.hud.album.hide_now()
	prints = main.hud.album.photos.filter(func(q): return q.file not in _had)
	main.started = false
	main.resting = false
	main.menu_open = true
	main.hud.menu_open(true)
	main.sound.one("finish", 1.0)
	var rows := []
	if towed > 0.0: rows.append("%d meter achter de boot" % (int(towed / 10.0) * 10))
	if splash > 0.0: rows.append(("Bommetje van %.1f meter" % splash).replace(".", ","))
	if tricks > 0: rows.append("%d %s van je vriend nagedaan" % [tricks, "truc" if tricks == 1 else "trucs"])
	if wishes > 0: rows.append("%d %s vervuld" % [wishes, "wens" if wishes == 1 else "wensen"])
	rows.append("Nergens tegenaan gevaren" if bumps == 0 else "%d keer ergens tegenaan" % bumps)
	var say := ""
	for q in SAYS:
		if k >= q[0]:
			say = q[1]
			break
	main.hud.menus.day({"mark": k, "best": best, "rows": rows, "say": say, "prints": prints}, main.hud.album, main._share, main.play_day, main._main_menu)
