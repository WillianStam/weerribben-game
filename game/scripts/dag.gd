extends Node
## A whole day on the water, the way it goes in summer: fetch your friends, somebody on the plank, chips at De Natte Hap,
## off the board of the raft, and home with the low sun. The light moves along with the day. No clock and nothing to lose;
## at the end there are the photos, and a mark.

const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/map.gd")
const Feest = preload("res://scripts/feest.gd")
const Snack = preload("res://scripts/snack.gd")
const Mate = preload("res://scripts/mate.gd")
const World = preload("res://scripts/world.gd")
const Verder = preload("res://scripts/verder.gd")
const Vuur = preload("res://scripts/vuur.gd")
const Tent = preload("res://scripts/tent.gd")
## name, what to do, how late it is by then (0: early morning, 1: the sun is nearly down)
const PARTS := [
	["Ochtend", "Haal je vrienden op", 0.10],
	["Het water op", "Trek er een %d meter achter de boot" % TOW, 0.32],
	["Trek!", "Leg aan bij De Natte Hap", 0.50],
	["Middag", "Doe een bommetje van het grote vlot", 0.68],
	["Naar huis", "Breng iedereen naar huis, voor het donker is", 1.0],
]
## No two days running are the same: [name, forecast, what to do in the afternoon, the board you get]
const SORTS := {
	"vlot": ["Zon", "Weerbericht: zon, en warm genoeg om te springen.", "Doe een bommetje van het grote vlot", "kneeboard"],
	"bui": ["Een bui", "Weerbericht: zon, later kans op een bui.", "Een bui! Schuil met zijn allen onder de brug", "band"],
	"dier": ["Mist", "Weerbericht: mist in de ochtend, daarna stil en helder. Goed weer om dieren te kijken.", "Zoek een %s en vaar er rustig langs", "wakeboard"],
	"twee": ["Twee boten", "Weerbericht: mooi vaarweer. Een van je vrienden heeft vandaag een eigen boot bij zich.", "Wees eerder bij het vlot dan %s", "plank"],
	"hitte": ["Hitte", "Weerbericht: 33 graden en geen wolk. Neem een emmer mee.", "Watergevecht! Gooi %d boten drijfnat", "wakeboard"],
	"brug": ["Brugspringen", "Weerbericht: 28 graden. De hoge brug staat al vol met natte voetstappen.", "Leg stil voor de hoge brug", "band"],
	"tent": ["Kamperen", "Weerbericht: droog tot morgenochtend. Neem een tent mee, en iemand die weet hoe dat ding werkt.", "Leg aan bij het veldje en zet de tent op", "kneeboard"],
	"stil": ["Windstil", "Weerbericht: geen zuchtje wind. Het water is een spiegel, zonde om er doorheen te varen.", "Leg stil op open water en win met keilen van %s", "kneeboard"],
	"kou": ["IJskoud", "Weerbericht: vorst en zon. Wie durft de nieuwjaarsduik?", "Nieuwjaarsduik! Een bommetje van het grote vlot", "band"],
}
## What stands still long enough for a boat full of friends.
const ANIMALS := ["ooievaar", "ree"]
const TOW := 500
## So many boats to soak on a hot day.
const SOAK := 3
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
var _word: Label
var _under: Callable
var _plank := ""
var sort := "vlot"
## Who is there today, by their number in mate.gd: three in the boat and one in the water.
var group: Array = [0, 1, 2]
var swimmer := 3
## And one with a boat, on some days.
var other = preload("res://scripts/twee.gd").new()
## How hard it rains, 0 to 1, and whether you found a roof.
var rain := 0.0
var dry := false
var spotted := false
## On a hot day: how often you got wet yourself, and how many boats you got.
var hits := 0
## The kind of day that somebody asked for, or "".
var asked := ""
var soaked := 0
## Where the engine goes off.
var _far := Vector2.ZERO
## On a day without wind: how often your stone bounced, and that of your friend.
var stones: Array = [0, 0]
## Fields of ice you broke through.
var ice := 0
var _bridge: Array = []
## The bridge with a railing to jump off: [bridge, foot of the railing, way out].
var _spot: Array = []
## Sleeping out: [the dry place, from the water to the land], where the boat lies, how straight the tent stood, and whether it is the next day.
var tent := Tent.new()
var _camp: Array = []
var _moor := Vector2.ZERO
var straight := -1.0
var next_day := false
var _mark := 0.0
var _best := 0.0
var _animal := {}
## On the water, as close to the animal as you can get.
var _view := Vector2.ZERO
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
	_word = word
	word.set_anchors_preset(Control.PRESET_FULL_RECT)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cloth.add_child(word)
	main.hud.add_child(_cloth)
	new_main.add_child(other)
	new_main.add_child(tent)
	tent.visible = false
	other.over_line.connect(_in)
	new_main.world.ijs.broke.connect(func(first): if on and first: ice += 1)


