extends Node3D
## Whoever falls off: a loose doll of thirteen points held together by sticks. It is thrown, skims over the water like a
## flat stone, floats for a moment and is pulled back to its place. Only for the eye: the boat sails on without waiting.

const Map = preload("res://scripts/map.gd")
const Person = preload("res://scripts/person.gd")
enum { P, N, H, SL, SR, EL, ER, HL, HR, KL, KR, FL, FR }
## a, b, length
const STICKS := [[P, N, 0.47], [SL, SR, 0.37], [P, SL, 0.49], [P, SR, 0.49], [N, SL, 0.19], [N, SR, 0.19], [N, H, 0.20], [H, SL, 0.27], [H, SR, 0.27], [H, P, 0.67],
	[SL, EL, 0.28], [SR, ER, 0.28], [EL, HL, 0.32], [ER, HR, 0.32], [P, KL, 0.45], [P, KR, 0.45], [KL, FL, 0.42], [KR, FR, 0.42]]
## Not closer together than this, or it folds double.
const APART := [[KL, KR, 0.18], [FL, FR, 0.16], [KL, SL, 0.30], [KR, SR, 0.30], [HL, HR, 0.16], [FL, P, 0.30], [FR, P, 0.30], [HL, H, 0.18], [HR, H, 0.18], [EL, P, 0.24], [ER, P, 0.24]]
## Seconds before he is pulled back.
var fly := FLY
const FLY := 1.25        # seconds before he is pulled back
const BACK := 0.55
const TICK := 1.0 / 60.0

signal wet(at: Vector3, hard: float)

var on := false
var t := 0.0
var who: Person
var _p: PackedVector3Array = []
var _q: PackedVector3Array = []
var _skips := 0
var _rest := 0.0
var _from := Vector3.ZERO


## like: the figure on board, that stays out of sight for as long as this takes. push: how it flies off.
func throw(like: Person, push: Vector3, twist: Vector3, long := FLY) -> void:
	fly = long
	if who: who.queue_free()
	who = Person.new()
	add_child(who)
	who.like(like)
	on = true
	visible = true
	t = 0.0
	_skips = 0
	_rest = 0.0
	var f := like.global_transform.orthonormalized()
	var now: Dictionary = like.now
	var hips := Basis.from_euler(now.turn)
	var chest := hips * Basis.from_euler(now.bend)
	var hip: Vector3 = now.hip
	var neck := hip + chest * Vector3(0, 0.47, 0)
	var pts := [hip, neck, neck + chest * Vector3(0, 0.20, 0), neck + chest * Vector3(-0.185, -0.02, 0), neck + chest * Vector3(0.185, -0.02, 0), Vector3.ZERO, Vector3.ZERO, now.hl, now.hr, Vector3.ZERO, Vector3.ZERO, now.fl, now.fr]
	pts[EL] = (pts[SL] + pts[HL]) * 0.5 + Vector3(-0.1, -0.1, 0)
	pts[ER] = (pts[SR] + pts[HR]) * 0.5 + Vector3(0.1, -0.1, 0)
	pts[KL] = (hip + pts[FL]) * 0.5 + hips * Vector3(-0.05, 0, -0.15)
	pts[KR] = (hip + pts[FR]) * 0.5 + hips * Vector3(0.05, 0, -0.15)
	_p.resize(13)
	_q.resize(13)
	var mid: Vector3 = f * hip
	for i in 13:
		_p[i] = f * (pts[i] as Vector3) + Vector3(0, 0.25, 0)
		var v := push + twist.cross(_p[i] - mid) + Vector3(randf_range(-1, 1), randf_range(-0.6, 1.2), randf_range(-1, 1)) * (1.6 if i >= HL else 0.5)
		_q[i] = _p[i] - v * TICK
	_pose()


## Where he is now.
func place() -> Vector3:
	return _p[P]


func stop() -> void:
	on = false
	visible = false


