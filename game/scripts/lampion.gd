extends Node3D
## The eleventh of November, by boat. "zing": lie still in front of a door until the song is over, and catch what they throw.
## "stoet": four little boats follow you through the village with a paper lantern each. Too fast, or a gust of wind, and one
## goes out. Both hang two lanterns on your own boat.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Rival = preload("res://scripts/rival.gd")
const PAPER := [Color(1.0, 0.62, 0.20), Color(1.0, 0.30, 0.16), Color(0.98, 0.84, 0.34), Color(0.36, 0.80, 0.52), Color(0.42, 0.62, 1.0)]
## The song at the door: pitch and syllable, one every beat.
const TUNE := [[67, "o"], [67, "e"], [69, "a"], [67, "o"], [64, "o"], [0, ""], [67, "i"], [67, "a"], [69, "i"], [67, "e"], [64, "o"]]
const BEAT := 0.27
const SONG := 11 * BEAT
## Who follows: whose clothes, in which boat.
const CREW := [["sproet", "boat"], ["krullie", "fluister"], ["slof", "punter"], ["lange", "boat"]]
const GAP := 7.5
const BLOWS := 16.0          # faster than this and they start to flicker
const GUST := 9.0            # and so much in a gust
const WARN := 1.3

var main: Node
var kind := ""
## The song: how long you have been singing.
var sung := 0.0
## The parade: how each lantern burns, 1 to 0; the last one is yours.
var flame := [1.0, 1.0, 1.0, 1.0, 1.0]
## Seconds until the next gust; below zero it blows.
var wind := 7.0
var _boats: Array = []
var _trail: Array = []       # [place, metres]
var _far := 0.0
var _paper: Array = []       # [node of the lantern, material, colour]
var _sticks: Array = []
var _row: Control          # how the five are doing: they follow behind you, where you cannot see them
var _clock := 0.0


func begin(new_main: Node, what: String) -> void:
	main = new_main
	kind = what
	name = "Lampion"
	for side in [-1.0, 1.0]: _sticks.append(_stick(main.boat_node, Vector3(side * 0.62, 0.55, -0.9 if side < 0.0 else 0.35), PAPER[0 if side < 0.0 else 2], side))
	if kind != "stoet": return
	_row = Control.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_row.draw.connect(_paint)
	main.hud.add_child(_row)
	main.hud.move_child(_row, 0)
	for k in CREW.size():
		var c: Array = main.scene.CAST[CREW[k][0]]
		var r := Rival.new()
		add_child(r)
		r.build(CREW[k][1], c[1], c[2])
		r._wake.material_override = main.world._shader(World.WAKE)
		_stick(r.body, Vector3(0.45, 0.6, 0.9), PAPER[(k + 1) % 5], 1.0)
		_boats.append(r)


func stop() -> void:
	for s in _sticks: if is_instance_valid(s): s.queue_free()
	_sticks.clear()
	if is_instance_valid(_row): _row.queue_free()
	_paper.clear()
	if main: main.lamp.glows.erase("lampion")


## A paper lantern on a stick.
func _stick(to: Node3D, at: Vector3, paint: Color, side: float) -> Node3D:
	var n := Node3D.new()
	to.add_child(n)
	n.position = at
	var wood := World.material(Color(0.42, 0.28, 0.16))
	World.add(n, World.cyl(0.022, 1.5), wood, Vector3(0, 0.75, 0), Vector3(0, 0, -side * 0.12))
	var hang := Node3D.new()
	n.add_child(hang)
	hang.position = Vector3(side * 0.10, 1.48, 0)
	var glow := World.material(paint, 1.9)
	var ball := SphereMesh.new()
	ball.radius = 0.19
	ball.height = 0.34
	ball.radial_segments = 14
	ball.rings = 8
	World.add(hang, ball, glow, Vector3(0, -0.24, 0))
	for y in [-0.08, -0.40]: World.add(hang, World.cyl(0.08, 0.03), wood, Vector3(0, y, 0))
	_paper.append([hang, glow, paint])
	return n


## Where they start: in a row behind you, along the lap.
func line_up() -> void:
	flame = [1.0, 1.0, 1.0, 1.0, 1.0]
	wind = 7.0
	_trail.clear()
	_far = 0.0
	var n := Map.route.size()
	for k in range(12, 0, -1): _add(Map.route[posmod(main.route_at - k, n)])
	_add(main.boat.pos)
	_follow(0.0)


func _add(p: Vector2) -> void:
	if not _trail.is_empty(): _far += p.distance_to(_trail[-1][0])
	_trail.append([p, _far])
	if _trail.size() > 220: _trail.pop_front()


func _at(s: float) -> Vector2:
	for i in range(_trail.size() - 1, 0, -1):
		if _trail[i - 1][1] <= s:
			var long: float = _trail[i][1] - _trail[i - 1][1]
			return _trail[i - 1][0].lerp(_trail[i][0], clampf((s - _trail[i - 1][1]) / maxf(long, 0.01), 0.0, 1.0))
	return _trail[0][0]


func _follow(dt: float) -> void:
	for k in _boats.size():
		var r = _boats[k]
		var s: float = _far + main.boat.pos.distance_to(_trail[-1][0]) - (k + 1) * GAP - 4.5
		var p := _at(s)
		var d := _at(s + 2.0) - _at(s - 2.0)
		if dt > 0.0: r.speed = lerpf(r.speed, minf(p.distance_to(r.pos) / dt, 26.0), 1.0 - exp(-4.0 * dt))
		r.pos = p
		if d.length() > 0.1:
			if dt > 0.0: r._face(atan2(-d.x, -d.y), dt)
			else: r.yaw = atan2(-d.x, -d.y)
		if dt <= 0.0: continue
		for l in Map.near(p, "log"):
			if r.lift <= 0.0 and Vector2(l[0], l[1]).distance_to(_at(s + maxf(r.speed, 6.0) * 0.4)) < 2.4: r._v = 5.2
		r.lift = maxf(0.0, r.lift + r._v * dt)
		r._v = r._v - 14.0 * dt if r.lift > 0.0 else maxf(r._v, 0.0)