## What has to be remembered to go on later.
func kept() -> Dictionary:
	return {"sort": sort, "part": 2 if riding else part, "hour": hour, "towed": towed, "wishes": wishes, "bumps": bumps, "splash": splash, "ridden": ridden, "tricks": tricks, "spotted": spotted, "wet": hits, "soaked": soaked, "stones": stones, "straight": straight, "ice": ice, "group": group, "swimmer": swimmer, "other": other.who, "had": _had, "animal": _animal.get("kind", "")}


## kept: a day you were in the middle of.
func begin(kept := {}) -> void:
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
	ice = 0
	riding = false
	_shown = -1.0
	sort = kept.get("sort", next_sort())
	asked = ""
	rain = 0.0
	dry = false
	spotted = false
	hits = 0
	soaked = 0
	stones = [0, 0]
	straight = -1.0
	next_day = false
	_animal = {}
	var five := range(Mate.FRIENDS.size())
	five.shuffle()
	group = kept.get("group", five.slice(0, 3))
	swimmer = kept.get("swimmer", five[3])
	if sort == "twee": other.begin(main, kept.get("other", five[4]))
	var album = main.hud.album
	album.settle()
	_had = kept.get("had", album.photos.map(func(q): return q.file))
	var guests = main.life.guests
	var ahead: Vector2 = Map.route[(main.route_at + 38) % Map.route.size()]
	_home = _nearest(guests._quays, func(q): return q.distance_to(ahead))
	# At the end of the day the first houses you come to, with the sun over the lake behind you.
	_last = _nearest(guests._quays, func(q): return q.distance_to(Map.route[364]))
	if sort == "bui":
		main.world.storm.warm()
		_bridge = _nearest_bridge(Map.route[364])
		# The bridge is close to home: after the shower there is still an evening to sail.
		_last = _nearest(guests._quays, func(q): return q.distance_to(Map.route[204]))
	if sort == "tent":
		_find_field()
		_last = _nearest(guests._quays, func(q): return absf(q.distance_to(_moor) - 330.0))
	if sort == "brug":
		_spot = _railing(Map.route[181])
		_last = _nearest(guests._quays, func(q): return q.distance_to(Map.route[226]))
	# Somewhere on the way to the chips there is somebody in the water.
	_swim = _nearest(main.life.mate._spots, func(q): return q.distance_to(_home) + q.distance_to(Snack.at) + (900.0 if q.distance_to(_home) < 130.0 or q.distance_to(Snack.at) < 160.0 else 0.0) + (0.0 if Map.water_distance(q) < -4.0 else 400.0))
	main.life._calm = 9999.0
	main.hud.chores.hide_now()
	if not kept.is_empty():
		for k in ["hour", "towed", "wishes", "bumps", "splash", "ridden", "tricks", "spotted"]: set(k, kept[k])
		ice = kept.get("ice", 0)
		hits = kept.get("wet", 0)
		soaked = kept.get("soaked", 0)
		stones = kept.get("stones", [0, 0])
		part = kept.part - 1
		straight = kept.get("straight", -1.0)
		next_day = sort == "tent" and kept.part == 4
		if kept.animal != "" and kept.part == 4: _animal = {"kind": kept.animal}
	_light()
	_next()


## The summer so far.
func summer() -> String:
	var had := again_list().size() - 1
	return "" if had < 1 else "%d van de %d soorten dagen beleefd" % [had, SORTS.size()]


## What there is to choose from: a surprise, and every day you have had.
func again_list() -> Array:
	return [["", "Verras me"]] + SORTS.keys().filter(func(k): return main.prizes.counts.get("dag_" + k, 0.0) > 0.0).map(func(k): return [k, "%s   %s" % [SORTS[k][0], ("%.1f" % main.prizes.counts["dag_" + k]).replace(".", ",")]])


## Which day it will be: every sort once, and round again.
func next_sort() -> String:
	var had: Dictionary = main.prizes.counts
	# Asked for by name, from the page with what is new.
	if asked != "": return asked
	# First the ones you have not had, and around Christmas the cold one as soon as you know how a day goes.
	var fresh := SORTS.keys().filter(func(k): return had.get("dag_" + k, 0.0) <= 0.0)
	if fresh.is_empty(): return SORTS.keys()[int(had.get("dag", 0.0)) % SORTS.size()]
	return "kou" if "kou" in fresh and fresh.size() < SORTS.size() and World.december() else fresh[0]


