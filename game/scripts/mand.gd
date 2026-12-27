extends Node3D
## Up in the balloon yourself. You cannot steer one of these: high up the wind blows to the right, low down to the left. So
## you steer with your height. Hold a thumb down and the fire burns, let go and you sink. Down there your friends are waiting
## for a sandwich, and the ring on the water shows where it would land now.

const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Rival = preload("res://scripts/rival.gd")
const Book = preload("res://scripts/boek.gd")

## Over the village, where most houses stand along the water: the point of the lap where it begins, and how many on it ends.
const FROM := {"belt": 56, "giethoorn": 84, "beulaker": 996, "zwartsluis": 1044, "kalenberg": 860}
const LAP := 156
const SWAY := 13.0         # how far the way of the balloon wanders off the water
const PACE := 8.6
const LOW := 13.0
const HIGH := 40.0
const EVEN := 25.0         # the height where the wind does not know what it wants
const BREAD := 16
const SWARM := 75        # right through the starlings, in the evening
const MANY := 12
const G := 9.8
const Person = preload("res://scripts/person.gd")
const Mate = preload("res://scripts/mate.gd")
const CREW := [["sproet", "visser"], ["slof", "punter"], ["krullie", "fluister"], ["lange", "boat"], ["geert", "punter"]]
const THANKS := ["OP SCHOOT!", "Met kaas?!", "Hebbes!", "NOG EEN!", "In mijn koffie!", "Dank je, wolk!"]
const LAND := ["In de tuin van Truus", "Op het dak!", "De kippen zijn er blij mee", "Dat was het tuinpad"]
const MISS := ["Voor de eenden", "Een natte boterham", "De snoek zegt dank je", "Bijna. Zei het brood."]

var main: Node
var on := false
## "op" (before you leave), "vaar", "klaar"
var state := ""
var t := 0.0
var turn := 0.0            # metres along the way
var off := 0.0             # metres to the right of it
var long := 0.0
var _path := PackedVector2Array()
var _haze := 0.0
var high := 14.0
var climb := 0.0
var drift := 0.0
var burn := false
var left := BREAD
var points := 0
var fed := 0
var said := ""
var _said := 0.0
var _good := false
var _reload := 0.0
var _boats: Array = []     # {r, i, done, glad}
var _next := 0
var _bread: Array = []     # {n, p, v, from}
var _two: Array = []       # you and Bolle
var _ball: Node3D
var _flame: MeshInstance3D
var _ring: MeshInstance3D
var _paint_: StandardMaterial3D
var _back := []            # where your boat was
var _ask: Button
var _drop_: Button
var _box: Control
var _tap: Control
var _end: Control
var _near := 0.0
var _hiss := 0.0
var _shot := false
var _record := 0
var _eye := Vector3.ZERO
var _down := {}
var _key := false
var _tapped := false
var _rng := RandomNumberGenerator.new()


func setup(new_main: Node) -> void:
	main = new_main
	_rng.randomize()
	_ask = Look.button("Instappen!", Look.ORANGE, 30, begin)
	_ask.visible = false
	main.hud.play_ui.add_child(_ask)
	_box = Control.new()
	_box.visible = false
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.hud.add_child(_box)
	_tap = Control.new()
	_tap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tap.mouse_filter = Control.MOUSE_FILTER_STOP
	_tap.gui_input.connect(_touch)
	_tap.draw.connect(_paint)
	_box.add_child(_tap)
	_drop_ = Look.button("Broodje!", Look.ORANGE, 32)
	# With one thumb on the fire a button does not feel the other one: the page under it does the work.
	_drop_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_drop_)
	_end = Control.new()
	_end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_end)


## Whoever has touched the basket may get in.
func offer(dt: float) -> void:
	if on: return
	var sky = main.sky
	var yes: bool = main.started and main.game == "vrij" and main.mode == "boat" and main.countdown <= 0.0 and sky.task == "" and sky.fly >= 0.0 and sky.touched and sky.high() < 9.0 and not main.pursuit.on and not main.day.on and main.astray.is_empty()
	_near = _near + dt if yes else 0.0
	_ask.visible = _near > 0.3
	if _ask.visible:
		var view_: Vector2 = main.hud.play_ui.size
		_ask.size = Vector2(290, 78)
		_ask.position = Vector2((view_.x - 290.0) * 0.5, view_.y - (330.0 if main.hud.tall else 214.0))


