extends Node3D
## Someone at the helm or on a board: works out from the state of the boat what body, hands and helm do.
## Everything is in the coordinates of the model it stands in.

const Person = preload("res://scripts/person.gd")
const World = preload("res://scripts/world.gd")
const Dress = preload("res://scripts/dress.gd")
const FLAG := "
shader_type spatial;
render_mode cull_disabled;
uniform float t = 0.0;
uniform float wind = 0.3;
void vertex() {
	// Fixed at the pole (z = 0), waving more towards the end.
	float far = clamp(VERTEX.z / 0.68, 0.0, 1.0);
	VERTEX.x += far * (0.05 + 0.06 * wind) * sin(t * (7.0 + 9.0 * wind) - VERTEX.z * 9.0);
	VERTEX.y -= far * far * 0.42 * (1.0 - wind);
	VERTEX.z *= mix(0.55, 1.05, wind);
}
uniform vec3 paint = vec3(1.0);
void fragment() { ALBEDO = paint; ROUGHNESS = 0.9; }
"
## Where the motor hangs, where its tiller ends (from there), and how far it turns.
const MOTOR := {"boat": [Vector3(0, 0.62, 2.03), Vector3(0, 0.27, -0.62), 0.50], "punter": [Vector3(0, 0.56, 2.93), Vector3(0, 0.25, -0.44), 0.42], "console": [Vector3(0, 0.86, 2.50), Vector3.ZERO, 0.42],
	"jol": [Vector3(0, 0.72, 2.44), Vector3(0, 0.15, -0.84), 0.45], "politie": [Vector3(0, 0.72, 2.98), Vector3.ZERO, 0.42], "visser": [Vector3(0, 0.60, 2.68), Vector3(0, 0.26, -0.60), 0.50],
	"fluister": [Vector3(0, 0.52, 2.44), Vector3(0, 0.20, -0.44), 0.50], "rubber": [Vector3(0, 0.62, 2.02), Vector3(0, 0.28, -0.62), 0.50], "ton": [Vector3(0, 0.62, 2.17), Vector3(0, 0.26, -0.60), 0.50], "koffer": [Vector3(0, 0.62, 2.17), Vector3(0, 0.26, -0.60), 0.50], "speed": [Vector3(0, 0.70, 2.92), Vector3.ZERO, 0.42], "zwaan": [Vector3(0, 0.56, 1.92), Vector3.ZERO, 0.42]}
## Where you sit at the tiller, and how high the floor is.
const SEAT := {"boat": [Vector3(0.44, 0.49, 1.20), 0.07], "visser": [Vector3(0.44, 0.49, 1.55), 0.07], "fluister": [Vector3(0.42, 0.43, 1.78), 0.07], "rubber": [Vector3(0.60, 0.56, 1.14), 0.06], "ton": [Vector3(0.44, 0.64, 1.27), 0.36], "koffer": [Vector3(0.44, 0.71, 1.27), 0.36]}
## Standing at a wheel: its middle, which way is up on it, its axle, the floor, how big it is.
const WHEEL := {"console": [Vector3(0, 1.12, 0.03), Vector3(0, 0.92, -0.39), Vector3(0, 0.39, 0.92), 0.30, 0.19], "politie": [Vector3(0, 1.14, 0.08), Vector3(0, 0.92, -0.39), Vector3(0, 0.39, 0.92), 0.22, 0.19],
	"sloep": [Vector3(0.32, 1.05, 1.52), Vector3(0, 1, 0), Vector3(0, 0, 1), 0.105, 0.20]}

## The floor to lie down on.
const FLAT_ON := {"boat": 0.07, "ton": 0.36, "koffer": 0.36, "punter": 0.05, "console": 0.18, "ski": 0.62, "moeras": 0.05, "kanadees": 0.03, "jol": 0.07}

var who: Person
var kind := ""
var board := ""
var motor: Node3D
var wheel: Node3D
var throttle: Node3D
var prop: Node3D
var rudders: Array = []
var flags: Array[ShaderMaterial] = []
var bottle: MeshInstance3D
var pole: Node3D
var oar: Node3D              # the paddle of the canoe
var stick: MeshInstance3D
var bar: MeshInstance3D
var t := 0.0
var _steer := 0.0
var _arm := 0.0
var _side := 0.0


func _figure(outfit: String, colours := {}, plaid := false) -> void:
	who = Person.new()
	add_child(who)
	if outfit.begins_with("jij"):
		var mine: Array = Dress.parts(outfit == "jij_nat")
		who.wear(outfit, (mine[1] as Dictionary).merged(colours), mine[2], mine[0], mine[3])
		return
	who.wear(outfit, colours, plaid)


## Hangs from the upper hand, straight down.
static func paddle() -> Node3D:
	var n := Node3D.new()
	var wood := World.material(Color(0.60, 0.42, 0.24))
	World.add(n, World.cyl(0.017, 1.30), wood, Vector3(0, -0.62, 0))
	World.add(n, World.cyl(0.017, 0.16), wood, Vector3.ZERO, Vector3(0, 0, PI * 0.5))
	World.add(n, World.box(0.19, 0.50, 0.022), World.material(Color(0.88, 0.60, 0.16)), Vector3(0, -1.48, 0))
	World.add(n, World.box(0.192, 0.10, 0.024), World.material(Color(0.85, 0.20, 0.14)), Vector3(0, -1.62, 0))
	World.melt(n)
	return n


