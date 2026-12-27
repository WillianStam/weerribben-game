extends Node3D
## Sleeping out. A tent of the kind that everybody had: orange above, brown below, and one instruction sheet that got wet.
## Six pegs, two blows each: the ring closes on the peg, and you hit when it fits. In between the wind comes, and then you hold on.
## How well you did shows: a straight tent, a crooked one, or a cloth with friends under it.

const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
const Mate = preload("res://scripts/mate.gd")

const HIGH := 1.85
const WIDE := 1.45
const LONG := 1.35
## The pegs: which side, and where along the tent.
const PEGS := [[-1, 1], [1, 1], [1, -1], [-1, -1], [-1, 0], [1, 0]]
const BLOWS := 2
## After these pegs the wind comes.
const GUSTS := [2, 4]
const GUST := 3.0
const SMALL := 34.0
const LARGE := 150.0
const RIGHT := 0.55        # from here on it stays up at night
const NIGHT := 3.1
const ORANGE := Color(0.84, 0.37, 0.09)
const BROWN := Color(0.40, 0.24, 0.14)
const TIPS := ["De gebruiksaanwijzing is nat. Hij plakt.", "Volgens mij moet dit stuk aan de andere kant.", "Mijn vader deed dit in vier minuten.", "Er blijft een stok over. Dat hoort.", "Ik houd hem vast, hoor.", "Is dit de voorkant?"]

var main: Node
var on := false
## "klap" (a peg), "wind", "af" (it stands, or not), "nacht"
var state := ""
var t := 0.0
var peg := 0
var blow := 0
## How well every peg sits, 0 to 1; below zero: not in yet.
var sits: Array = []
var hands := 0             # fingers on the glass
var gripped := 0.0
var word := ""
var gap := 0.0             # a breath between two blows
var fell := 0.0            # 0: up, 1: flat
var _at := Transform3D()
var _low := 0.0
var _cloth: MeshInstance3D
var _poles: Array = []
var _mesh := ArrayMesh.new()
var _paint_: StandardMaterial3D
var _lamp: OmniLight3D
var _me: Person
var _hammer: Node3D
var _folk: Array = []
var _pins: Array = []
var _box: Control
var _tap: Control
var _after: Callable
var _gust := 0.0
var _swing := 0.0
var _eye := Vector3.ZERO
var _lines: Array = []
var _line := 0
var _idle := 0.0
var _wait := 0.0
var _index := PackedInt32Array()


## Is there room for a tent beside a fire like this? [side, how bad it is]
static func room(spot: Array) -> Array:
	var best := [1.0, INF]
	for s: float in [1.0, -1.0]:
		var bad := 0.0
		var mid: Vector2 = spot[0] + spot[1].orthogonal() * 3.9 * s + spot[1] * 0.4
		for k in 12:
			var q := mid + Vector2.from_angle(k * TAU / 12.0) * 2.2
			if Map.water_distance(q) < 0.5 or Map.road_distance(q) < 0.6: bad += 50.0
			bad += 6.0 * Map.cover(q, 0) + (12.0 if Map.reeds(q) else 0.0)
		for k in 4: bad += 8.0 * Map.cover(mid + spot[1] * (2.0 + 1.3 * k), 0)
		if (Map.near(mid, "house") + Map.near(mid, "block")).any(func(h): return Vector2(h[0], h[1]).distance_to(mid) < maxf(h[3], h[4]) * 0.5 + 3.5): bad += 80.0
		if Map.trees.any(func(q): return Vector2(q[0], q[1]).distance_squared_to(mid) < 14.0): bad += 60.0
		if bad < best[1]: best = [s, bad]
	return best


## How straight it stands, 0 to 1.
func score() -> float:
	var sum := 0.0
	for q in sits: sum += maxf(q, 0.0)
	return sum / PEGS.size()


func says() -> String:
	var q := score()
	return "Strak als een trommel" if q > 0.88 else "Hij staat!" if q > 0.70 else "Hij staat. Soort van." if q >= RIGHT else "Dat is geen tent, dat is een zeil"