## home: where the hips belong on board. Gives back true as long as the place on board is empty.
func update(dt: float, clock: float, home: Vector3) -> bool:
	if not on: return false
	t += dt
	_rest += minf(dt, 0.1)
	while _rest >= TICK:
		_rest -= TICK
		_tick(clock)
	if t > fly:
		# Grabs the edge and swings himself back on board.
		var k := clampf((t - fly) / BACK, 0.0, 1.0)
		if _from == Vector3.ZERO: _from = _p[P]
		var to := _from.lerp(home, smoothstep(0.0, 1.0, k)) + Vector3(0, 1.3 * sin(PI * k), 0)
		var move := to - _p[P]
		for i in 13:
			_p[i] += move
			_q[i] += move
			if i in [N, H]: _p[i] = _p[i].lerp(to + Vector3(0, 0.47 if i == N else 0.67, 0), 0.25 * k)
		if k >= 1.0:
			_from = Vector3.ZERO
			stop()
			return false
	else: _from = Vector3.ZERO
	_pose()
	return true


func _tick(clock: float) -> void:
	var hit := 0.0
	for i in 13:
		var v := (_p[i] - _q[i]) / TICK
		var water := Map.wave(Vector2(_p[i].x, _p[i].z), clock) if i == P else -99.0
		if i == P: _rest = _rest
		var top: float = water if i == P else _level
		if i == P: _level = water
		var deep := top - _p[i].y
		if deep > 0.0:
			if i in [P, N, SL, SR]: hit = maxf(hit, -v.y)
			# The vest keeps the chest up; the rest hangs in the water.
			v.y += (34.0 if i in [N, H, SL, SR] else 16.0 if i == P else 11.0) * minf(deep, 0.5) * TICK * 4.0 - 14.0 * TICK
			var drag := exp(-(2.6 if _skips < 3 else 5.0) * TICK)
			v.x *= drag
			v.z *= drag
			v.y *= exp(-7.0 * TICK)
		else: v.y -= 14.0 * TICK
		v = v.limit_length(32.0)
		_q[i] = _p[i]
		_p[i] += v * TICK
	# Fast and flat over the water: he bounces, limbs everywhere.
	if hit > 1.2:
		var going := (_p[P] - _q[P]) / TICK
		var flat := Vector2(going.x, going.z).length()
		if _skips < 3 and flat > 4.0:
			var up := minf(hit * 0.55 + flat * 0.10, 4.6)
			var turn := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 5.0
			for i in 13:
				var v := (_p[i] - _q[i]) / TICK
				v.y = up * randf_range(0.7, 1.3)
				v += turn.cross(_p[i] - _p[P])
				_q[i] = _p[i] - v * TICK
		wet.emit(Vector3(_p[P].x, 0.1, _p[P].z), clampf(hit / 7.0, 0.25, 1.0) if _skips < 3 else 0.2)
		_skips += 1
	for k in 6:
		for s in STICKS: _pull(s[0], s[1], s[2], true)
		for s in APART: _pull(s[0], s[1], s[2], false)

var _level := 0.0


func _pull(a: int, b: int, long: float, both: bool) -> void:
	var d := _p[b] - _p[a]
	var l := maxf(d.length(), 0.001)
	if not both and l > long: return
	var m := d * (0.5 * (l - long) / l)
	_p[a] += m
	_p[b] -= m


## Points to a figure: the back gives the way it lies, hands and feet follow, elbows and knees show which way they fold.
func _pose() -> void:
	var up := (_p[N] - _p[P]).normalized()
	var x := _p[SR] - _p[SL]
	x = (x - up * x.dot(up)).normalized()
	if not x.is_normalized(): x = up.cross(Vector3.FORWARD).normalized()
	var hips := Basis(x, up, x.cross(up))
	var o := _p[P]
	who.global_transform = Transform3D(Basis(), o)
	var head := hips.inverse() * (_p[H] - _p[N]).normalized()
	var knee := hips.inverse() * ((_p[KL] + _p[KR]) - o - (_p[FL] + _p[FR]) * 0.5)
	var elbow := (_p[EL] + _p[ER]) - (_p[SL] + _p[SR] + _p[HL] + _p[HR]) * 0.5
	var e := hips.get_euler()
	who.snap({"hip": Vector3.ZERO, "turn": e, "look": Vector3(clampf(atan2(head.z, head.y), -0.9, 0.9), 0, clampf(-head.x, -0.7, 0.7)),
		"hl": _p[HL] - o, "hr": _p[HR] - o, "fl": _p[FL] - o, "fr": _p[FR] - o, "elbow": elbow + Vector3(0, -0.02, 0.02), "knee": knee + Vector3(0, 0, -0.05), "tip": clampf(e.x, -1.3, 1.3), "pl": Vector3(0, -1, 0), "pr": Vector3(0, -1, 0)})