## From the upper hand through the lower one.
static func grab(n: Node3D, up: Vector3, low: Vector3) -> void:
	var line := low - up
	n.position = up - line.normalized() * 0.04
	n.basis = Basis(Quaternion(Vector3.DOWN, line.normalized() if line.length() > 0.05 else Vector3.DOWN))


## model: the boat this person belongs to; the moving parts are looked up in there.
func helm(new_kind: String, model: Node3D, outfit := "skipper", colours := {}, plaid := true) -> void:
	kind = new_kind
	_figure(outfit, colours, plaid)
	motor = model.find_child("motor*", true, false)
	wheel = model.find_child("wheel*", true, false)
	throttle = model.find_child("throttle*", true, false)
	prop = model.find_child("prop*", true, false)
	rudders = model.find_children("rudder*", "", true, false).filter(func(n): return not n.get_parent().name.begins_with("rudder"))
	var flag: Node3D = model.find_child("flag*", true, false)
	if flag:
		var sh := Shader.new()
		sh.code = FLAG
		for g in [flag] + flag.find_children("*", "MeshInstance3D", true, false):
			if g is MeshInstance3D:
				for i in g.mesh.get_surface_count():
					var m := ShaderMaterial.new()
					m.shader = sh
					var c: Color = g.mesh.surface_get_material(i).albedo_color.srgb_to_linear()
					m.set_shader_parameter("paint", Vector3(c.r, c.g, c.b))
					g.set_surface_override_material(i, m)
					flags.append(m)
	if kind == "boat":
		bottle = World.add(self, World.cyl(0.036, 0.20, 0.030), preload("res://scripts/namen.gd").glass(), Vector3.ZERO)
		World.add(bottle, World.cyl(0.028, 0.10, 0.014), bottle.material_override, Vector3(0, 0.145, 0))
		World.add(bottle, World.cyl(0.038, 0.08, 0.037), World.material(Color(0.92, 0.88, 0.74)), Vector3(0, 0.0, 0))
	elif kind == "punter":
		pole = Node3D.new()
		add_child(pole)
		var wood := World.material(Color(0.62, 0.45, 0.26))
		World.add(pole, World.cyl(0.024, 3.9, 0.019), wood, Vector3.ZERO, Vector3(-PI * 0.5, 0, 0))
		World.add(pole, World.cyl(0.032, 0.22, 0.05), World.material(Color(0.30, 0.30, 0.31)), Vector3(0, 0, 1.95), Vector3(PI * 0.5, 0, 0))
	elif kind == "kanadees":
		oar = paddle()
		add_child(oar)
	if kind == "punter":
		stick = World.add(self, World.box(0.028, 0.028, 1.0), World.material(Color(0.50, 0.34, 0.20)), Vector3.ZERO)
	helm_pose(0.0, {}, true)


func ride(new_board: String) -> void:
	board = new_board
	if not Dress.plain(): _figure("jij_nat")
	else: _figure("rider", {2: Color(0.10, 0.38, 0.46), 3: Color(0.10, 0.10, 0.11)} if new_board != "kneeboard" else {2: Color(0.55, 0.16, 0.34)})
	if board != "band":
		bar = World.add(self, World.cyl(0.018, 0.48), World.material(Color(0.07, 0.07, 0.08)), Vector3.ZERO, Vector3(0, 0, PI * 0.5))


func _between(node: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	node.position = (a + b) * 0.5
	node.basis = Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)