func record(where := Map.place) -> int: return int(Book.open().get_value("race", "mand_" + where, 0))


func begin() -> void:
	if on: return
	on = true
	_ask.visible = false
	_back = [main.boat.pos, main.boat.dir(main.boat.yaw)]
	main.controls.clear()
	main.started = false
	main.sky.reset()
	main.hud.play_ui.visible = false
	main.boat.speed = 0.0
	main.boat_node.visible = false
	_box.visible = true
	visible = true
	if not _ball: _build()
	# From up here you see further.
	_haze = main.world._env.fog_density
	main.world._env.fog_density = _haze * 0.4
	_start()


## Gas under pressure: blue at the mouth, white hot inside, orange tongues that come loose at the top.
const FIRE := "
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
varying float up;
varying vec3 at;
void vertex() {
	up = clamp(VERTEX.y / 2.1 + 0.5, 0.0, 1.0);
	at = VERTEX;
	// Narrow where it comes out, and it licks more the higher it gets.
	float wide = mix(0.62, 1.05, smoothstep(0.0, 0.35, up)) * mix(1.0, 0.80, smoothstep(0.5, 1.0, up));
	VERTEX.xz *= wide * (1.0 + 0.10 * sin(TIME * 23.0 + up * 11.0));
	VERTEX.xz += vec2(sin(TIME * 17.0 - up * 9.0), cos(TIME * 13.0 - up * 7.0)) * 0.07 * up * up;
}
void fragment() {
	float heart = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float lick = 0.5 + 0.25 * sin(at.x * 19.0 + up * 21.0 - TIME * 41.0) + 0.25 * sin(at.z * 23.0 + up * 14.0 - TIME * 33.0);
	float there = heart * smoothstep(1.0, 0.45, up + 0.32 * lick * up) * smoothstep(0.0, 0.05, up);
	vec3 c = mix(vec3(0.10, 0.28, 1.0), vec3(1.0, 0.42, 0.06), smoothstep(0.05, 0.34, up));
	c = mix(c, vec3(1.0, 0.86, 0.52), smoothstep(0.35, 0.95, heart) * smoothstep(0.10, 0.35, up) * smoothstep(1.0, 0.5, up));
	ALBEDO = c * there * 1.05;
}
"


func _build() -> void:
	_ball = load("res://models/ballon.glb").instantiate()
	add_child(_ball)
	for m in _ball.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dolls: Node = _ball.find_child("volk", true, false)
	if dolls: dolls.visible = false
	for i in 2:
		var p := Person.new()
		_ball.add_child(p)
		if i == 0: p.like(main.crew.who)
		else: Mate.dress(p, 3, true)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.position = Vector3(-0.30 if i == 0 else 0.32, 0.12, 0.10 if i == 0 else -0.16)
		_two.append(p)
	var fire := SphereMesh.new()
	fire.radius = 0.30
	fire.height = 2.1
	fire.radial_segments = 14
	fire.rings = 12
	var glow := ShaderMaterial.new()
	glow.shader = Shader.new()
	glow.shader.code = FIRE
	_flame = MeshInstance3D.new()
	_flame.mesh = fire
	_flame.material_override = glow
	_flame.position.y = 3.85
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ball.add_child(_flame)
	_ring = MeshInstance3D.new()
	var hoop := TorusMesh.new()
	hoop.inner_radius = 1.9
	hoop.outer_radius = 2.35
	hoop.rings = 28
	hoop.ring_segments = 4
	_ring.mesh = hoop
	_paint_ = StandardMaterial3D.new()
	_paint_.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Seen through roofs and trees as well: you have to be able to aim.
	_paint_.no_depth_test = true
	_paint_.render_priority = 5
	_paint_.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = _paint_
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	for c in CREW:
		var r := Rival.new()
		add_child(r)
		var look: Array = main.scene.CAST[c[0]]
		r.build(c[1], look[1], look[2])
		r._wake.material_override = main.world._shader(World.WAKE)
		r.speed = 0.0
		var cone := CylinderMesh.new()
		cone.top_radius = 0.85
		cone.bottom_radius = 0.0
		cone.height = 1.5
		cone.radial_segments = 4
		cone.rings = 1
		var sign_ := MeshInstance3D.new()
		sign_.mesh = cone
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Look.ORANGE
		sign_.material_override = paint
		sign_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sign_)
		_boats.append({"who": c[0].capitalize(), "sign": sign_, "r": r, "i": -1, "done": false, "glad": 0.0, "at": Vector2.ZERO})