## A bridge over the lap that you can sit under with friends on board.
static func _nearest_bridge(at: Vector2) -> Array:
	var best := []
	var least := INF
	for b in Map.bridges:
		var p := Vector2(b[0], b[1])
		if b[5] < 2.4 or b[4] < 5.0 or p.distance_to(Map.route[Map.nearest_route(p)]) > 4.0: continue
		if p.distance_to(at) < least:
			least = p.distance_to(at)
			best = b
	return best


## A little field at the water with room for a fire and a tent.
func _find_field() -> void:
	var least := INF
	# Out of the village, where the lap comes back through the meadows.
	for k in range(748, 813, 6):
		var spot: Array = Vuur.spot(Map.route[k])
		if spot.is_empty() or spot[0].distance_to(Map.route[k]) > 45.0: continue
		var bad: float = Tent.room(spot)[1] + 0.2 * spot[0].distance_to(Map.route[k])
		if bad < least:
			least = bad
			_camp = spot
		if bad < 14.0: break
	if _camp.is_empty(): _camp = Vuur.spot(Map.route[772])
	_moor = _camp[0]
	for k in 60:
		_moor -= _camp[1] * 0.5
		if Map.water_distance(_moor) < -1.6: break


## The high footbridge nearest to here with deep water beside it.
func _railing(at: Vector2) -> Array:
	var best := []
	var least := INF
	for b in Map.bridges:
		var p := Vector2(b[0], b[1])
		if b[6] != "foot" or p.distance_to(at) > least or p.distance_to(Map.route[Map.nearest_route(p)]) > 4.0: continue
		var spot: Array = main.bom.edge(b)
		if spot.is_empty(): continue
		least = p.distance_to(at)
		best = spot
	return best


## The nearest one that is still there, on the way from the chips to home.
func _find() -> void:
	_animal = {}
	var least := INF
	for a in main.life.nature.list:
		if a.kind not in ANIMALS or a.gone > 0.0 or a.seen: continue
		var d: float = a.at.distance_to(main.boat.pos) + a.at.distance_to(_last)
		# Not beside the chips: a little trip belongs to it.
		if a.at.distance_to(main.boat.pos) < 220.0: d += 5000.0
		if d < least:
			least = d
			_animal = a
	main.course.stop()
	if _animal.is_empty(): return
	_view = Map.route[Map.nearest_route(_animal.at)]
	for k in 60:
		var on_: Vector2 = _view.move_toward(_animal.at, 1.0)
		if Map.water_distance(on_) > -2.6: break
		_view = on_


func stop() -> void:
	main.fire.stop()
	tent.stop()
	other.stop()
	if on and main.nat.visible: main.nat.stop()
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
	if part == 1: main.life.mate.appear(_swim, swimmer)
	if part == 3 and sort == "twee": other.ready_up()
	if part == 3 and sort == "hitte": main.nat.begin(main.boat, INF, _arena(), group)
	if part == 3 and sort == "stil": _far = _nearest(Array(Map.circuit), func(q): return absf(q.distance_to(Snack.at) - 170.0) + 0.5 * q.distance_to(_last))
	if part == 3 and sort == "dier":
		main.life.nature.reset()
		_find()
	guests.to = place()
	guests.where = ["", "", "De Natte Hap", "het grote vlot" if sort in ["vlot", "twee", "kou"] else "", "huis"][part]
	main.hud.praise.praise(PARTS[part][0] if part < 4 or not next_day else "De volgende ochtend", _todo(), [Color(0.96, 0.62, 0.20), Look.TEAL, Look.ORANGE, Color(0.16, 0.52, 0.72), Color(0.86, 0.36, 0.24)][part], 24)
	main.sound.one("finish" if part > 0 else "beep", 1.25, 0.5)


func _todo() -> String:
	if sort == "kou" and part == 2: return "Leg aan bij De Natte Hap voor de snert"
	if part == 4 and next_day: return "Breng iedereen naar huis, voor het ontbijt"
	if part != 3: return PARTS[part][1]
	if sort == "twee": return SORTS[sort][2] % other.name_()
	if sort == "hitte": return SORTS[sort][2] % SOAK
	if sort == "stil": return SORTS[sort][2] % Mate.FRIENDS[group[0]].name
	return SORTS[sort][2] % _animal.get("kind", "ooievaar") if sort == "dier" else SORTS[sort][2]