## spot: a dry place, as from vuur.gd. friends: their numbers. after: when it stands.
func begin(new_main: Node, spot: Array, friends: Array, after: Callable) -> void:
	stop()
	main = new_main
	_after = after
	on = true
	visible = true
	state = "klap"
	t = 0.0
	peg = 0
	blow = 0
	gap = 0.9
	word = ""
	fell = 0.0
	hands = 0
	_gust = 0.0
	_eye = Vector3.ZERO
	sits = PEGS.map(func(_p): return -1.0)
	var out: Vector2 = spot[1]
	var side: float = room(spot)[0]
	var mid: Vector2 = spot[0] + out.orthogonal() * 3.9 * side + out * 0.4
	_low = maxf(Map.ground(mid), 0.12)
	_at = Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(mid.x, _low, mid.y))
	if not _cloth:
		_paint_ = StandardMaterial3D.new()
		_paint_.vertex_color_use_as_albedo = true
		_paint_.cull_mode = BaseMaterial3D.CULL_DISABLED
		_paint_.roughness = 0.95
		_paint_.emission = Color(1.0, 0.42, 0.12)
		_cloth = MeshInstance3D.new()
		_cloth.mesh = _mesh
		_cloth.custom_aabb = AABB(Vector3(-3, -0.5, -3), Vector3(6, 4, 6))
		add_child(_cloth)
		var wood := World.material(Color(0.62, 0.50, 0.34))
		for k in 2: _poles.append(World.add(self, World.cyl(0.03, 1.0), wood, Vector3.ZERO))
		var steel := World.material(Color(0.75, 0.77, 0.80), 0.4)
		for k in PEGS.size(): _pins.append(World.add(self, World.cyl(0.018, 0.32), steel, Vector3.ZERO))
		_lamp = OmniLight3D.new()
		_lamp.light_color = Color(1.0, 0.62, 0.28)
		_lamp.omni_range = 5.5
		add_child(_lamp)
		_hammer = Node3D.new()
		add_child(_hammer)
		World.add(_hammer, World.cyl(0.018, 0.34), wood, Vector3(0, 0.10, 0))
		World.add(_hammer, World.box(0.09, 0.09, 0.20), World.material(Color(0.16, 0.16, 0.17)), Vector3(0, 0.27, 0))
		_box = Control.new()
		_box.set_anchors_preset(Control.PRESET_FULL_RECT)
		_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		main.hud.add_child(_box)
		_tap = Control.new()
		_tap.set_anchors_preset(Control.PRESET_FULL_RECT)
		_tap.mouse_filter = Control.MOUSE_FILTER_STOP
		_tap.gui_input.connect(_touch)
		_tap.draw.connect(_draw_hud)
		_box.add_child(_tap)
	_box.visible = true
	_lamp.visible = false
	_paint_.emission_enabled = false
	_me = Person.new()
	add_child(_me)
	_me.like(main.crew.who)
	for i in 3:
		var p := Person.new()
		add_child(p)
		Mate.dress(p, friends[i], true)
		_folk.append(p)
	_hammer.visible = true
	_shape()


func stop() -> void:
	if not visible or not main: return
	on = false
	visible = false
	state = ""
	if _box: _box.visible = false
	_gone()


## Everybody away: only the tent is left.
func _gone() -> void:
	for p in _folk: p.queue_free()
	_folk.clear()
	if _me: _me.queue_free()
	_me = null
	if _hammer: _hammer.visible = false


## How long the ring takes: a little shorter every peg.
func _long() -> float: return 1.15 - 0.055 * peg


## The moment that the ring fits.
func due() -> float: return _long() * (LARGE - SMALL) / LARGE


func press() -> void:
	hands += 1
	if state == "af" and t > 1.2: _ready_()
	elif state == "klap" and gap <= 0.0: _hit(absf(t - due()))


func release() -> void: hands = maxi(0, hands - 1)


func _hit(off: float) -> void:
	var good := 1.0 if off < 0.075 else 0.72 if off < 0.16 else 0.2
	word = "Raak!" if good == 1.0 else "Goed" if good > 0.5 else "Au! Je duim" if off < 0.6 else "Mis!"
	_swing = 1.0
	main.sound.one("thud", 1.7 + 0.25 * blow, 0.8)
	if good < 0.5: main.sound.one("beep", 0.6, 0.3)
	elif good == 1.0: main.sound.one("point", 0.9 + 0.08 * (peg * BLOWS + blow), 0.5)
	sits[peg] = maxf(sits[peg], 0.0) + good / BLOWS
	blow += 1
	gap = 0.42
	t = 0.0
	if blow < BLOWS: return
	blow = 0
	peg += 1
	gap = 1.0
	if peg in GUSTS:
		state = "wind"
		gripped = 0.0
		main.sound.one("whoosh", 0.45, 0.9)
	elif peg >= PEGS.size(): _up()