func _start() -> void:
	for c in _end.get_children(): c.queue_free()
	for b in _bread: b.n.queue_free()
	_bread.clear()
	_record = record()
	state = "op"
	t = 0.0
	turn = 0.0
	off = 0.0
	high = 17.0
	climb = 0.0
	drift = 0.0
	burn = false
	_tapped = false
	left = BREAD
	points = 0
	fed = 0
	said = ""
	_reload = 0.0
	_shot = false
	_next = 0
	_eye = Vector3.ZERO
	# The same wind for everybody who takes a turn.
	if main.turns.on: _rng.seed = 7919 * (main.turns.at + 1) + Time.get_date_dict_from_system().day
	_plan()
	_spots = range(MANY).map(func(k): return _pick(46.0 + k * (long - 76.0) / (MANY - 1)))
	for b in _boats: _send(b)
	main.sky.reset()
	# In the evening the starlings are up there as well: to the side, so you have to steer for them.
	if main.world.now == "avond": main.sky.company(_at(long * _rng.randf_range(0.34, 0.46), 15.0 if _rng.randf() < 0.5 else -15.0), _at(70.0, 0.0))
	main.boat.pos = spot()
	main.world.arrive(main.boat.pos)


func leave() -> void:
	if not on: return
	on = false
	visible = false
	_box.visible = false
	_down.clear()
	_key = false
	main.sky.reset()
	for c in _end.get_children(): c.queue_free()
	for b in _bread: b.n.queue_free()
	_bread.clear()
	_near = -4.0
	main.world._env.fog_density = _haze
	main.boat.place(_back[0], _back[1], 0.0)
	main.world.arrive(main.boat.pos)
	main.hud.play_ui.visible = true
	main.started = true
	main.boat_node.visible = true
	if main.turns.on:
		if state == "klaar": main.still_over(points)
		return
	if points > 0:
		main._on_event("Broodjes van boven", points)
		main.boat.flow = 1.0


## The place on the round, so many metres to the right of it.
func _at(a: float, right: float) -> Vector2:
	var k := clampf(a / 4.0, 0.0, _path.size() - 1.001)
	var w := _way(a)
	return _path[int(k)].lerp(_path[int(k) + 1], fposmod(k, 1.0)) + w * maxf(0.0, a - long) + Vector2(-w.y, w.x) * right


func _way(a: float) -> Vector2:
	var k := clampf(a / 4.0, 2.0, _path.size() - 4.0)
	var i := int(k)
	return (_path[i + 2] - _path[i - 2]).normalized().lerp((_path[i + 3] - _path[i - 1]).normalized(), fposmod(k, 1.0)).normalized()


func _lap(i: int) -> Vector2: return Map.route[posmod(i, Map.route.size())]


## The way of today: along the water, but the wind has never seen a map. It sways from bank to bank, differently every time.
func _plan() -> void:
	var line_ := PackedVector2Array()
	var phase := _rng.randf() * TAU
	for i in range(FROM[Map.place], FROM[Map.place] + LAP):
		var p := Vector2.ZERO
		for k in range(-14, 15): p += _lap(i + k)
		var w := (_lap(i + 10) - _lap(i - 10)).normalized()
		line_.append(p / 29.0 + Vector2(-w.y, w.x) * SWAY * sin(phase + i * 0.118))
	_path = PackedVector2Array([line_[0]])
	var rest := 4.0
	for i in range(1, line_.size()):
		var a := line_[i - 1]
		var d := a.distance_to(line_[i])
		var done := 0.0
		while d - done >= rest:
			done += rest
			_path.append(a.lerp(line_[i], done / d))
			rest = 4.0
		rest -= d - done
	long = (_path.size() - 1) * 4.0


