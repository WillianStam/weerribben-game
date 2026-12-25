extends RefCounted
## The way over the water to a pin on the map. Spreads from the pin a little at a time, so the picture keeps moving;
## after that every spot on the water knows which way to go.

const Map = preload("res://scripts/map.gd")
const Nav = preload("res://scripts/nav.gd")
const NEAR := 13.0
## So many piles of cells, by how long the way is; longer than the dearest step.
const PILES := 64

var on := false
var goal := Vector2.ZERO
var ready := false
## Every spot on the water knows the way, not only the ones between you and the pin.
var _all := false
## No way over the water from here: then straight on.
var cut_off := false
## The pin lay on water that leads nowhere: moved to the nearest spot where you can get.
var moved := false
## Looking for that spot now: spreads from the boat instead of from the pin.
var _seek := false
var _best := -1
var _far := INF
## The next part of the way, for the little map.
var line := PackedVector2Array()
var _steps := PackedInt32Array()
## For every cell the next one on the way.
var _next := PackedInt32Array()
## Metres to the pin.
var _metres := PackedFloat32Array()
var _piles: Array[PackedInt32Array] = []
var _dear := 0
var _empty := 0
var _at := 0
## How hard it tries: 0 over the water, 1 also over a log or a low bridge.
var _try := 0
## Which spot of the line the arrow points at.
var _aim := 0
var _wait := 0.0


func begin(to: Vector2) -> bool:
	Nav.fetch()
	var c := Nav.afloat(to, 30)
	if c < 0: return false
	goal = Nav.place(c)
	on = true
	moved = false
	_seek = false
	_try = 0
	_start(c)
	return true


func _start(c: int) -> void:
	ready = false
	_all = false
	cut_off = false
	line.clear()
	_wait = 0.0
	_steps.resize(Nav.nx * Nav.nz)
	_steps.fill(-1)
	_steps[c] = 0
	_next.resize(_steps.size())
	_metres.resize(_steps.size())
	_metres[c] = 0.0
	_piles.clear()
	for i in PILES: _piles.append(PackedInt32Array())
	_piles[0].append(c)
	_dear = 0
	_empty = 0
	_at = 0


func stop() -> void:
	on = false
	ready = false
	line.clear()
	_piles.clear()


## Works on for so many milliseconds. from: where the boat is.
func work(from: Vector2, ms: float) -> void:
	if not on or _all: return
	var end := Time.get_ticks_usec() + int(ms * 1000.0)
	var links := Nav._bytes
	var nx := Nav.nx
	while _empty < PILES:
		if Time.get_ticks_usec() > end:
			# As soon as it has reached the boat you can go; the rest comes while you sail.
			if not ready and not _seek:
				var c := Nav.cell(from)
				ready = _steps[c] >= 0 and _steps[c] <= _dear
			return
		var pile := _piles[_dear % PILES]
		if _at >= pile.size():
			_piles[_dear % PILES] = PackedInt32Array()
			_dear += 1
			_at = 0
			_empty += 1
			continue
		_empty = 0
		var stop_at := mini(_at + (60 if _try == 0 else 2), pile.size())
		var from_at := _at
		_at = stop_at
		for k in range(from_at, stop_at):
			var c := pile[k]
			# Found a shorter way here in the meantime.
			if _steps[c] != _dear: continue
			if _seek and links[c * 4 + 3] >= 28:
				var off := Nav.place(c).distance_squared_to(goal)
				if off < _far:
					_far = off
					_best = c
			var l := links[c * 4]
			for i in 8:
				if l >> i & 1:
					var way: Vector2i = Nav.WAYS[i]
					var n := c + way.y * nx + way.x
					# Rather through the middle than along the bank, and through a narrow ditch only when it saves a lot.
					var wide := links[n * 4 + 3]
					_reach(n, c, (7 if i & 1 else 5) + (9 if wide < 24 else 4 if wide < 48 else 1 if wide < 80 else 0))
			if _try == 1 and l != 255: _leap(c)
	if _seek:
		_seek = false
		moved = true
		goal = Nav.place(_best)
		_start(_best)
		return
	if _cell(from) < 0 and _try < 1:
		_try += 1
		_start(Nav.afloat(goal, 2))
		return
	var here := Nav.afloat(from, 6)
	if _cell(from) < 0 and not moved and here >= 0:
		# Without jumping over anything, and only where the boat fits.
		_seek = true
		_try = 0
		_best = here
		_far = INF
		_start(here)
		return
	ready = true
	_all = true
	cut_off = _cell(from) < 0