func _up() -> void:
	state = "af"
	t = 0.0
	main.prizes.most("tent", roundi(score() * 100.0))
	main.sound.one("finish" if score() >= RIGHT else "krak", 1.0, 0.7)


func _ready_() -> void:
	state = "staat"
	_box.visible = false
	_after.call()


func _touch(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e is InputEventMouseButton and e.device == InputEvent.DEVICE_ID_EMULATION: return
		if e.pressed: press()
		else: release()


func _unhandled_key_input(e: InputEvent) -> void:
	if not on or e.is_echo() or e.physical_keycode != KEY_SPACE: return
	if e.pressed: press()
	else: release()


func step(dt: float) -> void:
	if not on: return
	match state:
		"klap":
			if gap > 0.0:
				gap -= dt
				if gap <= 0.0: t = 0.0
				return
			t += dt
			if t > _long(): _hit(9.0)
		"wind":
			t += dt
			_gust = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(GUST - 0.5, GUST, t))
			if t > 0.7 and t < GUST - 0.4 and hands > 0: gripped += dt
			if t >= GUST:
				_gust = 0.0
				if gripped < (GUST - 1.1) * 0.6:
					# One comes out again.
					sits[peg - 1] *= 0.35
					word = "Daar gaat een haring!"
					main.sound.one("krak", 1.2, 0.6)
				else:
					word = "Goed vastgehouden"
					main.sound.one("point", 1.2, 0.5)
				state = "klap"
				gap = 1.2
				t = 0.0
		"af":
			t += dt
			if t > 6.0: _ready_()


## Inside with the lamp on. lines: [who, what]; an empty name with "krak" as the text: there it goes.
func night(lines: Array, after: Callable) -> void:
	_gone()
	_lines = lines
	_line = 0
	_after = after
	on = true
	state = "nacht"
	t = 0.0
	_eye = Vector3.ZERO
	_lamp.visible = true
	_paint_.emission_enabled = true
	main.hud.menus.film([], -1, [], next, skip)


func next() -> void:
	if state != "nacht" or t < 0.8: return
	if _line < _lines.size(): t = maxf(t, 1.6 + _line * NIGHT)
	else: skip()


func skip() -> void:
	if state != "nacht" or t < 0.8: return
	state = "staat"
	_after.call()


func update(dt: float) -> void:
	if not visible: return
	_idle += dt
	if not on: return
	_wait -= dt
	if state == "nacht":
		t += dt
		if _line < _lines.size() and t > 1.6 + _line * NIGHT:
			var l: Array = _lines[_line]
			_line += 1
			if l[1] == "krak":
				fell = 0.01
				main.sound.one("krak", 0.9, 1.0)
				main.sound.one("thud", 0.7, 0.8)
				main.hud.menus.film([], -1, [], next, skip)
			else:
				if l.size() > 2: main.sound.one(l[2], 0.9, 0.7)
				main.hud.menus.film([l[0], l[1]], -1, [], next, skip)
		if t > 1.6 + _lines.size() * NIGHT + 0.8: skip()
	if fell > 0.0: fell = minf(1.0, fell + dt * 1.6)
	_lamp.light_energy = (1.7 + 0.08 * sin(_idle * 7.0)) * (1.0 - 0.65 * fell)
	_paint_.emission_energy_multiplier = 0.42 * (1.0 - 0.55 * fell)
	# Thirty times a second is enough for a cloth.
	if _wait <= 0.0:
		_wait = 0.03
		_shape()
	if state != "nacht" and _me: _people(dt)
	_tap.queue_redraw()


## Where the cloth meets the ground, at this place along the side.
func _edge(side: int, along: float) -> Vector3:
	var a := absf(along)
	var one := _foot(side, 0)
	var two := _foot(side, int(signf(along)) if along != 0.0 else 1)
	return one.lerp(two, a)


func _foot(side: int, end: int) -> Vector3:
	var i := 0
	for k in PEGS.size():
		if PEGS[k][0] == side and PEGS[k][1] == end: i = k
	var q: float = sits[i]
	var z := end * LONG
	if q < 0.0:
		# Not in yet: it hangs and flaps.
		var ends_ := 0
		for k in PEGS.size(): if PEGS[k][0] == side and PEGS[k][1] != 0 and sits[k] >= 0.0: ends_ += 1
		if end == 0 and ends_ == 2: return Vector3(side * (WIDE - 0.16), 0.10 + 0.05 * sin(_idle * 5.0) + 0.5 * _gust, 0)
		return Vector3(side * (0.92 + 0.10 * sin(_idle * 3.0 + i) + 0.7 * _gust), 0.26 + 0.07 * sin(_idle * 4.3 + i * 2.0) + (0.75 + 0.2 * sin(_idle * 17.0 + i)) * _gust, z)
	var off := 1.0 - q
	return Vector3(side * (WIDE - 0.42 * off), 0.03 + 0.10 * off * (1.0 + 0.4 * sin(_idle * 6.0 + i)), z + 0.30 * off * sin(i * 2.7 + 1.0))


