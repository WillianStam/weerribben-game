extends Node3D
## Buoys for whoever hangs behind the boat: two between every pair of ramps, left and right in turn, four to a set. Go round
## the outside of all four and you have a slalom. Touch one and it dances; that is allowed.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const OUT := 2.6           # metres from the middle of the lap to a buoy
const APART := 36.0        # metres from one to the next
const SET := 4
const EVERY := 3           # two gaps with buoys, one without

signal passed(row: int)
signal round_
signal hit
signal missed

var on := false
var buoys: Array = []
## The gaps without buoys: place and direction. There the double waves come.
var gaps: Array = []
## Every other one of those has things to slide over instead, see glij.gd.
var slides: Array = []
## Sets done since the start.
var sets := 0
var row := 0
var _was := Vector2.INF


func setup() -> void:
	if Map.place != "belt": return
	var n := Map.circuit.size()
	# Every ramp on the lap by its place in metres.
	var at := []
	for r in Map.ramps:
		var best := -1
		for i in n:
			if Map.circuit[i].distance_to(r.p) < 9.0 and (best < 0 or Map.circuit[i].distance_to(r.p) < Map.circuit[best].distance_to(r.p)): best = i
		if best >= 0: at.append(best * 4.0)
	at.sort()
	for k in range(1, at.size() - 1):
		var pair := (k - 1) % EVERY
		var mid: float = (at[k] + at[k + 1]) * 0.5 + 4.0
		if pair == 2:
			var g := int(mid / 4.0) % n
			var into := Map.circuit[posmod(g - 1, n)] - Map.circuit[posmod(g - 6, n)]
			var out := Map.circuit[(g + 5) % n] - Map.circuit[g]
			gaps.append({"p": Map.circuit[g], "d": (Map.circuit[(g + 2) % n] - Map.circuit[posmod(g - 2, n)]).normalized(), "bend": absf(into.angle_to(out))})
			continue
		for j in 2:
			var m := mid + (j - 0.5) * APART
			var i := int(m / 4.0) % n
			var p := Map.circuit[i].lerp(Map.circuit[(i + 1) % n], fmod(m, 4.0) / 4.0)
			var d := (Map.circuit[(i + 2) % n] - Map.circuit[posmod(i - 1, n)]).normalized()
			var side := 1.0 if (j + (k - 1) / EVERY) % 2 else -1.0
			var o := Vector2(-d.y, d.x) * side
			buoys.append({"p": p + o * OUT, "d": d, "o": o, "nr": pair * 2 + j, "set": (k - 1) / EVERY, "shake": 0.0, "done": false})
	# A slide needs a straight piece: the two straightest gaps, as long as there are enough waves left.
	var straight := gaps.duplicate()
	straight.sort_custom(func(a, b): return a.bend < b.bend)
	slides = straight.slice(0, 2) if gaps.size() > 3 else []
	gaps = gaps.filter(func(g): return not g in slides)
	# Only whole sets.
	buoys = buoys.filter(func(b): return buoys.filter(func(c): return c.set == b.set).size() == SET)
	var ball := SphereMesh.new()
	ball.radius = 0.46
	ball.height = 0.92
	ball.radial_segments = 14
	ball.rings = 7
	var flag := PrismMesh.new()
	flag.size = Vector3(0.62, 0.84, 0.05)
	var orange := World.material(Color(1.0, 0.36, 0.05), 0.5)
	var white := World.material(Color(0.95, 0.95, 0.92), 0.2)
	for b in buoys:
		# An orange ball with a pennant that points to the side where you should go.
		var node := Node3D.new()
		add_child(node)
		World.add(node, ball, orange, Vector3(0, 0.22, 0))
		World.add(node, World.cyl(0.035, 1.5), white, Vector3(0, 1.1, 0))
		World.add(node, flag, orange, Vector3(0.42, 1.55, 0), Vector3(0, 0, -PI * 0.5))
		World.melt(node)
		node.position = Vector3(b.p.x, 0, b.p.y)
		node.rotation.y = atan2(-b.o.y, b.o.x)
		World._until(node, 120.0)
		b.node = node
	show_up(false)


func show_up(yes: bool) -> void:
	on = yes and not buoys.is_empty()
	visible = on
	sets = 0
	row = 0
	_was = Vector2.INF
	for b in buoys: b.done = false


## rider: who hangs on the rope.
func step(rider) -> void:
	if not on: return
	var p: Vector2 = rider.pos
	if _was == Vector2.INF: _was = p
	for b in buoys:
		var to: Vector2 = p - b.p
		var far := to.length_squared()
		if far > 900.0:
			b.done = false
			continue
		if far < 0.9 and rider.y < 1.3 and b.shake < 0.2:
			b.shake = 1.0
			hit.emit()
		if b.done or (_was - b.p).dot(b.d) >= 0.0 or to.dot(b.d) < 0.0: continue
		b.done = true
		if b.nr == 0: row = 0
		var wide := to.dot(b.o)
		if wide > -0.4 and wide < 11.0 and row == b.nr:
			row += 1
			passed.emit(row)
			if row == SET:
				row = 0
				sets += 1
				round_.emit()
		else:
			if row > 0: missed.emit()
			row = 0
	_was = p


func update(dt: float, t: float) -> void:
	if not on: return
	for b in buoys:
		b.shake = maxf(0.0, b.shake - dt * 0.7)
		if b.shake > 0.0 or b.node.rotation.x != 0.0:
			b.node.rotation = Vector3(0.75 * b.shake * sin(t * 11.0), b.node.rotation.y, 0.6 * b.shake * cos(t * 9.0))
		b.node.position.y = Map.wave(b.p, t) * 0.8


## The next one to go round, while you are near: [place, side to take], or null.
func next(p: Vector2):
	if not on: return null
	for b in buoys:
		if b.done or p.distance_squared_to(b.p) > 2500.0 or (p - b.p).dot(b.d) > 0.0: continue
		return b
	return null


## For the little map: the piece of the lap you are on. The whole lap would be a scribble.
func way(boat) -> PackedVector2Array:
	var all: PackedVector2Array = boat.line()
	var n := all.size()
	var out := PackedVector2Array()
	if n < 50: return out
	var at := int(boat.tow_at / 4.0)
	for k in range(-14, 38, 2): out.append(all[posmod(at + k, n)])
	return out


## The ramps and the buoys near you, for the little map.
func dots(boat) -> Array:
	var out := []
	for r in Map.ramps:
		if boat.pos.distance_squared_to(r.p) < 24000.0: out.append([r.p, Color(0.93, 0.30, 0.22), 4.5])
	for b in buoys:
		if not b.done and boat.pos.distance_squared_to(b.p) < 24000.0: out.append([b.p, Color(1.0, 0.62, 0.15), 2.5])
	return out
