extends RefCounted
## The way over the water to a pin on the map. Spreads from the pin a little at a time, so the picture keeps moving;
## after that every spot on the water knows which way to go.

const Map = preload("res://scripts/map.gd")
const Nav = preload("res://scripts/nav.gd")
const NEAR := 13.0

var on := false
var goal := Vector2.ZERO
var ready := false
## No way over the water from here: then straight on.
var cut_off := false
## The next part of the way, for the little map.
var line := PackedVector2Array()
var _steps := PackedInt32Array()
## For every cell the next one on the way.
var _next := PackedInt32Array()
var _list := PackedInt32Array()
var _at := 0
## How hard it tries: 0 only where there is room, 1 everywhere, 2 also over a log or a low bridge.
var _try := 0
var _wait := 0.0


func begin(to: Vector2) -> bool:
	Nav.fetch()
	var c := Nav.afloat(to, 30)
	if c < 0: return false
	goal = Nav.place(c)
	on = true
	_try = 0
	_start(c)
	return true


func _start(c: int) -> void:
	ready = false
	cut_off = false
	line.clear()
	_wait = 0.0
	_steps.resize(Nav.nx * Nav.nz)
	_steps.fill(-1)
	_steps[c] = 0
	_next.resize(_steps.size())
	_list = PackedInt32Array([c])
	_at = 0


func stop() -> void:
	on = false
	ready = false
	line.clear()
	_list.clear()


## Works on for so many milliseconds. from: where the boat is.
func work(from: Vector2, ms: float) -> void:
	if not on or ready: return
	var end := Time.get_ticks_usec() + int(ms * 1000.0)
	var links := Nav._bytes
	var nx := Nav.nx
	while _at < _list.size():
		if Time.get_ticks_usec() > end: return
		for k in mini(60, _list.size() - _at):
			var c := _list[_at]
			_at += 1
			var d := _steps[c] + 1
			var l := links[c * 4]
			for i in 8:
				if l >> i & 1:
					var way: Vector2i = Nav.WAYS[i]
					var n := c + way.y * nx + way.x
					# First only where there is room for a boat.
					if _steps[n] < 0 and (_try > 0 or links[n * 4 + 3] >= 24):
						_steps[n] = d
						_next[n] = c
						_list.append(n)
			if _try == 2 and l != 255: _leap(c, d + 5)
	if _cell(from) < 0 and _try < 2:
		_try += 1
		_start(Nav.afloat(goal, 2))
		return
	ready = true
	cut_off = _cell(from) < 0


## Over something that lies across the water: a cell a little further on, with water all the way.
func _leap(c: int, d: int) -> void:
	var p := Nav.place(c)
	for way in Nav.WAYS:
		for k in range(2, 6):
			var n: int = c + (way.y * Nav.nx + way.x) * k
			if n < 0 or n >= _steps.size() or _steps[n] >= 0 or Nav._bytes[n * 4] == 0: continue
			var q := Nav.place(n)
			var wet := true
			for i in range(1, k * 2):
				if Map.water_distance(p.lerp(q, i / (k * 2.0))) > -0.4:
					wet = false
					break
			if not wet: continue
			_steps[n] = d
			_next[n] = c
			_list.append(n)
			break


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
		if c >= 0: return _steps[c] * Nav.CELL * 1.12
	return p.distance_to(goal)


## Every tick while sailing. True when you have got there.
func step(dt: float, p: Vector2) -> bool:
	if not on: return false
	work(p, 2.0)
	_wait -= dt
	if ready and _wait <= 0.0:
		_wait = 0.4
		line = trail(p, 48)
	return p.distance_to(goal) < NEAR


## Where to point the arrow: a little further along the way.
func ahead(p: Vector2) -> Vector2:
	return line[mini(7, line.size() - 1)] if line.size() > 1 else goal