## How far along the way this place is, and how far to the right.
func _where(p: Vector2) -> Vector2:
	var best := 0
	for i in _path.size(): if _path[i].distance_squared_to(p) < _path[best].distance_squared_to(p): best = i
	var w := _way(best * 4.0)
	return Vector2(best * 4.0, (p - _path[best]).dot(Vector2(-w.y, w.x)))


func spot() -> Vector2: return _at(turn, off)


## To the next place ahead, on open water: not under a bridge or a tree.
func _send(b: Dictionary) -> void:
	b.done = false
	b.glad = 0.0
	b.i = _next
	b.r.visible = _next < MANY
	if _next >= MANY: return
	var s: Array = _spots[_next]
	_next += 1
	b.r.pos = s[0]
	b.r.yaw = s[1]
	b.r.speed = 0.0
	b.at = s[2]


## Worked out before you leave: looking past every tree costs time.
var _spots: Array = []
func _pick(a: float) -> Array:
	var mid := _at(a, 0.0)
	var i: int = Map.nearest_route(mid)
	var wood: Array = Map.trees.filter(func(q): return absf(q[0] - mid.x) < 50.0 and absf(q[1] - mid.y) < 50.0)
	var best := i
	var most := -99.0
	for k in range(-5, 6):
		var p := _lap(i + k)
		var good := minf(-Map.water_distance(p), 4.0) - absi(k) * 0.2 - (20.0 if not Map.bridge_at(p).is_empty() else 0.0)
		for q in wood: if Vector2(q[0], q[1]).distance_squared_to(p) < 30.0: good -= 4.0
		if good > most:
			most = good
			best = i + k
	var out: Vector2 = (_lap(best + 1) - _lap(best - 1)).rotated(_rng.randf_range(-0.35, 0.35))
	return [_lap(best), atan2(-out.x, -out.y), _where(_lap(best))]


## Where it would land if you let go of it now.
func aim() -> Vector2:
	var fall := (climb + sqrt(climb * climb + 2.0 * G * high)) / G
	return spot() + _speed() * fall


func _speed() -> Vector2:
	var w := _way(turn)
	return w * PACE + Vector2(-w.y, w.x) * drift


## Over which rim the bread goes: the front one, a little to the side of Bolle.
func _out() -> Vector3:
	var w := _way(turn)
	return Vector3(w.x - 0.3 * w.y, 0, w.y + 0.3 * w.x)


func throw() -> void:
	if state != "vaar" or left <= 0 or _reload > 0.0: return
	left -= 1
	_reload = 0.55
	var n := Node3D.new()
	add_child(n)
	var loaf := CapsuleMesh.new()
	loaf.radius = 0.20
	loaf.height = 1.15
	loaf.radial_segments = 10
	loaf.rings = 3
	World.add(n, loaf, World.material(Color(0.46, 0.25, 0.09)), Vector3.ZERO, Vector3(0, 0, PI * 0.5))
	# Three cuts in the crust.
	for x in [-0.28, 0.0, 0.28]: World.add(n, World.box(0.07, 0.03, 0.24), World.material(Color(0.66, 0.50, 0.30)), Vector3(x, 0.19, 0), Vector3(0, 0.6, 0))
	World.add(n, World.box(0.95, 0.05, 0.40), World.material(Color(0.42, 0.70, 0.24)), Vector3.ZERO)
	var at := spot()
	var v := _speed()
	_bread.append({"n": n, "p": Vector3(at.x, high, at.y), "v": Vector3(v.x, climb, v.y), "from": high, "age": 0.0, "out": _out()})
	main.sound.one("whoosh", 1.5, 0.4)


