extends Node3D
## A line in the water. When you lie still, or hardly move, you can put out a rod: wait for the float to go under, strike,
## and see what comes up. Mostly fish.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Look = preload("res://scripts/look.gd")
## name, how often, centimetres from and to, points, colour, how high and wide for its length, what is said about it
const FISH := {
	"voorn": ["Blankvoorn", 26, 12, 32, 200, Color(0.70, 0.74, 0.76), 0.30, ["Klein, maar vijandig.", "Zilver, met rode vinnen."]],
	"baars": ["Baars", 22, 15, 45, 300, Color(0.42, 0.52, 0.24), 0.32, ["Pas op, stekels!", "Strepen maken slank."]],
	"brasem": ["Brasem", 18, 30, 68, 350, Color(0.62, 0.52, 0.32), 0.42, ["Een theeblad met ogen.", "Alles zit nu onder het slijm."]],
	"zeelt": ["Zeelt", 10, 25, 58, 500, Color(0.30, 0.38, 0.16), 0.34, ["De dokter onder de vissen.", "Olijfgroen, net als oom Geert."]],
	"paling": ["Paling", 9, 35, 92, 600, Color(0.20, 0.20, 0.14), 0.07, ["Ongerookt. Nog wel.", "Hij heeft een knoop in je lijn gelegd."]],
	"snoekbaars": ["Snoekbaars", 7, 40, 96, 700, Color(0.50, 0.50, 0.36), 0.22, ["Kijkt alsof jij de vangst bent.", "Vist zelf ook."]],
	"snoek": ["Snoek", 6, 50, 128, 900, Color(0.32, 0.44, 0.18), 0.17, ["Vingers binnen houden!", "Zevenhonderd tanden, geen beugel."]],
	"meerval": ["Meerval", 1.2, 110, 215, 2500, Color(0.26, 0.24, 0.22), 0.20, ["Je hebt een grotere boot nodig.", "Hij neemt jou mee, niet andersom."]],
	"laars": ["Laars", 3.5, 28, 31, 100, Color(0.10, 0.22, 0.14), 0.45, ["Links. Weer links.", "Maat 43. Iemand loopt mank."]],
	"pet": ["Politiepet", 2.0, 24, 24, 400, Color(0.08, 0.11, 0.24), 0.45, ["Er staat WOUTER in.", "Niet aan de telefoon beginnen."]]}
## For the card: what is true about it, and how to get it on the hook.
const CARD := {
	"voorn": ["Rode vinnen, rood oog. Een van de gewoonste vissen van Nederland.", "Bijt overal, de hele dag."],
	"baars": ["Zijn rugvin zit vol stekels. Jaagt graag in een groepje.", "Bijt overal, de hele dag."],
	"brasem": ["Zuigt zijn eten uit de modder, met een bek die naar buiten schuift.", "Heeft tijd nodig. Blijf liggen."],
	"zeelt": ["Kan met heel weinig zuurstof toe en houdt winterslaap in de modder.", "Een beetje geluk, en overdag."],
	"paling": ["Zwemt duizenden kilometers, naar de Sargassozee, om eitjes te leggen.", "Komt als de zon onder is."],
	"snoekbaars": ["Ziet in het schemerdonker veel beter dan zijn prooi.", "Komt als de zon onder is."],
	"snoek": ["Staat doodstil tussen het riet en schiet dan ineens naar voren.", "Houdt van storm."],
	"meerval": ["De grootste zoetwatervis van Nederland. Kan ruim twee meter worden.", "Heel zeldzaam. Probeer het in het donker."],
	"laars": ["Zwemt slecht. Komt altijd alleen.", "Hangt ergens aan de bodem."],
	"pet": ["Ambtsdrager te water. Terugbezorgen op eigen risico.", "Wouter is er een kwijt."]}
## What the friends on board call when something comes up.
const WOW := ["Wat een joekel!", "Gooi maar terug!", "Hij kijkt me aan!", "Die gaat op de barbecue!", "Ik had hem bijna!"]
const JUNK := ["laars", "pet"]
const STRIKE := 1.4        # seconds you have for it
const CAST := 0.7
const LIFT := 1.1