func lit() -> int: return flame.filter(func(f): return f > 0.0).size()


## Is it blowing, or about to?
func gust() -> bool: return kind == "stoet" and wind < WARN


## The parade for one step. False when the last light has gone out.
func parade(dt: float) -> bool:
	if _trail.is_empty(): line_up()
	if main.boat.pos.distance_to(_trail[-1][0]) > 0.6: _add(main.boat.pos)
	_follow(dt)
	var was := wind
	wind -= dt
	if was >= WARN and wind < WARN:
		main.hud.say("Windvlaag!", "Gas los, anders waaien ze uit")
		main.sound.one("whoosh", 0.6, 0.8)
	if wind < -2.4: wind = randf_range(6.5, 10.5)
	var most := GUST if wind < 0.0 else BLOWS
	for k in 5:
		if flame[k] <= 0.0: continue
		var over: float = main.boat.speed - most
		# The last boat catches the most wind.
		flame[k] += (-over * [0.050, 0.062, 0.075, 0.090, 0.040][k] if over > 0.0 else 0.35) * dt
		flame[k] = minf(flame[k], 1.0)
		if flame[k] <= 0.0: _out(k)
	return lit() > 0


func _out(k: int) -> void:
	flame[k] = 0.0
	main.sound.one("whoosh", 1.6, 0.5)
	var who: Array = ["Sproet: \"Hij is UIT!\"", "Krullie: \"Dat was de wind, niet ik.\"", "Slof: \"O. Ik dacht dat ik sliep.\"", "Lange: \"Ik kan nu niks meer zien.\"", "Die van jou. Gelukkig heb je er nog een vis bij."]
	main.hud.say("Daar gaat een lichtje uit", who[k])


## You hit something: every flame ducks.
func bump() -> void:
	if kind != "stoet": return
	for k in 5:
		if flame[k] <= 0.0: continue
		flame[k] -= 0.40
		if flame[k] <= 0.0: _out(k)


## In front of the door. True when the song is over.
func sing(dt: float, near: bool, quick: float) -> bool:
	if not near:
		if sung > 0.6: main.hud.say("Het liedje was nog niet uit!", "Ze doen de deur weer dicht")
		sung = 0.0
		return false
	var beat := int(sung / BEAT)
	sung += dt * quick
	if (int(sung / BEAT) != beat or sung <= dt * quick) and int(sung / BEAT) < TUNE.size():
		var n: Array = TUNE[int(sung / BEAT)]
		if n[0] > 0: main.band.choir(n[0], n[1])
	if sung < SONG: return false
	sung = 0.0
	return true


## Five little lanterns: yours in front, Lange at the back. They shrink and shiver before they go out.
func _paint() -> void:
	var v := _row.size
	var mid := Vector2(v.x * 0.5, v.y * 0.205 if v.y > v.x else 42.0)
	for i in 5:
		var k: int = [4, 0, 1, 2, 3][i]
		var f: float = flame[k]
		var c := mid + Vector2((i - 2) * 52.0, 0)
		if f > 0.0 and (f < 0.65 or gust()): c.x += 2.5 * sin(_clock * 31.0 + i)
		var paint: Color = PAPER[0 if k == 4 else (k + 1) % 5]
		_row.draw_circle(c, 17.0, Color(0.05, 0.09, 0.12, 0.62))
		if f <= 0.0:
			_row.draw_line(c + Vector2(-7, -7), c + Vector2(7, 7), Color(1, 1, 1, 0.35), 3.0, true)
			_row.draw_line(c + Vector2(7, -7), c + Vector2(-7, 7), Color(1, 1, 1, 0.35), 3.0, true)
			continue
		_row.draw_circle(c, 17.0, Color(paint, 0.22 * f))
		_row.draw_circle(c, 5.0 + 7.0 * f, paint)
		_row.draw_circle(c + Vector2(0, 1), 2.0 + 3.0 * f, Color(1, 0.97, 0.80))


func update(dt: float, t: float, me: Vector3) -> void:
	_clock = t
	if is_instance_valid(_row):
		_row.visible = main.started and not main.menu_open
		_row.queue_redraw()
	for r in _boats: r.update(dt, t, me, 220.0)
	var out := []
	for i in _paper.size():
		var q: Array = _paper[i]
		if not is_instance_valid(q[0]): continue
		var k := 1.0
		if kind == "stoet": k = flame[4] if i < 2 else flame[i - 2]
		var gale := 1.0 if gust() else 0.0
		q[0].rotation = Vector3(0.10 * sin(t * 2.1 + i) + 0.25 * gale * sin(t * 11.0 + i), 0, 0.12 * sin(t * 1.7 + i * 2.0) + 0.45 * gale)
		if k <= 0.0: q[1].emission_energy_multiplier = 0.0
		else:
			# Close to going out it flickers.
			var see := k * (1.0 if k > 0.65 else 0.62 + 0.38 * sin(t * 23.0 + i * 3.0))
			q[1].emission_energy_multiplier = 0.3 + 0.95 * see
			var p: Vector3 = q[0].global_position + Vector3(0, -0.24, 0)
			out.append([p, Color(q[2].r, q[2].g * 0.85, q[2].b * 0.7, 1.9 * see)])
	main.lamp.glows["lampion"] = out