func _touch(e: InputEvent) -> void:
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION: return
	if e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var finger: int = e.index if e is InputEventScreenTouch else 0
		if e.pressed and _drop_.visible and Rect2(_drop_.position, _drop_.size).grow(14).has_point(e.position): throw()
		elif e.pressed:
			_down[finger] = true
			_tapped = true
		else: _down.erase(finger)


func _unhandled_key_input(e: InputEvent) -> void:
	if not on or e.is_echo(): return
	match e.physical_keycode:
		KEY_UP, KEY_W, KEY_SPACE: _key = e.pressed
		KEY_DOWN, KEY_S, KEY_ENTER: if e.pressed: throw()


func step(dt: float) -> void:
	if not on: return
	t += dt
	_said -= dt
	_reload = maxf(0.0, _reload - dt)
	burn = _key or not _down.is_empty()
	if state == "op":
		# A tap that was over before we looked counts as well.
		if (burn or _tapped) and t > 0.4:
			state = "vaar"
			t = 0.0
		return
	if state == "klaar": burn = high < 20.0
	climb += (6.0 if burn else -3.3) * dt
	climb *= exp(-0.95 * dt)
	high += climb * dt
	if high < LOW or high > HIGH:
		high = clampf(high, LOW, HIGH)
		climb = 0.0
	# High to the right, low to the left; at the edge of the lake it holds you back.
	var wind := clampf((high - EVEN) / 11.0, -1.0, 1.0) * 7.5
	if off * wind > 0.0: wind *= 1.0 - smoothstep(22.0, 34.0, absf(off))
	drift = lerpf(drift, wind if state == "vaar" else 0.0, 1.0 - exp(-1.8 * dt))
	off += drift * dt
	turn += PACE * (1.0 if state == "vaar" else 0.25) * dt
	main.boat.pos = spot()
	_hiss -= dt
	if burn and _hiss <= 0.0:
		_hiss = 0.55
		main.sound.one("whoosh", 0.5, 0.35)
	for b in _bread.duplicate(): _fly(b, dt)
	for b in _boats:
		b.glad = maxf(0.0, b.glad - dt)
		if state == "vaar" and b.i >= 0 and b.r.visible and turn > b.at.x + 30.0: _send(b)
	if state == "vaar" and main.sky.through(spot()):
		points += SWARM
		main.prizes.add("spreeuw")
		_tell("Dwars door de spreeuwen! +%d" % SWARM, true)
	if state == "vaar" and not _shot and turn > long * 0.55:
		_shot = true
		var w := _way(turn)
		var f := Vector3(w.x, 0, w.y)
		var me := Vector3(spot().x, high, spot().y)
		main.hud.album.take(me - f * 24.0 + Vector3(-w.y, 0, w.x) * 9.0 + Vector3(0, 9.5, 0), me + f * 5.0 + Vector3(0, 2.2, 0), 42.0, ["Vanaf hier is alles van ons.", "Het dorp, zonder dat iemand iets vraagt.", "Oma had gelijk. Alles is klein."].pick_random())
	if state == "vaar" and (turn >= long or left == 0 and _bread.is_empty() and t > 3.0 and _said < 0.4): _finish()


func _fly(b: Dictionary, dt: float) -> void:
	b.v.y -= G * dt
	b.p += b.v * dt
	# Reckoned from the middle of the basket, but seen it leaves the hand and goes over the rim.
	b.age += dt
	var k: float = 1.0 - smoothstep(0.35, 1.2, b.age)
	b.n.position = b.p + b.out * (0.4 + 1.4 * smoothstep(0.0, 0.28, b.age)) * k + Vector3(0, 2.0 * k, 0)
	# As long as an arm in the hand; further down it grows, or you would lose sight of it from up here.
	b.n.scale = Vector3.ONE * lerpf(1.0, 0.48, k)
	b.n.rotation += Vector3(3.0, 1.0, 5.0) * dt
	var at := Vector2(b.p.x, b.p.z)
	var land := Map.water_distance(at) > 0.0
	if b.p.y > (2.5 if land else 0.7): return
	_bread.erase(b)
	b.n.queue_free()
	for q in _boats:
		var d: float = q.r.pos.distance_to(at)
		if not q.r.visible or q.done or d > 3.3: continue
		q.done = true
		q.glad = 3.0
		fed += 1
		var bull := d < 1.5
		var won := 20 + roundi(b.from) + (25 if bull else 0)
		points += won
		_tell(("Midden op schoot bij %s! +%d" if bull else "Bezorgd bij %s! +%d") % [q.who, won], true)
		main.sound.one("gate", 1.0 + 0.05 * fed, 0.9)
		main.life.shout.call_out(THANKS[fed % THANKS.size()], Vector3(q.r.pos.x, 3.0, q.r.pos.y))
		return
	_tell((LAND if land else MISS)[left % 4], false)
	if land:
		main.sound.one("thud", 1.3, 0.4)
		return
	main.sound.one("splash", 1.5, 0.45)
	main.ring.position = Vector3(at.x, 0.22, at.y)
	main.ring.scale = Vector3.ONE * 1.6
	main.ring.set_meta("age", 0.0)