## Where the arrow points.
func place() -> Vector2:
	match part:
		1: return main.life.mate.pos if main.life.mate.state in ["wait", "swim", "fly"] else Snack.at
		2: return Snack.at
		3:
			if sort == "bui": return Vector2(_bridge[0], _bridge[1])
			if sort == "hitte":
				var them = main.nat.nearest()
				return them if them != null else _arena()
			if sort == "stil": return _far
			if sort == "tent": return _moor
			if sort == "brug": return _spot[1] + _spot[2] * 7.0
			if sort == "dier": return _view if not _animal.is_empty() else _last
			return Feest.MID + Vector2(0.0, 13.0)
	return _home if part < 4 else _last


## Open water, on the way from the chips.
func _arena() -> Vector2: return _nearest(Array(Map.circuit), func(q): return q.distance_to(Snack.at) + 0.5 * q.distance_to(_last))


## Only at the very end does everybody get off.
func may_land() -> bool: return part == 4 and (next_day or hour > 0.80 or sort == "kou")


func bump() -> void: bumps += 1
func wish() -> void: wishes += 1


## Back from the diving board.
func jumped(metres: float) -> void:
	if not on: return
	splash = maxf(splash, metres)
	if sort == "brug" and metres > 0.0 and part == 3:
		main.life.guests.caption = "Drie natte koppen, één brug."
		main.life.guests._photo(main.boat)
	if part == 3: _next()


## The game stands still, but the cloth still has to go.
func idle(dt: float) -> void:
	if on: _pull_cloth(dt)
	if on: tent.step(dt)


func step(dt: float) -> void:
	if on and over: _pull_cloth(dt)
	if not on or over: return
	_t += dt
	if next_day and tent.visible and main.boat.pos.distance_to(_camp[0]) > 140.0: tent.stop()
	# Home early: the sun hurries up a little, for nobody lights a fire in broad daylight.
	hour = move_toward(hour, PARTS[part][2], PACE * dt * (3.0 if part == 4 and not next_day and hour < 0.80 and main.boat.speed < 4.0 else 1.0))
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
			if mate.state == "" and _cloth_t < 0.0: mate.appear(_swim, swimmer)
			if mate.state == "tow":
				towed += maxf(boat.speed, 0.0) * dt
				if towed >= TOW and _cloth_t < 0.0 and not boat.airborne: _change(_get_on)
		2:
			if mate.state == "tow": towed += maxf(boat.speed, 0.0) * dt
			if boat.pos.distance_to(Snack.at) < 18.0 and absf(boat.speed) < 8.0:
				_still += dt
				if _still > 0.5 and not _been:
					_been = true
					guests.caption = "Vijf keer patat en een kroket." if sort != "kou" else "Vijf koppen snert. Met worst."
					guests._photo(boat)
				if _still > 2.4: _eat()
		3 when sort == "bui": _shower(dt, boat)
		3 when sort == "dier": _look_out(dt, boat)
		3 when sort == "twee": _match(dt)
		3 when sort == "hitte": _soak(dt, boat)
		3 when sort == "stil": _lie(dt, boat)
		3 when sort == "tent":
			_still = _still + dt if boat.pos.distance_to(_moor) < 14.0 and absf(boat.speed) < 8.0 and not boat.airborne else 0.0
			if _still > 0.4 and _cloth_t < 0.0: _change(_unpack, "Uitladen!")
		3:
			var d: float = boat.pos.distance_to(Feest.MID if sort != "brug" else place())
			if sort == "brug":
				# Lying still in front of it is enough: the two beside you are already climbing.
				_still = _still + dt if d < 13.0 and absf(boat.speed) < 7.5 and not boat.airborne else 0.0
				if _still > 0.5 and _cloth_t < 0.0: _change(func(): main.bom.begin(Vector2.ZERO, _spot), "Klimmen!")
			if d < 26.0: _been = true
			# Not in the mood for a swim: that is fine too.
			if _been and d > 75.0: _next()
		4:
			if not _been and hour > 0.84 and guests.state == "on" and boat.speed > 5.0 and Map.water_distance(boat.pos) < -5.0:
				_been = true
				guests.caption = "Niemand wilde naar huis." if not next_day else "Half zeven. Niemand heeft geslapen."
				guests._photo(boat)


func _change(what: Callable, word := "Wisselen!") -> void:
	_under = what
	_word.text = word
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
	main.plank = SORTS[sort][3]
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


