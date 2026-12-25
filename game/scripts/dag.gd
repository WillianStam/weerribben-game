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


func begin() -> void:
	on = true
	over = false
	part = -1
	hour = 0.0
	towed = 0.0
	wishes = 0
	bumps = 0
	splash = 0.0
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
			if mate.state == "": mate.appear(_swim)
			if mate.state == "tow":
				towed += maxf(boat.speed, 0.0) * dt
				if towed >= TOW: _next()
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


func _eat() -> void:
	var mate = main.life.mate
	var name: String = mate.name_()
	if mate.state != "": mate.reset()
	main._on_event("Patat voor iedereen", 400)
	_next()
	main.hud.say("Dat ging erin!", "%s neemt er nog een en komt zwemmend naar het vlot" % name)


func _way() -> void:
	if main.course.on: return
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
	match part:
		1: return "Achter de boot  %d / %d m" % [mini(int(towed / 10.0) * 10, TOW), TOW] if main.life.mate.state == "tow" else PARTS[1][1]
	return PARTS[part][1]


func mark() -> float:
	return snappedf(clampf(5.0 + 0.5 * mini(wishes, 4) + minf(towed / 1000.0, 1.0) + 2.0 * minf(splash / 6.0, 1.0) - 0.25 * mini(bumps, 8), 1.0, 10.0), 0.1)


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
	if wishes > 0: rows.append("%d %s vervuld" % [wishes, "wens" if wishes == 1 else "wensen"])
	rows.append("Nergens tegenaan gevaren" if bumps == 0 else "%d keer ergens tegenaan" % bumps)
	var say := ""
	for q in SAYS:
		if k >= q[0]:
			say = q[1]
			break
	main.hud.menus.day({"mark": k, "best": best, "rows": rows, "say": say, "prints": prints}, main.hud.album, main._share, main.play_day, main._main_menu)