signal caught(kind: String, cm: int, best: bool)
signal sounded(what: String)
signal said(text: String, sub: String)

## "" nothing, "uit" on its way out, "wacht", "beet", "op" coming up, "zie" have a look
var state := ""
var kind := ""
var cm := 0
## How many times something came up.
var catches := 0
var line := ""
var title: String: get = _title
var _t := 0.0
var _wait := 0.0
var _nibble := 0.0
var _side := 1.0
var _spot := Vector2.ZERO
var _rod: Node3D
var _tip: Node3D
var _float: Node3D
var _thread: MeshInstance3D
var _prey: Node3D
var _parts := {}
var _rng := RandomNumberGenerator.new()


func setup() -> void:
	_rng.randomize()
	_rod = Node3D.new()
	add_child(_rod)
	World.add(_rod, World.cyl(0.030, 0.7), World.material(Color(0.16, 0.12, 0.09)), Vector3(0, 0.30, 0))
	World.add(_rod, World.cyl(0.016, 2.9, 0.005), World.material(Color(0.72, 0.30, 0.08)), Vector3(0, 2.0, 0))
	World.melt(_rod)
	_tip = Node3D.new()
	_rod.add_child(_tip)
	_tip.position.y = 3.42
	_float = Node3D.new()
	add_child(_float)
	World.add(_float, World.cyl(0.07, 0.14, 0.05), World.material(Color(0.95, 0.16, 0.08), 0.5), Vector3(0, 0.10, 0))
	World.add(_float, World.cyl(0.03, 0.16, 0.07), World.material(Color(0.96, 0.95, 0.90)), Vector3(0, -0.03, 0))
	World.add(_float, World.cyl(0.012, 0.2), World.material(Color(0.96, 0.8, 0.1), 0.5), Vector3(0, 0.26, 0))
	_thread = World.add(self, World.cyl(0.006, 1.0), World.material(Color(0.92, 0.93, 0.90)), Vector3.ZERO)
	_prey = Node3D.new()
	add_child(_prey)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 12
	ball.rings = 7
	var tail := PrismMesh.new()
	tail.size = Vector3(1, 1, 1)
	# It hangs by its mouth: long side down.
	_parts.body = World.add(_prey, ball, World.material(Color.WHITE), Vector3.ZERO)
	_parts.belly = World.add(_prey, ball, World.material(Color(0.90, 0.88, 0.78)), Vector3.ZERO)
	_parts.tail = World.add(_prey, tail, World.material(Color.WHITE), Vector3.ZERO)
	_parts.fin = World.add(_prey, tail, World.material(Color(0.78, 0.22, 0.10)), Vector3.ZERO)
	for s in [-1.0, 1.0]: _parts["eye%d" % s] = World.add(_prey, ball, World.material(Color(0.03, 0.03, 0.03)), Vector3.ZERO)
	_parts.foot = World.add(_prey, World.box(1, 1, 1), World.material(Color.WHITE), Vector3.ZERO)
	for m in find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_float.scale = Vector3.ONE * 1.7
	visible = false


## Can there be a rod out at all here?
static func may(main) -> bool:
	var b = main.boat
	return main.started and main.mode == "boat" and (main.game == "vrij" or main.game == "story" and main.story.job.get("type", "") == "vis") and not main.world.jaar.on and not main.pursuit.on and not main.duty.on and not main.lesson.on and main.countdown <= 0.0 and not b.airborne and not b.on_land and b.hold < 0.0 and (b.anchored or b.crawl and b.speed < 6.0)


func _title() -> String: return {"beet": "BEET!", "zie": "Beet gehad", "": "Stil"}.get(state, "Hengelen")