## The sky closes up while you sail. Under the bridge you wait, squeezed together, until it is over.
func _shower(dt: float, boat) -> void:
	if not dry: rain = minf(1.0, rain + dt / 9.0)
	else: rain = maxf(0.0, rain - dt / 5.0)
	# Half of the boat under it is good enough: they all sit on the dry side.
	var under: bool = boat.pos.distance_to(place()) < 7.5
	_still = _still + dt if under and absf(boat.speed) < 6.0 else maxf(0.0, _still - dt)
	# The picture when the light comes back: before that you see nothing under there.
	if dry and spotted and rain < 0.45 and not _been:
		_been = true
		main.life.guests.caption = "Met zijn allen onder één brug."
		main.life.guests._photo(boat)
	# Whoever does not find it gets wet, and that dries up as well.
	if not dry and (_still > 4.5 and rain >= 1.0 or _t > 170.0):
		dry = true
		spotted = _still > 0.0
		if spotted: main._on_event("Droog gebleven", 400)
		main.hud.say("Het klaart op!", "\"Zie je wel. Zeker weten een buitje.\"")
	if dry and rain <= 0.0 and main.life.guests._smile <= 0.0:
		_shown = -1.0
		_next()


func _match(dt: float) -> void:
	other.step(dt)
	if other.state != "binnen" and _t < 300.0: return
	_still += dt
	if _still > 3.4 or other.state != "binnen": _next()


## Until enough of them are dripping. Whoever does not feel like it sails on after a while.
func _soak(dt: float, boat) -> void:
	var nat = main.nat
	if nat.drenched < SOAK and _t < 200.0: return
	if not _been:
		_been = true
		spotted = nat.drenched >= SOAK
		hits = nat.mine
		soaked = nat.drenched
		nat.on = false
		if spotted: main._on_event("Iedereen drijfnat", 600)
		main.hud.say("Genoeg!" if spotted else "Emmer leeg", "\"Wie heeft er een droge handdoek?\"")
	_still += dt
	if _still < 1.6 or boat.airborne: return
	nat.stop()
	main.life.guests.caption = "Niemand bleef droog."
	main.life.guests._photo(boat)
	_next()


## No engine, no waves. Anywhere with room will do; whoever sails on for a while does not have to.
func _lie(dt: float, boat) -> void:
	if _t > 200.0:
		_next()
		return
	var way := Vector2.ZERO
	# Not with the counter of the chip shop beside you.
	if absf(boat.speed) < 7.5 and not boat.airborne and boat.pos.distance_to(Snack.at) > 70.0: way = main.keil.room(boat.pos, boat.dir(boat.vel_yaw))
	_still = _still + dt if way != Vector2.ZERO else 0.0
	if _still > 0.5: main.keil.begin(way)


## Out of the boat with everything, and up with the tent.
func _unpack() -> void:
	main.started = false
	main.controls.clear()
	main.hud.play_ui.visible = false
	main.course.stop()
	main.life.mate.reset()
	main.boat.speed = 0.0
	main.life.guests.reset()
	var f := Vector2(_camp[1].orthogonal())
	main.boat.place(_moor, f)
	main.world.arrive(main.boat.pos)
	tent.begin(main, _camp, group, func(): _change(_camp_fire, "Even later"))


## The same fire as on the other evenings, with the tent beside it.
func _camp_fire() -> void:
	straight = tent.score()
	spotted = straight >= Tent.RIGHT
	hour = 0.95
	main.resting = false
	main.menu_open = true
	main.hud.menu_open(true)
	tent._gone()
	var looks: Array = group.map(func(n): return func(p): Mate.dress(p, n, true))
	looks.insert(2, func(p): p.like(main.crew.who))
	looks.append(func(p): Mate.dress(p, swimmer, true))
	var n: Array = group.map(func(q): return Mate.FRIENDS[q].name)
	var lines := [[n[0], "Kijk hem eens staan. De tent dan." if straight > 0.88 else "Hij staat. Niemand hoest." if spotted else "Ik slaap vannacht in de boot."],
		[n[1], "Er is nog één worst. En die heeft in het gras gelegen."], [n[2], "Dan is hij van mij."], ["jij", "Horen jullie dat? Niks. Helemaal niks."], [n[0], "Kikkers. Dat zijn kikkers."]]
	if not main.fire.begin(main, _camp[0], looks, lines, func(): _change(_night, "Slaap lekker")):
		_night()
		return
	main.world.between("avond", "nacht", 0.42)