func _reach(n: int, c: int, cost: int) -> void:
	var d := _dear + cost
	if _steps[n] >= 0 and _steps[n] <= d: return
	_steps[n] = d
	_next[n] = c
	_metres[n] = _metres[c] + Nav.place(c).distance_to(Nav.place(n))
	_piles[d % PILES].append(n)


## Over something that lies across the water: a cell a little further on, with water all the way.
func _leap(c: int) -> void:
	var p := Nav.place(c)
	for way in Nav.WAYS:
		for k in range(2, 6):
			var n: int = c + (way.y * Nav.nx + way.x) * k
			if n < 0 or n >= _steps.size() or Nav._bytes[n * 4] == 0 or _steps[n] >= 0 and _steps[n] <= _dear + k * 5 + 25: continue
			var q := Nav.place(n)
			var wet := true
			for i in range(1, k * 2):
				var at := p.lerp(q, i / (k * 2.0))
				if Map.water_distance(at) > -0.4 or _solid(at):
					wet = false
					break
			if not wet: continue
			_reach(n, c, k * 5 + 25)
			break


## A jetty or something else of wood: no way over that.
static func _solid(p: Vector2) -> bool:
	for b in Map.near(p, "block"):
		var q := (p - Vector2(b[0], b[1])).rotated(b[2])
		if absf(q.x) < b[3] * 0.5 + 0.6 and absf(q.y) < b[4] * 0.5 + 0.6: return true
	return false


## In a straight line over the water?
static func straight(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 3.0)
	for k in range(1, n):
		if Map.water_distance(a.lerp(b, float(k) / n)) > -0.6: return false
	return true


static var _sight := PackedByteArray()
static var _of := ""


## On the lap: how many points further, at most eleven, can the arrow point without cutting off a corner over the land?
static func sight(i: int) -> int:
	if _of != Map.place or _sight.size() != Map.route.size():
		_of = Map.place
		_sight.resize(Map.route.size())
		_sight.fill(0)
	if _sight[i] == 0:
		var far := 11
		while far > 3 and not straight(Map.route[i], Map.route[(i + far) % Map.route.size()]): far -= 1
		_sight[i] = far
	return _sight[i]


## The nearest cell to a place that knows the way.
func _cell(p: Vector2) -> int:
	var mid := Nav.cell(p)
	if _steps[mid] >= 0: return mid
	var best := -1
	var far := INF
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			var c := mid + dz * Nav.nx + dx
			if c < 0 or c >= _steps.size() or _steps[c] < 0: continue
			var d := Nav.place(c).distance_squared_to(p)
			if d < far:
				far = d
				best = c
	return best


## Places on the way from here to the pin, at most so many.
func trail(p: Vector2, most := 9999) -> PackedVector2Array:
	var out := PackedVector2Array()
	if not ready: return out
	var c := _cell(p)
	while c >= 0 and out.size() < most:
		out.append(Nav.place(c))
		if _steps[c] == 0: break
		c = _next[c]
	return out


## Metres still to go.
func left(p: Vector2) -> float:
	if ready and not cut_off:
		var c := _cell(p)
		if c >= 0: return _metres[c]
	return p.distance_to(goal)


## Every tick while sailing. True when you have got there.
func step(dt: float, p: Vector2) -> bool:
	if not on: return false
	work(p, 2.0)
	_wait -= dt
	if ready and _wait <= 0.0:
		_wait = 0.4
		var way := trail(p, 48)
		# Off to where nobody has worked out the way yet: the old line will do for a moment.
		if way.size() > 1 or _all: line = way
		_look(p)
	return p.distance_to(goal) < NEAR


## The furthest spot, up to some thirty metres, that you can sail to in a straight line: never over the grass.
func _look(p: Vector2) -> void:
	_aim = mini(1, line.size() - 1)
	for i in range(mini(7, line.size() - 1), 1, -1):
		if straight(p, line[i]):
			_aim = i
			return


## Where to point the arrow: a little further along the way.
func ahead(_p: Vector2) -> Vector2:
	return line[clampi(_aim, 0, line.size() - 1)] if line.size() > 1 else goal