## s: steer, slip, speed (0..1), air, dip, boost, brake, back (-1..1: looks over that shoulder), cheer.
func helm_pose(dt: float, s: Dictionary, at_once := false) -> void:
	t += dt
	var k := 1.0 if at_once else 1.0 - exp(-14.0 * dt)
	_steer = lerpf(_steer, s.get("steer", 0.0), k)
	var fast: float = s.get("speed", 0.0)
	var air := 1.0 if s.get("air", false) else 0.0
	var dip: float = clampf(s.get("dip", 0.0), -0.25, 0.12)
	var slip: float = s.get("slip", 0.0)
	var boost: bool = s.get("boost", false)
	var cheer: bool = s.get("cheer", false)
	var back: float = s.get("back", 0.0)
	var hard := absf(_steer)
	var m: Array = MOTOR.get(kind, MOTOR.boat)
	var a: float = _steer * m[2]
	if motor:
		motor.rotation.y = a
	var grip: Vector3 = m[0] + Basis(Vector3.UP, a) * (m[1] as Vector3)
	for f in flags:
		f.set_shader_parameter("t", t)
		f.set_shader_parameter("wind", clampf(0.25 + fast, 0.0, 1.0))
	var jig: float = 0.008 * sin(t * 31.0) * fast + 0.006 * sin(t * 1.9)
	var p := {}
	match kind:
		"console", "politie", "sloep":
			var turn := _steer * 1.9
			var w: Array = WHEEL[kind]
			var c: Vector3 = w[0]
			var up: Vector3 = w[1]
			var foot: float = w[3]
			var beside := Vector3(c.x, 0, c.z - 0.03)
			if wheel:
				wheel.basis = Basis((w[2] as Vector3).normalized(), -turn)
			# The hands go along with the wheel until the arms run out.
			var hold := clampf(turn, -0.95, 0.95)
			var l := 2.75 - hold
			var r := 0.40 - hold
			p.hl = c + (Vector3.RIGHT * cos(l) + up * sin(l)) * w[4]
			p.hr = c + (Vector3.RIGHT * cos(r) + up * sin(r)) * w[4]
			p.pl = Vector3(0.45, -0.3, -1)
			p.pr = Vector3(-0.45, -0.3, -1)
			var push := 1.0 if boost else 0.0
			if throttle:
				throttle.rotation.x = lerpf(throttle.rotation.x, 0.55 - 0.75 * fast - 0.35 * push, k)
				if boost:
					p.hr = Vector3(0.30, 1.28, -0.16)
					p.pr = Vector3(0, -1, -0.3)
			if cheer:
				p.hr = beside + Vector3(0.42, 1.68 + foot + 0.05 * sin(t * 14.0), 0.35)
			var crouch := 0.05 + 0.06 * fast + 0.05 * hard + 0.10 * air
			p.hip = beside + Vector3(0.07 * _steer, foot - 0.08 + 0.93 - crouch + dip * 0.9 + jig, 0.52 + 0.07 * push + 0.03 * fast)
			p.turn = Vector3(-0.10 - 0.10 * fast + 0.10 * push, 0.0, -0.16 * _steer - 0.12 * slip)
			p.bend = Vector3(-0.06 + dip * 1.2, 0.10 * _steer + back * 0.7, -0.10 * _steer)
			p.look = Vector3(0.10, -0.42 * _steer + back * 1.2, 0)
			p.fl = beside + Vector3(-0.19, foot, 0.36)
			p.fr = beside + Vector3(0.19, foot, 0.62)
		"speed":
			# Low behind the wheel, one arm over the side when it goes well.
			var turn := _steer * 1.7
			var c := Vector3(0.36, 0.72, -0.20)
			var up := Vector3(0, 0.94, -0.34)
			if wheel: wheel.basis = Basis(Vector3(0, 0.34, 0.94).normalized(), -turn)
			var hold := clampf(turn, -0.95, 0.95)
			p.hl = c + (Vector3.RIGHT * cos(2.75 - hold) + up * sin(2.75 - hold)) * 0.17
			p.hr = c + (Vector3.RIGHT * cos(0.40 - hold) + up * sin(0.40 - hold)) * 0.17
			p.hip = Vector3(0.38 + 0.04 * _steer, 0.51 + 0.10 * air + maxf(dip, -0.06) * 0.7 + jig, 0.46)
			p.turn = Vector3(-0.06 - 0.08 * fast, 0, -0.16 * _steer - 0.15 * slip)
			p.bend = Vector3(-0.10 + dip * 1.3, 0.08 * _steer + back * 0.6, -0.10 * _steer)
			p.look = Vector3(0.14, -0.42 * _steer + back * 1.2, 0)
			p.fl = Vector3(0.24, 0.17, -0.12)
			p.fr = Vector3(0.50, 0.17, -0.16)
			p.knee = Vector3(0, 0.7, -0.7)
			if boost or cheer: p.hr = Vector3(0.62, 1.62 + 0.05 * sin(t * 13.0), 0.25)
			elif fmod(t, 8.0) > 5.5 and hard < 0.2:
				p.hr = Vector3(0.98, 0.72, 0.42)
				p.pr = Vector3(0, -1, 0)
		"zwaan":
			# On the bench of the swan, feet going round on the pedals although the engine does the work.
			if wheel: wheel.rotation.y = -0.5 * _steer
			var turn := Basis(Vector3.UP, -0.5 * _steer)
			var way_ := Vector3(0, 0.62, -0.20)
			p.hl = way_ + turn * Vector3(-0.20, 0.24, 0.14)
			p.hr = way_ + turn * Vector3(0.20, 0.24, 0.14)
			p.hip = Vector3(0.05 * _steer, 0.52 + 0.10 * air + maxf(dip, -0.06) * 0.7 + jig, 0.42)
			p.turn = Vector3(-0.12 - 0.10 * fast, 0, -0.18 * _steer - 0.15 * slip)
			p.bend = Vector3(-0.10 + dip * 1.3, 0, -0.10 * _steer)
			p.look = Vector3(0.12, -0.42 * _steer + back * 1.2, 0)
			var round_ := t * (2.0 + 13.0 * fast)
			p.fl = Vector3(-0.26, 0.32 + 0.09 * sin(round_), -0.36 + 0.09 * cos(round_))
			p.fr = Vector3(0.26, 0.32 - 0.09 * sin(round_), -0.36 - 0.09 * cos(round_))
			p.knee = Vector3(0, 0.8, -0.6)
			if boost or cheer: p.hr = Vector3(0.40, 1.68 + 0.05 * sin(t * 13.0), 0.20)
		"moeras":
			# High in the chair: left hand on the stick, right hand on the knee, on the horn or in the air.
			if prop: prop.rotate_object_local(Vector3.BACK, dt * (9.0 + 34.0 * fast))
			for r in rudders: r.rotation.y = -0.55 * _steer
			if throttle: throttle.rotation.x = -0.42 * _steer
			var stick_at := Vector3(-0.44, 1.10, 0.22) + Basis(Vector3.RIGHT, -0.42 * _steer) * Vector3(0, 0.43, -0.21)
			var seat := Vector3(0, 1.14, 0.42)
			p.hl = stick_at
			p.pl = Vector3(0.6, -0.5, -0.2)
			p.hip = seat + Vector3(0.05 * _steer, 0.11 + 0.10 * air + maxf(dip, -0.06) * 0.8 + jig, 0)
			p.turn = Vector3(0.10 - 0.18 * fast, 0, -0.18 * _steer - 0.15 * slip)
			p.bend = Vector3(-0.04 + dip * 1.4, 0.0, -0.12 * _steer)
			p.look = Vector3(0.12, -0.42 * _steer + back * 1.2, 0)
			p.fl = Vector3(-0.20, 0.60 + 0.10 * air, -0.42)
			p.fr = Vector3(0.20, 0.60 + 0.14 * air, -0.44)
			p.knee = Vector3(0, 0.6, -1)
			p.hr = seat + Vector3(0.26, 0.24, -0.42)
			if boost or cheer: p.hr = seat + Vector3(0.34, 1.26 + 0.05 * sin(t * 13.0), -0.10)
			elif air > 0.0: p.hr = seat + Vector3(0.56, 0.86, -0.10)
			elif fmod(t, 9.0) > 8.2: p.hr = Vector3(0.36, 1.10, -0.02)
			p.pr = Vector3(-0.6, -0.6, -0.4)
		"kanadees":
			# On the woven seat at the back. The stroke goes from the knees to the hip, on the side you steer to.
			var seat := Vector3(0, 0.30, 1.45)
			var side: float = s.get("side", 1.0)
			_side = lerpf(_side, side, 1.0 if at_once else 1.0 - exp(-9.0 * dt))
			var beat: float = s.get("oar", 0.0)
			# Steering hard the blade stays in the water behind you, as a rudder.
			var pry := smoothstep(0.75, 1.0, hard) * (1.0 - clampf(s.get("stroke", 0.0) * 3.0, 0.0, 1.0))
			var pull := lerpf(-cos(beat), 0.9, pry)
			var deep := lerpf(sin(beat), 0.35, pry)
			var top := seat + Vector3(_side * 0.16, 0.88 - 0.08 * deep, -0.42 + 0.16 * pull)
			var low := seat + Vector3(_side * 0.50, 0.40 - 0.10 * deep, -0.40 + 0.34 * pull)
			if boost or cheer or air > 0.0:
				# Over your head with it, in both hands.
				top = seat + Vector3(-0.42, 1.18 + 0.05 * sin(t * 13.0), -0.12)
				low = seat + Vector3(0.42, 1.18 + 0.05 * sin(t * 13.0), -0.12)
			p.hl = low if _side < 0.0 else top
			p.hr = top if _side < 0.0 else low
			if boost or cheer or air > 0.0:
				p.hl = top
				p.hr = low
			p.hip = seat + Vector3(0.04 * _steer, 0.11 + 0.08 * air + maxf(dip, -0.06) * 0.7 + jig, 0)
			p.turn = Vector3(-0.10 - 0.10 * pull * (1.0 - air) - 0.06 * fast, 0.16 * _side * pull, -0.16 * _steer - 0.12 * slip)
			p.bend = Vector3(-0.08 + dip * 1.3, 0.14 * _side, -0.10 * _steer)
			p.look = Vector3(0.12, -0.42 * _steer + back * 1.2, 0)
			p.fl = seat + Vector3(-0.17, -0.19, -0.66)
			p.fr = seat + Vector3(0.17, -0.19, -0.62)
			p.knee = Vector3(0, 1, -0.3)
		"jol":
			# On the bench, always on the side the wind comes from. In a gust you hang out over the edge.
			_side = lerpf(_side, s.get("windward", 1.0), 1.0 if at_once else 1.0 - exp(-7.0 * dt))
			var out: float = s.get("hang", 0.0)
			var seat := Vector3((0.62 + 0.26 * out) * _side, 0.52 + 0.14 * out, 1.32)
			p.hip = seat + Vector3(0, 0.06 + 0.10 * air + maxf(dip, -0.06) * 0.8 + jig, 0)
			p.turn = Vector3(0.04 - 0.10 * fast, 0.42 * _side, -0.55 * _side * out - 0.14 * _steer)
			p.bend = Vector3(-0.05 + dip * 1.5, -0.15 * _side, -0.10 * _steer)
			p.look = Vector3(-0.10 - 0.25 * out, -0.42 * _side - 0.40 * _steer + back * 1.2, 0.20 * _side * out)
			p.fl = Vector3(0.22 * _side - 0.12, 0.13, 0.86)
			p.fr = Vector3(0.22 * _side + 0.12, 0.13, 0.90)
			p.knee = Vector3(-0.5 * _side, 0.8, -0.5)
			var sheet := Vector3(0.26 * _side, 0.96, 0.86)
			if boost or cheer: sheet = seat + Vector3(0.24 * _side, 1.18 + 0.05 * sin(t * 13.0), -0.10)
			p.hl = grip if _side > 0.0 else sheet
			p.hr = sheet if _side > 0.0 else grip
		"politieski", "ski":
			if wheel: wheel.rotation.y = -0.45 * _steer
			var hop := 0.05 * fast * absf(sin(t * 9.0)) + 0.10 * air
			p.hip = Vector3(0.10 * _steer, 0.90 + hop, 0.42 - 0.05 * fast)
			p.turn = Vector3(-0.42 - 0.20 * fast, 0, -0.30 * _steer)
			p.bend = Vector3(-0.20, 0.10 * _steer, -0.10 * _steer)
			p.look = Vector3(0.45, -0.35 * _steer + back, 0)
			p.fl = Vector3(-0.37, 0.36, 0.10)
			p.fr = Vector3(0.37, 0.36, 0.10)
			var turn := Basis(Vector3.UP, -0.45 * _steer)
			p.hl = Vector3(0, 1.04, -0.42) + turn * Vector3(-0.33, 0.02, 0.08)
			p.hr = Vector3(0, 1.04, -0.42) + turn * Vector3(0.33, 0.02, 0.08)
			p.knee = Vector3(0, 0.6, -1)
		"punter":
			# Stands at the stern: a stick lashed to the tiller in the left hand, the punting pole in the right.
			p.hl = Vector3(-0.32 + 0.20 * -_steer, 1.02 + dip * 0.5, 1.90)
			p.pl = Vector3(0.3, -1, 0)
			var plant := maxf(_steer, 0.0) * (1.0 - air)
			var lift := maxf(-_steer, 0.0)
			var hand := Vector3(0.40, 1.04, 1.62).lerp(Vector3(0.62, 0.98, 1.86), plant).lerp(Vector3(0.55, 1.22, 1.50), lift)
			var aim := Vector3(-0.10, 0.20, -1.0).lerp(Vector3(-0.42, 0.95, -0.55), plant).lerp(Vector3(0.40, 0.18, -1.0), lift)
			if air > 0.0:
				hand = Vector3(0.52, 1.35, 1.45)
				aim = Vector3(-1.0, 0.10, -0.35)
			if boost or cheer:
				hand = Vector3(0.42, 1.80 + 0.05 * sin(t * 13.0), 1.50)
			hand.y += dip * 0.6
			p.hr = hand
			p.pr = Vector3(-0.6, -0.3, -0.5)
			var way: Vector3 = pole.get_meta("way", aim.normalized())
			way = way.lerp(aim.normalized(), k * 0.7).normalized()
			pole.set_meta("way", way)
			p.hip = Vector3(0.05 + 0.10 * _steer, 0.93 - 0.05 - 0.05 * fast - 0.08 * hard - 0.10 * air + dip * 0.9 + jig, 1.74)
			p.turn = Vector3(-0.07 - 0.10 * fast, 0.32, -0.20 * _steer - 0.15 * slip)
			p.bend = Vector3(-0.05 + dip * 1.2, -0.12, -0.10 * _steer)
			p.look = Vector3(0.05, -0.25 - 0.40 * _steer + back * 1.3, 0)
			p.fl = Vector3(-0.18, 0.13, 1.48)
			p.fr = Vector3(0.22, 0.13, 1.92)
			p.tr = -0.6
		_:
			# Sits on the aft bench, half turned to the tiller.
			var place: Array = SEAT.get(kind, SEAT.visser)
			var seat: Vector3 = place[0]
			var low: float = maxf(-0.45, place[1] + 0.085 - seat.y)
			p.hl = grip
			p.pl = Vector3(0.1, -1, 0.1)
			p.hip = seat + Vector3(0.07 * _steer, 0.10 * air + maxf(dip, -0.06) * 0.8 + jig, 0.0)
			p.turn = Vector3(0.06 - 0.16 * fast, 0.42, -0.24 * _steer - 0.25 * slip)
			p.bend = Vector3(-0.05 + dip * 1.6, -0.15, -0.12 * _steer)
			p.look = Vector3(0.05, -0.30 - 0.45 * _steer + back * 1.2, 0)
			p.fl = seat + Vector3(-0.30, low + 0.10 * air, -0.52)
			p.fr = seat + Vector3(0.10, low + 0.14 * air, -0.50)
			p.knee = Vector3(0, 0.8, -0.6)
			p.hr = seat + Vector3(0.24, 0.36, -0.36)
			if kind == "visser" or s.get("angry", false):
				p.hr = seat + Vector3(0.28, 0.98 + 0.12 * sin(t * 15.0), -0.22) if s.get("angry", false) else seat + Vector3(0.18, 0.16, -0.38)
			elif boost or cheer:
				p.hr = seat + Vector3(0.26, 1.18 + 0.05 * sin(t * 13.0), -0.10)
			elif air > 0.0:
				p.hr = seat + Vector3(0.52, 0.80, -0.10)
			elif s.get("brake", false):
				p.hr = seat + Vector3(0.36, 0.12, -0.10)
			elif fmod(t, 11.0) > 9.2 and hard < 0.2:
				p.hr = seat + Vector3(0.02, 0.76, -0.22)   # a sip
				p.look = Vector3(0.45, -0.30, 0)
			p.pr = Vector3(-1, 0, 0)
	# Head down under a tree or a low bridge.
	var duck: float = s.get("duck", 0.0)
	if duck > 0.01:
		p.hip = (p.hip as Vector3) - Vector3(0, (0.34 if kind in ["console", "punter", "politie", "sloep"] else 0.10) * duck, 0)
		p.turn = (p.turn as Vector3) + Vector3(-0.30 * duck, 0, 0)
		p.bend = (p.bend as Vector3) + Vector3(-0.45 * duck, 0, 0)
		p.look = (p.look as Vector3) + Vector3(0.40 * duck, 0, 0)
	# Under a bridge that is really too low: flat on your back in the bottom of the boat.
	var flat: float = s.get("flat", 0.0)
	if flat > 0.01:
		var down := Vector3((p.hip as Vector3).x, FLAT_ON.get(kind, 0.10) + 0.17, (p.hip as Vector3).z - 0.35)
		var want := {"hip": down, "turn": Vector3(1.32, 0, 0), "bend": Vector3(0.12, 0, 0), "look": Vector3(-0.35, 0, 0), "fl": down + Vector3(-0.13, -0.02, -0.80), "fr": down + Vector3(0.13, -0.02, -0.76), "hl": down + Vector3(-0.13, 0.22, 0.26), "hr": down + Vector3(0.13, 0.24, 0.30)}
		for key in want: p[key] = (p[key] as Vector3).lerp(want[key], flat)
	if at_once:
		who.snap(p)
	else:
		who.pose(p, dt, 13.0)
	who.blow(fast, 0.35 * _steer - 0.5 * slip, dt)
	if stick:
		_between(stick, who.now.hl, grip)
		stick.scale.z = (grip - (who.now.hl as Vector3)).length() + 0.12
	if pole:
		var way: Vector3 = pole.get_meta("way", Vector3.FORWARD)
		pole.position = who.now.hr
		pole.basis = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT)
	if oar:
		var left: bool = (p.hr as Vector3).y <= (p.hl as Vector3).y + 0.02
		grab(oar, who.now.hl if left else who.now.hr, who.now.hr if left else who.now.hl)
	if bottle:
		bottle.visible = not s.get("empty", false)
		bottle.position = (who.now.hr as Vector3) + Vector3(0, 0.03, 0)
		bottle.rotation = Vector3(0.9 if fmod(t, 11.0) > 9.6 and hard < 0.2 and not boost else 0.0, 0, -0.15)