func _night() -> void:
	main.fire.told = true
	main.fire.stop()
	main.hud.album.settle()
	main.hud.album.hide_now()
	main.world.between("avond", "nacht", 0.72)
	var n: Array = group.map(func(q): return Mate.FRIENDS[q].name)
	var lines := []
	if spotted: lines = [[n[0], "Wie ligt er op mijn arm?"], [n[1], "Dat is mijn arm."], ["", "Boeee.", "boe"], ["jij", "Dat was een koe. Toch?"], [n[2], "Buiten. Als we geluk hebben."]]
	else: lines = [[n[0], "Schuif eens op."], [n[1], "Hoorde jij dat ook?"], ["", "krak"], [n[2], "Ik zei toch dat die haring los zat."], ["jij", "Gewoon blijven liggen. Het is bijna licht."]]
	tent.night(lines, func(): _change(_wake, "Goedemorgen"))


## Mist on the water, a stiff neck, and everybody home before breakfast.
func _wake() -> void:
	next_day = true
	tent.on = false
	tent._lamp.visible = false
	tent._paint_.emission_enabled = false
	main.hud.menus.close()
	main.hud.menu_open(false)
	main.menu_open = false
	main.started = true
	main.controls.clear()
	main.world.mood("mist")
	_shown = -1.0
	main.life.guests.appear(main.boat.pos, 3)
	main.life.guests.board()
	_next()
	var at: Vector3 = tent._at * Vector3(-1.2, 1.7, 7.2)
	main.hud.album.take(at, tent._at * Vector3(0.0, 0.7, 0.0), 40.0, "Vier man, één tent, nul uur slaap." if spotted else "Hij heeft tot drie uur gestaan.")


## The stones are gone.
func skipped(yours: int, theirs: int) -> void:
	if not on or part != 3: return
	stones = [yours, theirs]
	spotted = yours > theirs
	main.life.guests.caption = "Er was geen golf te zien."
	main.life.guests._photo(main.boat)
	_next()


func _in(won: bool) -> void:
	_still = 0.0
	spotted = won
	if won:
		main._on_event("Eerst bij het vlot", 600)
		main.hud.labels.sub.text = "%s: \"Ik had wind tegen.\"" % other.name_()
	else: main.hud.say("%s was eerder" % other.name_(), "\"Voor mij twee bolletjes!\"")
	main.life.guests.caption = "Twee boten, één vlot."
	main.life.guests._photo(main.boat)


## Somebody on the bank who does not mind being looked at.
func _look_out(dt: float, boat) -> void:
	if _animal.is_empty():
		_next()
		return
	if _animal.gone > 0.0:
		_find()
		return
	var close: bool = boat.pos.distance_to(_view) < 16.0 and absf(boat.speed) < 13.0
	_still = _still + dt if close else 0.0
	if _still < 0.7: return
	spotted = true
	var n: Node3D = _animal.node
	# From the side where the least reed stands in between.
	var from := Vector2.ZERO
	var least := INF
	for i in 12:
		var way := Vector2.from_angle(i * TAU / 12.0)
		var reed := 0.0
		for k in range(1, 6): reed += Map.cover(_animal.at + way * k, 0) + (1.0 if Map.reeds(_animal.at + way * k) else 0.0)
		reed += 0.02 * way.dot((_animal.at - boat.pos).normalized())
		if reed < least:
			least = reed
			from = _animal.at + way * 4.6
	main.hud.album.take(Vector3(from.x, n.position.y + 1.7, from.y), n.position + Vector3(0, 0.7, 0), 32.0, "Een %s. Echt waar." % _animal.kind, 3.4)
	main.sound.one("click", 0.7)
	main._on_event("Gezien: een %s" % _animal.kind, 400)
	_next()


func _eat() -> void:
	var mate = main.life.mate
	var name: String = mate.name_()
	if mate.state != "": mate.reset()
	main._on_event("Patat voor iedereen" if sort != "kou" else "Snert voor iedereen", 400)
	_next()
	main.hud.say("Dat ging erin!", "%s neemt er nog een en komt zwemmend %s" % [name, "naar het vlot" if sort in ["vlot", "twee", "kou"] else "achter jullie aan"])


func _way() -> void:
	if riding or main.course.on: return
	var to := place()
	if to.distance_to(main.boat.pos) > 40.0: main.course.begin(to)


## Where the swimmer is changes, and then where they want to go: the line follows.
func again() -> void: main.course.stop()


