extends RefCounted
## How far is it over the water to the player? Works that out a little every tick, spreading from where the player is,
## so that everyone who chases them knows the way around islands, logs and low bridges.

const Map = preload("res://scripts/map.gd")
const CELL := 4.0
const WAYS := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]
const REACH := 75      # steps
const PER_TICK := 420
## What lies in open water without being on the map: middle and half the size, with room to pass. The raft, the snack boat.
const SOLID := {"belt": [[Vector2(1385, -325), Vector2(12.5, 7.0)], [Vector2(675, 630), Vector2(6.0, 6.0)]], "beulaker": [[Vector2(504, 599), Vector2(6.0, 6.0)]], "zwartsluis": [[Vector2(108, 442), Vector2(6.0, 6.0)]], "kalenberg": [[Vector2(-368, 764), Vector2(6.0, 6.0)]]}

static var _bytes: PackedByteArray
static var _of := ""
static var nx := 0
static var nz := 0

## Finished picture: steps to the player per cell; and the cells in order of distance.
var steps := PackedInt32Array()
var order := PackedInt32Array()
var _mark := 0
var _work := PackedInt32Array()
var _list := PackedInt32Array()
var _at := 0
var _stamp := 0
var _busy := false


func _init() -> void:
	fetch()
	steps.resize(nx * nz)
	_work.resize(nx * nz)


## The picture that says where a boat can go, of the place where we are now.
static func fetch() -> void:
	if _bytes.is_empty() or _of != Map.place:
		_of = Map.place
		var img := Image.new()
		img.load_png_from_buffer(Map.file("nav.bin"))
		img.convert(Image.FORMAT_RGBA8)
		nx = img.get_width()
		nz = img.get_height()
		_bytes = img.get_data()
		for q in SOLID.get(_of, []): _block(q[0], q[1])


## No way through here: not into these cells and not out of them.
static func _block(mid: Vector2, half: Vector2) -> void:
	var a := cell(mid - half)
	var b := cell(mid + half)
	for z in range(a / nx, b / nx + 1):
		for x in range(a % nx, b % nx + 1):
			var c := z * nx + x
			_bytes[c * 4] = 0
			for i in 8:
				var n: int = c + WAYS[i].y * nx + WAYS[i].x
				if n >= 0 and n < nx * nz: _bytes[n * 4] = _bytes[n * 4] & ~(1 << ((i + 4) % 8))


static func cell(p: Vector2) -> int:
	return clampi(int((p.y - Map.origin.y) / CELL), 0, nz - 1) * nx + clampi(int((p.x - Map.origin.x) / CELL), 0, nx - 1)


static func place(c: int) -> Vector2:
	return Map.origin + Vector2(c % nx + _bytes[c * 4 + 1] / 255.0, c / nx + _bytes[c * 4 + 2] / 255.0) * CELL


## Distance to the bank at the widest spot of the cell.
static func room(c: int) -> float:
	return _bytes[c * 4 + 3] / 16.0


## The nearest cell where a boat can be, or -1.
static func afloat(p: Vector2, reach := 4) -> int:
	var mid := cell(p)
	if _bytes[mid * 4] != 0: return mid
	var best := -1
	var far := INF
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var c := mid + dz * nx + dx
			if c < 0 or c >= nx * nz or _bytes[c * 4] == 0: continue
			var d := place(c).distance_squared_to(p)
			if d < far:
				far = d
				best = c
	return best


## Spreads a little further. all: finish it now.
func tick(me: Vector2, all := false) -> void:
	if not _busy:
		var c := afloat(me)
		if c < 0: return
		_stamp += 1000
		_list = PackedInt32Array([c])
		_work[c] = _stamp
		_at = 0
		_busy = true
	var left := 1 << 30 if all else PER_TICK
	while _at < _list.size() and left > 0:
		left -= 1
		var c := _list[_at]
		_at += 1
		var d := _work[c]
		if d - _stamp >= REACH: continue
		var links := _bytes[c * 4]
		for i in 8:
			if links >> i & 1:
				var way: Vector2i = WAYS[i]
				var n := c + way.y * nx + way.x
				if _work[n] < _stamp:
					_work[n] = d + 1
					_list.append(n)
	if _at >= _list.size():
		_busy = false
		var swap := steps
		steps = _work
		_work = swap
		order = _list
		_mark = _stamp


## Steps from a cell to the player, or -1.
func far(c: int) -> int:
	return steps[c] - _mark if c >= 0 and _mark > 0 and steps[c] >= _mark else -1


## The spot to steer for from here, a few cells further on the way to the player.
func toward(p: Vector2, ahead := 3) -> Vector2:
	var c := afloat(p)
	if c < 0: return p
	var d := far(c)
	if d < 0: return p
	for k in ahead:
		var links := _bytes[c * 4]
		var best := c
		for i in 8:
			if links >> i & 1:
				var way: Vector2i = WAYS[i]
				var n := c + way.y * nx + way.x
				var e := far(n)
				if e >= 0 and e < d:
					d = e
					best = n
		if best == c: break
		c = best
	return place(c)


## The way over the water from the place everything is measured from to a cell.
func trail(c: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var d := far(c)
	while d >= 0:
		out.append(place(c))
		if d == 0: break
		var links := _bytes[c * 4]
		var next := -1
		for i in 8:
			if links >> i & 1:
				var way: Vector2i = WAYS[i]
				var e := far(c + way.y * nx + way.x)
				if e >= 0 and e < d:
					d = e
					next = c + way.y * nx + way.x
		if next < 0: break
		c = next
	out.reverse()
	return out


## A cell between two numbers of steps away. ahead: only on that side of the player.
func pick(rng: RandomNumberGenerator, from: int, to: int, me := Vector2.ZERO, ahead := Vector2.ZERO, wide := 0.0) -> int:
	if order.is_empty(): return -1
	var a := _first(from)
	var b := _first(to)
	if b <= a: return -1
	for k in 14:
		var c := order[rng.randi_range(a, b - 1)]
		if room(c) < wide: continue
		if ahead == Vector2.ZERO or (place(c) - me).normalized().dot(ahead) > 0.55: return c
	return -1


func _first(n: int) -> int:
	var lo := 0
	var hi := order.size()
	while lo < hi:
		var mid := (lo + hi) / 2
		if steps[order[mid]] - _mark < n: lo = mid + 1
		else: hi = mid
	return lo


## Open water between two places, with nothing in the way.
static func clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 2.5)
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		if Map.water_distance(p) > -0.9: return false
		for l in Map.near(p, "log"):
			if Vector2(l[0], l[1]).distance_to(p) < l[3] + 1.0: return false
		var br := Map.bridge_at(p)
		if not br.is_empty() and br[5] < Map.FIT_UNDER: return false
	return true
