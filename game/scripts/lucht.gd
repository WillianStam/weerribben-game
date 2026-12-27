extends Node3D
## What happens above the water. In the evening a thousand starlings look for a bed in the reeds, and on a lake now and then
## a balloon comes down so far that the basket touches the water. Be there, and it is worth something.

const Map = preload("res://scripts/map.gd")
const BIRDS := 700
const UNDER := 34.0        # metres: so close and you are under them
const STARLINGS := 300
const TOUCH := 400
const REACH := 17.0
## The balloon: seconds until the basket touches, how long it stays down, and how fast the wind takes it.
const DOWN := 42.0
const LOW := 13.0
const DRIFT := 2.2
const HIGH := 36.0
const SAYS := ["Hoger! HOGER!", "Mijn schoenen!", "Is dit Zwolle?", "Trek jij even?"]
const CODE := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float t = 0.0;
uniform float scare = 0.0;
uniform vec3 ink = vec3(0.035, 0.030, 0.045);
vec3 way(float s) { return vec3(26.0 * sin(s * 0.41) + 9.0 * sin(s * 0.97 + 1.0), 4.6 * sin(s * 0.53 + 2.0) + 1.6 * sin(s * 1.3), 26.0 * cos(s * 0.33 + 0.6) + 8.0 * sin(s * 1.11)); }
void vertex() {
	vec3 o = INSTANCE_CUSTOM.xyz * 2.0 - 1.0;
	float seed = INSTANCE_CUSTOM.w * 6.283;
	// Those in front lead, the rest comes after: so the cloud folds over itself.
	float s = t - (o.x + 1.0) * 2.1 - seed * 0.03;
	vec3 at = way(s);
	vec3 go = normalize(way(s + 0.12) - at);
	vec3 side = normalize(cross(go, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, go);
	float wide = (12.0 + 6.0 * sin(s * 0.7)) * (1.0 + scare * 1.1);
	float thick = (3.6 + 1.8 * sin(s * 0.9 + 1.7)) * (1.0 + scare * 0.8);
	at += side * o.z * wide + up * o.y * thick + vec3(0.0, scare * 9.0, 0.0);
	at += 0.7 * vec3(sin(t * 2.1 + seed), cos(t * 1.7 + seed * 2.0), sin(t * 1.9 + seed * 3.0));
	vec3 v = VERTEX;
	v.y += abs(v.x) * 0.9 * sin(t * 19.0 + seed * 5.0);
	VERTEX = at + side * v.x + up * v.y - go * v.z;
}
void fragment() { ALBEDO = ink; }
"

var main
## Starlings: "" none, "zwerm" above a spot, "weg" on their way to the next one.
var flock := ""
var over := Vector2.ZERO
var paid := 0
## Balloon: seconds since it appeared, or -1. The spot where it touches the water.
var fly := -1.0
var spot := Vector2.ZERO
var touched := false
var _to := Vector2.ZERO
var _t := 0.0
var _scare := 0.0
var _wait := 14.0
var _next := 45.0
var _told := false
var _said := false
var _lift := 0.0
var _swarm: MultiMeshInstance3D
## In the story: "mand" hands things to the basket whenever it touches the water, "zwerm" follows the starlings, "touw" tows
## a balloon home by its rope. got: how many so far; at_: which stop; strain: how near the rope is to slipping.
var task := ""
var stops: Array = []
var at_ := 0
var got := 0
var held := false
var strain := 0.0
var lost := 0
var _easy := 0
var _early := 0
var _leg := 0.0
var _pos := Vector2.ZERO
var _from := Vector2.ZERO
var _high := 0.0
var _rope: MeshInstance3D
var _skin: ShaderMaterial
var _basket: Node3D
var _flame: MeshInstance3D


func setup() -> void: visible = false


func reset() -> void:
	_early = 0
	task = ""
	held = false
	strain = 0.0
	if _rope: _rope.visible = false
	flock = ""
	fly = -1.0
	paid = 0
	_scare = 0.0
	_wait = 14.0
	_next = 45.0
	if _swarm: _swarm.visible = false
	if _basket: _basket.visible = false
	visible = false


func _may() -> bool:
	return main.started and main.game == "vrij" and main.mode == "boat" and main.countdown <= 0.0 and not main.lesson.on and not main.day.on and not main.duty.aboard


func _hatch() -> void:
	if _swarm: return
	var mesh := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	# Two wings and a tail: more nobody sees at this distance.
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, -0.30), Vector3(-0.52, 0, 0.12), Vector3(0, 0, 0.12), Vector3(0, 0, -0.30), Vector3(0, 0, 0.12), Vector3(0.52, 0, 0.12), Vector3(-0.07, 0, 0.10), Vector3(0.07, 0, 0.10), Vector3(0, 0, 0.36)])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = BIRDS
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for i in BIRDS:
		var o := Vector3(dice.randfn(0.0, 0.36), dice.randfn(0.0, 0.36), dice.randfn(0.0, 0.36)).limit_length(1.0) * 0.5 + Vector3.ONE * 0.5
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(o.x, o.y, o.z, dice.randf()))
	_skin = ShaderMaterial.new()
	_skin.shader = Shader.new()
	_skin.shader.code = CODE
	_swarm = MultiMeshInstance3D.new()
	_swarm.multimesh = many
	_swarm.material_override = _skin
	_swarm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_swarm.custom_aabb = AABB(Vector3(-62, -30, -62), Vector3(124, 70, 124))
	add_child(_swarm)