## The fish from the side, for the card. known: or only its shadow.
static func draw(on: CanvasItem, what: String, c: Vector2, long: float, known: bool) -> void:
	var f: Array = FISH[what]
	var dark := Color(0.08, 0.11, 0.11, 0.9)
	var skin: Color = (f[5] as Color).lightened(0.12) if known else dark
	if what == "laars":
		for q in [Rect2(-0.16, -0.34, 0.26, 0.60), Rect2(-0.16, 0.10, 0.48, 0.20)]: on.draw_style_box(Look.plate(skin, int(long * 0.07), 0), Rect2(c + q.position * long, q.size * long))
		on.draw_rect(Rect2(c + Vector2(-0.18, 0.29) * long, Vector2(0.51, 0.05) * long), skin.darkened(0.4))
		return
	if what == "pet":
		on.draw_style_box(Look.plate(skin, int(long * 0.12), 0), Rect2(c + Vector2(-0.36, -0.22) * long, Vector2(0.72, 0.26) * long))
		on.draw_rect(Rect2(c + Vector2(-0.28, 0.02) * long, Vector2(0.56, 0.12) * long), skin.lightened(0.10))
		on.draw_style_box(Look.plate(skin.darkened(0.5), int(long * 0.05), 0), Rect2(c + Vector2(-0.02, 0.13) * long, Vector2(0.42, 0.08) * long))
		if known: on.draw_circle(c + Vector2(0, -0.07) * long, 0.06 * long, Look.GOLD)
		return
	# Its real shape, a little thicker, so that an eel is still something to look at.
	var high: float = maxf(f[6], 0.12) * 0.5
	var bend := 0.10 if what == "paling" else 0.0
	var way := func(x: float) -> float: return sin(x * 7.0) * bend
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i in 17:
		var u := i / 16.0
		var x := -0.40 + 0.86 * u
		var h: float = high * pow(sin(PI * clampf(0.10 + 0.90 * u, 0.0, 1.0)), 0.75) if i < 16 else 0.01
		top.append(c + Vector2(x, way.call(x) - h) * long)
		low.append(c + Vector2(x, way.call(x) + h * 0.92) * long)
	var fin: Color = Color(0.80, 0.26, 0.14) if known and what in ["voorn", "baars"] else skin.darkened(0.28) if known else dark
	var t: Vector2 = c + Vector2(-0.38, way.call(-0.38)) * long
	if what != "paling": on.draw_colored_polygon(PackedVector2Array([t + Vector2(0.03, 0) * long, t + Vector2(-0.13, -0.15) * long, t + Vector2(-0.08, 0) * long, t + Vector2(-0.13, 0.15) * long]), fin)
	var back := 0.10 if what != "snoek" else -0.20
	if what != "paling":
		on.draw_colored_polygon(PackedVector2Array([c + Vector2(back + 0.06, -high * 0.7) * long, c + Vector2(back - 0.05, -high - 0.09) * long, c + Vector2(back - 0.18, -high * 0.6) * long]), fin)
		on.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.08, high * 0.7) * long, c + Vector2(-0.18, high + 0.07) * long, c + Vector2(-0.22, high * 0.4) * long]), fin)
	low.reverse()
	on.draw_colored_polygon(top + low, skin)
	if not known: return
	if what in ["baars", "snoekbaars", "snoek"]:
		for i in 5:
			var x := -0.22 + 0.10 * i
			on.draw_line(c + Vector2(x, -high * 0.72) * long, c + Vector2(x - 0.02, high * 0.15) * long, Color(skin.darkened(0.5), 0.6), long * 0.028, true)
	if what == "meerval":
		for s in [-1.0, 1.0]: on.draw_polyline(PackedVector2Array([c + Vector2(0.42, 0.02 * s) * long, c + Vector2(0.36, 0.12 + 0.05 * s) * long, c + Vector2(0.24, 0.17 + 0.05 * s) * long]), skin.darkened(0.4), 2.0, true)
	var eye: Vector2 = c + Vector2(0.37, way.call(0.37) - high * 0.18) * long
	on.draw_circle(eye, long * 0.030, Color(0.95, 0.86, 0.45) if what != "voorn" else Color(0.90, 0.30, 0.16))
	on.draw_circle(eye, long * 0.015, Color(0.03, 0.03, 0.03))


func on() -> bool: return state != ""


func stop() -> void:
	state = ""
	line = ""
	visible = false