func _top(along: float) -> Vector3:
	var lean := 0.0
	for k in PEGS.size(): lean += PEGS[k][0] * maxf(sits[k], 0.35)
	lean = lean * 0.16 + 0.05 * sin(_idle * 14.0) * _gust
	var slack := 1.0 - score()
	var y := HIGH - 0.10 * slack - (0.05 + 0.20 * slack) * (1.0 - along * along)
	if fell > 0.0: y = lerpf(y, 0.42 + 0.16 * sin(along * 5.0 + 1.0) + 0.05 * sin(_idle * 5.0 + along * 4.0), fell * fell)
	return Vector3(lean + fell * 0.4, y, along * LONG)


func _shape() -> void:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var slack := 1.0 - score()
	var quad := func(a: Vector3, b: Vector3, d: Vector3, e: Vector3, low: float, high: float):
		var up := (b - a).cross(e - a).normalized()
		if up == Vector3.ZERO: up = Vector3.UP
		var u := BROWN if low > 0.71 else ORANGE
		var l := BROWN if high > 0.76 else ORANGE
		for q in [a, b, d, a, d, e]: p.append(q)
		for k in 6: n.append(up)
		for q in [u, u, l, u, l, l]: c.append(q)
	var rows := [0.0, 0.25, 0.5, 0.74, 0.745, 1.0]
	# The two slopes.
	for side in [-1, 1]:
		var net := []
		for i in 7:
			var along := i / 3.0 - 1.0
			var top := _top(along)
			var low := _edge(side, along)
			var line_ := []
			for v: float in rows:
				var q := top.lerp(low, v)
				var bulge := sin(v * PI) * (0.03 * sin(_idle * 2.6 + i) + (0.10 + 0.13 * sin(_idle * 13.0 + i * 1.3)) * _gust + slack * 0.10 * sin(i * 2.0 + side) - 0.05 * slack)
				q += Vector3(side * 0.8, 0.6, 0) * bulge
				if fell > 0.0: q.y = maxf(q.y, 0.05) + fell * sin(v * PI) * (0.16 + 0.14 * sin(i * 2.4 + side + _idle * 3.0))
				line_.append(q)
			net.append(line_)
		for i in 6:
			for k in rows.size() - 1:
				if k == 3: continue
				if side > 0: quad.call(net[i + 1][k], net[i][k], net[i][k + 1], net[i + 1][k + 1], rows[k], rows[k + 1])
				else: quad.call(net[i][k], net[i + 1][k], net[i + 1][k + 1], net[i][k + 1], rows[k], rows[k + 1])
	# Back and front; the front hangs open in the middle.
	for end in [-1, 1]:
		var top := _top(end)
		var l := _edge(-1, end)
		var r := _edge(1, end)
		for k in rows.size() - 1:
			if k == 3: continue
			var a := top.lerp(l, rows[k])
			var b := top.lerp(r, rows[k])
			var d := top.lerp(r, rows[k + 1])
			var e := top.lerp(l, rows[k + 1])
			if end < 0: quad.call(b, a, e, d, rows[k], rows[k + 1])
			else:
				var o0: float = 0.5 - 0.34 * rows[k]
				var o1: float = 0.5 - 0.34 * rows[k + 1]
				quad.call(a, a.lerp(b, o0), e.lerp(d, o1), e, rows[k], rows[k + 1])
				quad.call(b.lerp(a, o0), b, d, d.lerp(e, o1), rows[k], rows[k + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = p
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	_mesh.clear_surfaces()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_cloth.material_override = _paint_
	_cloth.transform = _at
	for k in 2:
		var end := k * 2 - 1
		var top := _top(end) + Vector3(0, 0.10, 0)
		var foot := Vector3(0, 0, end * LONG)
		var way := top - foot
		var up := way.normalized()
		var x := up.cross(Vector3(0, 0, 1)).normalized()
		_poles[k].transform = _at * Transform3D(Basis(x, up * way.length(), x.cross(up)), foot + way * 0.5)
	for k in PEGS.size():
		var f := _foot(PEGS[k][0], PEGS[k][1])
		_pins[k].visible = sits[k] >= 0.0 or k == peg and state == "klap"
		var deep := 0.16 - (0.13 * maxf(sits[k], 0.0) if sits[k] >= 0.0 else 0.0)
		_pins[k].transform = _at * Transform3D(Basis(Vector3(0, 0, 1), -PEGS[k][0] * (0.35 + 0.5 * (1.0 - maxf(sits[k], 0.0)) * (1.0 if sits[k] >= 0.0 else 0.0))), Vector3(PEGS[k][0] * WIDE if sits[k] < 0.0 else f.x + PEGS[k][0] * 0.05, deep, PEGS[k][1] * LONG))
	_lamp.position = _at * Vector3(0, 0.75 - 0.3 * fell, 0.2)


func _pin() -> Vector3:
	var k := mini(peg, PEGS.size() - 1)
	return Vector3(PEGS[k][0] * WIDE, 0.12, PEGS[k][1] * LONG)


func _people(dt: float) -> void:
	_swing = maxf(0.0, _swing - dt * 5.0)
	# You kneel beside the peg, back to nobody in particular.
	var pin := _pin()
	var s := signf(pin.x)
	var here := pin + Vector3(s * 0.62, -0.12, 0.10)
	var ready_ := smoothstep(0.0, due(), t) if state == "klap" and gap <= 0.0 else 0.0
	var up := lerpf(0.75, 1.35, ready_) if _swing <= 0.0 else 0.30
	if state == "wind": up = 0.5
	if state in ["klap", "wind"]:
		var want := _at * Transform3D(Basis(Vector3.UP, s * PI * 0.5), here)
		_me.global_transform = want if _me.global_position.distance_to(want.origin) > 0.05 and gap > 0.5 or _me.global_position == Vector3.ZERO else want
		_me.pose({"hip": Vector3(0, 0.46, 0.10), "bend": Vector3(-0.55, 0, 0), "look": Vector3(-0.25, 0, 0), "knee": Vector3(0, 0.6, -1), "fl": Vector3(-0.14, 0.08, 0.42), "fr": Vector3(0.18, 0.08, -0.18),
			"hl": Vector3(-0.10, 0.26 if state == "klap" else 0.55, -0.60), "hr": Vector3(0.16, up, -0.52 + 0.20 * (up - 0.3))}, dt, 26.0)
	else:
		_me.global_transform = _at * Transform3D(Basis(Vector3.UP, 0.35), Vector3(1.9, 0, 2.0))
		_me.pose({"hl": Vector3(-0.32, 0.98, -0.02), "hr": Vector3(0.32, 0.98, -0.02), "look": Vector3(0.05, 0.3 * sin(_idle), 0)} if score() < 0.7 else {"hl": Vector3(-0.42, 1.80 + 0.06 * sin(_idle * 8.0), -0.1), "hr": Vector3(0.42, 1.80 - 0.06 * sin(_idle * 8.0), -0.1)}, dt)
	var hand := Vector3(_me.now.hr)
	_hammer.visible = state in ["klap", "wind"]
	_hammer.global_transform = _me.global_transform * Transform3D(Basis(Vector3.RIGHT, -0.9 if _swing <= 0.0 else -1.75), hand)
	# One at each pole, and one who knows how it should be done.
	for i in 2:
		var end := 1.0 - i * 2.0
		var hold := _top(end)
		var hang := _gust * (1.0 if hands > 0 else 0.3)
		_folk[i].global_transform = _at * Transform3D(Basis(Vector3.UP, 0.0 if end > 0.0 else PI), Vector3(0.34 * end, 0, end * (LONG + 0.46)))
		if state == "af": _folk[i].pose({"hl": Vector3(-0.30, 0.90, -0.1), "hr": Vector3(0.36, 1.75 + 0.05 * sin(_idle * 7.0 + i), -0.12)} if score() > RIGHT else {"hl": Vector3(-0.10, 1.66, -0.14), "hr": Vector3(0.10, 1.68, -0.14), "bend": Vector3(-0.1, 0, 0)}, dt)
		else: _folk[i].pose({"hip": Vector3(0, 0.90 - 0.10 * _gust, 0.06 + 0.10 * _gust), "bend": Vector3(-0.06 + 0.14 * hang, 0, 0), "hl": Vector3(-0.30 * end * 0.0 - 0.14, hold.y - 0.35, -0.44), "hr": Vector3(0.02, hold.y - 0.12, -0.46), "look": Vector3(0.12, 0.25 * sin(_idle * 0.9 + i), 0)}, dt)
	_folk[2].global_transform = _at * Transform3D(Basis(Vector3.UP, -0.5), Vector3(-2.5, 0, 1.7))
	_folk[2].pose({"hl": Vector3(-0.24, 1.10, -0.34), "hr": Vector3(0.40, 1.28 + 0.12 * sin(_idle * 2.3), -0.36), "look": Vector3(-0.1 + 0.15 * sin(_idle * 0.7), -0.3, 0)}, dt)


func view(cam: Camera3D, portrait: bool, dt: float) -> void:
	var pin := _pin()
	var from := Vector3(signf(pin.x) * 3.1, 1.75, 5.0)
	var to := Vector3(pin.x * (0.42 if not portrait else 0.75), 0.78, pin.z * 0.4)
	if pin.z < -0.5: from = Vector3(signf(pin.x) * 5.4, 1.9, 2.2)
	if state in ["wind", "af", "staat"]:
		from = Vector3(-1.5, 1.6, 6.4)
		to = Vector3(0, 0.95, 0)
	if state == "nacht" or state == "staat" and _lamp.visible:
		from = Vector3(1.4 - 0.05 * t, 1.25, 6.2 - 0.06 * t)
		to = Vector3(0, 0.95 if not portrait else 0.6, 0)
	if portrait: from *= Vector3(1.12, 1.1, 1.12)
	if _eye == Vector3.ZERO: _eye = from
	_eye = _eye.lerp(from, 1.0 - exp(-4.0 * dt))
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.fov = 62.0 if portrait else 40.0
	cam.position = _at * _eye
	cam.look_at(_at * to)


func _draw_hud() -> void:
	if not on or state == "nacht": return
	var c := _tap
	var tall: bool = main.hud.tall
	var m: Vector2 = main.hud.menus.edge
	var view_ := c.size
	var f := Look.big()
	var small := Look.body()
	var top := m.y + (8.0 if not tall else 60.0)
	var put := func(text: String, y: float, size: int, colour: Color, font: Font):
		var wide := font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if wide > view_.x - 40.0: size = int(size * (view_.x - 40.0) / wide)
		c.draw_string_outline(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, view_.x, size, 12, Color(Look.INK, 0.85 * colour.a))
		c.draw_string(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, view_.x, size, colour)
	match state:
		"klap":
			put.call("Haring %d van %d" % [peg + 1, PEGS.size()], top + 26, 24, Look.CREAM, f)
			put.call(word if gap > 0.0 and word != "" else "Tik als de ring past", top + 82, 44, Look.GOLD if word == "Raak!" and gap > 0.0 else Look.CREAM, f)
			if peg > 0 or blow > 0: put.call("\"%s\"" % TIPS[peg % TIPS.size()], view_.y - (170.0 if tall else 40.0), 24, Look.CREAM, small)
			var cam: Camera3D = main.cam
			var at: Vector2 = cam.unproject_position(_at * _pin()) * c.get_viewport_transform().affine_inverse().get_scale() if false else cam.unproject_position(_at * _pin())
			c.draw_arc(at, SMALL, 0, TAU, 40, Look.INK, 9.0, true)
			c.draw_arc(at, SMALL, 0, TAU, 40, Look.CREAM, 5.0, true)
			if gap <= 0.0:
				var r := LARGE * (1.0 - t / _long())
				var fits := absf(t - due()) < 0.10
				c.draw_arc(at, maxf(r, 2.0), 0, TAU, 48, Look.INK, 10.0, true)
				c.draw_arc(at, maxf(r, 2.0), 0, TAU, 48, Look.GOLD if fits else Look.ORANGE, 6.0, true)
		"wind":
			put.call("Windvlaag!", top + 26, 24, Look.CREAM, f)
			put.call("Houd vast!" if hands == 0 else "Vasthouden...", top + 82, 50, Look.GOLD if hands == 0 else Look.CREAM, f)
		"af":
			put.call(says(), top + 60, 44, Look.CREAM, f)
			put.call("%d%% recht" % roundi(score() * 100.0), top + 116, 48, Look.GOLD, f)
			if t > 1.6: put.call("Tik om verder te gaan", view_.y - (150.0 if tall else 36.0), 21, Color(Look.CREAM, 0.6 + 0.4 * sin(t * 4.0)), small)