## The rider. handle: where the rope wants the handle, in the coordinates of the board.
## How you lie or sit in the water before the boat pulls: flat on the kneeboard, or behind the board with your knees up.
const WAITS := {
	"kneeboard": {"hip": Vector3(0, 0.27, 0.50), "turn": Vector3(-1.32, 0, 0), "bend": Vector3(0.30, 0, 0), "look": Vector3(0.95, 0, 0), "fl": Vector3(-0.16, 0.10, 1.25), "fr": Vector3(0.16, 0.10, 1.25), "knee": Vector3(0, -0.4, -1), "hl": Vector3(-0.13, 0.30, -0.52), "hr": Vector3(0.13, 0.30, -0.52)},
	"plank": {"hip": Vector3(0, 0.46, 0.20), "turn": Vector3(-0.45, 0, 0), "bend": Vector3(-0.45, 0, 0), "look": Vector3(-0.35, 0, 0), "fl": Vector3(-0.12, 0.145, 0.10), "fr": Vector3(0.12, 0.145, -0.14), "knee": Vector3(0, 0.6, -1), "hl": Vector3(-0.12, 0.72, -0.42), "hr": Vector3(0.12, 0.72, -0.42)},
	"wakeboard": {"hip": Vector3(-0.10, 0.46, 0.05), "turn": Vector3(-0.45, -0.5, 0), "bend": Vector3(-0.45, 0.2, 0), "look": Vector3(-0.35, 0.3, 0), "hl": Vector3(-0.06, 0.74, -0.45), "hr": Vector3(0.10, 0.74, -0.45)},
	"surf": {"hip": Vector3(-0.10, 0.46, 0.05), "turn": Vector3(-0.45, -0.5, 0), "bend": Vector3(-0.45, 0.2, 0), "look": Vector3(-0.35, 0.3, 0), "hl": Vector3(-0.06, 0.74, -0.45), "hr": Vector3(0.10, 0.74, -0.45)},
	"deur": {"hip": Vector3(-0.10, 0.46, 0.10), "turn": Vector3(-0.45, -0.5, 0), "bend": Vector3(-0.45, 0.2, 0), "look": Vector3(-0.35, 0.3, 0), "hl": Vector3(-0.06, 0.74, -0.45), "hr": Vector3(0.10, 0.74, -0.45)}}