func _tell(what: String, good: bool) -> void:
	said = what
	_good = good
	_said = 1.5


func _finish() -> void:
	state = "klaar"
	t = 0.0
	_down.clear()
	_key = false
	if not main.turns.on:
		if points > _record:
			Book.open().set_value("race", "mand_" + Map.place, points)
			Book.keep()
		main.prizes.add("bezorgd", fed)
	main.sound.one("finish")
	var view_: Vector2 = main.hud.play_ui.size
	var w := minf(view_.x - 60.0, 560.0)
	var y := view_.y * (0.60 if main.hud.tall else 0.70)
	if main.turns.on:
		var on_ := Look.button("Verder", Look.ORANGE, 28, leave)
		on_.size = Vector2(w * 0.5, 80)
		on_.position = Vector2((view_.x - w * 0.5) * 0.5, y)
		_end.add_child(on_)
		return
	for d in [["Nog eens", Look.ORANGE, _start], ["Weer varen", Look.TEAL, leave]]:
		var b := Look.button(d[0], d[1], 28, d[2])
		b.size = Vector2(w * 0.5 - 8.0, 80)
		b.position = Vector2((view_.x - w) * 0.5 + (0.0 if d[0] == "Nog eens" else w * 0.5 + 8.0), y)
		_end.add_child(b)


func update(dt: float) -> void:
	if not on: return
	_tap.queue_redraw()
	var tall: bool = main.hud.tall
	_drop_.visible = state == "vaar"
	_drop_.disabled = left <= 0
	_drop_.size = Vector2(220, 120)
	var m: Vector2 = main.hud.menus.edge
	_drop_.position = Vector2(_box.size.x - 220.0 - maxf(m.x, 24.0), _box.size.y - (300.0 if tall else 146.0))
	var at := spot()
	var way := _way(turn)
	var clock: float = main.boat.time
	_ball.position = Vector3(at.x, high + 0.12 * sin(clock * 0.9), at.y)
	_ball.rotation = Vector3(0.02 * sin(clock * 0.8), atan2(-way.x, -way.y), 0.02 * sin(clock * 0.63) - 0.008 * drift)
	_flame.visible = burn
	_flame.scale = Vector3(1.0, 0.94 + 0.10 * sin(clock * 31.0), 1.0)
	_pose(dt, clock)
	var goal := aim()
	_ring.visible = state == "vaar" and left > 0
	_ring.position = Vector3(goal.x, maxf(Map.ground(goal), 0.0) + 0.35, goal.y)
	var ripe := ripe_()
	_ring.scale = Vector3.ONE * (1.15 + 0.12 * sin(clock * 10.0) if ripe else 1.0)
	_paint_.albedo_color = Look.GOLD if ripe else Color(1, 1, 1)
	var me := Vector3(at.x, high, at.y)
	for b in _boats:
		b.sign.visible = b.r.visible and not b.done and state != "klaar"
		if not b.r.visible: continue
		b.sign.position = Vector3(b.r.pos.x, 4.4 + 0.35 * sin(clock * 4.0 + b.i), b.r.pos.y)
		b.sign.rotation.y = clock * 1.6
		b.r.act = {"cheer": true} if b.glad > 0.0 or not b.done and b.r.pos.distance_to(goal) < 26.0 else {}
		b.r.update(dt, clock, me, 260.0)