func _light() -> void:
	# In small steps: the eye does not see them and the phone does not feel them.
	if rain > 0.0:
		main.world.between("dag", "storm", smoothstep(0.0, 1.0, rain))
		# A shower, no gale.
		if main.world.now == "storm": Map.swell = 1.35
		return
	var k := snappedf(hour, 0.0125)
	if next_day:
		# From the first light on: the mist goes while you sail.
		var m := snappedf(clampf((_t - 10.0) / 60.0, 0.0, 1.0), 0.02)
		if m == _shown: return
		_shown = m
		main.world.between("mist", "ochtend", m)
		return
	if k == _shown: return
	_shown = k
	if sort == "kou":
		main.world.between("winter", "kerstnacht", maxf(0.0, (k - 0.6) / 0.4) * 0.8)
		return
	if k < 0.3: main.world.between("mist" if sort == "dier" else "ochtend", "dag", k / 0.3)
	elif k < 0.6: main.world.between("dag", "dag", 0.0)
	else: main.world.between("dag", "avond", (k - 0.6) / 0.4)
	if sort == "stil": main.world.still(1.0)


func line() -> String:
	if part < 0: return ""
	if part == 3 and sort == "twee" and other.state == "vaart": return "%d m %s" % [absi(other.lead()), "voor" if other.lead() >= 0 else "achter"]
	if riding: return "Achter de boot  nog %d s" % maxi(0, ceili(RIDE - ridden))
	match part:
		1: return "Achter de boot  %d / %d m" % [mini(int(towed / 10.0) * 10, TOW), TOW] if main.life.mate.state == "tow" else PARTS[1][1]
	# No longer than fits between the buttons and the little map.
	if part == 3 and sort == "stil": return "Leg stil op open water en keil"
	return _todo()


## A day with your friends is never a fail.
func mark() -> float:
	return snappedf(clampf(5.0 + 0.5 * mini(wishes + tricks, 4) + minf(towed / 1000.0, 1.0) + 2.0 * maxf(minf(splash / 6.0, 1.0), 1.0 if spotted else 0.4 if (sort == "twee" or stones[0] > 0) and part > 3 else 0.0) - 0.25 * mini(bumps, 8), 5.5, 10.0), 0.1)


## Everybody is home.
func done() -> void:
	if over: return
	over = true
	Verder.forget()
	_mark = mark()
	_best = main.prizes.counts.get("dagcijfer", 0.0) / 10.0
	main.prizes.counts["dag_" + sort] = maxf(main.prizes.counts.get("dag_" + sort, 0.0), _mark)
	main.prizes.add("dag")
	main.prizes.most("dagcijfer", roundi(_mark * 10.0))
	main._on_event("Een hele dag", int(_mark * 100.0))
	main._bank()
	main.prizes.save()
	# A moment to see them jump off. Then it is dark, and nobody feels like going to bed.
	await get_tree().create_timer(1.3).timeout
	if not on or main.menu_open: return
	if next_day: _change(_breakfast, "Ontbijt")
	else: _change(_evening, "Naar het vuur")


## The fire was yesterday: straight to the table.
func _breakfast() -> void:
	main.started = false
	main.resting = false
	main.menu_open = true
	main.hud.menu_open(true)
	main.course.stop()
	main.life.mate.reset()
	tent.stop()
	_page()


func _evening() -> void:
	main.hud.album.settle()
	main.hud.album.hide_now()
	main.started = false
	main.resting = false
	main.menu_open = true
	main.hud.menu_open(true)
	main.course.stop()
	main.life.mate.reset()
	var looks: Array = group.map(func(n): return func(p): Mate.dress(p, n, true))
	looks.insert(2, func(p): p.like(main.crew.who))
	looks.append(func(p): Mate.dress(p, swimmer, true))
	if sort == "twee": looks.append(func(p): Mate.dress(p, other.who, true))
	if not main.fire.begin(main, main.boat.pos, looks, _talk(), _page):
		_page()
		return
	var f = main.fire
	main.boat.place(f.moor, f.out.orthogonal())
	main.world.arrive(main.boat.pos)
	if sort == "kou": main.world.between("winter", "kerstnacht", 0.9)
	else: main.world.between("avond", "nacht", 0.42)