func _blow_up() -> void:
	if _basket: return
	_basket = load("res://models/ballon.glb").instantiate()
	add_child(_basket)
	for m in _basket.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fire := SphereMesh.new()
	fire.radius = 0.24
	fire.height = 1.9
	fire.radial_segments = 8
	fire.rings = 4
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.72, 0.25)
	_flame = MeshInstance3D.new()
	_flame.mesh = fire
	_flame.material_override = glow
	_flame.position.y = 3.7
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_basket.add_child(_flame)


## A stretch of the lap ahead, between so many steps, where this holds.
func _ahead(from: int, to: int, good: Callable) -> Vector2:
	var n: int = Map.route.size()
	for i in range(from, to, 3):
		var p: Vector2 = Map.route[(main.route_at + i) % n]
		if good.call(p): return p
	return Vector2.INF


## Beside the water: they are looking for reeds.
func gather() -> bool:
	var boat: Vector2 = main.boat.pos
	var p := _ahead(20, 160, func(q): return q.distance_to(boat) > 95.0 and q.distance_to(boat) < 330.0)
	if p == Vector2.INF: return false
	_hatch()
	over = p
	flock = "zwerm"
	_scare = 0.0
	_said = false
	_swarm.visible = true
	visible = true
	return true


## Open water, wide enough for a basket and a bow wave.
func come() -> bool:
	var boat: Vector2 = main.boat.pos
	var p := _ahead(24, 200, func(q): return q.distance_to(boat) > 130.0 and q.distance_to(boat) < 420.0 and range(8).all(func(k): return Map.water_distance(q + Vector2.from_angle(k * PI / 4.0) * 22.0) < -8.0))
	if p == Vector2.INF: return false
	_blow_up()
	spot = p
	fly = 0.0
	touched = false
	_told = false
	_basket.visible = true
	_basket.rotation.y = randf() * TAU
	visible = true
	return true


func high() -> float:
	if fly < DOWN: return lerpf(0.1, HIGH, 1.0 - smoothstep(DOWN * 0.25, DOWN, fly))
	if fly < DOWN + LOW: return 0.1 + 0.7 * absf(sin((fly - DOWN) * 0.75))
	return lerpf(0.1, HIGH * 1.5, smoothstep(DOWN + LOW, DOWN + LOW + 40.0, fly))


func ground() -> Vector2: return spot + Map.WIND * DRIFT * (fly - DOWN - LOW * 0.5)


func lead(kind: String, spots: Array, easy := 0) -> void:
	reset()
	task = kind
	stops = spots.duplicate()
	at_ = 0
	got = 0
	lost = 0
	_leg = 0.0
	_easy = easy
	visible = true
	if kind == "zwerm":
		_hatch()
		over = stops[0]
		flock = "zwerm"
		_swarm.visible = true
		return
	_blow_up()
	_basket.visible = true
	_pos = stops[0] - (Map.WIND * 55.0 if kind == "mand" else Vector2.ZERO)
	_from = _pos
	_high = 15.0 if kind == "mand" else 7.0
	if kind == "touw" and not _rope:
		_rope = MeshInstance3D.new()
		var line_ := CylinderMesh.new()
		line_.top_radius = 0.045
		line_.bottom_radius = 0.045
		line_.height = 1.0
		line_.radial_segments = 5
		line_.rings = 1
		_rope.mesh = line_
		var hemp := StandardMaterial3D.new()
		hemp.albedo_color = Color(0.86, 0.72, 0.44)
		_rope.material_override = hemp
		add_child(_rope)
	if _rope: _rope.visible = kind == "touw"


