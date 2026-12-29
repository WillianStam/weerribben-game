extends Node3D
## Everything alive on the water, and what happens between them and you.

const Mate = preload("res://scripts/mate.gd")
const Guests = preload("res://scripts/guests.gd")
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Traffic = preload("res://scripts/traffic.gd")
const Chase = preload("res://scripts/chase.gd")
const Birds = preload("res://scripts/birds.gd")
const Party = preload("res://scripts/party.gd")
const Feest = preload("res://scripts/feest.gd")
const World = preload("res://scripts/world.gd")
## Places on the lap: where the police lies in wait, and where the fyke poles stand.
## Where the police lies in wait and where the fykes stand, per village.
const WAIT := {"belt": [30, 150, 300, 400, 660], "giethoorn": [65, 245, 500, 785, 980], "beulaker": [60, 300, 670, 930, 1050], "zwartsluis": [150, 345, 560, 770, 930], "kalenberg": [90, 225, 400, 565, 780]}
const FYKES := {"belt": [55, 262, 690, 752], "giethoorn": [262, 598, 770, 988], "beulaker": [90, 180, 990], "zwartsluis": [60, 265, 735], "kalenberg": [212, 402, 566]}
const Beulake = preload("res://scripts/beulake.gd")
const Sluis = preload("res://scripts/sluis.gd")
var sluis: Node3D
const Snack = preload("res://scripts/snack.gd")
## The quiet spot with the otters.
const Stil = preload("res://scripts/stil.gd")
var stil: Node3D
var snack: Node3D
var alone := false
var beulake: Node3D
const Landmarks = preload("res://scripts/landmarks.gd")
const Bord = preload("res://scripts/bord.gd")
const Real = preload("res://scripts/real.gd")
const Passage = preload("res://scripts/passage.gd")
const Shore = preload("res://scripts/shore.gd")
var shore: MeshInstance3D
const Nature = preload("res://scripts/nature.gd")
var nature: Node3D
var real: Node3D
var passage: Node3D
var landmarks: Node3D
var bord: Node3D
const Shout = preload("res://scripts/shout.gd")
var shout: Node3D
const Regatta = preload("res://scripts/regatta.gd")
var regatta: Node3D
const Surfers = preload("res://scripts/surfers.gd")
var surfers: Node3D
const SAILORS := ["Ruimte! RUIMTE!", "Stuurboord heeft voorrang!", "Dat was de derde dit uur!", "Mijn wind! Hij pikt mijn wind!", "Protest! Ik dien protest in!"]
const RUDE := 100     # points for sailing over a canoe
const SINK := 18.0    # head on into another boat faster than this, and you spring a leak
const LIMIT := 12.5   # above this (45 km/h) they come after you; the sign says 6 km/h
const FINE := 250     # for every star you had
## Free sailing: what you get up to while Wouter is watching. A full measure and they come after you.
const EYES := 62.0
const DEEDS := {"Over de brug": 0.6, "Over de steiger": 0.4, "Over een bootje": 0.6, "Over de ": 0.55, "Rakelings": 0.35, "Raak gegooid": 0.7, "Sneeuwpop om": 0.4, "Mooie drift": 0.2}
const WARN := ["Dat zag ik! Nog zoiets en ik kom eraan!", "Hé! Dit is geen circus!", "Ik schrijf het op, hoor!", "Voorzichtig, of ik haal mijn pen!"]
const Nav = preload("res://scripts/nav.gd")
const Wash = preload("res://scripts/wash.gd")
const Capsize = preload("res://scripts/capsize.gd")
const SHOUTS := ["Hé, kan het wat zachter?", "Nou moe!", "Kijk toch uit!", "Mijn koffie!", "Zes is het hier, zes!", "Toeristen..."]

var main: Node
var clock := 0.0
var traffic: Node3D
## The cargo ship at Zwartsluis.
var schip := preload("res://scripts/schip.gd").new()
var capsize := Capsize.new()
var _wave_t := 0
var birds: Node3D
var party: Node3D
var feest: Node3D
var police: Node3D
## Somebody with a board who wants to come along.
var mate: Node3D
## Friends on the bank who want a lift.
var guests: Node3D
var fisher: Node3D
var poles: Array = []   # {p, shake, node}
var _post := -1
var _calm := 0.0        # the police leaves you alone for a while
var _watched := false
var rap := 0.0          # 0 to 1: how fed up Wouter is with you
var _beat := 0.0
var _crumbs: Array = []
var _shout := 0
var _flash: MeshInstance3D
var _flash_t := 0.0
var _quack := 0.0