## You at the burner, and Bolle with the bread: he throws, he waves, and he does not look down when it goes up fast.
func _pose(dt: float, clock: float) -> void:
	var glad := false
	for b in _boats: glad = glad or b.glad > 0.0
	var me := {"look": Vector3(-0.35 if burn else 0.12, 0.35 * sin(clock * 0.5), 0), "hl": Vector3(-0.36, 1.10, -0.34), "hr": Vector3(0.30, 1.86, -0.06) if burn else Vector3(0.30, 1.10, -0.38)}
	var him := {"look": Vector3(0.40, 0.5 * sin(clock * 0.37 + 1.0), 0), "bend": Vector3(-0.16, 0, 0), "hl": Vector3(-0.30, 1.10, -0.36), "hr": Vector3(0.34, 1.10, -0.32)}
	if _reload > 0.0:
		var k := 1.0 - _reload / 0.55
		him.hr = Vector3(0.42, 1.95, 0.20).lerp(Vector3(0.34, 1.30, -0.75), smoothstep(0.0, 0.45, k))
		him.bend = Vector3(-0.34 * smoothstep(0.0, 0.5, k), 0, 0)
	elif glad or state == "klaar":
		for p in [me, him]:
			p.hl = Vector3(-0.38, 1.88 + 0.10 * sin(clock * 9.0), -0.10)
			p.hr = Vector3(0.38, 1.88 - 0.10 * sin(clock * 9.0), -0.10)
	elif ripe_():
		# There is somebody below: point.
		him.hr = Vector3(0.40, 1.25, -0.72)
	for i in 2:
		_two[i].blow(0.25 + absf(drift) * 0.05, 0.0, dt)
		_two[i].pose([me, him][i], dt, 14.0)


## Is there somebody in the ring?
func ripe_() -> bool:
	var goal := aim()
	return _boats.any(func(b): return b.r.visible and not b.done and b.r.pos.distance_to(goal) < 2.9)


func view(cam: Camera3D, portrait: bool, dt: float) -> void:
	var way := _way(turn)
	var at := spot()
	var f := Vector3(way.x, 0, way.y)
	var base := Vector3(at.x, high, at.y)
	# Behind the basket and a little above its rim, under the cloth; looking down past it at the water.
	var to := base - f * (8.5 if not portrait else 9.5) + Vector3(0, 2.3, 0)
	if _eye == Vector3.ZERO: _eye = to
	_eye = _eye.lerp(to, 1.0 - exp(-7.0 * dt))
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.fov = 74.0 if portrait else 60.0
	cam.position = _eye
	# Lower down you look further ahead.
	var deep := deg_to_rad(lerpf(26.0, 37.0, smoothstep(12.0, 34.0, high)) - (4.0 if state != "vaar" else 0.0))
	cam.look_at(cam.position + f * cos(deep) - Vector3(0, sin(deep), 0))