## Where to go now.
func goal():
	match task:
		"zwerm": return over if flock == "zwerm" else _to
		"mand": return stops[at_] if at_ < stops.size() else null
		"touw": return main.vlot.MID + main.vlot.MOOR if held else _pos
	return null


func finished() -> bool:
	match task:
		"zwerm": return got >= stops.size()
		"mand": return at_ >= stops.size()
		"touw": return held and main.boat.pos.distance_to(main.vlot.MID) < 24.0
	return false


## A step of the job. True when something went well.
func work(dt: float) -> bool:
	var before := got
	match task:
		"zwerm": _follow(dt)
		"mand": _hand(dt)
		"touw": _tow(dt)
	return got > before


func _follow(dt: float) -> void:
	if flock == "zwerm":
		if main.boat.pos.distance_to(over) < UNDER * 0.85:
			got += 1
			main.sound.one("whoosh", 0.7, 0.8)
			if got >= stops.size(): return
			_to = stops[got]
			flock = "weg"
	else:
		over = over.move_toward(_to, 23.0 * dt)
		if over.distance_to(_to) < 1.0: flock = "zwerm"


## Down to a stop, a few seconds on the water, and up again to the next one.
func _hand(dt: float) -> void:
	if at_ >= stops.size(): return
	_leg += dt
	var to: Vector2 = stops[at_]
	var way := maxf(8.5, _from.distance_to(to) / 11.0)
	var u := clampf(_leg / way, 0.0, 1.0)
	_pos = _from.lerp(to, smoothstep(0.0, 1.0, u))
	_high = 15.0 * sin(PI * u) if at_ > 0 else 15.0 * (1.0 - smoothstep(0.2, 1.0, u))
	_high = maxf(_high, 0.0) + 0.1
	if u < 1.0: return
	var near: bool = main.boat.pos.distance_to(_pos) < REACH
	if near or _leg > way + 8.0 + 2.0 * _easy:
		if near:
			got += 1
			main.sound.one("gate", 1.0 + 0.08 * got, 0.8)
			main.life.shout.call_out(["Hebbes!", "Dank je, jongen!", "Eindelijk!", "Die is nat!", "HOGER!"][at_ % 5], Vector3(_pos.x, 3.6, _pos.y))
		else: main.hud.say("Te laat", "Ze hangen alweer. Op naar de volgende")
		_from = _pos
		_leg = 0.0
		at_ += 1


## Loose it drifts off with the wind. On the rope it hangs before your bow, for the wind comes from behind.
func _tow(dt: float) -> void:
	var b = main.boat
	if not held:
		_leg = maxf(0.0, _leg - dt)
		_pos += Map.WIND * (9.0 if _leg > 0.0 else 0.6) * dt
		_high = lerpf(_high, 6.0, 1.0 - exp(-1.5 * dt))
		if _leg <= 0.0 and b.pos.distance_to(_pos) < 8.5 and not b.airborne:
			held = true
			got = maxi(got, 1)
			strain = 0.0
			main.sound.one("thud", 1.4, 0.7)
			main.hud.say("Je hebt het touw", "Rustig aan, dan blijft het heel")
		return
	# A little beside the bow, or you see nothing but wicker. It lags behind in every bend.
	var way: Vector2 = b.dir(b.vel_yaw)
	_pos = _pos.lerp(b.pos + way * 24.0 + way.orthogonal() * 5.0 * sin(_t * 0.45), 1.0 - exp(-2.4 * dt))
	_high = lerpf(_high, 4.6 + 0.10 * b.speed + 0.5 * sin(_t * 0.8), 1.0 - exp(-1.5 * dt))
	# The quiet gear holds, full throttle does not.
	var fast: float = b.speed - 16.0 - _easy
	strain = clampf(strain + (fast * 0.09 if fast > 0.0 else -0.4) * dt, 0.0, 1.0)
	if strain >= 1.0:
		held = false
		strain = 0.0
		lost += 1
		_leg = 3.0
		main.sound.one("whoosh", 1.2, 0.9)
		main.hud.say("Het touw glipt weg!", "Oma: \"%s\"" % ["Dat ging lekker!", "Nog een keer!", "Ik zie Zwolle weer!"][lost % 3])