## The one button: out with it, strike, and out again.
func tap(boat) -> void:
	match state:
		"":
			boat.anchored = true
			boat.helm = false
			_out(boat)
		"wacht":
			said.emit("Te vroeg!", "De dobber moet eerst onder")
			_out(boat)
		"beet":
			_dress()
			_go("op")
			sounded.emit("op")
		"zie": _out(boat)


func _go(to: String) -> void:
	state = to
	_t = 0.0


func _out(boat) -> void:
	_go("uit")
	visible = true
	kind = ""
	line = "Daar gaat-ie..."
	var d := Vector2(-sin(boat.yaw), -cos(boat.yaw))
	var right := Vector2(-d.y, d.x)
	# On the side with the most water.
	_side = 1.0 if Map.water_distance(boat.pos + right * 5.0) <= Map.water_distance(boat.pos - right * 5.0) else -1.0
	# Ahead as well, or on an upright phone you do not see it.
	var way := d * _rng.randf_range(3.4, 4.2)
	var far := 3.4
	while far > 1.6 and Map.water_distance(boat.pos + way + right * _side * far) > -0.5: far -= 0.3
	_spot = boat.pos + way + right * _side * far
	_wait = _rng.randf_range(2.6, 7.5)
	_nibble = _rng.randf_range(0.8, 2.0)
	sounded.emit("uit")


func _choose(dark: bool, storm: bool) -> void:
	var sum := 0.0
	var odds := {}
	for k in FISH:
		odds[k] = FISH[k][1] * (4.0 if dark and k in ["paling", "snoekbaars", "meerval"] else 2.5 if storm and k == "snoek" else 1.0)
		sum += odds[k]
	var pick := _rng.randf() * sum
	for k in FISH:
		pick -= odds[k]
		kind = k
		if pick <= 0.0: break
	# Most of them are small.
	cm = roundi(lerpf(FISH[kind][2], FISH[kind][3], pow(_rng.randf(), 1.8)))


func _dress() -> void:
	var f: Array = FISH[kind]
	var long: float = clampf(cm / 100.0, 0.24, 1.5) * 1.25     # a little bigger than real, or you do not see it
	var high: float = long * f[6]
	var junk: bool = kind in JUNK
	for k in _parts: _parts[k].visible = (k in ["body", "foot"]) if junk else k != "foot"
	for k in ["body", "tail", "foot"]: _parts[k].material_override.albedo_color = (f[5] as Color).darkened(0.45)
	if junk:
		_parts.body.position = Vector3(0, -long * 0.5, 0)
		_parts.body.scale = Vector3(high * 0.8, long, high * 0.8)
		_parts.foot.position = Vector3(0, -long * 0.92, -long * 0.22)
		_parts.foot.scale = Vector3(high * 0.7, long * 0.22, long * 0.75)
		return
	_parts.body.position = Vector3(0, -long * 0.45, 0)
	_parts.body.scale = Vector3(high * 0.45, long * 0.9, high)
	_parts.belly.position = Vector3(0, -long * 0.42, -high * 0.10)
	_parts.belly.scale = Vector3(high * 0.40, long * 0.7, high * 0.86)
	_parts.tail.position = Vector3(0, -long * 0.95, 0)
	_parts.tail.scale = Vector3(0.012, long * 0.20, maxf(high * 0.9, long * 0.14))
	_parts.fin.position = Vector3(0, -long * 0.42, high * 0.52)
	_parts.fin.scale = Vector3(0.012, long * 0.26, maxf(high * 0.35, 0.02))
	for s in [-1.0, 1.0]:
		_parts["eye%d" % s].position = Vector3(s * high * 0.15, -long * 0.13, 0)
		_parts["eye%d" % s].scale = Vector3.ONE * maxf(0.03, high * 0.13)