func setup(world: Node3D) -> void:
	schip.setup(main)
	add_child(schip)
	traffic = Traffic.new()
	add_child(traffic)
	add_child(capsize)
	capsize.splash.connect(func(at, hard): main._drip(at, hard))
	traffic.setup()
	regatta = Regatta.new()
	add_child(regatta)
	regatta.setup()
	regatta.passed.connect(func(count):
		main._on_event("Rakelings langs een zeiler  %d / %d" % [count, Regatta.SLALOM], 75)
		if main.game == "story":
			main.story.note("langs")
			main.story.note("zeil"))
	regatta.slalom.connect(func():
		if main.game == "story":
			main.story.note("zeil")
			return
		main._on_event("Regatta geslalomd!", 1000)
		main.hud.say("Regatta geslalomd!", "\"%s\"" % SAILORS[_shout % SAILORS.size()])
		main.sound.one("finish", 1.0, 0.7)
		_shout += 1)
	surfers = Surfers.new()
	add_child(surfers)
	surfers.setup(main.world)
	surfers.passed.connect(func(kind, who):
		main._on_event({"vlieger": "Rakelings langs een kitesurfer", "surf": "Rakelings langs een windsurfer", "tjalk": "Langs de oude tjalk"}[kind], 75)
		if kind == "tjalk" and main.game != "story" and main.hud._message <= 0.0: main.hud.say("\"Goeie vaart!\"", "Een tjalk van 1908. Vroeger vol turf, nu vol koffie")
		if who >= 0 and not surfers.met.has(who):
			surfers.met[who] = true
			if main.game == "story": main.story.note("surfer")
		if main.game == "story": main.story.note("langs"))
	surfers.together.connect(func():
		main.prizes.add("samenlucht")
		main._on_event("Samen in de lucht", 400))
	surfers.fell.connect(func(_kind, at):
		main._drip(at, 0.8)
		main.sound.one("splash", 1.2, 0.7)
		shout.call_out(["Hé!", "Voorrang!", "Mijn zonnebril!", "Lekker water!"].pick_random(), at + Vector3(0, 1.8, 0)))
	beulake = Beulake.new()
	add_child(beulake)
	beulake.setup()
	beulake.rang.connect(func():
		main.sound.one("klok", 1.0, 1.0)
		if not main.started: return
		main.prizes.add("klok")
		main._on_event("De klok van Beulake", 250)
		if main.game != "story": main.hud.say("De klok luidt!", ["Er hangt niemand aan het touw", "Onder water antwoordt iets", "Het is hier altijd acht uur"].pick_random()))
	snack = Snack.new()
	add_child(snack)
	snack.setup()
	snack.served.connect(func():
		main.sound.one("bank", 1.2, 0.7)
		if not main.started: return
		main.boat.flow = 1.0
		main.boat.boost = maxf(main.boat.boost, 2.5)
		main.prizes.add("hap")
		var bag: String = main.order.bag()
		main._on_event("%s mee!" % bag, 300)
		if main.game != "story": main.hud.say("%s mee!" % bag, ["\"Pas op, heet!\"", "\"Mosterd zit erbij!\"", "\"Betalen doe je op de terugweg!\"", "\"Vijf is zes, want eentje viel\""].pick_random()))
	stil = Stil.new()
	add_child(stil)
	stil.setup()
	stil.seen.connect(func():
		main.sound.one("bank", 1.3, 0.45)
		main.prizes.add("stil")
		main.score += 500
		main.hud.say("Riet: \"Mooi.\"", "Zes pups in zes linker laarzen. +500"))
	stil.rushed.connect(func(): main.hud.say("Riet: \"Ssst!\"", "Stil gebied. Laat je motor eens zakken"))
	sluis = Sluis.new()
	add_child(sluis)
	sluis.setup()
	sluis.sounded.connect(func(what):
		var tune: Array = {"deur": ["gate", 0.45, 0.8], "water": ["splash", 0.5, 0.7], "tol": ["go", 0.8, 0.5]}[what]
		main.sound.one(tune[0], tune[1], tune[2])
		if what == "tol": shout.call_out(sluis.word(), sluis.mouth()))
	sluis.toll.connect(func():
		if not main.started: return
		var pay: int = mini(main.score, Sluis.TOLL)
		main.score -= pay
		main.sound.one("krat", 1.5, 0.6)
		main.hud.say("Tol: %d punten" % pay if pay > 0 else "Geen kleingeld", "Tik. Dat zit in de klomp." if pay > 0 else "\"Volgende keer dubbel, jongen.\""))
	sluis.lifted.connect(func(up):
		if not main.started: return
		main.prizes.add("schut")
		main._on_event("Geschut", 250)
		if main.game != "story": main.hud.say("Omhoog!" if up else "Omlaag!", "Het Zwarte Water ligt voor je" if up else "Rechtdoor, en je bent weer thuis"))
	sluis.shut.connect(func():
		if main.pursuit.on:
			if main.pursuit.locked(): main.hud.say("Deur dicht!", "\"Politie? Die moeten ook gewoon wachten.\"")
			else: main.hud.say("Even rust", "\"Schud ze nu eens zelf af, jongen.\""))
	sluis.hopped.connect(func():
		if main.started: main._on_event("Over de sluisdeur!", 500))
	landmarks = Landmarks.new()
	add_child(landmarks)
	landmarks.setup()
	bord = Bord.new()
	add_child(bord)
	bord.setup(landmarks)
	real = Real.new()
	add_child(real)
	real.setup()
	passage = Passage.new()
	add_child(passage)
	passage.setup()
	passage.near.connect(func(to): main.hud.say(Map.PLACES[to].name, "Vaar maar door, het water loopt verder"))
	passage.through.connect(main._cross)
	shore = Shore.new()
	add_child(shore)
	shore.setup()
	nature = Nature.new()
	add_child(nature)
	nature.setup()
	nature.spotted.connect(func(kind):
		var fresh: bool = main.prizes.counts.get("dier_" + kind, 0.0) < 1.0
		main.prizes.add("dier_" + kind)
		if Nature.KINDS[kind].has("many"): main.prizes.add("soort_dag")
		var name_: String = Nature.KINDS[kind].name
		if fresh:
			main.prizes.add("soort")
			# With the camera it is about the picture; the card gets it all the same.
			if main.game == "kalender": return
			# In a job of the story it goes on the card quietly: there is something else to do, and it may not count for a goal in points.
			if main.game == "story":
				main.held.append(name_ + " gespot")
				return
			main._on_event(name_ + " gespot!", Nature.NEW)
			main.hud.say("Nieuw op je natuurkaart", Nature.KINDS[kind].fact)
		elif main.game in ["story", "kalender"]: return
		elif Nature.KINDS[kind].has("many"): main._on_event(name_, Nature.AGAIN))
	nature.scared.connect(func(kind): if main.game != "story": main.hud.say("Weg is hij!", "%s: vaar rustiger" % Nature.KINDS[kind].name))
	shout = Shout.new()
	shout.voice = main.sound
	add_child(shout)
	world.people.cross.connect(func(at, guest):
		if main.started: shout.call_out("gast" if guest else "kant", at))
	world.people.barked.connect(func(at):
		if not main.started: return
		shout.call_out("WOEF!", at)
		main.sound.one("blaf", randf_range(0.85, 1.25), 0.55))
	landmarks.chased.connect(func(at):
		if not main.started: return
		shout.call_out("visser", at)
		main.prizes.add("hengel")
		# Large across the screen only the first time: after that the little cloud above his head says enough.
		if main.prizes.counts.get("hengel", 0.0) <= 1.0 and main.hud._message <= 0.0 and main.game != "story": main.hud.say("\"Drie uur zit ik hier!\"", "Een visser op de kant"))
	main.world.winter.toppled.connect(func(left):
		if not main.started: return
		main.prizes.add("pop")
		if main.game == "story": main.story.note("pop")
		main._on_event("Sneeuwpop om!", 150)
		main.sound.one("splash", 1.5, 0.5)
		if main.pursuit.on: main.pursuit.distract(2.0)
		if left == 0: main.hud.say("Alle sneeuwpoppen om!", "\"Ze hadden ook gevoel, hoor\""))
	birds = Birds.new()
	add_child(birds)
	birds.setup()
	birds.startled.connect(func(_kind):
		if _quack <= 0.0 and main.started:
			_quack = 1.2
			main.sound.one("quack", randf_range(0.9, 1.15), 0.5))
	party = Party.new()
	add_child(party)
	party.setup(world._noise)
	party.begun.connect(func():
		main.hud.say("Puntgolf!", "Spring over de golf bij de vlaggen: haal %d punten" % Party.GOAL)
		main.sound.one("go", 1.0, 0.7))
	party.ended.connect(_party_over)
	feest = Feest.new()
	add_child(feest)
	feest.setup()
	feest.arrived.connect(func():
		# After a race over the lake there is something else to say.
		if main.day.on and main.day.sort == "twee": return
		main.hud.say("Het grote vlot!", "Iedereen is er al. Leg rustig aan voor een bommetje.")
		main._on_event("Vrienden!", 500)
		main.cheer = 2.0)
	feest.moored.connect(func():
		main.hud.say("Aangelegd!", ["\"Pak een blikje, ze liggen koud!\"", "\"Schoenen uit op het kleed!\"", "\"Jij bent van de worstjes!\"", "\"Waar bleef je nou?\""].pick_random())
		main._on_event("Aangelegd bij het vlot", 400)
		main.boat.flow = 1.0
		main.cheer = 3.0
		main.sound.one("krat", 1.0, 0.8))
	feest.cheering.connect(func(at):
		if main.started: shout.call_out("vlot", at))
	mate = Mate.new()
	add_child(mate)
	mate.setup(main)
	guests = Guests.new()
	add_child(guests)
	guests.setup(main)
	police = Chase.new()
	add_child(police)
	police.build("politie", "officer", {1: Color(0.08, 0.13, 0.26), 2: Color(0.07, 0.09, 0.15), 3: Color(0.06, 0.06, 0.07), 4: Color(0.30, 0.20, 0.12), 8: Color(0.85, 0.70, 0.20)})
	police.caught.connect(_busted)
	police.shaken.connect(func(why):
		_calm = 25.0
		main._on_event({"over": "Daar kan hij niet langs!", "riet": "Verstopt in het riet!", "weg": "Politie afgeschud!"}[why], 500))
	fisher = Chase.new()
	add_child(fisher)
	fisher.build("visser", "fisher", {1: Color(0.42, 0.44, 0.40), 2: Color(0.22, 0.30, 0.20), 4: Color(0.62, 0.60, 0.57), 5: Color(0.80, 0.68, 0.42)})
	fisher.fast = 25.0
	fisher.tired = 18.0
	fisher.stamina = 9.0
	fisher.give_up = 16.0
	fisher.caught.connect(func():
		main.hud.say("De visser heeft je beet!", "\"Blijf van mijn fuiken af!\"")
		main.boat.speed *= 0.3
		main.boat.flow = 0.0
		main.shake = 0.6
		main.sound.one("thud", 1.2, 0.7))
	fisher.shaken.connect(func(_why): main._on_event("Visser afgeschud!", 300))
	fisher.rest(Vector2(-9999, -9999), 0.0)
	for f in [police, fisher]:
		f._wake.material_override = world._shader(World.WAKE)
		f._wake.mesh.material = null
	_build_poles()
	_build_signs()
	for n in get_children():
		if n not in [traffic, birds, party, feest, mate, guests, police, fisher, regatta, surfers, shout]:
			World._until(n, 130.0)
			if n is GeometryInstance3D: n.visibility_range_end = 130.0
	var puff := World.puff(5.0, Color(1, 1, 1, 0.95))
	_flash = MeshInstance3D.new()
	_flash.mesh = puff
	_flash.visible = false
	add_child(_flash)


