extends RefCounted
## The rig of the sailing dinghy: the boom hangs to leeward, the pennant shows the wind, and at a bridge or a tree the
## mast comes down on the floor and goes up again.

const Map = preload("res://scripts/map.gd")

var mast: Node3D
var sail: Node3D
var flag: Node3D
var fold := 0.0
var _out := 0.0
var _belly := 1.0


func rig(m: Node3D) -> void:
	mast = m.find_child("mast*", true, false)
	sail = m.find_child("sail*", true, false)
	flag = m.find_child("flag*", true, false)
	for n in [sail, flag]:
		if not n or not mast: continue
		var at: Vector3 = n.position - mast.position
		n.get_parent().remove_child(n)
		mast.add_child(n)
		n.owner = null
		n.position = at


func update(dt: float, boat) -> void:
	if not is_instance_valid(mast): return
	var fwd := Vector2(-sin(boat.yaw), -cos(boat.yaw))
	var down := 0.0 if boat.y > 1.4 else maxf(Map.lying(boat.pos, fwd, 0.0, 99.0), Map.roof(boat.pos, fwd))
	fold = lerpf(fold, down, 1.0 - exp(-(13.0 if down > fold else 4.0) * dt))
	_out = lerpf(_out, -boat.windward * lerpf(0.20, 1.10, 0.5 + 0.5 * Map.WIND.dot(fwd)), 1.0 - exp(-5.0 * dt))
	mast.rotation.x = fold * PI * 0.485
	if sail:
		# The cloth is full to leeward, and into the wind it shakes from one side to the other.
		var luff: float = boat.luff
		_belly = lerpf(_belly, -float(boat.windward), 1.0 - exp(-7.0 * dt))
		var full := lerpf(_belly, sin(boat.time * 21.0) * 0.8 + sin(boat.time * 33.0) * 0.4, luff)
		if absf(full) < 0.06: full = 0.06
		sail.rotation.y = (lerpf(_out, 0.16 * sin(boat.time * 11.0) + 0.07 * sin(boat.time * 27.0), luff) + 0.03 * sin(boat.time * 2.3) + (0.05 * sin(boat.time * 23.0) if boat.gust > 0.0 else 0.0)) * (1.0 - fold)
		sail.scale = Vector3(full, 1, lerpf(1.0, 0.10, fold))
	if flag: flag.rotation.y = atan2(Map.WIND.x, Map.WIND.y) - boat.yaw + 0.10 * sin(boat.time * 3.1)