func _paint() -> void:
	var c := _tap
	var tall: bool = main.hud.tall
	var m: Vector2 = main.hud.menus.edge
	var view_ := c.size
	var f := Look.big()
	var small := Look.body()
	var top := m.y + (8.0 if not tall else 60.0)
	var put := func(text: String, y: float, size: int, colour: Color, font: Font):
		var long := font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if long > view_.x - 40.0: size = int(size * (view_.x - 40.0) / long)
		c.draw_string_outline(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, view_.x, size, 12, Color(Look.INK, 0.85 * colour.a))
		c.draw_string(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, view_.x, size, colour)
	match state:
		"op":
			if main.turns.on: put.call(main.turns.name_(main.turns.now), top + 26, 26, Look.GOLD, f)
			put.call("Hou vast: vuur, en je stijgt", top + 70, 42, Look.CREAM, f)
			put.call("Laat los en je zakt. Hoog waait het naar rechts, laag naar links", top + 108, 23, Look.GOLD, small)
			put.call("Je vrienden hebben honger. Mik met de ring" if main.sky.flock == "" else "Mik met de ring op je vrienden, en vlieg dwars door de spreeuwen", top + 138, 23, Look.CREAM, small)
		"vaar":
			for q in [["%d punten" % points, 30, 32, Look.CREAM, f], ["Nog %d broodjes" % left if left != 1 else "Nog 1 broodje", 58, 22, Look.GOLD, small]]:
				var x := maxf(m.x, 24.0)
				c.draw_string_outline(q[4], Vector2(x, top + q[1]), tr(q[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, q[2], 10, Color(Look.INK, 0.85))
				c.draw_string(q[4], Vector2(x, top + q[1]), tr(q[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, q[2], q[3])
			# Who is waiting down there, by name.
			for b in _boats:
				var p: Vector3 = b.sign.position + Vector3(0, 1.3, 0)
				var gap := p.distance_to(main.cam.position)
				if not b.sign.visible or gap > 105.0 or main.cam.is_position_behind(p): continue
				var s: Vector2 = main.cam.unproject_position(p) * view_ / Vector2(c.get_viewport_rect().size)
				var name_ := tr(b.who)
				s.x -= small.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x * 0.5
				var seen := 1.0 - smoothstep(80.0, 105.0, gap)
				c.draw_string_outline(small, s, name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, Color(Look.INK, 0.8 * seen))
				c.draw_string(small, s, name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(Look.CREAM, seen))
			if _said > 0.0: put.call(said, view_.y * (0.42 if tall else 0.50), 40, Color(Look.GOLD if _good else Look.CREAM, minf(_said * 3.0, 1.0)), f)
			_gauge(c, m, view_, tall)
		"klaar":
			put.call("%d broodjes bezorgd" % fed if fed != 1 else "1 broodje bezorgd", top + 60, 42, Look.CREAM, f)
			put.call("%d punten" % points, top + 120, 56, Look.GOLD, f)
			if not main.turns.on: put.call("Je record!" if points > _record else "Je record is %d" % _record, top + 154, 24, Look.CREAM, small)
			put.call("Oma: \"%s\"" % ("En wat eet ik nu?" if fed > 8 else "Je gooit als je oom." if fed > 3 else "De eenden zwaaien wel."), top + 188, 24, Look.CREAM, small)


## On the left: how high you are, and which way the wind blows there.
func _gauge(c: Control, m: Vector2, view_: Vector2, tall: bool) -> void:
	var h := view_.y * (0.34 if tall else 0.50)
	var r := Rect2(maxf(m.x, 24.0) + 34.0, view_.y - h - (300.0 if tall else 60.0), 20, h)
	c.draw_style_box(Look.plate(Color(Look.INK, 0.5), 14, 0), r.grow(6))
	var y := func(q: float) -> float: return r.end.y - r.size.y * (q - LOW) / (HIGH - LOW)
	for k in 7:
		var q := lerpf(LOW + 2.0, HIGH - 2.0, k / 6.0)
		var w := clampf((q - EVEN) / 11.0, -1.0, 1.0)
		var at := Vector2(r.get_center().x, y.call(q))
		if absf(w) < 0.15:
			c.draw_circle(at, 4.0, Look.CREAM)
			continue
		var s := signf(w)
		var size := 5.0 + 6.0 * absf(w)
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(s * size, 0), at + Vector2(-s * size * 0.6, -size * 0.8), at + Vector2(-s * size * 0.6, size * 0.8)]), Look.GOLD if s < 0.0 else Look.ORANGE)
	var here: float = y.call(high)
	c.draw_colored_polygon(PackedVector2Array([Vector2(r.end.x + 8, here), Vector2(r.end.x + 26, here - 11), Vector2(r.end.x + 26, here + 11)]), Look.CREAM)
	c.draw_string_outline(Look.big(), Vector2(r.end.x + 32, here + 9), "%d m" % roundi(high), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Color(Look.INK, 0.85))
	c.draw_string(Look.big(), Vector2(r.end.x + 32, here + 9), "%d m" % roundi(high), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Look.CREAM)