## What there is to say about a day like this. Four or five lines, and the last one is always the same.
func _talk() -> Array:
	var n: Array = group.map(func(q): return Mate.FRIENDS[q].name)
	var wet: String = Mate.FRIENDS[swimmer].name
	var out := []
	if towed > 0.0: out.append([wet, "Ik heb nog steeds water in mijn oor." if towed < 700.0 else "Ik voel mijn armen niet meer. Morgen weer."])
	if splash > 0.0 and sort not in ["kou", "brug"]: out.append([n[0], "Een bommetje van %s meter. Daar praten ze volgend jaar nog over." % ("%.1f" % splash).replace(".", ",") if splash >= 4.0 else "Dat was geen bommetje. Dat was een theezakje."])
	if sort == "brug": out.append([n[1], "Ik telde tot drie. Jij sprong op twee." if splash > 0.0 and splash < 4.0 else "Van beneden leek hij lager." if splash > 0.0 else "We hadden moeten springen. Volgend jaar."])
	elif sort == "bui": out.append([n[0], "Met zijn allen onder één brug. Beter dan zon." if spotted else "Ik ben nog nat. Overal."])
	elif sort == "hitte": out.append([n[0], "Drieëndertig graden, en ik heb het koud." if hits >= 4 else "Wij droog, zij nat. Zo hoort het." if spotted and hits == 0 else "Iedereen nat. Eindelijk even afgekoeld." if spotted else "Volgende keer neem ik een grotere emmer mee."])
	elif sort == "stil" and stones[0] > 0: out.append([n[0], "%d keer stuiteren. Ik had last van de wind." % stones[0] if spotted else "Een goede steen kies je niet. Die kiest jou."])
	elif sort == "dier" and spotted: out.append([n[0], "Die %s keek naar ons alsof wij de bezienswaardigheid waren." % _animal.kind])
	if sort == "kou": out.append([n[0], "Ik voel mijn tenen weer. Dat was ook niet alles." if splash > 0.0 else "Volgend jaar duik ik echt. Dit was de generale."])
	if sort == "twee": out.append([other.name_(), "Wind tegen, zeg ik toch. De hele weg." if spotted else "Mijn ijs is op. Jij mag nog een keer."])
	if bumps == 0: out.append([n[1], "Nergens tegenaan. Ben jij wel de schipper?"])
	elif bumps >= 6: out.append([n[1], "%d keer ergens tegenaan. Ik heb meegeteld." % bumps])
	elif tricks > 0: out.append([n[1], "Dat jij die truc in één keer had. Ik oefen al sinds mei."])
	else: out.append([n[1], "Wie heeft de laatste kroket gehad? Wees eerlijk."])
	out.append([n[2], "Morgen weer?"])
	out.append(["jij", "Morgen weer."])
	return out


## The table with the photos.
func _page() -> void:
	# The fire has done its talking, also when there was a guitar.
	main.fire.told = true
	main.hud.menus.close()
	main.hud.album.settle()
	main.hud.album.hide_now()
	prints = main.hud.album.photos.filter(func(q): return q.file not in _had)
	main.sound.one("finish", 1.0)
	var rows := []
	if towed > 0.0: rows.append("%d meter achter de boot" % (int(towed / 10.0) * 10))
	if splash > 0.0: rows.append((("Nieuwjaarsduik" if sort == "kou" else "Van de brug, plons" if sort == "brug" else "Bommetje") + " van %.1f meter" % splash).replace(".", ","))
	if straight >= 0.0: rows.append("De tent stond %d%% recht%s" % [roundi(straight * 100.0), "" if spotted else ", tot drie uur"])
	if ice > 0: rows.append("%d keer dwars door het ijs" % ice)
	if sort == "bui": rows.append("Droog gebleven onder de brug" if spotted else "Kletsnat geworden")
	if sort == "dier" and spotted: rows.append("Een %s gezien" % _animal.kind)
	if sort == "hitte": rows.append("%d boten drijfnat, zelf %s" % [soaked, "%d keer" % hits if hits > 0 else "kurkdroog"])
	if sort == "stil" and stones[0] > 0: rows.append("Keilen: %d keer, %s %d" % [stones[0], Mate.FRIENDS[group[0]].name, stones[1]])
	if sort == "twee": rows.append("%s bij het vlot dan %s" % ["Eerder" if spotted else "Later", other.name_()])
	if tricks > 0: rows.append("%d %s van je vriend nagedaan" % [tricks, "truc" if tricks == 1 else "trucs"])
	if wishes > 0: rows.append("%d %s vervuld" % [wishes, "wens" if wishes == 1 else "wensen"])
	rows.append("Nergens tegenaan gevaren" if bumps == 0 else "%d keer ergens tegenaan" % bumps)
	var say := "" if sort != "kou" else "Rode neuzen, warme snert. Zo begin je een jaar."
	for q in SAYS:
		if say == "" and _mark >= q[0]:
			say = q[1]
			break
	main.hud.menus.day({"title": "Dag %d: %s" % [maxi(int(main.prizes.counts.get("dag", 1.0)), 1), SORTS[sort][0].to_lower()], "mark": _mark, "best": _best, "rows": rows, "say": say, "prints": prints}, main.hud.album, main._share, main.play_day, main._main_menu)
