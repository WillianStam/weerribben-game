extends Node3D
## One of your friends has a boat of their own today. Lies at the chip shop when you get there, and then it is on:
## who reaches the big raft first. Follows the same way over the water that the arrow shows you.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Rival = preload("res://scripts/rival.gd")
const Mate = preload("res://scripts/mate.gd")
const Snack = preload("res://scripts/snack.gd")
## Metres before the raft where it counts.
const LINE := 34.0

signal over_line(won: bool)

var main: Node
## "" nobody, "ligt" at the chip shop, "klaar" waiting for you to go, "vaart", "binnen".
var state := ""
var who := 0
var mine := 0.0
var _r: Node3D
var _t := 0.0
var _long := 0.0
var _ahead := 0
var _at := 0


func name_() -> String: return Mate.FRIENDS[who].name


func begin(new_main: Node, friend: int) -> void:
	stop()
	main = new_main
	who = friend
	_r = Rival.new()
	add_child(_r)
	_r.build("rubber" if main.kind != "rubber" else "visser", "man", {})
	Mate.dress(_r.crew.who, who, true)
	_r._wake.material_override = main.world._shader(World.WAKE)
	_r.name_ = name_()
	# On the open side of the shop, a little way off, looking at the lake.
	var to: Vector2 = main.day.Feest.MID - Snack.at
	_r.pos = Snack.at + to.normalized().rotated(0.55) * 19.0
	_r.yaw = atan2(-to.x, -to.y)
	_r.speed = 0.0
	state = "ligt"
	_t = 0.0


func stop() -> void:
	state = ""
	if is_instance_valid(_r): _r.queue_free()
	_r = null


## The chips are gone.
func ready_up() -> void:
	if state != "ligt": return
	state = "klaar"
	_t = 0.0
	_ahead = 0
	_at = 0


## Every four metres a point, with the corners of the cells taken off.
static func smooth(line: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	if line.size() < 2: return out
	var left := 0.0
	for i in line.size() - 1:
		var a := line[i]
		var len := a.distance_to(line[i + 1])
		while left < len:
			out.append(a.lerp(line[i + 1], left / len))
			left += 4.0
		left -= len
	out.append(line[-1])
	for turn in 4:
		var was := out.duplicate()
		for i in range(1, out.size() - 1): out[i] = (was[i - 1] + was[i] * 2.0 + was[i + 1]) * 0.25
	return out


func _go() -> void:
	var way: PackedVector2Array = smooth(main.course.trail(_r.pos))
	if way.size() < 10: return
	way.insert(0, _r.pos)
	_long = (way.size() - 1) * 4.0
	var b = main.boat
	_r.set_out(way, b.type.cruise + b.type.flow * 0.72, 3.8)
	state = "vaart"
	main.life.shout.call_out("Wie het laatst is!", Vector3(_r.pos.x, 2.4, _r.pos.y), _r)
	main.hud.say("Daar gaat %s!" % name_(), "Wie het laatst bij het vlot is, haalt ijs")
	main.sound.one("go")


func step(dt: float) -> void:
	if state == "": return
	_t += dt
	var c = main.course
	match state:
		"klaar":
			# Goes when you do; whoever dawdles is not waited for.
			if c.on and c.ready and (main.boat.speed > 7.0 and _t > 1.2 or _t > 12.0): _go()
		"vaart":
			mine = _along(main.boat.pos)
			_r.race(dt, mine)
			var first := 1 if mine > _r.at else -1
			if first != _ahead and _t > 6.0 and absf(mine - _r.at) > 6.0:
				_ahead = first
				main.hud.say("Je ligt voor!" if first > 0 else "%s ligt voor" % name_())
			if main.boat.pos.distance_to(main.day.Feest.MID) < LINE: _done(true)
			elif not _r.busy: _done(false)
		"binnen":
			_r.race(dt, _long)
			if not _r.busy: _r.speed = move_toward(_r.speed, 0.0, 8.0 * dt)


## How far you are along the same way. Only looks near where you were.
func _along(p: Vector2) -> float:
	var way: PackedVector2Array = _r.path
	var least := INF
	var best := _at
	for i in range(maxi(_at - 12, 0), mini(_at + 25, way.size())):
		var d := way[i].distance_squared_to(p)
		if d < least:
			least = d
			best = i
	_at = best
	return best * 4.0


func _done(won: bool) -> void:
	state = "binnen"
	over_line.emit(won)


## Metres that you are in front, for the line at the top.
func lead() -> int: return roundi(mine - _r.at) if state == "vaart" else 0


func update(dt: float, t: float, me: Vector3) -> void:
	if state == "": return
	_r.act = {"cheer": true} if state in ["ligt", "klaar"] and _r.pos.distance_to(Vector2(me.x, me.z)) < 45.0 and fmod(t, 6.0) < 2.2 else {}
	_r.update(dt, t, me, 260.0)


func dots() -> Array: return [[_r.pos, Color(0.45, 0.80, 0.35), 6.0]] if state != "" else []
