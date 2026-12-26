extends RefCounted
## The race of today: another course every day, over real water, the same for everybody. The date is the seed.
const Map = preload("res://scripts/map.gd")
const Nav = preload("res://scripts/nav.gd")
const STEP := 4.0          # metres between two points of the way
const LEG := 30            # points between two gates
const LEAD := 8            # points before the start
const PLACES := ["belt", "beulaker", "giethoorn", "kalenberg"]
const WHERE := {"belt": "Belt-Schutsloot", "beulaker": "de Beulakerwijde", "giethoorn": "Giethoorn", "kalenberg": "Kalenberg"}
static var _kept := {}
const MOODS := ["dag", "avond", "dag", "mist", "dag", "avond"]


## What is known before you are there: the place, the weather and the length.
static func card(day: int) -> Dictionary:
	var gates := 9 + posmod(day * 5, 6)
	var where: String = PLACES[posmod(day, PLACES.size())]
	return {"name": "Vandaag", "day": day, "place": where, "from": 0, "to": gates, "far": gates * LEG * STEP, "ease": 0.96, "mood": MOODS[posmod(day * 7 + day / 6, MOODS.size())],
		"say": "De baan van vandaag: %d meter door %s. Morgen ligt er een andere." % [gates * LEG * int(STEP), WHERE[where]]}


## The way and its gates on the map that is loaded.
static func lay(card_: Dictionary) -> void:
	if _kept.get("day") == card_.day and _kept.where == Map.place:
		Map.way = _kept.way
		Map.course = _kept.course
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = card_.day * 7919 + 13
	var nav := Nav.new()
	var need: int = LEAD + card_.to * LEG + 14
	var best := PackedVector2Array()
	for attempt in 10:
		var way := _wander(nav, rng, need)
		if way.size() > best.size(): best = way
		if best.size() >= need: break
	# Between narrow ditches there is not always a long enough way: then a part of the lap, from anywhere, either way round.
	if best.size() < LEAD + card_.to * LEG + 3:
		var n := Map.route.size()
		var from := rng.randi_range(0, n - 1)
		var turn := 1 if rng.randf() < 0.5 else -1
		best = PackedVector2Array()
		for i in need: best.append(Map.route[posmod(from + i * turn, n)])
	Map.way = best
	Map.course = []
	for k in card_.to + 1:
		var i := mini(LEAD + k * LEG, best.size() - 3)
		var d := (best[i + 2] - best[i - 2]).normalized()
		Map.course.append({"p": best[i], "d": d, "half": clampf(-Map.water_distance(best[i]) - 0.6, 2.6, 6.0), "i": i})
	_kept = {"day": card_.day, "where": Map.place, "way": Map.way, "course": Map.course}


## Leg after leg to a spot somewhere else, never back over water you have already had. In a dead end it takes a stretch back.
static func _wander(nav: Nav, rng: RandomNumberGenerator, need: int) -> PackedVector2Array:
	var way := PackedVector2Array()
	var at: Vector2 = Map.route[rng.randi_range(0, Map.route.size() - 1)]
	for turn in 14:
		nav.tick(at, true)
		var found := false
		for k in 16:
			var c := nav.pick(rng, 14 if k > 9 else 28, 70)
			if c < 0: continue
			var raw := nav.trail(c)
			if raw.size() < 12 or _crosses(way, raw): continue
			# A race wants room: no ditches that are hardly wider than the boat.
			if Array(raw).filter(func(p): return Map.water_distance(p) > -1.6).size() > 3: continue
			# Not through the middle of a marina.
			if Array(raw).filter(func(p): return not _free(p, 4.5)).size() > 4: continue
			var leg := _smooth(raw)
			if not way.is_empty(): leg.remove_at(0)
			way.append_array(leg)
			found = true
			break
		if way.size() >= need: break
		if not found:
			if way.size() < 40: break
			way = way.slice(0, maxi(12, way.size() - 26))
		at = way[way.size() - 1]
	return way


static func _crosses(way: PackedVector2Array, leg: PackedVector2Array) -> bool:
	var n := way.size()
	if n < 4: return false
	if (way[n - 1] - way[n - 4]).normalized().dot((leg[3] - leg[0]).normalized()) < 0.35: return true
	for i in range(0, leg.size(), 2):
		for k in range(0, n - 9, 3):
			if way[k].distance_squared_to(leg[i]) < 256.0: return true
	return false


## No jetty or moored boat within reach.
static func _free(p: Vector2, reach := 2.2) -> bool:
	for b in Map.near(p, "block"):
		var u := Vector2(sin(b[2]), cos(b[2]))
		var r := p - Vector2(b[0], b[1])
		if absf(r.dot(u)) < b[4] * 0.5 + reach and absf(r.dot(Vector2(u.y, -u.x))) < b[3] * 0.5 + reach: return false
	return true


## The cells of the grid make a crooked line: pull it straight where the water allows, with points four metres apart.
static func _smooth(p: PackedVector2Array) -> PackedVector2Array:
	for turn in 6:
		for i in range(1, p.size() - 1):
			var q := (p[i - 1] + p[i + 1]) * 0.25 + p[i] * 0.5
			if Map.water_distance(q) < minf(-2.0, Map.water_distance(p[i]) + 0.15) and Nav.clear(p[i - 1], q) and Nav.clear(q, p[i + 1]) and _free(q) and _free((q + p[i - 1]) * 0.5) and _free((q + p[i + 1]) * 0.5): p[i] = q
	var out := PackedVector2Array()
	if p.is_empty(): return out
	out.append(p[0])
	var left := STEP
	for i in range(1, p.size()):
		var a := p[i - 1]
		var far := a.distance_to(p[i])
		while far >= left:
			a = a.move_toward(p[i], left)
			far -= left
			left = STEP
			out.append(a)
		left -= far
	return out


## Where you are on the way, looking only a little back and ahead.
static func along(p: Vector2, guess: int) -> int:
	var best := guess
	var far := INF
	for i in range(maxi(0, guess - 12), mini(Map.way.size(), guess + 26)):
		var d := Map.way[i].distance_squared_to(p)
		if d < far:
			far = d
			best = i
	return best