func step(dt: float, main) -> void:
	if state == "": return
	var b = main.boat
	if not may(main) or not b.anchored:
		stop()
		return
	_t += dt
	match state:
		"uit":
			if _t >= CAST:
				_go("wacht")
				line = "Kijk naar de dobber"
				sounded.emit("plons")
		"wacht":
			if _t >= _wait:
				_choose(main.mood in ["nacht", "avond", "kerstnacht", "oudjaar"], main.mood == "storm")
				# The last one of the evening has to be the big one; and no boots on the menu twice.
				if main.game == "story":
					if main.story.count >= main.story.job.need - 1:
						kind = "snoek"
						cm = _rng.randi_range(88, 126)
					elif kind in JUNK and catches > 0: kind = "baars"
				_go("beet")
				line = "Tik nu op de hengel"
				sounded.emit("beet")
		"beet":
			if _t >= STRIKE:
				said.emit("Weg!", ["Met aas en al", "Die was zeker een meter", "Hij zwaaide nog"].pick_random())
				_out(b)
		"op":
			if _t >= LIFT:
				_go("zie")
				catches += 1
				var name_ := "vis_" + kind
				var best: bool = cm > main.prizes.counts.get(name_, 0.0)
				line = "%s, %d cm%s" % [FISH[kind][0], cm, ". Je grootste!" if best and not kind in JUNK else ""]
				caught.emit(kind, cm, best)
		"zie":
			if _t > 4.5: _out(b)


## Where the float is now, and how the rod bends.
func update(dt: float, t: float, boat) -> void:
	if not visible: return
	var d := Vector2(-sin(boat.yaw), -cos(boat.yaw))
	var right := Vector2(-d.y, d.x)
	var foot: Vector2 = boat.pos + right * _side * 0.62 + d * 0.5
	_rod.position = Vector3(foot.x, boat.y + 0.55, foot.y)
	var to := (_spot - foot).normalized()
	var out := Vector3(to.x, 0, to.y)
	var lean := 0.95
	var pull := 0.0
	match state:
		"uit": lean = lerpf(-0.5, 1.05, smoothstep(0.0, 0.5, _t / CAST))
		"beet":
			lean = 1.12 + 0.05 * sin(t * 34.0)
			pull = 1.0
		"op", "zie": lean = lerpf(1.05, 0.35, smoothstep(0.0, 1.0, _t / LIFT) if state == "op" else 1.0)
	var up := Vector3.UP.rotated(out.cross(Vector3.UP).normalized() * -1.0, lean)
	_rod.basis = Basis(Quaternion(Vector3.UP, up))
	var tip := _tip.global_position
	var water := Map.wave(_spot, t)
	var spot := Vector3(_spot.x, water, _spot.y)
	if state == "uit":
		var k := clampf(_t / CAST, 0.0, 1.0)
		spot = tip.lerp(spot, k) + Vector3(0, 1.4 * sin(k * PI), 0)
	elif state == "wacht":
		# Now and then something nibbles.
		var n := fmod(_t, _nibble + 1.2)
		spot.y += 0.02 * sin(t * 2.4) - (0.07 * absf(sin(t * 17.0)) if n > _nibble and n < _nibble + 0.5 and _t > 1.0 else 0.0)
	elif state == "beet":
		spot.y -= 0.30 + 0.12 * sin(t * 21.0)
		spot += out * 0.25 * sin(t * 9.0)
	_float.position = spot
	_float.visible = state != "op" and state != "zie"
	_prey.visible = not _float.visible
	var end := spot
	if _prey.visible:
		var k := smoothstep(0.0, 1.0, _t / LIFT) if state == "op" else 1.0
		end = Vector3(_spot.x, water - 0.2, _spot.y).lerp(tip + Vector3(0, -0.55, 0), k)
		_prey.position = end
		var wild := maxf(0.15, 1.0 - _t * 0.25) if state == "zie" else 1.0
		_prey.rotation = Vector3(0.35 * wild * sin(t * 11.0), boat.yaw + PI * 0.5 + 0.8 * sin(t * 1.3), 0.45 * wild * sin(t * 15.0))
	var span := end - tip
	_thread.position = tip + span * 0.5
	var far := maxf(span.length(), 0.01)
	_thread.visible = far > 0.02
	if far > 0.02: _thread.basis = Basis(Quaternion(Vector3.UP, span / far)).scaled_local(Vector3(1.0, far, 1.0))