func line(what: Array = []) -> String:
	match task:
		"zwerm": return "Onder de zwerm %d / %d" % [mini(got, stops.size()), stops.size()]
		"mand": return "%s   %d / %d" % [what[mini(at_, what.size() - 1)], got, stops.size()]
		"touw": return "Rustig naar het vlot" + ("   het touw glijdt!" if strain > 0.55 else "") if held else "Pak het touw van de ballon"
	return ""


func _show_task(dt: float) -> void:
	_t += dt
	if task == "zwerm":
		_scare = lerpf(_scare, 1.0 if flock == "weg" and over.distance_to(_to) > 50.0 else 0.0, 1.0 - exp(-1.6 * dt))
		_paint()
		return
	var tilt: float = 0.05 * sin(_t * 0.9) + (0.012 * main.boat.speed if held else 0.0)
	_basket.position = Vector3(_pos.x, _high + 0.3 * sin(_t * 0.7) * float(task == "touw") - 0.2, _pos.y)
	_basket.rotation = Vector3(tilt * cos(main.boat.yaw), _basket.rotation.y, -tilt * sin(main.boat.yaw))
	_flame.visible = task == "mand" and fmod(_t, 2.6) < 1.3
	if task != "touw": return
	# From under the basket to your bow, or down into the water.
	var a: Vector3 = _basket.position
	var c: Vector3 = Vector3(_pos.x, 0.0, _pos.y)
	if held:
		var bow: Vector2 = main.boat.pos + main.boat.dir(main.boat.yaw) * 1.9
		c = Vector3(bow.x, main.boat.y + 0.7, bow.y)
	var d := a - c
	_rope.basis = Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1.0, d.length(), 1.0))
	_rope.position = (a + c) * 0.5


## While you wait for the start they are drawn once, out of sight below the lake, or the first flock costs you a hitch.
func warm() -> bool:
	var birds: bool = not _swarm and main.world.now in ["avond", "herfst"]
	var air: bool = not _basket and main.world.now in ["dag", "avond", "lente", "herfst"]
	if not birds and not air: return false
	if birds: _hatch()
	if air: _blow_up()
	var cam: Camera3D = main.cam
	var ahead := cam.global_position - cam.global_basis.z * Vector3(1, 0, 1) * 110.0
	visible = true
	if birds:
		_swarm.position = Vector3(ahead.x, -46.0, ahead.z)
		_swarm.visible = true
	if air:
		_basket.position = Vector3(ahead.x, -24.0, ahead.z)
		_basket.visible = true
		_flame.visible = true
	_early = 3
	return true


## For who is up there in a balloon: the flock hangs above the village, somewhere along the way.
func company(at: Vector2, first: Vector2) -> void:
	_hatch()
	over = at
	_to = first
	flock = "zwerm"
	_scare = 0.0
	_early = 3
	_swarm.visible = true
	visible = true


## Right through the middle: they burst apart and look for another roof. True when that just happened.
func through(p: Vector2) -> bool:
	if flock != "zwerm" or p.distance_to(over) > 24.0: return false
	flock = "weg"
	_to = over + (over - p).normalized() * 160.0
	main.sound.one("whoosh", 0.7, 0.9)
	return true


func _with(dt: float) -> void:
	if flock == "": return
	_t += dt
	if flock == "weg": over = over.move_toward(_to, 17.0 * dt)
	_scare = lerpf(_scare, 1.0 if flock == "weg" else 0.0, 1.0 - exp(-1.6 * dt))
	_paint()
	# Drawn once, out of sight, while you are still waiting to leave.
	if _early > 0:
		_early -= 1
		_swarm.position = Vector3(_to.x, -46.0, _to.y)


func update(dt: float) -> void:
	if main.mand.on:
		_with(dt)
		return
	if task != "":
		_show_task(dt)
		return
	if _early > 0:
		_early -= 1
		if _early == 0:
			if _swarm: _swarm.visible = flock != ""
			if _basket: _basket.visible = fly >= 0.0
		return
	if main.countdown > 0.3 and main.game == "vrij" and main.mode == "boat" and warm(): return
	if not _may():
		if visible or paid > 0: reset()
		return
	_t += dt
	_birds(dt)
	_balloon(dt)