func ride_pose(dt: float, s: Dictionary, handle: Vector3, at_once := false) -> void:
	t += dt
	var k := 1.0 if at_once else 1.0 - exp(-12.0 * dt)
	_steer = lerpf(_steer, s.get("steer", 0.0), k)
	var edge: float = s.get("edge", 0.0)
	var hard := absf(edge)
	var air := 1.0 if s.get("air", false) else 0.0
	var dip: float = clampf(s.get("dip", 0.0), -0.3, 0.12)
	var trick: String = s.get("trick", "")
	var fall: bool = s.get("fall", false)
	var tuck := 1.0 if trick != "" else 0.0
	var jig: float = 0.010 * sin(t * 24.0) * (1.0 - air) * s.get("speed", 0.0)
	# The handle comes in close during a trick and stays on the side of the boat.
	var pull := handle.limit_length(1.0)
	var p := {}
	match board:
		"kneeboard":
			p.hip = Vector3(0, 0.37 + dip * 0.4 + jig + 0.06 * air, 0.36)
			p.turn = Vector3(-0.16 - 0.25 * tuck + 0.10 * hard, 0, 0.12 * edge)
			p.bend = Vector3(-0.22 - 0.45 * tuck + dip, 0, 0.16 * edge)
			p.look = Vector3(0.12 + 0.3 * tuck, 0.3 * edge, 0)
			p.fl = Vector3(-0.17, 0.14, 0.50)
			p.fr = Vector3(0.17, 0.14, 0.50)
			p.knee = Vector3(0, -0.6, -1)
			p.tip = -2.0
			p.hl = Vector3(-0.12, 0.72, -0.26) + pull * 0.18
			p.hr = Vector3(0.12, 0.72, -0.26) + pull * 0.18
			if trick == "left": p.hr = Vector3(0.34, 0.12, -0.10)
			if trick == "right": p.hl = Vector3(-0.34, 0.12, -0.10)
		"wakeboard":
			var low := 0.17 + 0.10 * hard + 0.16 * tuck - 0.07 * air + 0.05 * minf(1.0, s.get("speed", 0.0))
			p.hip = Vector3(-0.16 - 0.05 * hard, 0.98 - low + dip * 0.9 + jig, 0.10 + 0.05 * hard)
			p.turn = Vector3(0.10 - 0.45 * tuck, -1.15, 0.16)
			p.bend = Vector3(-0.16 - 0.35 * tuck + dip, 0.40, 0.10)
			p.look = Vector3(0.05, 0.80, 0)
			p.fl = Vector3(-0.04, 0.15, -0.26)
			p.fr = Vector3(-0.04, 0.15, 0.26)
			p.tl = -0.22
			p.tr = -0.62
			p.knee = Vector3(0, 0.2, -1)
			p.hl = Vector3(0.02, 0.88, -0.36) + pull * 0.20
			p.hr = Vector3(0.14, 0.88, -0.36) + pull * 0.20
			if trick == "left": p.hr = Vector3(0.24, 0.10, 0.05)
			elif trick == "right": p.hl = Vector3(-0.20, 0.10, 0.02)
			elif trick != "": p.hr = Vector3(0.20, 0.12, 0.42)
		"deur":
			# Wide apart and low, one foot on the doormat.
			var low := 0.24 + 0.08 * hard + 0.14 * tuck - 0.07 * air
			p.hip = Vector3(-0.10 - 0.06 * hard, 0.98 - low + dip * 0.9 + jig, 0.15 + 0.05 * hard)
			p.turn = Vector3(0.08 - 0.45 * tuck, -1.20, 0.14)
			p.bend = Vector3(-0.20 - 0.35 * tuck + dip, 0.45, 0.10)
			p.look = Vector3(0.05, 0.80, 0)
			p.fl = Vector3(0.0, 0.13, -0.18)
			p.fr = Vector3(0.0, 0.15, 0.48)
			p.tl = -0.35
			p.tr = -1.0
			p.knee = Vector3(0, 0.2, -1)
			p.hl = Vector3(0.02, 0.86, -0.34) + pull * 0.20
			p.hr = Vector3(0.14, 0.86, -0.34) + pull * 0.20
			if trick == "left": p.hr = Vector3(0.36, 0.95, 0.40)
			elif trick == "right": p.hl = Vector3(-0.20, 0.10, 0.02)
			elif trick != "": p.hr = Vector3(0.30, 0.10, 0.42)
		"surf":
			# Barefoot, sideways and low; without the rope both arms are out for the balance.
			var low := 0.22 + 0.10 * hard + 0.16 * tuck - 0.07 * air
			var sway := 0.05 * sin(t * 2.3)
			p.hip = Vector3(-0.12 - 0.05 * hard, 0.94 - low + dip * 0.9 + jig, 0.12 + 0.05 * hard)
			p.turn = Vector3(0.10 - 0.45 * tuck, -1.25, 0.14)
			p.bend = Vector3(-0.22 - 0.35 * tuck + dip, 0.42, 0.10 + sway)
			p.look = Vector3(0.05, 0.85, 0)
			p.fl = Vector3(0.0, 0.11, -0.20)
			p.fr = Vector3(0.0, 0.11, 0.42)
			p.tl = -0.45
			p.tr = -1.15
			p.knee = Vector3(0, 0.2, -1)
			if s.get("loose", false):
				p.hl = Vector3(0.10 + 0.18 * edge, 1.02 + 0.10 * hard + sway, -0.60)
				p.hr = Vector3(0.22 + 0.18 * edge, 0.98 - 0.12 * hard - sway, 0.78)
				if s.get("wave", false):
					# Both feet on the nose, arms up.
					p.fl = Vector3(-0.03, 0.13, -0.56)
					p.fr = Vector3(0.05, 0.13, -0.34)
					p.hip = Vector3(-0.08, 0.86, -0.34)
					p.hl = Vector3(-0.30, 1.72, -0.55)
			else:
				p.hl = Vector3(0.02, 0.86, -0.34) + pull * 0.20
				p.hr = Vector3(0.14, 0.86, -0.34) + pull * 0.20
			if trick == "right" and air > 0.0: p.hl = Vector3(-0.20, 0.10, 0.02)
			elif trick != "" and air > 0.0: p.hr = Vector3(0.24, 0.10, 0.36)
		"band":
			p.hip = Vector3(0.10 * edge, 0.53 + dip * 0.25 + jig * 1.6 + 0.12 * air, 0.40)
			p.turn = Vector3(-1.22 + 0.25 * air, 0.0, 0.0)
			p.bend = Vector3(0.12, -0.10 * edge, 0)
			p.look = Vector3(0.85, 0.3 * edge, 0)
			var kick := 0.10 * sin(t * 11.0) * (0.35 + air)
			p.fl = Vector3(-0.20 + 0.25 * edge, 0.24 + kick + 0.35 * air, 1.12)
			p.fr = Vector3(0.20 + 0.25 * edge, 0.24 - kick + 0.30 * air, 1.12)
			p.knee = Vector3(0, 0, -1)
			p.tip = -1.3
			p.hl = Vector3(-0.22, 0.47, -0.46)
			p.hr = Vector3(0.22, 0.47, -0.46)
			if trick != "": p.hr = Vector3(0.75, 0.95 + 0.1 * sin(t * 14.0), 0.0)
			p.pl = Vector3(0, -1, 0)
			p.pr = Vector3(0, -1, 0)
		_:
			p.hip = Vector3(0.05 * edge, 0.80 - 0.10 * hard - 0.17 * tuck + 0.06 * air + dip * 0.9 + jig, 0.26 - 0.10 * tuck)
			p.turn = Vector3(0.04 - 0.5 * tuck, 0.18, 0.12 * edge)
			p.bend = Vector3(-0.16 - 0.35 * tuck + dip, -0.12, 0.16 * edge)
			p.look = Vector3(0.05 + 0.3 * tuck, 0.3 * edge, 0)
			p.fl = Vector3(-0.12, 0.145, 0.22)
			p.fr = Vector3(0.12, 0.145, -0.18)
			p.knee = Vector3(0, 0.25, -1)
			p.hl = Vector3(-0.12, 0.98 - 0.08 * hard, -0.26) + pull * 0.16
			p.hr = Vector3(0.12, 0.98 - 0.08 * hard, -0.26) + pull * 0.16
			if trick == "left": p.hr = Vector3(0.30, 0.10, -0.05)
			if trick == "right": p.hl = Vector3(-0.30, 0.10, 0.10)
	if s.get("wave", false): p.hr = Vector3(0.42, 1.70, -0.10) if board == "surf" else Vector3(0.38 + 0.10 * sin(t * 13.0), (p.hip as Vector3).y + 1.0, 0.10)
	if board != "band":
		p.pl = Vector3(0, -1, 0)
		p.pr = Vector3(0, -1, 0)
	if fall:
		p.hl = Vector3(-0.55, 1.35 + 0.2 * sin(t * 17.0), 0.1)
		p.hr = Vector3(0.55, 1.35 - 0.2 * sin(t * 17.0), 0.1)
	# Still in the water, waiting for the rope: 1. Up and riding: 0.
	var down: float = s.get("down", 0.0)
	if down > 0.001 and WAITS.has(board):
		var q: Dictionary = WAITS[board]
		for key in q: p[key] = lerp(p[key] if p.has(key) else q[key], q[key], down)
		if s.get("ready", false): p.hr = lerp(p.hr, (Vector3(0.40, 0.80, 0.05) if board == "kneeboard" else Vector3(0.40, 1.12, -0.62)), down)
	if at_once:
		who.snap(p)
	else:
		who.pose(p, dt, 12.0)
	who.blow(s.get("speed", 0.0), -0.4 * edge, dt)
	if bar: bar.visible = not s.get("loose", false)
	if bar and bar.visible:
		# With one hand off, the bar stays in the other.
		var a: Vector3 = who.now.hl
		var b: Vector3 = who.now.hr
		var mid := (a + b) * 0.5
		if trick == "left": mid = a
		elif trick == "right": mid = b
		elif down > 0.5 and s.get("ready", false): mid = a
		var way := (b - a) if a.distance_to(b) > 0.05 and a.distance_to(b) < 0.32 else Vector3.RIGHT
		bar.position = mid
		bar.basis = Basis(Quaternion(Vector3.UP, way.normalized()))


## Where the rope is tied, in the coordinates of the board.
func tie() -> Vector3:
	return bar.position if bar else Vector3(0, 0.24, -0.76)