func _side(i: int, flip := false) -> Array:
	var p := Map.route[i]
	var d := (Map.route[i + 2] - Map.route[i - 2]).normalized()
	var s := Vector2(-d.y, d.x) * (-1.0 if flip else 1.0)
	return [p, d, s, -Map.water_distance(p)]


## The net between them: a rope with corks, meshes you can look through, and wet at the bottom.
const NET := "
shader_type spatial;
render_mode cull_disabled;
varying float fade;
void vertex() { fade = smoothstep(26.0, 60.0, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)); }
void fragment() {
	vec2 g = vec2(UV.x + UV.y, UV.x - UV.y) * 8.5;
	vec2 e = abs(fract(g) - 0.5);
	vec2 w = fwidth(g);
	float thread = smoothstep(0.425 - w.x, 0.425, max(e.x, e.y));
	float cork = step(fract(UV.x * 2.35), 0.24) * step(UV.y, 0.085);
	float rope = step(UV.y, 0.030);
	// Far away the meshes are too small: then every other dot, by turns.
	float far_ = step(0.5, fract((floor(FRAGCOORD.x) + floor(FRAGCOORD.y)) * 0.5));
	if (max(max(cork, rope), mix(step(0.45, thread), far_, fade)) < 0.5) discard;
	vec3 c = mix(vec3(0.085, 0.075, 0.045), vec3(0.035, 0.055, 0.030), smoothstep(0.35, 0.75, UV.y));
	c = mix(c, vec3(0.30, 0.23, 0.13), rope);
	ALBEDO = mix(c, vec3(0.80, 0.22, 0.03), cork);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
"
static var _net: ShaderMaterial


func _build_poles() -> void:
	var wood := World.material(Color(0.36, 0.28, 0.20))
	var tip := World.material(Color(0.86, 0.84, 0.76))
	var wet := World.material(Color(0.17, 0.17, 0.10))
	if not _net: _net = main.world._shader(NET)
	for at in FYKES[Map.place]:
		var q := _side(at, at % 4 == 0)
		var last := Vector3.ZERO
		var net := SurfaceTool.new()
		net.begin(Mesh.PRIMITIVE_TRIANGLES)
		var long := 0.0
		# A row from the bank towards the middle, leaving the other half free.
		var far: float = q[3] - 0.4
		while far > 1.1:
			var p: Vector2 = q[0] + q[2] * far
			var n := Node3D.new()
			n.position = Vector3(p.x, -0.8, p.y)
			n.rotation = Vector3(sin(far * 9.0) * 0.06, 0, cos(far * 7.0) * 0.06)
			add_child(n)
			World.add(n, World.cyl(0.055, 2.7, 0.045), wood, Vector3(0, 1.0, 0))
			World.add(n, World.cyl(0.06, 0.22, 0.05), tip, Vector3(0, 2.3, 0))
			World.add(n, World.cyl(0.062, 0.62, 0.058), wet, Vector3(0, 0.80, 0))
			World.melt(n)
			if last != Vector3.ZERO:
				var a := Vector3(p.x, 0.78, p.y)
				var away := (a - last).normalized()
				for k in 4:
					var u := [k / 4.0, (k + 1) / 4.0]
					var q_ := u.map(func(v): return last.lerp(a, v) + Vector3(0, -0.72 * v * (1.0 - v), 0))
					for v in [[0, 0.0], [1, 0.0], [1, 0.95], [0, 0.0], [1, 0.95], [0, 0.95]]:
						net.set_normal(Vector3(away.z, 0.35, -away.x).normalized())
						net.set_uv(Vector2(long + u[v[0]] * 0.85, v[1]))
						net.add_vertex(q_[v[0]] + Vector3(0, -v[1], 0))
				long += 0.85
			last = Vector3(p.x, 0.78, p.y)
			poles.append({"p": p, "node": n, "tilt": n.rotation, "shake": 0.0})
			far -= 0.85
		if long > 0.0:
			var hangs := World.add(self, net.commit(), _net, Vector3.ZERO)
			hangs.visibility_range_end = 170.0
			hangs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The white sign with a red edge: 6 km/h.
func _build_signs() -> void:
	var white := World.material(Color(0.93, 0.93, 0.90))
	var red := World.material(Color(0.74, 0.08, 0.07))
	for at in WAIT[Map.place]:
		for way in [-1, 1]:
			var i := posmod(at - way * 12, Map.route.size() - 4) + 2
			var q := _side(mini(i, Map.route.size() - 3), way < 0)
			var p: Vector2 = q[0]
			var k := 0
			while Map.water_distance(p) < 0.5 and k < 40:
				p += q[2] * 0.4
				k += 1
			if k >= 40: continue
			var n := Node3D.new()
			n.position = Vector3(p.x, 0.2, p.y)
			var d: Vector2 = q[1] * way
			n.rotation.y = atan2(-d.x, -d.y)
			add_child(n)
			World.add(n, World.cyl(0.04, 1.9), World.material(Color(0.55, 0.57, 0.58)), Vector3(0, 0.9, 0))
			World.add(n, World.box(0.80, 0.80, 0.03), red, Vector3(0, 2.0, 0))
			World.add(n, World.box(0.62, 0.62, 0.02), white, Vector3(0, 2.0, 0.014))
			# From behind it is bare metal.
			World.add(n, World.box(0.80, 0.80, 0.01), World.material(Color(0.30, 0.32, 0.33)), Vector3(0, 2.0, -0.012))
			var word := Label3D.new()
			word.text = "6"
			word.font_size = 96
			word.outline_size = 14
			word.outline_modulate = Color(0.05, 0.05, 0.05)
			word.modulate = Color(0.05, 0.05, 0.05)
			word.pixel_size = 0.0055
			word.position = Vector3(0, 2.0, 0.032)
			word.double_sided = false
			n.add_child(word)


## Start, or a jump to another place.
func arrive() -> void:
	beulake.show_up(Map.place == "beulaker" or Map.home() and main.game == "story" and int(main.story.job.get("part", 0)) == 6)
	_crumbs.clear()
	mate.reset()
	sluis.reset()
	guests.reset()
	# Sailing about freely you get to look around first.
	_calm = 40.0 if main.game == "vrij" else 6.0
	_post = -1
	_watched = false
	rap = 0.0
	police.busy = false
	police.holding = 0.0
	fisher.rest(Vector2(-9999, -9999), 0.0)
	party.reset()
	feest.reset()
	birds.arrive()
	for g in birds.groups:
		g.seen = false
		g.look = 0.0
	nature.reset()
	stil.reset()
	traffic.make_room(main.boat.pos, clock)
	traffic.step(0.0, clock, main.boat.pos)
	_choose_post()


func _choose_post() -> void:
	# The police lies at the nearest post you have not just passed.
	var best := -1
	var len := INF
	for k in WAIT[Map.place].size():
		var d: float = Map.route[WAIT[Map.place][k]].distance_to(main.boat.pos)
		if d < len:
			len = d
			best = k
	if best != _post:
		_post = best
		_watched = false
		var q := _side(WAIT[Map.place][best])
		var off: float = clampf(q[3] - 1.75, 1.6, 9.0)
		police.rest(q[0] + q[2] * off, atan2(-q[1].x, -q[1].y))


func _free() -> bool:
	return main.mode == "boat" and main.game == "vrij" and not main.racing and main.countdown <= 0.0


func step(dt: float, playing: bool) -> void:
	clock += dt
	var boat = main.boat
	# A tow boat with somebody on the rope takes up the whole canal. And whoever is learning to steer gets the water to themselves.
	if alone != (main.lesson.on or main.mode == "board" and not Map.home()):
		alone = not alone
		traffic.visible = not alone
	if not alone: traffic.step(dt, clock, boat.pos)
	schip.step(dt, clock, playing)
	regatta.step(dt, clock, boat.pos)
	surfers.step(dt, clock, boat if playing and main.mode == "boat" else null)
	party.step(dt, clock, boat.pos, playing and _free() and not main.pursuit.on and not main.day.on)      # a day has no clock
	feest.step(dt, boat, playing and _free() and not main.pursuit.on and not main.day.on)      # a day has no clock
	var friends: bool = main.game == "story" and main.story.friends()
	if playing: guests.step(dt, boat, _free() and not main.duty.on or friends or main.game == "story" and main.story.job.has("rider") or main.day.riding, main.pursuit.on or police.busy)
	if playing: mate.step(dt, boat, friends or _free() and not main.pursuit.on and not main.duty.on)
	_quack = maxf(0.0, _quack - dt)
	if main.mode != "boat":
		return
	var around := []
	_wave_t += 1
	# The wave runs on long after you have gone by.
	if playing and _wave_t % 4 == 0:
		for b in traffic.near(boat.pos, 80.0): _swamp(b, Traffic.KINDS[b.kind], boat)
	for b in traffic.near(boat.pos, 26.0):
		var k: Dictionary = Traffic.KINDS[b.kind]
		# One bump is enough: after that you slip past, or a boat coming your way keeps pushing you back up a narrow canal.
		if b.get("slip", false):
			if b.pos.distance_to(boat.pos) < k.half.y + 3.5: continue
			b.slip = false
		if b.kind in ["kano", "sup"]:
			# So light that you simply push them aside: it costs you points, no speed.
			var aside := Chase.overlap(Chase.hull(boat), [b.pos, b.yaw, k.half.x, k.half.y - k.half.x]) if boat.y < k.tall else Vector2.ZERO
			if playing and aside != Vector2.ZERO:
				b.push = (b.push + aside).limit_length(5.0)
				b.pos += aside
				b.rock = 1.0
				if b.last > 1.5 and not b.has("over"):
					b.hit = boat.time
					main.score = maxi(0, main.score - RUDE)
					main.hud.say("%s aangevaren: -%d" % [k.name.capitalize(), RUDE], "Ze zijn licht, maar niet blij")
					main.sound.one("splash", 1.4, 0.7)
					shout.call_out("boot", Vector3(b.pos.x, k.tall + 1.6, b.pos.y), b)
					offence(0.7, "Aanvaring")
					if main.game == "story": main.story.note("bots")
				b.last = 0.0
				b.mood = 5.0
			if playing: _pass(b, k, boat)
			continue
		around.append([b.pos.x, b.pos.y, b.yaw, k.half.x * 2.0 - 0.3, k.half.y * 2.0 - 0.6, k.tall, b.id])
		if playing: _pass(b, k, boat)
	if boat.pos.distance_to(Party.MID) < 60.0: around.append_array(party.blocks())
	if police.visible and not police.busy and police.pos.distance_to(boat.pos) < 26.0: around.append([police.pos.x, police.pos.y, police.yaw, 2.2, 5.6, 1.9, 910])
	around.append_array(feest.blocks(boat.pos))
	around.append_array(main.nat.blocks(boat.pos))
	around.append_array(main.wedstrijd.blocks(boat.pos))
	around.append_array(main.vlot.blocks(boat.pos))
	around.append_array(regatta.blocks(boat.pos))
	around.append_array(surfers.blocks(boat.pos))
	around.append_array(beulake.blocks(boat.pos))
	around.append_array(snack.blocks(boat.pos))
	around.append_array(stil.blocks(boat.pos))
	around.append_array(sluis.blocks(boat.pos))
	around.append_array(schip.blocks(boat.pos))
	if playing: sluis.step(dt, boat, mate.pos if mate.state == "tow" else Vector2.INF)
	if playing: snack.step(dt, boat)
	if playing and main.game in ["vrij", "dag"]: stil.step(dt, boat)
	if playing: beulake.step(dt, boat)
	if playing:
		regatta.look(boat)
		if regatta.knock(boat):
			main.sound.one("thud", 0.7, 0.6)
			main.shake = maxf(main.shake, 0.3)
			if main.hud._message <= 0.0: main.hud.say("Boei!", "De aalscholver kijkt je aan.")
	around.append_array(main.pursuit.around(boat.pos))
	boat.around = around
	boat.bumps = party.bumps()
	boat.bumps.append_array(schip.bumps(boat.pos))
	if not playing: return
	_calm = maxf(0.0, _calm - dt)
	if _crumbs.is_empty() or _crumbs[-1][0].distance_to(boat.pos) > Chase.CRUMB:
		var open: bool = not (boat.airborne and boat.bank > -0.6) and not boat.on_land
		if open and boat.y > 0.5:
			for l in Map.near(boat.pos, "log"):
				if absf((boat.pos - Vector2(l[0], l[1])).dot(Boat.dir(l[2]))) < 1.6: open = false
			var over := Map.bridge_at(boat.pos)
			if not over.is_empty() and boat.y > over[5] - 0.6: open = false
			# Over a jetty or a moored boat: they cannot do that either.
			for h in Map.near(boat.pos, "block"):
				if Vector2(h[0], h[1]).distance_to(boat.pos) < h[4] * 0.5 + 0.6 and absf((boat.pos - Vector2(h[0], h[1])).dot(Vector2(cos(h[2]), -sin(h[2])))) < h[3] * 0.5 + 0.5: open = false
		_crumbs.append([boat.pos, open])
		if _crumbs.size() > 160: _crumbs.pop_front()
		police.crumb(boat.pos, open)
		fisher.crumb(boat.pos, open)
	for f in [police, fisher]: f.step(dt, boat)
	_guard(boat)
	_fykes(boat)
	if police.holding > 0.0:
		boat.speed = move_toward(boat.speed, 0.0, 34.0 * dt)
		boat.flow = 0.0
		boat.boost = 0.0


## Your own wave gets there: everybody rocks, and whatever is light goes over.
func _swamp(b: Dictionary, k: Dictionary, boat) -> void:
	var h := Wash.at(b.pos, main.trail, boat.time)
	if h < 0.12: return
	b.rock = maxf(b.rock, minf(h * 1.7, 1.2))
	if h < Capsize.OVER.get(b.kind, 9.0) or not capsize.tip(b, boat.pos): return
	b.last = 0.0
	b.mood = 6.0
	# Whoever sailed into it first gets nothing for that.
	if boat.time - float(b.get("hit", -99.0)) > 6.0: main._on_event("Kano om!" if b.kind == "kano" else "Van de plank af!", 200)
	main.sound.one("splash", 1.2, 0.8)
	shout.call_out(Capsize.WORDS[_shout % Capsize.WORDS.size()], Vector3(b.pos.x, 2.2, b.pos.y))
	_shout += 1
	offence(0.5, "Hekgolf")


## Close past someone, or right over them.
func _pass(b: Dictionary, k: Dictionary, boat) -> void:
	var rel: Vector2 = boat.pos - b.pos
	var along: float = absf(rel.dot(Boat.dir(b.yaw)))
	var beside: float = absf(rel.cross(Boat.dir(b.yaw)))
	if along < k.half.y + 1.0 and beside < 7.0 and boat.speed > 9.0:
		b.rock = maxf(b.rock, clampf(boat.speed / 24.0, 0.0, 1.0))
	if b.last < 4.0 or along > k.half.y: return
	if beside < k.half.x + 0.4 and boat.y > k.tall:
		b.last = 0.0
		b.mood = 4.0
		shout.call_out("boot", Vector3(b.pos.x, k.tall + 1.6, b.pos.y), b)
		main._on_event("Over de %s!" % k.name, 300)
		if b.kind == "koepont": main.sound.one("boe", 1.1, 0.8)
		if main.game == "story": main.story.note("langs")
	elif beside < k.half.x + 2.0 and beside > k.half.x + 0.8 and boat.speed > 15.0 and boat.y < 1.0:
		b.last = 0.0
		b.mood = 2.5
		shout.call_out("boot", Vector3(b.pos.x, k.tall + 1.6, b.pos.y), b)
		main._on_event("Rakelings langs de %s" % k.name, 50)
		if b.kind == "koepont": main.sound.one("boe", randf_range(0.9, 1.15), 0.7)
		if main.game == "story": main.story.note("langs")


func touched(id: int, hard: bool) -> void:
	var what: String = regatta.hit(id, main.boat.pos)
	if what == "zeiler":
		main.sound.one("thud", 1.2, 0.5)
		main.hud.say("Bots!", "\"%s\"" % SAILORS[_shout % SAILORS.size()])
		_shout += 1
		if hard and main.boat.speed > SINK: main.leak()
	if id == Surfers.BARGE and surfers.barge.last > 1.5:
		main.sound.one("thud", 0.6, 0.8)
		main.hud.say("Bonk!", "\"Die planken zijn ouder dan jij!\"")
		surfers.barge.last = 0.0
	if id == schip.ID: schip.touched()
	if id < 0 or id >= traffic.boats.size(): return
	var b: Dictionary = traffic.boats[id]
	var away: Vector2 = b.pos - main.boat.pos
	if b.last > 1.5:
		main.hud.say("Bots!", "\"%s\"" % SHOUTS[_shout % SHOUTS.size()])
		main.sound.one("thud", 1.4, 0.5)
		_shout += 1
		offence(0.7 if hard else 0.35, "Aanvaring")
	if main.game == "story" and b.last > 1.5: main.story.note("bots")
	b.rub = b.get("rub", 0) + 1 if b.last < 1.5 else 0
	if hard or b.rub > 40: b.slip = true
	# Flat out into the side of somebody else: that does not stay afloat.
	if hard and main.boat.speed > SINK: main.leak()
	b.last = 0.0
	b.mood = 5.0
	b.rock = 1.0
	b.push = (b.push + away.normalized() * 0.10).limit_length(0.8)


func _guard(boat) -> void:
	if police.busy or police.holding > 0.0 or main.pursuit.on: return
	rap = maxf(0.0, rap - 0.025 * get_physics_process_delta_time())
	if police._away <= 0.0:
		_choose_post()
		if _free(): _patrol(get_physics_process_delta_time())
	elif police.pos.x < -9000.0 and _calm < 12.0:
		police._away = 0.0
		_post = -1
	var far: float = police.pos.distance_to(boat.pos)
	if far > 60.0: _watched = false
	var job: String = main.story.job.get("type", "") if main.game == "story" else ""
	if not (_free() or job == "sneak") or _calm > 0.0 or police._away > 0.0 or _watched or far > 24.0 or boat.y > 3.0: return
	# He looks at you once, when you are beside him.
	var ahead: float = (police.pos - boat.pos).dot(Boat.dir(boat.vel_yaw))
	if ahead > 6.0: return
	_watched = true
	if boat.speed <= LIMIT:
		main._on_event("Netjes langs de politie", 150)
		# This one teaches you something, so it may stand in the middle.
		main.hud._gain = 0.0
		main.hud.say("Netjes langs de politie", "+150")
		return
	_flash_t = 0.16
	if job == "sneak":
		main.sound.one("click", 1.8, 1.0)
		main.story.note("flits")
		return
	main.hud.say("Geflitst: %d waar 6 mag!" % roundi(boat.speed * 3.6), "Schud ze af: spring over land of duik het riet in")
	main.sound.one("click", 1.8, 1.0)
	_wanted(1)


## Which way he looks: he keeps glancing from one side to the other.
func _look() -> float:
	return police.yaw + 1.1 * sin(clock * 0.45)


func _eyes() -> float:
	return EYES * (0.6 if main.world.now in ["mist", "nacht", "kerstnacht", "oudjaar", "storm"] else 1.0)


## Does the police see you now? In the reeds, behind a corner or behind his back you can do as you please.
func seen() -> bool:
	if not _free() or main.pursuit.on or main.duty.on or police._away > 0.0 or police.holding > 0.0: return false
	var to: Vector2 = main.boat.pos - police.pos
	var far := to.length()
	if far > _eyes() or main.boat.in_reeds and far > 12.0: return false
	if far > 14.0 and absf(angle_difference(_look(), atan2(-to.x, -to.y))) > 1.05: return false
	return main.boat.y > 1.5 or Nav.clear(police.pos, main.boat.pos)


## Something you did. Whether it is an offence depends on who is looking.
func deed(what: String, points: int, trick: bool) -> void:
	if _calm > 0.0 or main.day.on or not seen(): return
	var bad := clampf(points / 500.0, 0.25, 0.9) if trick else 0.0
	for k in DEEDS:
		if what.begins_with(k):
			bad = DEEDS[k]
			break
	if bad > 0.0: offence(bad, "Stuntvaren" if trick else what.trim_suffix("!"))


func offence(bad: float, what: String) -> void:
	if _calm > 0.0 or main.day.on or not seen(): return
	rap += bad
	main.sound.one("click", 1.8, 0.8)
	if rap < 1.0:
		main.hud.say("Wouter ziet je!", "\"%s\"" % WARN[_shout % WARN.size()])
		_shout += 1
		return
	main.hud.say("%s: overtreding!" % what, "Daar komt Wouter. Schud hem af!")
	_wanted(2 if rap > 1.5 else 1)


## The real thing, with stars, in the middle of free sailing.
func _wanted(stars: int) -> void:
	if main.pursuit.on: return
	var from: Vector2 = police.pos
	var way: float = police.yaw
	rap = 0.0
	party.reset()
	feest.reset()
	fisher.stop()
	main.pursuit.start(stars, 4)
	# The first one is Wouter himself, from where he was lying.
	main.pursuit.lead(from, way)
	police.stop()
	police.pos = Vector2(-9999, -9999)
	main.sound.one("finish", 0.7, 0.6)


## Shaken off: back to sailing about.
func loose() -> void:
	_calm = 60.0
	rap = 0.0
	_post = -1


## Caught: Wouter comes alongside, you pay, and off you go again.
func nabbed(stars: int, at: Vector2, way: float) -> void:
	_calm = 60.0
	rap = 0.0
	var fine: int = mini(main.score, FINE * maxi(stars, 1))
	main.hud.say("Aangehouden!", "Boete: %d punten. \"En nu rustig aan.\"" % fine if fine > 0 else "\"Geen cent op zak? Dan een waarschuwing.\"")
	main.score -= fine
	main.pending = 0
	main.combo = 0
	main.shake = 0.4
	main.sound.one("finish", 0.55, 0.6)
	police.rest(at, way)
	police.holding = 2.4


func _busted() -> void:
	nabbed(1, police.pos, police.yaw)


## On wide water he does not lie waiting by the bank but goes up and down.
func _patrol(dt: float) -> void:
	var at: int = WAIT[Map.place][_post]
	if -Map.water_distance(Map.route[at]) < 12.0: return
	_beat += dt * 0.16
	var i := clampi(at + roundi(22.0 * sin(_beat)), 3, Map.route.size() - 4)
	var q := _side(i)
	var goal: Vector2 = q[0] + q[2] * clampf(q[3] * 0.4, 0.0, 9.0)
	var to: Vector2 = goal - police.pos
	police.speed = move_toward(police.speed, clampf(to.length() * 0.5, 0.0, 6.0), 3.0 * dt)
	if to.length() < 1.0: return
	police._face(atan2(-to.x, -to.y), dt * 0.25)
	var step_: Vector2 = police.pos + Boat.dir(police.yaw) * police.speed * dt
	if Map.water_distance(step_) < -1.6: police.pos = step_
	else: police.pos = police.pos.move_toward(goal, 3.0 * dt)


func _fykes(boat) -> void:
	if boat.y > 1.3: return
	for p in poles:
		if p.p.distance_squared_to(boat.pos) < 0.95 and p.shake <= 0.0:
			p.shake = 1.0
			boat.speed *= 0.82
			boat.flow = maxf(0.0, boat.flow - 0.2)
			main.shake = maxf(main.shake, 0.4)
			main.sound.one("thud", 1.5, 0.6)
			if main.game == "story": main.story.note("paal")
			var hunt: bool = main.game == "story" and main.story.job.get("type", "") == "poles" and main.story.count >= main.story.job.need
			if (_free() and not main.day.on or hunt) and not fisher.busy and not main.pursuit.on and _crumbs.size() > 16:
				var from := maxi(0, _crumbs.size() - 26)
				fisher.pos = _crumbs[from][0]
				fisher.yaw = boat.vel_yaw
				fisher.start(_crumbs, from)
				fisher.speed = 16.0
				main.hud.say("Fuikpaal geraakt!", "De visser komt achter je aan")
				offence(0.5, "Fuiken vernield")


func _party_over(points: int, good: bool) -> void:
	if good:
		main.score += 1000
		main.prizes.add("golf")
		main.radio.earn(1000)
		main.cheer = 3.0
	main.hud.say("Puntgolf gehaald!" if good else "Puntgolf voorbij", "+1000 bonus" if good else "%d van de %d punten" % [points, Party.GOAL])
	main.sound.one("finish", 1.0 if good else 0.8, 0.8)


func scored(points: int) -> void:
	guests.cheer(points)
	if party.active(): party.points += points


func update(dt: float) -> void:
	var boat = main.boat
	var me := Vector3(boat.pos.x, boat.y + 1.0, boat.pos.y)
	if not alone: traffic.update(dt, boat.time, me)
	schip.update(dt, boat.time, me)
	capsize.update(dt, boat.time)
	birds.update(boat, boat.time, dt)
	landmarks.update(boat.pos, boat.speed, boat.time, dt)
	shore.update(main.world._env.fog_light_color, main.world.now)
	nature.winter(main.world.now in ["winter", "kerstnacht"])
	nature.update(boat.time, dt, boat.pos)
	real.update(dt, boat.pos, 1.4 if main.world.now == "storm" else 0.0)
	party.update(dt, boat.time, me)
	mate.update(dt, main.boat)
	guests.update(dt, main.boat)
	feest.update(dt, boat.time, me)
	regatta.update(dt, boat.time, me)
	surfers.away = main.world.now in ["nacht", "oudjaar", "kerstnacht", "storm"]
	surfers.update(dt, boat.time, me)
	beulake.update(dt, boat.time)
	shout.update(dt)
	snack.update(dt, boat.time, boat)
	stil.dark = main.world.now in ["nacht", "oudjaar", "kerstnacht"]
	stil.update(boat.time, dt, boat.pos)
	sluis.update(dt, boat.time, boat)
	police.update(dt, boat.time, me, 190.0)
	fisher.update(dt, boat.time, me, 150.0)
	for p in poles:
		if p.shake > 0.0:
			p.shake = maxf(0.0, p.shake - dt * 0.5)
			p.node.rotation = p.tilt + Vector3(sin(p.shake * 40.0), 0, cos(p.shake * 34.0)) * 0.22 * p.shake
	_flash_t -= dt
	_flash.visible = _flash_t > 0.0
	_flash.position = police.body.position + Vector3(0, 1.8, 0)
	# The siren is louder the closer they are.
	var loud := 0.0
	if main.started and (police.busy or police.holding > 0.0):
		loud = 0.10 + 0.45 * clampf(1.0 - police.pos.distance_to(boat.pos) / 80.0, 0.0, 1.0)
	main.sound.extra = {"siren": maxf(loud, maxf(main.pursuit.siren(), main.duty.siren())), "regen": 0.55 if main.world.storm.on else 0.0, "stil": stil.calm, "avond": {"avond": 0.55, "nacht": 1.0}.get(main.world.now, 0.0)}
	if main.vlot.warm > 0.0: main.sound.extra["vuur"] = main.vlot.warm
	if main.pursuit.on: police.visible = false


## What he can see, for the little map: blue, and red as soon as he has you in sight.
func cones() -> Array:
	if not _free() or main.pursuit.on or police._away > 0.0 or police.busy or police.pos.distance_to(main.boat.pos) > 170.0: return []
	return [[police.pos, _look(), _eyes(), _calm <= 0.0 and seen()]]


## Marks for the little map.
func dots() -> Array:
	if main.mode != "boat": return []
	var out := []
	for b in ([] if alone else traffic.near(main.boat.pos, 160.0)): out.append([b.pos, Color(0.95, 0.93, 0.85), 3.0])
	for b in regatta.near(main.boat.pos, 160.0): out.append([b.pos, Color(1.0, 1.0, 1.0), 4.0])
	out.append_array(schip.dots(main.boat.pos))
	for q in surfers.near(main.boat.pos, 160.0): out.append([q, Color(1.0, 0.72, 0.30), 3.5])
	if not main.pursuit.on and (not main.racing or police.pos.distance_to(main.boat.pos) < 160.0):
		var blink: bool = police.busy and fmod(clock, 0.4) < 0.2
		if police.pos.distance_to(main.boat.pos) < 160.0: out.append([police.pos, Color(0.95, 0.20, 0.18) if blink else Color(0.25, 0.50, 1.0), 6.0 if police.busy else 5.0])
	out.append_array(main.pursuit.dots(clock))
	if main.pursuit.on:
		for p in main.pursuit.sheds.open(main.boat.pos): out.append([p, Color(0.95, 0.45, 0.80), 5.5])
	out.append_array(main.story.dots())
	out.append_array(main.day.other.dots())
	out.append_array(main.duty.dots())
	out.append_array(mate.dots())
	out.append_array(guests.dots())
	for p in main.prizes.near(main.boat.pos, 150.0): out.append([p, Color(1.0, 0.85, 0.15), 4.5])
	if fisher.busy: out.append([fisher.pos, Color(0.45, 0.80, 0.35), 6.0])
	if main.boat.pos.distance_to(Snack.at) < 160.0: out.append([Snack.at, Color(0.95, 0.30, 0.22), 5.5])
	if main.game == "vrij" and not main.racing:
		out.append([Party.MID, Color(1.0, 0.62, 0.20), 5.0])
		if Map.place == "belt" and not main.vlot.done.is_empty(): out.append([main.vlot.MID, Color(0.95, 0.25, 0.18), 6.5])
	return out


func alarm() -> Array:
	if main.mode != "boat": return []
	for f in [police, fisher]:
		if f.busy:
			var gap: float = f.pos.distance_to(main.boat.pos)
			return ["%s  %d m" % ["POLITIE" if f == police else "VISSER", roundi(gap)], 1.0 - gap / 85.0, Color(0.30, 0.55, 1.0) if f == police else Color(0.45, 0.80, 0.35)]
	if party.active():
		return ["PUNTGOLF  %d s   %d / %d" % [ceili(party.left), party.points, Party.GOAL], float(party.points) / Party.GOAL, Color(1.0, 0.62, 0.20)]
	return []