func _birds(dt: float) -> void:
	if flock == "":
		if not main.world.now in ["avond", "herfst"]: return
		_wait -= dt
		if _wait <= 0.0 and not gather(): _wait = 10.0
		return
	var far: float = main.boat.pos.distance_to(over)
	if flock == "zwerm":
		if far < 150.0 and not _said:
			_said = true
			if paid == 0: main.hud.say("Duizend spreeuwen", "Vaar eronderdoor")
		if far < UNDER:
			flock = "weg"
			paid += 1
			main.sound.one("whoosh", 0.7, 0.8)
			main._on_event("Onder de zwerm", STARLINGS)
			main.prizes.add("spreeuw")
			var next := _ahead(70, 260, func(q): return q.distance_to(main.boat.pos) > 190.0)
			_to = next if next != Vector2.INF else over + Vector2(200, 0)
		elif far > 480.0:
			flock = ""
			_swarm.visible = false
			_wait = 6.0
			return
	else:
		over = over.move_toward(_to, 21.0 * dt)
		if over.distance_to(_to) < 1.0:
			flock = "zwerm" if paid < 3 else ""
			_said = false
			if flock == "":
				_swarm.visible = false
				_wait = 150.0
				paid = 0
				return
	_scare = lerpf(_scare, 1.0 if flock == "weg" and over.distance_to(_to) > 60.0 else 0.0, 1.0 - exp(-1.6 * dt))
	_paint()


func _paint() -> void:
	_swarm.position = Vector3(over.x, 16.5, over.y)
	_skin.set_shader_parameter("t", _t)
	_skin.set_shader_parameter("scare", _scare)


func _balloon(dt: float) -> void:
	if fly < 0.0:
		if not main.world.now in ["dag", "avond", "lente", "herfst"] or main.pursuit.on: return
		_next -= dt
		if _next <= 0.0 and not come(): _next = 20.0
		return
	fly += dt
	var at := ground()
	var y := high()
	var far: float = main.boat.pos.distance_to(at)
	var swing := 0.03 * sin(_t * 0.8)
	# Right under it they pull up their feet.
	_lift = lerpf(_lift, 2.6 * (1.0 - smoothstep(3.5, 9.0, far)), 1.0 - exp(-5.0 * dt))
	_basket.position = Vector3(at.x, y - 0.25 + _lift, at.y)
	_basket.rotation.x = swing
	_basket.rotation.z = 0.03 * sin(_t * 0.63 + 1.0)
	# Going up takes fire, coming down takes patience. Low over the water they are in a hurry.
	var burn: bool = fly > DOWN - 4.0 and fly < DOWN + LOW + 22.0 and fmod(fly, 3.2) < 1.7
	if burn and not _flame.visible and far < 70.0: main.sound.one("whoosh", 0.5, 0.5 * (1.0 - far / 70.0))
	_flame.visible = burn
	_flame.scale = Vector3.ONE * (0.85 + 0.2 * sin(_t * 31.0))
	if not _told and fly > DOWN * 0.45 and far < 260.0 and fly < DOWN + LOW * 0.4:
		_told = true
		main.hud.say("Die ballon hangt laag", "Tik de mand aan als hij het water raakt")
	if not touched and y < 2.4 and far < REACH:
		touched = true
		main._on_event("Mandje aangetikt", TOUCH)
		main.prizes.add("ballon")
		main.life.shout.call_out(SAYS.pick_random(), Vector3(at.x, 3.4, at.y))
		main.sound.one("thud", 1.5, 0.6)
	if fly > DOWN + LOW + 40.0 and far > 260.0 or fly > DOWN + LOW + 130.0:
		fly = -1.0
		_basket.visible = false
		_next = randf_range(170.0, 260.0)


## On the little map: only what you can still get to.
func dots() -> Array:
	var out := []
	if task != "":
		var to = goal()
		return [] if to == null else [[to, Color(1.0, 0.56, 0.16), 5.5]]
	if fly >= 0.0 and not touched and fly < DOWN + LOW: out.append([spot, Color(1.0, 0.56, 0.16), 5.5])
	if flock == "zwerm" and paid < 3: out.append([over, Color(0.35, 0.28, 0.42), 5.5])
	return out
