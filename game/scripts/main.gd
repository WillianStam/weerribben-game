extends Node3D
## Game loop: touch input, score, race, camera. The dials live in hud.gd, the menus in menus.gd.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Toss = preload("res://scripts/toss.gd")
const Workshop = preload("res://scripts/workshop.gd")
const Daily = preload("res://scripts/daily.gd")
const Rider = preload("res://scripts/rider.gd")
const Showoff = preload("res://scripts/showoff.gd")
const World = preload("res://scripts/world.gd")
const Sound = preload("res://scripts/sound.gd")
const Ghost = preload("res://scripts/ghost.gd")
const Controls = preload("res://scripts/controls.gd")
const Hud = preload("res://scripts/hud.gd")
const Crew = preload("res://scripts/crew.gd")
const Life = preload("res://scripts/life.gd")
const Radio = preload("res://scripts/radio.gd")
const Pursuit = preload("res://scripts/pursuit.gd")
const Duty = preload("res://scripts/duty.gd")
const Story = preload("res://scripts/story.gd")
const Prizes = preload("res://scripts/prizes.gd")
const Trip = preload("res://scripts/trip.gd")
## Which events count for the medals: beginning of the words -> what is counted.
const COUNTS := {"Glijden over de ": "glij", "Glijden over het ": "glij", "Over de boomstam": "stam", "Over de brug": "brug", "Over de ": "over", "Rakelings": "langs", "Strakke bocht": "bocht", "Mooie drift": "bocht", "Afgeschud": "los", "Politie afgeschud": "los", "Daar kan hij": "los", "Verstopt in": "los", "Door de blokkade": "blok", "Uitgegleden": "paling", "Helikopter kwijt": "heli", "Helikopter ziet": "heli", "Over het touw": "touw", "Paling bezorgd": "bezorgd"}
const PAINTS := [{"name": "Zoals Ome Geert hem kreeg", "show": Color(0.13, 0.36, 0.33), "need": 0}, {"name": "Brandweerrood", "show": Color(0.72, 0.14, 0.10), "need": 2}, {"name": "Boterbloem", "show": Color(0.92, 0.66, 0.12), "need": 5}, {"name": "Delfts blauw", "show": Color(0.14, 0.27, 0.62), "need": 8}, {"name": "Roze van Rinus", "show": Color(0.86, 0.32, 0.55), "need": 12},
	{"name": "Karnemelk", "show": Color(0.80, 0.77, 0.68), "need": 15}, {"name": "Kikkergroen", "show": Color(0.30, 0.58, 0.16), "need": 19}, {"name": "Teer en modder", "show": Color(0.13, 0.12, 0.12), "need": 23}, {"name": "Oranje boven", "show": Color(0.95, 0.42, 0.06), "need": 28}, {"name": "De Gouden Fuik", "show": Color(0.85, 0.62, 0.18), "need": 34}]
const Craft = preload("res://scripts/craft.gd")
const Dress = preload("res://scripts/dress.gd")
const Naam = preload("res://scripts/naam.gd")
const Namen = preload("res://scripts/namen.gd")
const Book = preload("res://scripts/boek.gd")
const Jaar = preload("res://scripts/jaar.gd")
const Nieuws = preload("res://scripts/nieuws.gd")
const Verder = preload("res://scripts/verder.gd")
## Races: from which gate to which one. The same gate twice is the whole lap.
var TRACKS := {
	"dag": Daily.card(Prizes.today()),
	"rond": {"name": "Rondje", "from": 0, "to": 0, "far": 3336.0, "say": "Vaar het hele rondje, van poort naar poort."},
	"dorp": {"name": "Dorp", "from": 1, "to": 5, "far": 960.0, "say": "Dwars door het dorp, onder alle bruggen door."},
	"wijde": {"name": "De Wijde", "from": 6, "to": 10, "far": 960.0, "say": "Volgas over het grote water, met golven als schansen."},
	"riet": {"name": "Het riet", "from": 10, "to": 13, "far": 720.0, "say": "Slingeren door de rietlanden. Recht is hier niets."},
	"giet": {"name": "Giethoorn", "place": "giethoorn", "from": 0, "to": 0, "far": 4492.0, "say": "Het hele rondje om Giethoorn: gracht, meer en rietland."},
	"gracht": {"name": "Dorpsgracht", "place": "giethoorn", "from": 1, "to": 5, "far": 960.0, "say": "Dwars door het dorp, onder acht bruggen door. Sorry zeggen mag."},
	"meer": {"name": "Beulaker", "place": "beulaker", "from": 0, "to": 0, "far": 4768.0, "say": "Volgas over het grote meer, om de strekdam heen en langs de verdronken kerk."},
	"sluis": {"name": "Zwarte Water", "place": "zwartsluis", "from": 0, "to": 0, "far": 4208.0, "say": "Door de Kolksluis, het Meppelerdiep op en over het Zwarte Water terug."},
	"petgat": {"name": "Kalenberg", "place": "kalenberg", "from": 0, "to": 0, "far": 3552.0, "say": "Door het dorp, onder de ophaalbrug door en langs de petgaten terug."},
	"eigen": Baan.mine()}
## On the wall of courses: a few words and the colour.
const RACE_CARDS := {"dag": ["Elke dag een andere baan", Color(0.62, 0.40, 0.12)], "rond": ["Het hele rondje om het dorp", Color(0.12, 0.42, 0.40)], "dorp": ["Onder alle bruggen door", Color(0.16, 0.28, 0.58)], "wijde": ["Volgas, met golven", Color(0.10, 0.44, 0.60)],
	"riet": ["Recht is hier niets", Color(0.38, 0.44, 0.18)], "giet": ["Gracht, meer en rietland", Color(0.28, 0.42, 0.20)], "gracht": ["Sorry zeggen mag", Color(0.62, 0.26, 0.20)], "meer": ["Langs de verdronken kerk", Color(0.26, 0.44, 0.62)],
	"sluis": ["Tussen de vrachtschepen", Color(0.50, 0.30, 0.14)], "petgat": ["Onder de ophaalbrug door", Color(0.42, 0.36, 0.14)], "eigen": ["Zet er zelf een uit, en daag je vrienden uit", Color(0.46, 0.22, 0.42)]}
const Baan = preload("res://scripts/baan.gd")
const PACE := [0.1, 0.70, 0.85]      # part of the top speed, for one, two and three stars
const TRACK := "belt_schutsloot_v4_"
const RUN_TIME := 90.0
const Beurt = preload("res://scripts/beurt.gd")
## Friends on one phone, each in turn.
var turns := Beurt.new()
var again = preload("res://scripts/herhaal.gd").new()
var film = preload("res://scripts/film.gd").new()
var players := 1
## Which of the games you play on one phone: see Beurt.PLANS.
var plan := "drie"
## Behind the boat without a clock: as long as you like, for nothing but the fun of it.
var loose := false
var sloot := false
const COMBO_TIME := 2.5
const Tijd = preload("res://scripts/tijd.gd")
var lost := Tijd.new()
const Uitdaging = preload("res://scripts/uitdaging.gd")
## The race somebody sent you, while you are sailing it. _mine: your own boat and course, for afterwards.
var foe := {}
var _mine := []
const RING := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float age = 1.0;
uniform float power = 1.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float edge = mix(0.25, 0.92, sqrt(age));
	float wob = 0.05 * sin(atan(q.y, q.x) * 9.0 + power * 7.0);
	ALBEDO = vec3(0.95, 0.98, 0.98);
	ALPHA = clamp((1.0 - smoothstep(0.0, 0.16 * (1.1 - age), abs(r - edge - wob * edge))) * (1.0 - age) * 0.8, 0.0, 1.0);
}
"
const HELP := {
	"boat": "Duim halverwege: flauwe bocht\nDuim onderin: scherpe bocht\nBeide duimen tegelijk: springen\nEen veeg na een schans is een draai, schuin mag ook\nKomt de druppel in het groen, dan land je goed\nNog een veeg: dubbel, of een combo met de andere kant op\nTik in de lucht: flesje weggooien\nTweede duim erbij houden: remmen, blijf vasthouden om stil te liggen\nVaar strak en vloeiend: dat geeft flow en snelheid",
	"board": "Duim halverwege: rustig naar buiten\nDuim onderin: hard snijden\nBeide duimen op de golf of schans: hoger springen\nEen veeg in de lucht is een draai, schuin mag ook\nKomt de druppel in het groen, dan land je goed\nNog een veeg: dubbel, of een combo met de andere kant op\nLand netjes: dan trekt je maat harder",
}
const Line = preload("res://scripts/line.gd")

## The player: a boat.gd or a rider.gd, which look the same from here.
var boat = null
var mode := "boat"
var kind := "boat"
var plank := "plank"
## Behind the boat: over the open lake at home, or through a village.
var tow_where := "belt"
const TOWS := [["belt", "Open water"], ["kalenberg", "Door Kalenberg"], ["giethoorn", "Door Giethoorn"]]
var tow_node: Node3D
const Strijd = preload("res://scripts/strijd.gd")
var strijd := Strijd.new()
const Cup = preload("res://scripts/cup.gd")
const Sloot = preload("res://scripts/sloot.gd")
var cup := Cup.new()
var cup_card := "sloten"
var lamp := preload("res://scripts/vaarlicht.gd").new()
var rope: MeshInstance3D
var crew: Node3D
var tow_crew: Node3D
var life: Node3D
var radio: Node
var pursuit: Node3D
const Scene = preload("res://scripts/scene.gd")
var scene: Node3D
const Lesson = preload("res://scripts/lesson.gd")
var lesson: Node
var duty: Node3D
var story: Node3D
var prizes: Node3D
## What is being played: vrij, race, run, jacht or story.
var game := "vrij"
var paint := 0
## Time of day for sailing around freely.
var mood := "winter" if World.december() else "dag"
## Per level of the chase: longest time and stars.
var jacht_times := {}
var jacht_medals := {}
## Quickest escape per level, and how often each boat shook them off.
var jacht_free := {}
var jacht_skill := {}
## Every boat has its own way of getting rid of the police; it gets better the more you do it.
const TRICK_OF := {"boat": "Een drift gooit ze van slag", "punter": "Laag en stil: sneller uit beeld", "console": "Je golf na een sprong spoelt ze weg", "moeras": "Riet en gras verbergen je"}
## On the way back to good water, see _lift_out().
var astray := {}
var lift := 0.0
## 0 whole, 1 sinking.
var damage := 0.0
var _wet := Vector2.ZERO
var _dry := 0.0
var _still := 0.0
var _spot_was := Vector2.ZERO
var _cut := {}
var _cut_rest := 0.0
var beam: MeshInstance3D
## Options: loudness of everything, of the radio, how strongly the thumbs steer, how much the camera moves.
var options := {"geluid": 1.0, "muziek": 0.7, "sturen": 1.0, "schudden": 1.0, "beeld": 0.0, "kijk": 0.0, "limonade": 0.0}
var cheer := 0.0
## Colourless versions of the painted textures, made once.
var _greys := {}
var menu_turn := 0.6
var menu_open := false
var world: Node3D
var hud: CanvasLayer
var boat_node: Node3D
var body: Node3D
var spray: CPUParticles3D
var splash: CPUParticles3D
var fluff: CPUParticles3D
var trail: Array[Vector4] = []
var cam: Camera3D
var arrow: Node3D
var _arrow_paint: Array[StandardMaterial3D] = []
var _sure := 0.0       # how long you have been going the right way
var pin := {}
## A column of light on the place where you have to go.
const BEAM := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() { float up = 1.0 - clamp(UV.y * 2.0, 0.0, 1.0); ALBEDO = vec3(1.0, 0.62, 0.16); ALPHA = 0.55 * pow(1.0 - clamp(up, 0.0, 1.0), 1.4) * (0.35 + 0.65 * abs(NORMAL.z)) * smoothstep(16.0, 48.0, -VERTEX.z); }
"
var ring: MeshInstance3D
var sound: Node
var ghost: Node3D
## How hard the picture shakes, 0 to 1. Fades by itself.
var shake := 0.0
var all_boats := false
## What you bolted on in the shed: boat -> {slot: part}.
var parts := {}


## Which of the first four boats this one is most like.
func like() -> String:
	return Craft.LIKE.get(kind, kind)


## A searchlight on the bow and lights round the roof are only worth it in the dark.
var _lamps: Array = []
func _lights(m: Node3D) -> void:
	_lamps = []
	var on: Dictionary = Craft.clean(kind, parts.get(kind, {}))
	if on.get("boeg", "") == "lamp":
		var l := SpotLight3D.new()
		l.name = "avondlicht"
		l.spot_range = 42.0
		l.spot_angle = 24.0
		l.light_energy = 7.0
		l.light_color = Color(1.0, 0.93, 0.78)
		m.add_child(l)
		_lamps.append(l)
		l.position = Craft.BOATS[kind].mounts.boeg[0] + Vector3(0, 0.36, -0.3)
		l.rotation.x = -0.10
	if on.get("dak", "") == "lichtjes":
		var o := OmniLight3D.new()
		o.name = "avondlicht2"
		o.omni_range = 5.0
		o.light_energy = 1.6
		o.light_color = Color(1.0, 0.80, 0.52)
		m.add_child(o)
		_lamps.append(o)
		o.position = Craft.BOATS[kind].mounts.dak[0] + Vector3(0, 1.7, 0)


var roll := 0.0
## The boat sinks into the water after a landing and comes back up, like on a spring.
var dip := 0.0
var dip_speed := 0.0
var split := NAN
var away := false
var controls := Controls.new()
var bow: Array[CPUParticles3D] = []
## Beat of the hull on the chop, and how hard the boat is pulling away.
var beat := 0.0
var pull_away := 0.0
## For the camera: a push at the start of a boost or a near miss, how low the roof above is, and how close the bank.
var punch := 0.0
var roof := 0.0
var _flat := 0.0
var graze := 0.0
var workshop := Workshop.new()
## A short tap in the air: which thumb, where, when.
var _tap: Array = []
var toss := Toss.new()
var vissen := preload("res://scripts/vissen.gd").new()
## Your own raft, that grows with the story.
var vlot := preload("res://scripts/vlot.gd").new()
var order := preload("res://scripts/bestelling.gd").new()
var chicks := preload("res://scripts/kuikens.gd").new()
var jury := preload("res://scripts/jury.gd").new()
## The shed is part of a job: what happens when you walk out of it.
var _from_shed := Callable()
const Doll = preload("res://scripts/doll.gd")
const Wash = preload("res://scripts/wash.gd")
const Course = preload("res://scripts/course.gd")
## How you look at the boat: the usual, from far, from above, from the helm.
const VIEWS := ["Gewoon", "Van ver", "Van boven", "Aan het roer"]
var course := Course.new()
const Crate = preload("res://scripts/crate.gd")
const Landing = preload("res://scripts/landing.gd")
var doll := Doll.new()
## The last fall was a bump on the head; and how far the camera stays with him.
var _bump := false
var _tip := Vector2.ZERO
var _behind := 0.0
var _helm_view := false
## How far the camera stands back for a friend on the rope, 0 to 1.
var towing := 0.0
var under := 0.0
var _moo := 0.0
var _eye := 3.0            # how high the camera hung in the last picture
var crate := Crate.new()
## The dog on the bow.
var hond = preload("res://scripts/hond.gd").new()
var gans = preload("res://scripts/gans.gd").new()
var sky = preload("res://scripts/lucht.gd").new()
var landing := Landing.new()
var _drops: Array = []         # splashes for whoever skims over the water
var _tumble := Vector3.ZERO    # what is left of a turn that went wrong
var _tumble_t := 9.0
var _yaw_was := 0.0
## How fast you want to go, with the button at the bottom: 2 flat out, 1 quiet, 0 walking pace. See _throttle().
var gear := 2
const GEARS := [["Stapvoets", "Zo stappen je vrienden zo in"], ["Rustig aan", ""], ["Vol gas", ""]]
var _town := false
var _town_t := 0.0
var _noted := 0.0
## Where everything was one tick ago: [thing, its place, its heading].
var _then: Array = []
var crowd := 0.0
var _boosting := false
var last_speed := 0.0
var started := false

var score := 0
var pending := 0
var combo := 0
var combo_left := 0.0
var racing := false
var countdown := 0.0
var next_gate := 0
var track := "rond"      # the race that is laid out now
## Where you sail around freely.
var waters := "belt"
## Where free sailing starts. Static: it outlives the trip to another place.
static var begin_at := "belt"
var lap := "rond"        # the race chosen in the menu
var race_time := 0.0
var best := 0.0
var route_at := 0
var way_at := 0          # the same on the race of today
## Sharpness of the 3D picture; goes down by itself on a phone that cannot keep up.
var sharp := 1.0
var _slow := 0.0
## The camera of the photo page: turn, high, far; or empty.
var shot := {}
var resting := false
var _pace := 0.02
var _was := 0.0
var _vain := 0
var _enough := false
## Which of STEPS.
var step_ := 0
var _beeld := 0.0


func _ready() -> void:
	sound = Sound.new()
	add_child(sound)
	radio = Radio.new()
	add_child(radio)
	ghost = Ghost.new()
	add_child(ghost)
	world = World.new()
	add_child(world)
	world.build()
	life = Life.new()
	life.main = self
	add_child(life)
	add_child(lamp)
	add_child(strijd)
	strijd.setup(self)
	add_child(cup)
	cup.setup(self)
	lamp.setup(self)
	life.setup(world)
	_build_boat()
	cam = Camera3D.new()
	cam.far = 900.0
	add_child(cam)
	duty = Duty.new()
	add_child(duty)
	duty.setup(self)
	duty.over.connect(_off_duty)
	duty.arrested.connect(func(_n):
		if game == "story": story.note("arrest"))
	pursuit = Pursuit.new()
	add_child(pursuit)
	pursuit.setup(self, world)
	world.storm.struck.connect(func(_at): pursuit.struck())
	world.thunder.connect(func():
		var r: Array = world.storm.rumble()
		sound.one("donder", r[0], r[1]))
	pursuit.over.connect(_caught)
	pursuit.raised.connect(func(n):
		hud.say("%d sterren" % n if n > 1 else "Eén ster", ["", "", "Ze zien je te lang: boot erbij", "Waterscooters en blokkades", "Daar is de helikopter", "Alles wat ze hebben"][n])
		sound.one("beep", 1.3))
	pursuit.shaken.connect(_shook)
	pursuit.silly.connect(func(at, what): life.shout.call_out(what, Vector3(at.x, 3.6, at.y)))
	world.bridges.opening.connect(func(rung):
		if not started: return
		sound.one("klok", 1.9, 0.7)
		hud.say("De brug gaat open!", "Achter je gaat hij weer dicht" if pursuit.on else "\"Doorvaren maar!\"" if rung else "Speciaal voor jou"))
	world.bridges.through.connect(func():
		if started: _on_event("Door de open brug!", 150))
	world.bridges.down.connect(func(): if started: sound.one("thud", 0.6, 0.6))
	prizes = Prizes.new()
	add_child(prizes)
	prizes.setup()
	prizes.found.connect(func(n):
		hud.say({"eend": "Badeendje!", "klomp": "Klomp!", "post": "Flessenpost!", "hoepel": "Reddingsboei!", "kaplaars": "Kaplaars!"}[Prizes.thing()], "%d van de %d, +%d" % [n, Prizes.DUCKS.size(), Prizes.DUCK_POINTS])
		if Map.home(): sound.one("quack", 1.5)
		else: sound.one("thud", 1.9, 0.7)
		sound.one("bank", 1.3, 0.6)
		radio.earn(Prizes.DUCK_POINTS)
		if n == Prizes.DUCKS.size(): _bow_duck())
	prizes.won.connect(func(title, text, points):
		# Not in the middle of a job: you read it afterwards.
		if game == "story" and started:
			held.append("%s +%d" % [title, points])
			return
		hud.say(title, "%s   +%d" % [text, points])
		hud._message = 2.3
		sound.one("finish", 1.35, 0.6)
		radio.earn(points))
	prizes.went.connect(func(i): if game == "vrij" and started and not day.on: hud.chores.tell(i))
	pursuit.sprayed.connect(func():
		hud.say("Nieuwe kleur!", "Ze zoeken nu een andere boot. Twee sterren minder")
		sound.one("whoosh", 0.7)
		sound.one("bank", 1.2, 0.7)
		prizes.add("spuit")
		_spray_paint())
	hud = Hud.new()
	add_child(hud)
	hud.build()
	life.shout.panels = [hud.chores, hud.mini_button]
	life.shout.words = [hud.labels.message, hud.labels.sub]
	story = Story.new()
	add_child(story)
	story.setup(self)
	story.finished.connect(_job_done)
	scene = Scene.new()
	add_child(scene)
	scene.setup(self)
	lesson = Lesson.new()
	add_child(lesson)
	lesson.setup(self)
	lesson.learnt.connect(func(_id): _keep("story", "lessen", lesson.known))
	hud.menus.lesson.connect(func(which):
		if _sail_to("belt", "_study", [which]): return
		_study(which))
	hud.chores.prizes = prizes
	goals.went.connect(func(i): hud.chores.tell(i))
	goals.done.connect(func(text, all):
		prizes.add("doel")
		hud.praise.praise("Alle doelen!" if all else "Doel gehaald!", text, Hud.Look.TEAL, 60)
		sound.one("bank", 1.25, 0.8)
		if goals.open().is_empty(): hud.chores.hide_now()
		else: hud.chores.show_all(5.0))
	hud.paused.connect(func(_on): _pause())
	hud.use.connect(_use)
	hud.map.connect(_map)
	hud.look.connect(func():
		_option("kijk", float((int(options.kijk) + 1) % VIEWS.size()))
		sound.one("click")
		hud.say(VIEWS[int(options.kijk)]))
	hud.sound.connect(func(): _set_sound(not sound.on, true))
	hud.radio.connect(_next_station)
	var m: Control = hud.menus
	m.clicked.connect(func(): sound.one("click"))
	m.mumble.connect(sound.mumble)
	m.go.connect(func(p):
		# Somebody new goes straight into the story, not to a list full of locks.
		if p == "verhaal" and hud.menus.page == "home" and story.done.is_empty(): play_job(story.next_job())
		else: _page(p))
	m.film_again.connect(play_film)
	m.choose.connect(_choose)
	m.choose_board.connect(_choose_board)
	add_child(toss)
	toss.setup()
	_new_year()
	add_child(vissen)
	vissen.setup()
	add_child(vlot)
	vlot.setup(self)
	add_child(order)
	order.setup(self)
	add_child(chicks)
	chicks.setup(self)
	add_child(jury)
	jury.setup(self)
	boat_name = boat_name
	vissen.said.connect(func(text, sub): hud.say(text, sub))
	vissen.sounded.connect(func(what):
		var tune: Array = {"uit": ["whoosh", 1.5, 0.4], "plons": ["plop", 1.5, 0.5], "beet": ["splash", 1.7, 0.6], "op": ["whoosh", 0.8, 0.6]}[what]
		sound.one(tune[0], tune[1], tune[2]))
	vissen.caught.connect(_fish)
	ready_.setup(self)
	for p in pals:
		p.setup(self)
		add_child(p)
	add_child(slalom)
	add_child(glij)
	add_child(gardens)
	add_child(banaan)
	banaan.setup(self)
	add_child(nat)
	nat.setup(self)
	add_child(verstop)
	verstop.setup(self)
	add_child(wedstrijd)
	wedstrijd.setup(self)
	add_child(kalender)
	kalender.setup(self)
	add_child(sjouw)
	sjouw.setup(self)
	gardens.hit.connect(_in_the_garden)
	world.people.leapt.connect(func(): if started and not menu_open: _on_event("Rakelings langs een wandelaar", 75))
	world.ijs.broke.connect(func(first):
		sound.one("krak", randf_range(0.85, 1.2), 0.8 if first else 0.45)
		if not first: return
		shake = maxf(shake, 0.18)
		boat.speed *= 0.94
		story.note("ijs")
		if menu_open or not started: return
		prizes.add("ijs")
		_on_event("IJsbreker!", 80))
	world.baan.entered.connect(func():
		if menu_open or not started: return
		sound.one("krak", 1.4, 0.5)
		_on_event("Op glad ijs!", 100))
	world.baan.turned.connect(func():
		if menu_open or not started: return
		prizes.add("kunstrijder")
		story.note("pirouette")
		_on_event("Pirouette!", 300))
	world.baan.dodged.connect(func(at):
		if menu_open or not started: return
		sound.one("whoosh", randf_range(0.9, 1.2), 0.7)
		life.shout.call_out(world.baan.TALK.pick_random(), at))
	slalom.setup()
	add_child(double)
	double.setup(world, slalom.gaps)
	glij.setup(slalom.slides)
	shower.main = self
	double.called.connect(func(first):
		sound.one("whoosh", 0.6, 0.6)
		cheer = 1.0
		hud.say("Dubbele golf!", "Spring als je bovenop bent" if first else "Bovenop springen"))
	slalom.passed.connect(func(row): sound.one("point", 0.9 + 0.15 * row, 0.8))
	slalom.hit.connect(func(): sound.one("thud", 1.8, 0.4))
	slalom.missed.connect(func(): sound.one("beep", 0.6, 0.3))
	slalom.round_.connect(func():
		prizes.add("slalom")
		_on_event("Slalom!", 300 + 100 * mini(slalom.sets, 5)))
	add_child(fire)
	day.setup(self)
	add_child(day)
	bom.setup(self)
	add_child(baan)
	baan.setup(self)
	add_child(bom)
	keil.setup(self)
	add_child(keil)
	add_child(slinger)
	slinger.setup(self)
	add_child(fierljep)
	fierljep.setup(self)
	add_child(mand)
	mand.setup(self)
	add_child(helling)
	helling.setup(self)
	band.setup(self)
	add_child(band)
	knal.setup(self)
	add_child(knal)
	add_child(bak)
	bak.setup(self)
	add_child(koor)
	koor.setup(self)
	add_child(steek)
	steek.setup(self)
	add_child(doll)
	doll.stop()
	doll.wet.connect(func(at, hard):
		_drip(at, hard)
		sound.one("splash", 1.35 - 0.3 * hard, 0.25 + 0.55 * hard))
	crate.bang.connect(func(hard):
		if started and countdown <= 0.0: sound.one("krat", randf_range(0.92, 1.12), 0.15 + 0.5 * hard))
	landing.main = self
	hud.play_ui.add_child(landing)
	hud.gas.connect(func():
		gear = posmod(gear - 1, 3)
		sound.one("click")
		hud.say("Stevig doortrekken" if gear == 2 and hud.oars else GEARS[gear][0], GEARS[gear][1]))
	toss.done.connect(func(what, points):
		prizes.add("fles")
		_on_event(what, points))
	toss.splash.connect(func(at):
		hond.fetch(at)
		life.shout.call_out(["Plons!", "Statiegeld!", "Zonde!"].pick_random(), at + Vector3(0, 1.2, 0))
		sound.one("plop", 1.5, 0.7))
	toss.hit.connect(func(u):
		u.dazed = maxf(u.dazed, 1.8)
		life.shout.call_out(["Au! Mijn pet!", "Dat is statiegeld!", "Wie gooit daar?"].pick_random(), Vector3(u.pos.x, 2.6, u.pos.y))
		sound.one("thud", 1.6)
		_on_event("Raak gegooid", Toss.HIT))
	hond.main = self
	add_child(hond)
	hond.setup()
	gans.main = self
	add_child(gans)
	gans.setup()
	sky.main = self
	add_child(sky)
	sky.setup()
	add_child(workshop)
	workshop.setup(world.leaf())
	m.choose_level.connect(func(k):
		if m.page == "cup" or k == "cup":
			if k != "cup": cup_card = k
			elif Cup.run(): cup_card = Cup.run().cup
			_page("cup")
			return
		if m.page in ["race", "races"]:
			lap = k
			TRACKS.eigen = Baan.mine()
			_keep("last", "lap", k)
			_page("race")
			return
		if m.page == "plank":
			loose = k in ["0", "s"]
			sloot = k == "s"
			if sloot:
				tow_where = "belt"
				if plank == "surf": plank = "plank"
				mode = ""      # the page sets you on the board
			players = maxi(int(k), 1)
			_page("plank")
			return
		if m.page in ["vrij", "water"]:
			outing = k
			_page("vrij")
			return
		pursuit.level = k
		_page("jacht"))
	m.choose_mood.connect(func(k):
		if m.page == "race":
			if k == "nieuw": return
			Baan.pick(k)
			TRACKS.eigen = Baan.mine()
			_set_track("eigen")
			_page("race")
			return
		if outing == "gitaar":
			band.song = band.SONGS.find_custom(func(q): return q.key == k)
			_page("vrij")
			return
		if outing == "dag":
			day.asked = k
			_page("vrij")
			return
		if outing in ["banaan", "nat", "kamp"]:
			players = int(k)
			_page("vrij")
			return
		mood = k
		_page("vrij"))
	m.choose_tab.connect(_choose_tab)
	m.choose_slot.connect(_choose_slot)
	m.choose_item.connect(_choose_item)
	m.choose_colour.connect(_choose_colour)
	m.turn_stand.connect(func(dx): workshop.push(dx))
	m.begin.connect(_begin)
	m.news_go.connect(_news)
	m.choose_place.connect(func(k):
		if hud.menus.page == "plank":
			tow_where = k
			_keep("last", "tow", k)
			_page("plank")
			return
		if hud.menus.page == "race":
			waters = k
			_page("race")
			return
		if outing == "kamp":
			plan = k
			_page("vrij")
			return
		begin_at = k
		_page("vrij"))
	m.trick_with.connect(_trick_with)
	show.left_water.connect(func(): sound.one("whoosh", 1.3, 0.5))
	show.back_on_water.connect(func():
		dip_speed -= 2.6
		_blow_water(0.6)
		sound.one("splash", 1.1, 0.5))
	m.play_job.connect(play_job)
	m.setting.connect(_option)
	m.station.connect(func(i):
		radio.tune(i)
		_page("radio"))
	controls.jump.connect(_jump)
	controls.swipe.connect(func(which): _trick(which))
	radio.unlocked.connect(func(st):
		if game == "story" and started:
			held.append("Nieuwe zender: %s" % st.station)
			return
		hud.say("Radio vrijgespeeld!", st.station)
		sound.one("finish", 1.2, 0.7))
	_shown.call_deferred()
	Dress.set_all({})
	var cfg := Book.open()
	if Book.used():
		mode = cfg.get_value("last", "mode", mode)
		kind = cfg.get_value("last", "kind", kind)
		plank = cfg.get_value("last", "board", plank)
		tow_where = cfg.get_value("last", "tow", tow_where)
		lap = cfg.get_value("last", "lap", lap)
		if not TRACKS.has(lap): lap = "rond"
		parts = cfg.get_value("last", "parts", {})
		Dress.set_all(cfg.get_value("last", "ik", {}))
		paint = clampi(cfg.get_value("last", "paint", 0), 0, PAINTS.size() - 1)
		boat_name = cfg.get_value("last", "naam", boat_name)
		Namen.start()
		# Before there were levels there was one record, in the village.
		jacht_times = cfg.get_value("jacht", "times", {"dorp": cfg.get_value("jacht", "time", 0.0)})
		jacht_free = cfg.get_value("jacht", "free", {})
		jacht_skill = cfg.get_value("jacht", "skill", {})
		jacht_medals = cfg.get_value("jacht", "medals", {"dorp": cfg.get_value("jacht", "stars", 0)})
		story.done = cfg.get_value("story", "done", {})
		story.tries = cfg.get_value("story", "tries", {})
		lesson.known = cfg.get_value("story", "lessen", {})
		# Whoever played before the boats had to be earned keeps them all. The rowing boat was quicker then: its records grow along.
		all_boats = cfg.get_value("last", "all_boats", not cfg.has_section_key("last", "round12"))
		if not cfg.has_section_key("last", "round12"):
			if cfg.has_section("race"):
				for k in cfg.get_section_keys("race"):
					if "_boat" in k: cfg.set_value("race", k, float(cfg.get_value("race", k)) * 1.1)
			cfg.set_value("last", "all_boats", all_boats)
			cfg.set_value("last", "round12", true)
			Book.keep()
		for k in options: options[k] = cfg.get_value("options", k, options[k])
		_set_sound(cfg.get_value("last", "sound", true), false)
	else:
		cfg.set_value("last", "nieuws", Nieuws.NO)
		cfg.set_value("last", "all_boats", false)
		cfg.set_value("last", "round12", true)
		Book.keep()
	if not Rider.BOARDS.has(plank):
		plank = "plank"
	if not Boat.TYPES.has(kind) or not HELP.has(mode):
		mode = "boat"
		kind = "boat"
	if not _owned(kind): kind = "boat"
	_apply_options()
	_set_player()
	get_viewport().size_changed.connect(_layout)
	_layout()
	for k in Map.luggage: set(k, Map.luggage[k])
	if Map.luggage.has("level"): pursuit.level = Map.luggage.level
	if Map.place != "belt" and mode == "board" and (Map.errand.is_empty() or Map.errand[0] != "play" or Map.place != tow_where):
		mode = "boat"
		_set_player()
	var with_friends: bool = Strijd.wanted and not Map.errand.is_empty()
	_main_menu()
	Strijd.wanted = with_friends
	var next: Array = Map.errand
	Map.errand = []
	if not next.is_empty(): callv(next[0], next[1])
	elif OS.has_feature("web") and Map.luggage.is_empty():
		# Came in through somebody's link? Once: reloading the page is not a new challenge.
		var tail := str(JavaScriptBridge.eval("(()=>{const h=location.hash;if(h.startsWith('#u='))history.replaceState(null,'',location.pathname+location.search);return h})()"))
		if tail.begins_with("#u="): _challenged(tail)


## Is this the place for it? If not we sail there first, and then do it after all: what, with which values.
func _sail_to(place: String, what: String, values: Array) -> bool:
	if Map.place == place: return false
	radio.save()
	prizes.save()
	Map.errand = [what, values]
	Map.luggage = {"mode": mode, "plank": plank, "mood": mood, "waters": waters, "tow_where": tow_where, "lap": lap, "kind": kind, "level": pursuit.level}
	started = false
	menu_open = true
	hud.menu_open(true)
	hud.menus.journey(Map.PLACES[place].name)
	var trip := Trip.new()
	add_child(trip)
	trip.moved.connect(hud.menus.travelled)
	trip.failed.connect(func():
		Map.errand = []
		trip.queue_free()
		hud.menus.result({"title": "Geen bereik", "rows": ["De kaart van %s kon niet worden opgehaald. Heb je internet?" % Map.PLACES[place].name], "buttons": [["Nog eens", true, _sail_to.bind(place, what, values)], ["Menu", false, _main_menu]]}))
	trip.go(place)
	return true


## Sailing on past the edge of the map: the same boat, the same speed, the next place.
func _cross(to: String) -> void:
	if not started or game != "vrij" or mode != "boat" or baan.on: return
	_bank()
	waters = to
	_sail_to(to, "_come_in", [Map.place, boat.speed, score])


func _come_in(from: String, speed: float, points: int) -> void:
	play(false)
	var a: Array = life.passage.arrival(from)
	if a.is_empty(): return
	boat.place(a[0], a[1], maxf(speed, 12.0))
	_wet = a[0]
	score = points
	route_at = Map.nearest_route(boat.pos)
	trail.clear()
	world.arrive(boat.pos)
	life.arrive()
	cam.position = Vector3(boat.pos.x - a[1].x * 8.0, 3.6, boat.pos.y - a[1].y * 8.0)
	hud.say(Map.PLACES[Map.place].name, {"belt": "Weer thuis. Truus heeft koffie", "beulaker": "Giethoorn ligt aan het eind van de vaargeul, naar het noorden", "kalenberg": "Volg de gracht naar links, dan kom je vanzelf in het dorp", "zwartsluis": "Rechtdoor naar de sluis. Heb je kleingeld?", "giethoorn": "Rechtdoor, het meer over, en dan zie je de bruggen"}[Map.place])


## The whole lap of the place where we are.
func _round() -> String:
	return {"belt": "rond", "giethoorn": "giet", "beulaker": "meer", "zwartsluis": "sluis", "kalenberg": "petgat"}[Map.place]


func _place_of(which: String) -> String:
	return TRACKS[which].get("place", "belt")


func _keep(section: String, key: String, value) -> void:
	var cfg := Book.open()
	cfg.set_value(section, key, value)
	Book.keep()


func _option(key: String, value: float) -> void:
	options[key] = value
	_apply_options()
	_keep("options", key, value)
	if key == "limonade":
		Namen.start()
		crate.fill()


func _apply_options() -> void:
	if world and options.beeld != _beeld:
		_beeld = options.beeld
		_enough = false
		_vain = 0
		_was = 0.0
		_quality([0, 0, 3][int(_beeld)])
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(options.geluid, 0.0001)))
	radio.volume = options.muziek
	controls.power = options.sturen


func _set_sound(is_on: bool, keep: bool) -> void:
	sound.switch(is_on)
	hud.set_sound(is_on)
	if keep:
		sound.one("click")
		_keep("last", "sound", is_on)


func _next_station() -> void:
	radio.next()
	sound.one("click")
	hud.show_radio(6.0)


## Builds the chosen player and puts the right models in place.
func _set_player() -> void:
	boat = Rider.new() if mode == "board" else Boat.new()
	if mode == "board": duty.aboard = false
	boat.type = Duty.CRAFT if duty.aboard else Boat.TYPES[kind] if mode == "board" else Craft.tuned(kind, Boat.TYPES[kind], parts.get(kind, {}))
	if mode == "board":
		boat.board = Rider.BOARDS[plank]
	else:
		boat.touched.connect(life.touched)
		boat.touched.connect(pursuit.rammed)
		boat.off_ramp.connect(_off_ramp)
		if kind == "boat" and not duty.aboard: boat.tune = Story.tune(story.job.part) if game == "story" and not story.job.is_empty() else Story.tune(story.part()) if game == "vrij" else 1.0
	boat.event.connect(_on_event)
	boat.crashed.connect(_on_crash)
	if mode == "board":
		boat.let_go.connect(_let_go)
		boat.lost_wave.connect(_lost_wave)
	boat.landed.connect(_on_landed)
	for holder in [body, tow_node]:
		for c in holder.get_children():
			if c.has_meta("model"):
				holder.remove_child(c)
				c.queue_free()
	crew = Crew.new()
	doll.stop()
	_tumble_t = 9.0
	crate.node = null
	tow_crew = null
	if mode == "board":
		_model(body, plank, 0.06 if plank != "band" else -0.02).add_child(crew)
		crew.ride(plank)
		tow_crew = Crew.new()
		var m := _model(tow_node, kind, 0.1)
		m.add_child(tow_crew)
		tow_crew.helm(kind, m)
	else:
		var m := _model(body, "politie" if duty.aboard else kind, 0.1)
		if not duty.aboard: crate.take(m, kind)
		m.add_child(crew)
		if duty.aboard: duty.dress(m, crew)
		else:
			Craft.build(m, kind, parts.get(kind, {}))
			_lights(m)
			crew.helm(kind, m, "jij", {}, Dress.parts(false)[2])
			if boat.type.has("sail"): zeil.rig(m)
			_bow_duck()
	tow_node.visible = mode == "board"
	rope.visible = mode == "board"
	hud.s_line = "LEKKER BEZIG" if mode == "board" else "LEKKERE LIJN"
	var small := mode == "board"
	spray.position = Vector3(0, 0.05, 0.5) if small else Vector3(0, 0.1, boat.type.tow.z)
	spray.emission_box_extents = Vector3(0.15, 0.03, 0.4) if small else Vector3(0.5, 0.05, 0.2)
	_load_best()


func _model(holder: Node3D, file: String, height: float) -> Node3D:
	var m: Node3D = load("res://models/%s.glb" % file).instantiate()
	m.position.y = height
	m.set_meta("model", true)
	holder.add_child(m)
	if Craft.BOATS.has(file) and paint > 0: Craft.paint(m, file, PAINTS[paint].show)
	if Craft.BOATS.has(file):
		Craft.slim(m, file)
		var coat = Craft.BOATS[file].coat
		Naam.put(m, file, boat_name, PAINTS[paint].show if paint > 0 else coat if coat is Color else Color.BLACK)
	return m


## The paint shop: any other colour, until the next time you choose a boat.
func _spray_paint() -> void:
	var c: Color = [Color(0.86, 0.32, 0.55), Color(0.20, 0.62, 0.28), Color(0.95, 0.52, 0.08), Color(0.45, 0.26, 0.68), Color(0.12, 0.52, 0.80), Color(0.90, 0.82, 0.20)].pick_random()
	for m in body.get_children():
		if m.has_meta("model"):
			Craft.paint(m, kind, c)
			Naam.put(m, kind, boat_name, c)


## Who has found all the ducks gets one on the bow.
func _bow_duck() -> void:
	if mode != "boat" or prizes.here.size() < prizes.spots.size(): return
	var m := _model(body, Prizes.thing(), Craft.BOATS[kind].duck.y)
	m.position.z = Craft.BOATS[kind].duck.z
	m.scale = Vector3.ONE * 0.52


## How many gates there are after the start.
func _legs() -> int:
	return posmod(TRACKS[track].to - TRACKS[track].from - 1, Map.marks().size()) + 1


func _set_track(to: String) -> void:
	track = to
	Map.course = []
	Map.way = PackedVector2Array()
	if to == "dag":
		_today()
		if _place_of(to) == Map.place: Daily.lay(TRACKS.dag)
	if to == "eigen" and _place_of(to) == Map.place: Baan.lay(TRACKS.eigen)
	if _place_of(to) == Map.place: world.track(TRACKS[to].from, TRACKS[to].to)
	_load_best()


## Another day, another course: the records of yesterday are gone.
func _today() -> void:
	if foe and foe.get("track") == "dag":
		if TRACKS.dag.day != foe.day: TRACKS.dag = Daily.card(foe.day)
		return
	var day := Prizes.today()
	if TRACKS.dag.day != day: TRACKS.dag = Daily.card(day)
	var cfg := Book.open()
	if cfg.get_value("daily", "day", 0) == day: return
	for k in Boat.TYPES:
		var key: String = TRACK + "boat_" + k + "_dag"
		if cfg.has_section_key("race", key): cfg.erase_section_key("race", key)
		if FileAccess.file_exists(ghost.path(key)): DirAccess.remove_absolute(ghost.path(key))
	cfg.set_value("daily", "day", day)
	Book.keep()


## Days in a row that you finished the race of the day.
func _streak() -> int:
	var cfg := Book.open()
	return cfg.get_value("daily", "row", 0) if cfg.get_value("daily", "last", 0) >= Prizes.today() - 1 else 0


func _load_best() -> void:
	var cfg := Book.open()
	best = cfg.get_value("race", _key(), 0.0)


## Time you need for so many stars: what this boat could do at an average speed.
func _race_goal(stars: int, which := track, with := kind) -> float:
	return TRACKS[which].get("far", 1000.0) / (PACE[stars - 1] * TRACKS[which].get("ease", 1.0) * (Boat.TYPES[with].cruise + Boat.TYPES[with].flow))


## The best you did on a course, with any boat: [seconds, boat, stars]. The fastest boat counts, the stars are the most you had.
func _top_time(which: String) -> Array:
	var out := [0.0, "boat", 0]
	var cfg := Book.open()
	for k in Boat.TYPES:
		var t: float = cfg.get_value("race", TRACK + "boat_" + k + ("" if which == "rond" else "_" + which + (TRACKS.eigen.get("id", "") if which == "eigen" else "")), 0.0)
		if t <= 0.0: continue
		if out[0] <= 0.0 or t < out[0]:
			out[0] = t
			out[1] = k
		out[2] = maxi(out[2], 3 if t < _race_goal(3, which, k) else 2 if t < _race_goal(2, which, k) else 1)
	return out


func _race_stars(time: float) -> int:
	if time <= 0.0: return 0
	return 3 if time < _race_goal(3) else 2 if time < _race_goal(2) else 1


func _key() -> String:
	return TRACK + ({"kalenberg": "dorp_", "giethoorn": "giet_"}.get(Map.place, "") if mode == "board" else "") + mode + "_" + kind + ("_" + track + (TRACKS.eigen.get("id", "") if track == "eigen" else "") if mode == "boat" and track != "rond" else "") + ("_" + plank if mode == "board" and plank != "plank" else "")


func _choose_board(new_board: String) -> void:
	plank = new_board
	_choose("board", kind)


## In the shed: which tab, which place on the boat or on you, and the boat you are looking at but do not have yet.
var tab := "boot"
var slot := "motor"
var body_slot := "haar"
var boat_name: String = Naam.NAMES[0]:
	set(v):
		boat_name = v
		if life and life.shout: life.shout.boat_name = v
var wish := ""


func _choose_tab(which: String) -> void:
	tab = which
	wish = ""
	_page("schuur")


func _choose_slot(which: String) -> void:
	if tab == "ik": body_slot = which
	else: slot = which
	_page("schuur")


## Swiped to something else.
func _choose_item(what: String) -> void:
	match tab:
		"boot":
			wish = "" if _owned(what) else what
			if wish == "":
				_choose("boat", what)
				return
		"bouw":
			if slot == "verf":
				_choose_paint(int(what))
				return
			if slot == "naam":
				boat_name = what
				_keep("last", "naam", what)
				_set_player()
				_page("schuur")
				return
			var on: Dictionary = parts.get(kind, {})
			on[slot] = what
			parts[kind] = on
			# Something you have not earned yet you can try on, but it is not kept.
			var mine: bool = _part_open(slot, what)
			if mine: _keep("last", "parts", parts)
			workshop.sprayed(Color(0.86, 0.82, 0.72))
			_set_player()
		"ik":
			Dress.me[body_slot] = [what, Dress.me[body_slot][1]]
			_keep("last", "ik", Dress.me)
			_set_player()
		"plank":
			plank = what
			_keep("last", "board", what)
	_page("schuur")


func _choose_colour(i: int) -> void:
	if tab == "ik":
		Dress.me[body_slot] = [Dress.me[body_slot][0], i]
		_keep("last", "ik", Dress.me)
		_set_player()
		_page("schuur")
	else: _choose_paint(i)


func _part_open(where: String, what: String) -> bool:
	return all_boats or story.total() >= Craft.PARTS[where][what].need


## Whatever you only tried on goes back on the shelf.
func _return_parts() -> void:
	wish = ""
	var back := false
	for k in parts:
		for q in parts[k].keys():
			if not Craft.PARTS.has(q) or not Craft.PARTS[q].has(parts[k][q]) or not _part_open(q, parts[k][q]):
				parts[k].erase(q)
				back = true
	if back: _set_player()


func _choose_paint(i: int) -> void:
	if PAINTS[i].need > story.total(): return
	workshop.sprayed(PAINTS[i].show if i > 0 else Color(0.13, 0.50, 0.46))
	paint = i
	_keep("last", "paint", i)
	_choose("boat", kind)


## The page of the shed as menus.gd wants it.
func _shed() -> Dictionary:
	var stars: int = story.total() if not all_boats else 999
	var on: Dictionary = parts.get(kind, {})
	var d := {"tab": tab, "place": Workshop.NAMES.get(workshop.place, ""), "coming": Workshop.coming(workshop.place, story.total())}
	match tab:
		"boot":
			var look_at: String = wish if wish != "" else kind
			var t: Dictionary = Boat.TYPES[look_at]
			var now: Dictionary = Craft.tuned(look_at, t, parts.get(look_at, {}))
			d.items = Boat.TYPES.keys().map(func(k): return [k, Boat.TYPES[k].name, 0 if _owned(k) else t_need(k)])
			d.on = look_at
			d.info = t.info
			var b := Craft.bars(t.bars, t, now)
			d.bars = [["Snelheid", b[0]], ["Sturen", b[1]], ["Drift", b[2]]]
			d.low = _low(now.high)
			if wish == "" and not _from_shed.is_valid(): d.go = "Varen"
			else: d.coming = _lack(look_at)
		"bouw":
			var free: Array = Craft.SLOTS.keys().filter(func(k): return k in ["verf", "naam"] or not Craft.fits(kind, k).is_empty())
			if not free.has(slot): slot = free[0]
			d.slots = free.map(func(k): return [k, Craft.SLOTS[k], {"motor": "motor", "boeg": "boeg", "achter": "achter", "dak": "dak", "binnen": "krat", "verf": "kwast", "naam": "naam"}[k]])
			d.slot = slot
			var t: Dictionary = Boat.TYPES[kind]
			var now: Dictionary = Craft.tuned(kind, t, on)
			if slot == "verf":
				d.items = range(PAINTS.size()).filter(func(i): return PAINTS[i].need <= stars).map(func(i): return [str(i), PAINTS[i].name, 0])
				d.on = str(paint)
				d.info = "Meer kleuren krijg je met sterren uit het verhaal."
				d.colours = PAINTS.map(func(p): return [p.show, p.need - stars])
				d.colour = paint
			elif slot == "naam":
				d.items = [["", "Geen naam", 0]] + (Naam.NAMES if boat_name in Naam.NAMES or boat_name == "" else [boat_name] + Naam.NAMES).filter(func(n): return not Namen.sweet or not n in ["Plan Bier", "Zatte Zwaan"]).map(func(n): return [n, n, 0])
				if OS.has_feature("web"): d.write = "Zelf verzinnen"
				d.on = boat_name
				d.info = "Achterop, links en rechts van de motor. Op elke boot die je vaart."
			else:
				var list: Dictionary = Craft.PARTS[slot]
				d.items = Craft.fits(kind, slot).map(func(k): return [k, list[k].name, list[k].need if list[k].need > stars else 0])
				d.on = on.get(slot, "") if Craft.fits(kind, slot).has(on.get(slot, "")) else ""
				d.info = list[d.on].say
				if list[d.on].need > stars: d.coming = "Passen mag. Meenemen bij %d sterren, nog %d." % [list[d.on].need, list[d.on].need - stars]
				var b := Craft.bars(t.bars, t, now)
				d.bars = [["Snelheid", b[0], t.bars[0]], ["Sturen", b[1], t.bars[1]], ["Drift", b[2], t.bars[2]]]
				d.low = _low(now.high)
			if _from_shed.is_valid(): d.go = "Klaar, varen"
		"ik":
			d.place = "De spiegel"
			d.coming = ""
			d.slots = Dress.SLOTS.keys().filter(func(k): return k != "hond" or hond.known()).map(func(k): return [k, Dress.SLOTS[k], k])
			d.slot = body_slot
			d.items = Dress.WHAT[body_slot].keys().map(func(k): return [k, Dress.WHAT[body_slot][k], 0])
			d.on = Dress.me[body_slot][0]
			d.info = {"hond": "Haalt je flesjes terug. De doek mag een andere kleur.", "haar": "Waait mee als je hard vaart.", "gezicht": "De kleur is die van je huid.", "hoed": "Blijft zitten. Meestal.", "vest": "Achter de boot heb je er altijd een aan.", "kleren": "Achter de boot gaat de tuinbroek uit."}[body_slot]
			if not (body_slot == "hoed" and d.on in ["bloot", "schipper"] or body_slot == "vest" and d.on == "geen" or body_slot == "haar" and d.on == "kaal"):
				d.colours = Dress.COLOURS[body_slot].map(func(c): return [c, 0])
				d.colour = Dress.me[body_slot][1]
		"plank":
			d.items = Rider.BOARDS.keys().map(func(k): return [k, Rider.BOARDS[k].name, 0])
			d.on = plank
			d.info = Rider.BOARDS[plank].info
			d.tricks = Rider.BOARDS[plank].tricks.values().map(func(t): return [t[0], "+%d" % t[2]])
	return d


## The page with all the tricks, shown by your own figure.
var show = Showoff.new()
## Made beforehand, so that nothing has to be made at full speed.
var ready_ := preload("res://scripts/klaar.gd").new()
## The friend on the rope next to yours.
## Who rides along on the second rope: one who shows you things, or one you play SLOOT with.
var pals := [preload("res://scripts/naast.gd").new(), Sloot.new()]
var beside = pals[0]
var slalom = preload("res://scripts/slalom.gd").new()
var _glij_told := false
var glij = preload("res://scripts/glij.gd").new()
var double = preload("res://scripts/dubbel.gd").new()
var gardens = preload("res://scripts/tuinen.gd").new()
var shower = preload("res://scripts/buitje.gd").new()
## Four friends on a banana behind your own boat: a game of its own.
const Banaan = preload("res://scripts/banaan.gd")
var banaan := Banaan.new()
const Nat = preload("res://scripts/nat.gd")
var nat := Nat.new()
var _oars_told := 0
## The rig of the sailing boat, and how often you have been told about the wind.
var zeil = preload("res://scripts/zeil.gd").new()
var _wind_told := 0
var _gusty := false
## Six pictures for the calendar of Truus, from her canoe.
var kalender = preload("res://scripts/kalender.gd").new()
## The sailing race on the lake, in a dinghy you may borrow.
var wedstrijd = preload("res://scripts/wedstrijd.gd").new()
var _lent := ""              # your own boat, while you are out in hers
## Hide and seek with the four of them.
var verstop = preload("res://scripts/verstop.gd").new()
const Verhuis = preload("res://scripts/verhuis.gd")
var sjouw := Verhuis.new()


## What hangs behind your own boat in a game of its own, if anything.
func _hanging() -> Node3D: return banaan if banaan.on else sjouw if sjouw.on else null
const Doelen = preload("res://scripts/doelen.gd")
var goals := Doelen.new()
var _on_rail := false
## Every ride behind the boat at another hour: "once more" is never quite the same picture.
const LIGHT := ["dag", "avond", "ochtend"]
var _rides := 0
## What the page after a run will say; something can still come in while your best jump is shown.
var _told: Array = []
## The fire at the end of a day out.
var fire = preload("res://scripts/vuur.gd").new()
## A whole day with your friends.
var day = preload("res://scripts/dag.gd").new()
## Which of the two kinds of free sailing.
var outing := "dag"
## Cannonballs off the raft.
var bom = preload("res://scripts/bommetje.gd").new()
var baan = Baan.new()
var keil = preload("res://scripts/keilen.gd").new()
## The rope in the tree.
var slinger = preload("res://scripts/slinger.gd").new()
var fierljep = preload("res://scripts/fierljep.gd").new()
var mand = preload("res://scripts/mand.gd").new()
var helling = preload("res://scripts/helling.gd").new()
var band = preload("res://scripts/gitaar.gd").new()
var knal = preload("res://scripts/knal.gd").new()
var bak = preload("res://scripts/bakken.gd").new()
var koor = preload("res://scripts/koor.gd").new()
var steek = preload("res://scripts/steken.gd").new()
var _before := []
func _tricks() -> void:
	if not show.on:
		_before = [mode, plank]
		show.room = self
		show.yard = world.yard
		show.start(plank if mode == "board" else "boat")
	_trick_with(show.what)


func _trick_with(which: String) -> void:
	show.with(which)
	mode = "boat" if which == "boat" else "board"
	if mode == "board": plank = which
	duty.aboard = false
	_set_player()
	to_start()
	hud.menus.tricks(show)


func _no_tricks() -> void:
	if not show.on: return
	show.clear()
	plank = _before[1]
	mode = ""          # the page that comes now sets up its own


## For the raft with the engine there is no number of stars: it comes at the end of the summer.
func _lack(which: String) -> String:
	var left: int = Story.Zomer.SUMMER - range(Story.Zomer.SUMMER).filter(func(k): return story.done.has(Story.FIRST + k)).size()
	if Boat.TYPES[which].has("summer"): return "Die krijg je als het vlot af is: nog %d opdracht%s." % [left, "" if left == 1 else "en"]
	return "Nog %d sterren uit het verhaal." % (t_need(which) - story.total())


func t_need(which: String) -> int:
	return Boat.TYPES[which].get("need", 0)


func _low(high: float) -> Array:
	if high <= 1.05: return ["Past onder bijna elk bruggetje", true]
	if high < Map.FIT_UNDER: return ["Past onder lage bruggen vanaf %s m" % str(snappedf(high, 0.1)).replace(".", ","), true]
	return ["Te hoog voor lage bruggetjes", false]


func _choose(new_mode: String, new_kind: String) -> void:
	mode = new_mode
	kind = new_kind
	_set_player()
	var cfg := Book.open()
	cfg.set_value("last", "mode", mode)
	cfg.set_value("last", "kind", kind)
	cfg.set_value("last", "board", plank)
	Book.keep()
	to_start()
	var page: String = hud.menus.page
	# Back to where you chose it, so the next one is a tap away.
	if game in ["banaan", "sjouw", "nat", "zoek", "kalender", "zeilen"]: page = "water"
	elif mode == "board": page = "plank"
	elif page not in ["race", "vrij", "jacht", "schuur"]: page = "home"
	_page(page)


## Where the parts go on the boat in the shed, on the screen.
func _rings() -> Dictionary:
	var out := {}
	if tab != "bouw" or not is_instance_valid(workshop.piece): return out
	var k: float = hud.menus.view.x / maxf(get_viewport().get_visible_rect().size.x, 1.0)
	for q in Craft.BOATS[kind].mounts:
		var at: Vector3 = Craft.BOATS[kind].mounts[q][0] + Vector3(0, {"dak": 1.5, "motor": 0.35, "binnen": 0.4}.get(q, 0.2), 0)
		var p: Vector3 = workshop.piece.global_transform * at
		if not cam.is_position_behind(p): out[q] = [cam.unproject_position(p) * k, parts.get(kind, {}).get(q, "") != ""]
	return out


## Shows a page of the menu.
func _page(page: String) -> void:
	if _from_shed.is_valid() and page != "schuur":
		var f := _from_shed
		_from_shed = Callable()
		workshop.leave()
		_return_parts()
		f.call()
		return
	if page == "pauze":
		shot = {}
		_paused()
		return
	if page in ["plank", "trucs"] and _sail_to(tow_where if page == "plank" else "belt", "_page", [page]): return
	if page != "trucs": _no_tricks()
	var m = hud.menus
	menu_open = true
	started = false
	hud.menu_open(true)
	var want := "board" if page == "plank" else "boat"
	var cop: bool = page == "jacht" and Pursuit.LEVELS[pursuit.level].has("cop")
	if (mode == "" or page in ["race", "vrij", "jacht", "plank", "schuur", "home"]) and (mode != want or duty.aboard != cop):
		mode = want
		duty.aboard = cop
		_set_player()
		to_start()
	if page in ["race", "vrij", "jacht", "plank", "schuur", "home", "verhaal", "dorp", "vandaag"] and track != (lap if page == "race" else _round()):
		_set_track(lap if page == "race" else _round())
		to_start()
	var type: Dictionary = Boat.TYPES[kind]
	# The air boat has to be earned, and its propeller leaves no room for someone behind it.
	if page == "plank" and kind in ["moeras", "kanadees", "jol"]:
		kind = "boat"
		_set_player()
		to_start()
		type = Boat.TYPES[kind]
	var sorts: Array = Boat.TYPES.keys().filter(func(k): return page != "plank" or k not in ["moeras", "kanadees", "jol"])
	var boats: Array = sorts.map(func(k): return [k, Boat.TYPES[k].name, not _owned(k)])
	var mine: Array = Craft.bars(type.bars, type, Craft.tuned(kind, type, parts.get(kind, {})))
	var bars := [["Snelheid", mine[0]], ["Sturen", mine[1]], ["Drift", mine[2]]]
	world.mood(mood if page == "vrij" else Pursuit.LEVELS[pursuit.level].mood if page == "jacht" else "dag" if page in ["race", "schuur", "plank"] else _season())
	prizes.save()
	prizes.new_day()
	if page == "verder":
		go_on()
		return
	if page == "schuur":
		workshop.face(world._sun.basis.z)
		workshop.stern = tab == "bouw" and slot == "naam"
		var what: String = {"plank": plank, "ik": "ik"}.get(tab, wish if wish != "" else kind)
		workshop.show_up(what, what, story.total(), func(to, file):
			var piece := _model(to, file, 0.0)
			if Craft.BOATS.has(file): Craft.build(piece, file, parts.get(file, {}))
			return piece, tab == "bouw")
	else:
		workshop.leave()
		_return_parts()
	match page:
		"water": m.water(OUTINGS.map(func(q): return [q[0], q[1]] + OUTING_CARDS[q[0]]), outing)
		"jachten":
			m.wall("jachten", "Achtervolging", "jacht_", Pursuit.LEVELS.keys().map(func(k): return [k, Pursuit.LEVELS[k].name, Pursuit.CARDS[k][0] if _chase_open(k) else "Haal eerst twee sterren bij de vorige", Pursuit.CARDS[k][1], jacht_medals.get(k, 0), _chase_open(k)]))
		"races":
			_today()
			var cups := Strijd.cups()
			m.wall("races", "Tijdrace", "baan_", TRACKS.keys().map(func(k):
				var top := _top_time(k)
				return [k, TRACKS[k].name, RACE_CARDS[k][0] if top[0] <= 0.0 else "%s met de %s" % [Hud.clock(top[0]), Boat.TYPES[top[1]].name.to_lower()] + (", beker" if cups.has(k) else ""), RACE_CARDS[k][1], top[2], true]) + [["cup", "De cup", "Race %d van %d staat klaar" % [Cup.run().leg + 1, Cup.CUPS[Cup.run().cup].laps.size()] if Cup.run() else "Races, punten en een podium", Color(0.66, 0.38, 0.08), maxi(Cup.stars("sloten"), Cup.stars("wieden")), true]])
		"nieuw":
			Nieuws.seen()
			m.news(Nieuws.LIST)
		"home":
			var i: int = story.next_job()
			var all_: bool = story.done.has(i)
			m.home({"line": "Alles gehaald. Speel ze nog eens" if all_ else "Begin hier: een zomer met je vrienden" if story.done.is_empty() else "Weekend %d: %s" % [Story.JOBS[i].week + 1, Story.JOBS[i].name], "row": _streak(), "fresh": Nieuws.fresh(), "on": Verder.line(self), "job": i, "job_name": Story.JOBS[i].name, "part": Story.PARTS[Story.JOBS[i].part], "stars": story.total(), "rank": story.rank(), "chores": chores_now(), "chase": "%d van de %d sterren" % [_chase_stars(), Pursuit.LEVELS.size() * 3] if _chase_stars() > 0 else "Kun jij ze afschudden?"})
		"race":
			m.ready_page("race", {"title": "Tijdrace", "mode": "boat", "boats": boats, "kind": kind, "info": type.info, "bars": bars, "levels": TRACKS.keys().map(func(k): return [k, TRACKS[k].name]), "level": lap, "medals": _race_stars(best), "goal": TRACKS[lap].say + (((" Al %d dagen op rij." % _streak() if _streak() > 1 else "") if lap == "dag" else " Je snelste race vaart als geest met je mee.") + ("\nTwee sterren onder %s, drie onder %s." % [Hud.clock(_race_goal(2)), Hud.clock(_race_goal(3))])), "record": "Record " + _best_text() if best > 0.0 else "", "start": "Start", "begin": "race", "paste": _paste_dare}.merged({"second": ["Tegen vrienden", "strijd"]} if lap != "eigen" or TRACKS.eigen.has("pts") else {}).merged(_own(), true))
		"cup":
			var c: Dictionary = Cup.CUPS[cup_card]
			var going: bool = Cup.run().get("cup", "") == cup_card
			var state := "\nTot nu toe: " + ", ".join(Cup.table().slice(0, 5).map(func(n): return "%s %d" % ["jij" if n == "jij" else n, Cup.run().pts[n]])) + "." if going and Cup.run().leg > 0 else ""
			m.ready_page("cup", {"title": "De cup", "mode": "boat", "boats": boats, "kind": kind, "info": type.info, "bars": bars if state == "" else [], "levels": Cup.CUPS.keys().map(func(k): return [k, Cup.CUPS[k].name]), "level": cup_card, "medals": Cup.stars(cup_card),
				"goal": "%s %s Tien punten voor wie wint, dan zeven, vijf, drie en een.%s" % [c.say, c.sec, state], "record": "Je beste" if Cup.stars(cup_card) else "", "start": "Race %d van %d" % [Cup.run().leg + 1, c.laps.size()] if state != "" else "Start", "begin": "cup"}.merged({"second": ["Opnieuw", "cup0"]} if state != "" else {}))
		"vrij":
			waters = begin_at
			if not _mood_open(mood): mood = "dag"
			world.mood(mood)
			if outing == "kamp":
				world.mood("dag")
				m.ready_page("vrij", {"title": "De waterspelen", "levels": OUTINGS, "level": outing, "mode": "boat", "boats": [], "kind": kind, "info": "", "bars": [], "moods": range(1, 5).map(func(n): return [str(n), Beurt.WORDS[n]]), "mood": str(players), "places": Beurt.PLANS, "place": plan, "goal": ("Jij tegen Sproet, Lange, Krullie en Slof. " if players < 2 else "Op één telefoon, om de beurt. ") + Beurt.ABOUT[plan] + " Wie laatste wordt, haalt de patat.", "record": "", "start": "Beginnen", "begin": "kamp"})
				return
			if outing == "sjouw":
				world.mood("dag")
				var to := _move_to()
				var quick: float = Book.open().get_value("race", "sjouw_" + to, 0.0)
				m.ready_page("vrij", {"title": "De verhuizing", "levels": OUTINGS, "level": outing, "mode": "boat", "boats": boats, "kind": kind, "info": type.info, "bars": [], "places": Verhuis.TRIPS.keys().map(func(q): return [q, Verhuis.TRIPS[q].name]), "place": to, "goal": "%s verhuist, en hier gaat alles over het water. Een bank, een piano, opa's klok: niets staat vast. Rustig door de bocht dus, en wat overboord gaat hijs je weer op.\n\nDrie sterren: alles droog over, binnen %s." % [Verhuis.TRIPS[to].who, Hud.clock(Verhuis.TRIPS[to].par)], "record": "Record %d punten" % int(quick) if quick > 0.0 else "", "start": "Inladen", "begin": "sjouw"})
				return
			if outing == "banaan":
				world.mood("dag")
				var top: float = Book.open().get_value("race", "banaan", 0.0)
				m.ready_page("vrij", {"title": "De banaan", "levels": OUTINGS, "level": outing, "mode": "boat", "boats": boats, "kind": kind, "info": type.info, "bars": [], "moods": range(1, 5).map(func(n): return [str(n), Beurt.WORDS[n]]), "mood": str(players), "goal": "Ieder een minuut aan het roer, de rest zit op de banaan. Dan geef je de telefoon door. Wie de minste punten heeft, haalt de patat." if players > 1 else "Vier vrienden op een banaan achter je boot. Gooi ze eraf met scherpe bochten, het liefst allemaal tegelijk. Daarna gas los en ophalen.", "record": "" if players > 1 else "Record %d punten" % int(top) if top > 0.0 else "Drie sterren: %d punten" % Banaan.STARS[2], "medals": banaan.stars(int(top)), "start": "Vol gas!", "begin": "banaan"})
				return
			if outing == "nat":
				world.mood("dag")
				var most: float = Book.open().get_value("race", "nat", 0.0)
				m.ready_page("vrij", {"title": "Het watergevecht", "levels": OUTINGS, "level": outing, "mode": "boat", "boats": boats, "kind": kind, "info": type.info, "bars": [], "moods": range(1, 5).map(func(n): return [str(n), Beurt.WORDS[n]]), "mood": str(players), "goal": "Ieder een minuut aan het roer. Je vrienden gooien, jij stuurt. Dan geef je de telefoon door. Wie de minste punten heeft, haalt de handdoeken." if players > 1 else "Je vrienden gooien vanzelf naar wie dichtbij is. Jij stuurt, en ontwijkt de rode ringen op het water. Emmer leeg? Vaar even rustig, dan vullen ze bij.", "record": "" if players > 1 else "Record %d punten" % int(most) if most > 0.0 else "Drie sterren: %d punten" % Nat.STARS[2], "medals": 0 if players > 1 else nat.stars(int(most)), "start": "Natgooien!", "begin": "nat"})
				return
			if outing == "zoek":
				world.mood("dag")
				var fast: float = Book.open().get_value("race", "zoek_" + begin_at, 0.0)
				m.ready_page("vrij", {"title": "Verstoppertje", "levels": OUTINGS, "level": outing, "mode": "boat", "boats": boats, "kind": kind, "info": type.info, "bars": [], "places": Map.PLACES.keys().map(func(q): return [q, Map.PLACES[q].name]), "place": begin_at, "goal": "Je vrienden liggen met hun bootjes in de sloten, achter iets waarvan ze denken dat het niet opvalt. Stilzitten kunnen ze niet: hoe dichterbij je komt, hoe harder ze giechelen. Wie je vindt, vaart mee.", "record": "Snelste %s" % Hud.clock(fast) if fast > 0.0 else "", "start": "Wie niet weg is", "begin": "zoek"})
				return
			if outing == "kalender":
				world.mood("ochtend")
				var top_: int = int(Book.open().get_value("race", "kalender_" + begin_at, 0.0))
				m.ready_page("vrij", {"title": "De kalender", "levels": OUTINGS, "level": outing, "mode": "boat", "boats": [], "kind": kind, "info": "", "bars": [], "places": Map.PLACES.keys().map(func(q): return [q, Map.PLACES[q].name]), "place": begin_at, "goal": "Truus wil zes dieren op de kalender. Je mag haar kano lenen, en er zitten twaalf foto's op het rolletje. Vaar er stil naartoe, kom dichtbij, en druk af als het kader groen is. Schrikken ze, dan heb je mooi water.", "record": "Record %d punten" % top_ if top_ > 0 else "", "start": "Kom kijken", "begin": "kalender"})
				return
			if outing == "zeilen":
				world.mood("dag")
				var best_: float = wedstrijd.record()
				var won_: int = wedstrijd.wins()
				m.ready_page("vrij", {"title": "De zeilwedstrijd", "levels": OUTINGS, "level": outing, "mode": "boat", "boats": [], "kind": kind, "info": "", "bars": [], "goal": "Twee rondes om drie boeien, tegen Krullie, Lange en %s. Je leent een zeiljol. De eerste boei ligt recht tegen de wind in: vaar er schuin naartoe, om en om. En komt er een vlaag, stuur dan de wind in." % ("de barones" if wedstrijd.noble() else "Slof"), "record": "Snelste %s, %d keer gewonnen" % [Hud.clock(best_), won_] if best_ > 0.0 else "", "start": "Hijs de zeilen", "begin": "zeilen"})
				return
			if outing == "gitaar":
				world.mood("avond")
				var s: Dictionary = band.SONGS[band.song]
				var had: int = band.record(s.key)
				m.ready_page("vrij", {"title": "Gitaar bij het vuur", "levels": OUTINGS, "level": outing, "mode": "boat", "boats": [], "kind": kind, "info": "", "bars": [], "moods": band.SONGS.map(func(q): return [q.key, q.name]), "mood": s.key, "goal": "Kroonkurken rollen naar je duimen. Tik als er een in de ring ligt, dan speel jij de noot. Gaat het lekker, dan klappen je vrienden mee, en daarna gaan ze zingen. " + ("Op de wijs van %s." % s.tune if s.key != "vlooien" else "Snel, en met twee duimen tegelijk."), "record": ["Nog niet gespeeld", "Je beste: 1 ster", "Je beste: 2 sterren", "Je beste: 3 sterren"][had], "start": "Spelen", "begin": "gitaar"})
				return
			if outing == "fierljep":
				var far_: int = fierljep.record()
				m.ready_page("vrij", {"title": "Fierljeppen", "levels": OUTINGS, "level": outing, "mode": "boat", "boats": [], "kind": kind, "info": "", "bars": [], "goal": "Een sloot, een stok, en de overkant. Tik links en rechts om te rennen, spring in de stok en klim door. Veeg omhoog om los te laten. Drie sprongen, de verste telt. Droog aan de overkant is 30 punten extra.", "record": "Record: %d punten" % far_ if far_ > 0 else "", "start": "Aanloop nemen", "begin": "fierljep"})
				return
			if outing == "mand":
				world.mood("dag")
				m.ready_page("vrij", {"title": "De luchtballon", "levels": OUTINGS, "level": outing, "mode": "boat", "boats": [], "kind": kind, "info": "", "bars": [], "places": Map.PLACES.keys().map(func(q): return [q, Map.PLACES[q].name]), "place": begin_at, "goal": "Met de ballon over het dorp. Hou je duim erop en je stijgt, laat los en je zakt. Hoog waait het naar rechts, laag naar links: zo stuur je. Beneden wachten je vrienden op een broodje. Van hoog raak gooien geeft meer punten.", "record": "Record: %d punten" % mand.record(begin_at) if mand.record(begin_at) > 0 else "", "start": "Instappen", "begin": "mand"})
				return
			if outing == "steek":
				world.mood("dag")
				m.ready_page("vrij", {"title": "Het steekspel", "levels": OUTINGS, "level": outing, "mode": "boat", "boats": [], "kind": kind, "info": "", "bars": [], "goal": "Twee punters, twee stokken, één blijft er droog. Sleep je bal op de buik van de ander tot het klapt. Blijf daarna staan: druk op de kant waar je níét heen valt. Vijf man uit het dorp, drie droge broeken.", "record": "Beste: %d punten" % steek.record() if steek.record() > 0 else "", "start": "Op de plank", "begin": "steek"})
				return
			if outing == "koor":
				world.mood("avond")
				m.ready_page("vrij", {"title": "Het beestenkoor", "levels": OUTINGS, "level": outing, "mode": "boat", "boats": [], "kind": kind, "info": "", "bars": [], "goal": "Vier vrienden bij het vuur, vier beesten. Ze doen een rij voor en jij tikt hem na. Gaat het goed, dan komt er eentje bij. En soms moet je je ogen dichtdoen.", "record": "Langste rij: %d" % koor.record() if koor.record() > 0 else "", "start": "Beginnen", "begin": "koor"})
				return
			if outing == "bak":
				world.mood("avond")
				m.ready_page("vrij", {"title": "De barbecue", "levels": OUTINGS, "level": outing, "mode": "boat", "boats": [], "kind": kind, "info": "", "bars": [], "goal": "Je vrienden hebben honger. Tik iets aan als het rondje goud is: eerst draait het om, dan gaat het naar het bord. Slaat de vlam erin, tik die uit. En let op de eend.", "record": "Beste: %d van de 100" % bak.record() if bak.record() > 0 else "", "start": "Aan de tang", "begin": "bak"})
				return
			if outing == "dag":
				world.mood("ochtend" if day.next_sort() != "kou" else "winter")
				var card := {"title": "Een dag op het water", "levels": OUTINGS, "level": outing, "mode": "boat", "boats": boats, "kind": kind, "info": type.info, "bars": [], "goal": "Haal je vrienden op, trek er een achter de boot, ruil van plek en eet patat. Geen klok, wel foto's, en een vuurtje toe. " + day.SORTS[day.next_sort()][1], "record": day.summer() if day.asked == "" else "", "start": "Kom varen", "begin": "dag"}
				# A day you have had, you can have again.
				if day.again_list().size() > 1:
					card.moods = day.again_list()
					card.mood = day.asked
				m.ready_page("vrij", card)
				return
			m.ready_page("vrij", {"levels": OUTINGS, "level": outing, "title": "Vrij varen", "mode": "boat", "boats": boats, "kind": kind, "info": type.info, "bars": [], "places": Map.PLACES.keys().map(func(q): return [q, Map.PLACES[q].name]), "place": begin_at, "goal": {"belt": "Thuis, tussen de rietkragen.", "giethoorn": "Vol bruggen, vol toeristen.", "beulaker": "Een groot meer, met een dorp op de bodem.", "zwartsluis": "Groot water achter een sluis.", "kalenberg": "Een gracht, en verder alleen riet."}[begin_at] + " Zie je vrienden zwaaien? Neem ze mee." + _next_mood(), "moods": MOODS.map(func(q): return [q[0], q[1], not _mood_open(q[0])]), "mood": mood, "record": "", "start": "Varen", "begin": "vrij"})
		"jacht":
			var lv: Dictionary = Pursuit.LEVELS[pursuit.level]
			var had: float = jacht_times.get(pursuit.level, 0.0)
			if cop:
				m.ready_page("jacht", {"levels": Pursuit.LEVELS.keys().map(func(k): return [k, Pursuit.LEVELS[k].name, not _chase_open(k)]), "level": pursuit.level, "title": "Achtervolging", "mode": "boat", "boats": [], "kind": kind, "info": "De politieboot. Zwaar, snel en van de belastingbetaler.", "bars": [["Snelheid", 1.0], ["Sturen", 0.8], ["Gezag", 0.2]], "goal": lv.goal, "record": "Record %d aangehouden" % int(had) if had > 0.0 else "Drie sterren: %d aanhoudingen" % lv.times[2], "medals": jacht_medals.get(pursuit.level, 0), "start": "In dienst!", "begin": "jacht"})
				return
			m.ready_page("jacht", {"levels": Pursuit.LEVELS.keys().map(func(k): return [k, Pursuit.LEVELS[k].name, not _chase_open(k)]), "level": pursuit.level, "title": "Achtervolging", "mode": "boat", "boats": boats, "kind": kind, "info": type.info, "bars": bars, "goal": lv.goal + " Truc van deze boot (%s): %s." % [["nieuw", "geoefend", "goed", "meester"][_skill()], TRICK_OF[like()].to_lower()], "record": ("Record %d bezorgd" % int(had) if had > 0.0 else "Drie sterren: %d keer bezorgen" % lv.times[2]) if lv.has("drops") else "Ontsnapt in " + Hud.clock(jacht_free[pursuit.level]) if jacht_free.has(pursuit.level) else "Een ster per keer afschudden", "medals": jacht_medals.get(pursuit.level, 0), "start": "Wegwezen!", "begin": "jacht"})
		"plank":
			m.ready_page("plank", {"title": "Achter de boot", "levels": [["1", Beurt.WORDS[1]], ["0", "Zonder klok"], ["s", "SLOOT"]] + range(2, 5).map(func(n): return [str(n), Beurt.WORDS[n]]), "level": "s" if letters() else "0" if loose else str(players), "mode": "board", "boats": boats, "kind": kind, "boards": Rider.BOARDS.keys().filter(func(k): return k != "surf" or not letters()).map(func(k): return [k, Rider.BOARDS[k].name]), "board": plank, "places": TOWS if not letters() else [["belt", "Open water"]], "place": tow_where, "info": Rider.BOARDS[plank].info + " Je maat vaart de " + type.name.to_lower() + ".", "bars": [], "goal": Sloot.ABOUT % Sloot.Mate.FRIENDS[Sloot.rival()].name if letters() else "Geen klok, geen record. Oefen je trucs, of hang lekker achter de boot tot de zon ondergaat. Klaar? Dan op pauze." if loose else ("Tussen de huizen door: over de kant, over een bootje, en pas op voor de bomen." if tow_where == "kalenberg" else "Een smalle gracht vol bruggetjes. Eronderdoor, of met een goede sprong eroverheen." if tow_where == "giethoorn" else Rider.BOARDS[plank].info + " Veeg ook eens op het water.") + Doelen.next(tow_where) if players == 1 else "Om de beurt op een telefoon: ieder een minuut, en de telefoon gaat rond. Wie de minste punten heeft, haalt de patat.", "record": "Record " + _best_text() if best > 0.0 and not loose else "", "start": "Kom maar op" if letters() else "Aanhaken" if loose else "Trickrun" if players == 1 else "Kom maar op", "begin": "run"}.merged({"goals": "Doelen %d / %d" % [Doelen.count(tow_where), Doelen.many(tow_where)]} if players == 1 and not loose else {}))
		"schuur":
			m.shed(_shed())
		"trucs": _tricks()
		"verhaal":
			m.story(story.done, story.next_job(), story.rank(), story.total())
		"dorp":
			m.story(story.done, story.next_old(), story.rank(), story.total(), -1, true)
		"vandaag":
			_today()
			m.today({"race": TRACKS.dag.say, "row": _streak(), "done": int(Book.open().get_value("daily", "last", 0)) == Prizes.today(), "chores": chores_now()})
		"dagrace":
			lap = "dag"
			_page("race")
		"heledag":
			outing = "dag"
			_page("vrij")
		"radio":
			m.radio(radio.stations, radio.total, radio.now)
		"prijzen":
			m.prizes(prizes)
		"natuur":
			m.nature(prizes)
		"kaart":
			_chart(_page.bind("prijzen"))
		"album":
			hud.album.settle()
			m.album(hud.album, _share)
		"doelen": m.goals(TOWS.map(func(t): return [t[1], range(Doelen.many(t[0])).map(func(k): return [Doelen.GOALS[t[0]][k][2], k in Doelen.kept(t[0])])]))
		"lessen": m.lessons(Lesson.LIST, lesson.known)
		"opties":
			m.options(options)
		"kopie": _copies()
		"vrienden": m.friends(Namen.WHO.map(func(w): return [w, Namen.of(w)]), _rename)


## The phone may throw away what a web page keeps when you stay away for a week. A copy of your own is safe from that, and it
## takes you along to another phone.
func _copies(said := "") -> void:
	hud.menus.copies(["Al je sterren, medailles en boten in een bestandje." if said == "" else said,
		"Je telefoon ruimt soms op als je lang niet speelt. Met een kopie ben je niets kwijt, en je neemt je spel ermee mee naar een andere telefoon. De foto's uit het album zitten er niet in."],
		[["Kopie bewaren", true, _copy_out], ["Kopie terugzetten", false, _copy_in]])


func _copy_out() -> void:
	prizes.save()
	radio.save()
	var text := Book.copy(story.total())
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(()=>{const b=Uint8Array.from(atob('%s'),c=>c.charCodeAt(0)),f=new File([b],'weerribben-spel.txt',{type:'text/plain'});const save=()=>{const a=document.createElement('a');a.href=URL.createObjectURL(f);a.download=f.name;a.click()};if(navigator.canShare&&navigator.canShare({files:[f]}))navigator.share({files:[f]}).catch(e=>{if(e.name!='AbortError')save()});else save()})()" % Marshalls.utf8_to_base64(text), true)
	else:
		var f := FileAccess.open("user://weerribben-spel.txt", FileAccess.WRITE)
		f.store_string(text)
		f.close()
	_copies("Bewaar hem op een plek die je terugvindt.")


var _copy_ear: JavaScriptObject
func _copy_in() -> void:
	if not OS.has_feature("web"):
		_copy_came(FileAccess.get_file_as_string("user://weerribben-spel.txt"))
		return
	_copy_ear = JavaScriptBridge.create_callback(func(a): _copy_came(str(a[0])))
	JavaScriptBridge.get_interface("window").spelKopie = _copy_ear
	JavaScriptBridge.eval("(()=>{const i=document.createElement('input');i.type='file';i.accept='.txt,text/plain';i.style.display='none';document.body.append(i);i.onchange=async()=>{const f=i.files[0];if(f&&f.size<400000)window.spelKopie(await f.text());else window.spelKopie('');i.remove()};i.click()})()", true)


func _copy_came(text: String) -> void:
	if hud.menus.page != "kopie": return
	var c: Dictionary = Book.look_in(text)
	if c.is_empty():
		_copies("Dat is geen kopie van dit spel.")
		return
	hud.menus.copies(["Kopie van %s met %d sterren" % [c.date, c.stars], "Nu heb je er %d. Wat je nu hebt verdwijnt, en de kopie komt ervoor in de plaats." % story.total()],
		[["Terugzetten", true, func():
			Book.put_back(c.cfg)
			Map.go(Map.place)
			process_mode = Node.PROCESS_MODE_DISABLED
			get_tree().reload_current_scene()], ["Toch niet", false, _copies]])


## A tap on the little map: everything stops and you see the whole of it.
func _map() -> void:
	if not started or countdown > 0.0: return
	resting = true
	started = false
	hud.menu_open(true)
	sound.one("click")
	_chart(_resume)


## A pin on the map, in free sailing: from there on the arrow shows the way over the water.
func _set_pin(at: Vector2) -> bool:
	order.reset()
	chicks.reset()
	if not course.begin(at): return false
	sound.one("plop", 1.3, 0.7)
	return true


func _chart(back: Callable) -> void:
	hud.menus.course = course if game == "vrij" and mode == "boat" and resting else null
	hud.menus.pinned = _set_pin
	hud.menus.chart(prizes, boat.pos, boat.yaw, life.landmarks.marks + ([[life.schip.pos, "boot", "Vrachtschip"]] if life.schip.on else []) + ([[slinger.SPOTS[Map.place][0], "touw"]] if slinger.SPOTS.has(Map.place) else []) + ([[fierljep.SPOTS[Map.place][0], "vlag", "Fierljeppen"]] if fierljep.SPOTS.has(Map.place) else []) + ([[helling.SPOTS[Map.place][0], "slot", "Trailerhelling"]] if helling.SPOTS.has(Map.place) else []) + [[Life.Snack.at, "friet"]] + ([[Life.Party.MID, "vlag"]] if Map.place in ["belt", "beulaker"] else []) + ([[Life.Sluis.at(16.0, 0.0), "sluis", "Sluis"]] if Map.place == "zwartsluis" else []) + ([[Life.Feest.MID, "krat"]] if Map.place == "belt" else []) + ([[Life.Beulake.AT, "toren"]] if life.beulake.shown else []) + life.passage.exits.map(func(e): return [e.at, "boot", Map.PLACES[e.to].name]), back)


## The button beside a piece of news.
func _news(what: String) -> void:
	if what in ["vrienden", "album"]:
		_page(what)
		return
	players = maxi(players, 2) if what in ["beurt", "spelen"] else players
	if what == "spelen": plan = "zes"
	if what in ["beurt", "spelen"]:
		outing = "kamp"
		_page("vrij")
		return
	if what in ["deur", "surf"]:
		plank = what
		_keep("last", "board", plank)
	if what in ["slalom", "dorp", "los", "sloot", "deur", "surf", "film"]:
		loose = what in ["los", "sloot"]
		sloot = what == "sloot"
		if sloot and plank == "surf": plank = "plank"
		mode = ""          # the page sets you on the board
		tow_where = "kalenberg" if what == "dorp" else "belt"
		_keep("last", "tow", tow_where)
		_page("plank")
		return
	mode = "boat"
	if what == "baan":
		lap = "eigen"
		_page("race")
		return
	if what in ["race", "races"]:
		_page(what)
		return
	if what in ["kano", "jol"]:
		var new_: String = {"kano": "kanadees"}.get(what, what)
		tab = "boot"
		wish = "" if _owned(new_) else new_
		if wish == "": _choose("boat", new_)
		_page("schuur")
		return
	if what == "naam":
		tab = "bouw"
		slot = "naam"
		_page("schuur")
		return
	if what == "verhaal":
		var j: int = Story.JOBS.find_custom(func(q): return q.name == "De inboedel van Sjaak")
		_page("verhaal")
		if not story.done.has(j): hud.menus.story(story.done, story.next_old(), story.rank(), story.total(), j, true)
		return
	# To your own raft: you set off right beside it. Nobody there yet? Then the story is where it begins.
	if what == "vlot" or what == "thuis" and not range(7).all(func(k): return story.done.has(Story.FIRST + k)):
		_page("verhaal")
		return
	if what == "thuis":
		_choose("boat", kind)
		waters = "belt"
		begin_at = "belt"
		var here := Map.place == "belt"
		play(false)
		if here: boat.place(vlot.MID + vlot.MOOR, Vector2(1.0, -0.12), 0.0)
		return
	if what in ["hitte", "stil", "leuning", "tent"]:
		mode = "boat"
		day.asked = what if what != "leuning" else "brug"
		_begin("dag")
		return
	if what == "hond":
		waters = "belt"
		begin_at = "belt"
		var same := Map.place == "belt"
		play(false)
		if same and not hond.known():
			hond.update(0.0)
			if hond.state == "kant":
				# A little way back along the lap: he comes into sight by himself.
				route_at = posmod(hond.near_at - 13, Map.route.size())
				boat.place(Map.route[route_at], Map.route[(route_at + 2) % Map.route.size()] - Map.route[route_at], 0.0)
				world.arrive(boat.pos)
		return
	if what == "cup":
		_page("cup")
		return
	if what in ["nacht", "avond", "herfst", "lente"]:
		# A taste of it, also for who does not have it yet.
		var usual := mood
		mood = what
		play(false)
		if not _mood_open(what): mood = usual
		return
	if what == "schip":
		mode = "boat"
		waters = "zwartsluis"
		begin_at = "zwartsluis"
		if _sail_to("zwartsluis", "_news", ["schip"]): return
		play(false)
		# Behind it, on the side with the room.
		var s = life.schip
		var ax: Array = s._axes()
		boat.place(s.pos - ax[0] * 62.0 - ax[1] * 8.0, ax[0])
		world.arrive(boat.pos)
		return
	if what == "schansen":
		waters = "belt"
		begin_at = "belt"
		var there := Map.place == "belt"
		play(false)
		if there:
			# Straight water in front of it, starting with the hay.
			for look in ["hooi", "bord", "steiger", "wake"]:
				for r in Map.ramps:
					if r.get("look", "") != look or range(9).any(func(q): return Map.water_distance(r.p + r.d * (q * 9.0 - 54.0)) > -3.5): continue
					boat.place(r.p - r.d * 52.0, r.d)
					world.arrive(boat.pos)
					return
		return
	if what == "touw":
		waters = "belt"
		begin_at = "belt"
		var there := Map.place == "belt"
		play(false)
		if there:
			boat.place(slinger.berth()[0], slinger.berth()[1], 0.0)
			boat.anchored = true
			gear = 0
			world.arrive(boat.pos)
		return
	if what == "trailer":
		waters = "belt"
		begin_at = "belt"
		var there := Map.place == "belt"
		play(false)
		if there:
			boat.place(helling.berth()[0], helling.berth()[1], 0.0)
			boat.anchored = true
			gear = 0
			world.arrive(boat.pos)
		return
	if what == "keil":
		# Lying still where there is a lot of water.
		waters = "belt"
		begin_at = "belt"
		var there := Map.place == "belt"
		play(false)
		if there: _lie_still()
		return
	if what == "brug":
		# The first high bridge from the start, lying still just before it.
		waters = "belt"
		begin_at = "belt"
		var there := Map.place == "belt"
		play(false)
		if there:
			for i in range(60, Map.route.size()):
				var spot: Array = []
				for b in Map.near(Map.route[i], "bridge"):
					if spot.is_empty() and b[6] == "foot" and Map.route[i].distance_to(Vector2(b[0], b[1])) < 12.0: spot = bom.edge(b)
				if spot.is_empty(): continue
				boat.place(Map.route[i - 1], Map.route[i] - Map.route[i - 1], 0.0)
				boat.anchored = true
				gear = 0          # at walking pace, so you do not drift past it
				world.arrive(boat.pos)
				break
		return
	if what in ["banaan", "sjouw", "nat", "gitaar", "bak", "koor", "steek", "zoek", "kalender", "fierljep", "zeilen", "mand"]:
		outing = what
		_page("vrij")
		return
	if what == "sjaak":
		var i: int = Story.JOBS.find_custom(func(j): return j.name == "Eén klomp")
		if story.open(i): play_job(i)
		else: hud.menus.result({"title": "Bijna", "rows": ["Doe eerst de vier opdrachten van deel 1. Dan staat Sjaak te wachten."], "buttons": [["Naar het verhaal", true, _page.bind("verhaal")], ["Terug", false, _page.bind("nieuw")]]})
		return
	if what == "lucht":
		begin_at = "beulaker"
		waters = "beulaker"
		mood = "avond" if _mood_open("avond") else "dag"
		play(false)
		return
	begin_at = what if Map.PLACES.has(what) else "belt"
	waters = begin_at
	if what in ["oudjaar", "winter"]: mood = what
	if what == "winter":
		# To the ice club: just before the rink.
		waters = "belt"
		begin_at = "belt"
		var there := Map.place == "belt"
		play(false)
		if there and world.baan.visible:
			var i: int = world.baan.at - 14
			boat.place(Map.route[i], Map.route[i + 2] - Map.route[i], 9.0)
		return
	if not _mood_open(mood): mood = "dag"
	play(false)


## Your own words on the stern.
func _write_name() -> void:
	var said = JavaScriptBridge.eval("prompt('Hoe heet je boot?',%s)" % JSON.stringify(boat_name)) if OS.has_feature("web") else null
	if said != null: _call_her(str(said))


func _rename(who: String) -> void:
	var said = JavaScriptBridge.eval("prompt('Hoe heet %s in het echt? (leeg: weer %s)',%s)" % [who, who, JSON.stringify(Namen.of(who))]) if OS.has_feature("web") else null
	if said != null: _renamed(who, str(said))


func _renamed(who: String, said: String) -> void:
	Namen.give(who, said)
	_page("vrienden")


func _call_her(said: String) -> void:
	tab = "bouw"
	slot = "naam"
	_choose_item(Naam.clean(said))


## The page of your own course: where to lay it, or race it and lay another.
func _own() -> Dictionary:
	if lap != "eigen": return {}
	var spots := {"places": Map.PLACES.keys().map(func(k): return [k, Map.PLACES[k].name]), "place": waters, "bars": []}
	var all := Baan.all()
	var names: Array = range(all.size()).map(func(i): return [all[i].id, "%d: %d m" % [i + 1, int(Baan.card(all[i].place, all[i].pts).far / 10.0) * 10]])
	if not TRACKS.eigen.has("pts"):
		# Changed your mind? The ones you have are still there.
		if names: spots.merge({"moods": names + [["nieuw", "Nieuw"]], "mood": "nieuw"})
		return spots.merged({"goal": TRACKS.eigen.say, "start": "Uitzetten", "record": ""}, true)
	var out := {"fresh": func(): _begin("baan")}
	if all.size() > 1: out.merge({"moods": names, "mood": TRACKS.eigen.get("id", "")})
	return out


func _begin(what: String) -> void:
	match what:
		"naam": _write_name()
		"cup", "cup0":
			if what == "cup0": Cup._write({})
			cup.start(cup_card)
			play_cup()
		"race", "strijd":
			cup.on = false
			Strijd.wanted = what == "strijd"
			if lap != "eigen" or TRACKS.eigen.has("pts"): play(true)
			else: play_lay()
		"run":
			if players > 1: turns.begin(self, players)
			# The first time on a board: ten seconds on how it goes. Whoever has a record knows.
			elif not lesson.known.has("plank") and best <= 0.0 and Map.home(): lesson.begin("plank", play.bind(true))
			else: play(true)
		"baan":
			TRACKS.eigen = Baan.card(waters, PackedVector2Array())
			_page("race")
		"jacht": play_chase()
		"gitaar": play_guitar()
		"bak": play_grill()
		"koor": play_choir()
		"steek": play_still("steek")
		"fierljep": play_still("fierljep")
		"mand": play_air(begin_at)
		_:
			# The first time out: how to sail, and what the police thinks of it.
			var todo := ["varen", "ogen"].filter(func(k): return not lesson.known.has(k) and (k != "varen" or story.done.is_empty()))
			var off: Callable = play_day if what == "dag" else play_turns.bind(players, {"drie": Beurt.ALL, "lot": [], "zes": Beurt.SEVEN}[plan]) if what == "kamp" else play_turns.bind(players, ["banaan"]) if what == "banaan" and players > 1 else play_banana if what == "banaan" else play_turns.bind(players, ["nat"]) if what == "nat" and players > 1 else play_fight if what == "nat" else play_moving.bind(_move_to()) if what == "sjouw" else play_hide.bind(begin_at) if what == "zoek" else play_calendar.bind(begin_at) if what == "kalender" else play_sailing if what == "zeilen" else play.bind(false)
			if mode != "boat" or waters != "belt" or Map.place != "belt" or todo.is_empty(): off.call()
			elif todo.size() == 1: lesson.begin(todo[0], off)
			else: lesson.begin(todo[0], func(): lesson.begin(todo[1], off))


## A lesson from the list; afterwards back to the list.
func _study(which: String) -> void:
	if _sail_to("belt", "_study", [which]): return
	lesson.begin(which, func():
		_main_menu()
		_page("lessen"))


## A job of the story: first the conversation, then three, two, one.
func play_job(i: int, talk := true) -> void:
	var j: Dictionary = Story.JOBS[i]
	if _sail_to(j.get("place", "belt"), "play_job", [i, talk]): return
	lesson.stop()
	pursuit.stop()
	duty.stop()
	duty.aboard = j.has("cop")
	mode = j.mode
	kind = j.kind
	if j.has("plank"): plank = j.plank
	_set_player()
	game = "story"
	story.prepare(i)
	j = story.job
	held.clear()
	# September in the seventh weekend, October after that.
	# And in the last one it is spring again: less than nothing.
	world.late = _late(j.get("week", 0))
	world.mood(j.get("mood", "dag"))
	if world.winter.visible: world.winter.show_up(true)
	if j.has("lights"): world.lights(0.0)
	racing = false
	started = false
	menu_open = true
	hud.menu_open(true)
	to_start()
	_hitch()
	if j.has("door"): _load_door()
	var start := func():
		_off()
		_hitch()
		countdown = 3.0
		sound.one("beep")
		hud.say(j.name, j.goal)
		hud._message = 3.2
		if Story.LEARN.has(j.name) and not story.done.has(i):
			await get_tree().create_timer(3.4, false).timeout
			if game == "story" and story.now == i and story.running: hud.say("Nieuw", Story.LEARN[j.name])
	# Something new in this job? Ten seconds to try it first.
	var need: String = Lesson.BEFORE.get(j.name, "")
	var learn := func():
		if need == "" or lesson.known.has(need) or story.done.has(i): start.call()
		else: lesson.begin(need, play_job.bind(i, false))
	hud.menus.me = "jij2" if j.part >= 3 and j.part not in [16, 17] else "jij"
	var go := learn if not j.has("shed") else func():
		# First into the shed; you walk out of it to the start.
		_from_shed = play_job.bind(i, false)
		tab = "bouw"
		_page("schuur")
	var speak := func(): hud.menus.talk(j.before, go, "%d. %s" % [i + 1, j.name] if i < Story.FIRST else "Weekend %d: %s" % [j.week + 1, j.name])
	# Every part of the story opens with a short film.
	if talk and (i == 0 or Story.JOBS[i - 1].part != j.part and not (i > Story.FIRST and story.done.has(i))) and Scene.FILMS.has(j.part):
		scene.begin(j.part, func():
			world.mood(j.get("mood", "dag"))
			if world.winter.visible: world.winter.show_up(true)
			to_start()
			speak.call())
	elif talk: speak.call()
	else: start.call()


static func _late(week: int) -> float: return {6: 0.45, 13: -1.0, 14: -1.0, 15: 0.0, 16: 0.0, 17: 0.0, 18: 0.45, 19: 0.45}.get(week, 1.0 if week > 6 else 0.0)


## A film you have had, once more; afterwards back to the list. which: a part of the story, or the name of an ending.
func play_film(which, i: int) -> void:
	var j: Dictionary = Story.JOBS[i]
	if _sail_to(j.get("place", "belt"), "play_film", [which, i]): return
	_main_menu()
	hud.menu_open(true)
	hud.menus.me = "jij2" if j.part >= 3 and j.part not in [16, 17] else "jij"
	world.late = _late(j.get("week", 0))
	if j.has("week"):
		# The raft as it was at the time.
		var then := {}
		for k in j.week * 4: then[k] = 1
		vlot.show_up(then)
	scene.begin(which, func():
		world.late = 0.0
		vlot.show_up(story.summer())
		_main_menu()
		_page("verhaal" if i >= Story.FIRST else "dorp"))


func _chase_stars() -> int:
	return jacht_medals.values().reduce(func(a, b): return a + b, 0)


## The next level opens with two stars in the one before.
func _chase_open(level: String) -> bool:
	if Pursuit.LEVELS[level].has("free"): return true
	var all: Array = Pursuit.LEVELS.keys()
	var i := all.find(level)
	return i <= 0 or jacht_medals.get(all[i - 1], 0) >= 2


## With friends on one phone; all of it at home on the lake.
func play_turns(many: int, parts_: Array) -> void:
	if _sail_to("belt", "play_turns", [many, parts_]): return
	turns.begin(self, many, parts_)


## In the story: what has to come along behind the boat.
func _hitch() -> void:
	banaan.stop()
	nat.stop()
	sjouw.stop()
	verstop.stop()
	kalender.stop()
	wedstrijd.stop()
	match story.job.type:
		"taart", "stoet": gear = 1
		"move": sjouw.begin(boat)
		"glij":
			# Just before the pair after which the next pair comes soonest.
			var line: PackedVector2Array = Map.circuit
			var near := 0
			for i in line.size(): if line[i].distance_squared_to(glij.rails[2][0]) < line[near].distance_squared_to(glij.rails[2][0]): near = i
			boat.from = fposmod(near * 4.0 - 90.0, line.size() * 4.0)
			boat.place(Vector2.ZERO, Vector2.ZERO, 0.0)
			world.arrive(boat.pos)
			life.arrive()
		"steek":
			# On the big lake already, with the raft in sight.
			var there: Vector2 = steek.Feest.MID + Vector2(-150.0, 130.0)
			boat.place(there, Vector2(1.0, -0.8).normalized(), 0.0)
			_wet = there
			trail.clear()
			world.arrive(there)
			life.arrive()
			cam.position = Vector3(there.x - 11.0, 6.0, there.y + 9.0)
		"banana":
			_onto_lake()
			banaan.begin(boat, story.job.limit)
		"fight":
			_onto_lake()
			nat.begin(boat, story.job.limit)
		"zeil": _to_the_buoys(wedstrijd.begin(story.job.has("lady"), story.mild()))


## Out on the lake, where there is room to swing.
func _onto_lake() -> void:
	var at: Vector2 = Map.circuit[0]
	var way := (Map.circuit[3] - at).normalized()
	boat.place(at, way, 0.0)
	_wet = at
	route_at = Map.nearest_route(at)
	trail.clear()
	world.arrive(at)
	life.arrive()
	cam.position = Vector3(at.x - way.x * 14.0, 6.0, at.y - way.y * 14.0)


## At the start of the sailing race: [place, heading].
func _to_the_buoys(from: Array) -> void:
	boat.place(from[0], from[1], 0.0)
	_wet = from[0]
	route_at = Map.nearest_route(from[0])
	trail.clear()
	world.arrive(from[0])
	life.arrive()
	cam.position = Vector3(from[0].x - from[1].x * 14.0, 6.0, from[0].y - from[1].y * 14.0)


## An evening at the fire, near the raft at home. No boat, no clock: only the song.
func play_guitar() -> void:
	waters = "belt"
	if _sail_to("belt", "play_guitar", []): return
	lesson.stop()
	var which: int = band.song
	hud.menus.close()
	hud.menu_open(true)
	menu_open = true
	started = false
	var looks := [func(p): p.like(crew.who)]
	for n in [2, 1, 0, 4]: looks.append(func(p): life.mate.dress(p, n, true))
	if not fire.begin(self, Map.route[90], looks, [], Callable()):
		_page("vrij")
		return
	boat.place(fire.moor, fire.out.orthogonal(), 0.0)
	world.arrive(boat.pos)
	world.between("avond", "nacht", 0.42)
	band.begin(which, 0, func():
		fire.stop()
		_main_menu()
		outing = "gitaar"
		_page("vrij"))


## The barbecue, with whoever sits at the fire. Between friends the tongs go round.
func play_grill() -> void: _at_fire("bak", "play_grill")


## The choir of beasts, at the same fire.
func play_choir() -> void: _at_fire("koor", "play_choir")


func _at_fire(what: String, by: String) -> void:
	waters = "belt"
	if _sail_to("belt", by, []): return
	lesson.stop()
	pursuit.stop()
	duty.stop()
	hud.menus.close()
	hud.menu_open(true)
	menu_open = true
	started = false
	var five: Array = range(life.mate.FRIENDS.size())
	if turns.on: five.erase(turns.who[turns.now])
	var looks := five.slice(0, 4).map(func(n): return func(p): life.mate.dress(p, n, true))
	if not fire.begin(self, Map.route[90], looks, [], Callable()):
		_page("vrij")
		return
	boat.place(fire.moor, fire.out.orthogonal(), 0.0)
	world.arrive(boat.pos)
	world.between("avond", "nacht", 0.10)
	get(what).begin(func():
		fire.stop()
		_main_menu()
		outing = what
		_page("vrij"))


func play_banana() -> void:
	lesson.stop()
	if mode != "boat":
		mode = "boat"
		_set_player()
	waters = "belt"
	if _sail_to("belt", "play_banana", []): return
	pursuit.stop()
	duty.stop()
	if duty.aboard:
		duty.aboard = false
		_set_player()
	game = "banaan"
	story.clear()
	hud.chores.hide_now()
	world.mood(LIGHT[_rides % 2])
	_rides += 1
	racing = false
	_drop()
	to_start()
	_off()
	_onto_lake()
	if turns.on: banaan.begin(boat, Beurt.TIME, turns.who[turns.now])
	else: banaan.begin(boat)
	countdown = 3.0
	sound.one("beep")


## Lying still where there is a lot of water.
func _lie_still() -> void:
	for i in range(60, Map.route.size() - 1):
		var ahead: Vector2 = Map.route[i + 1] - Map.route[i]
		if Map.water_distance(Map.route[i]) > -11.0 or keil.room(Map.route[i], ahead.normalized()) == Vector2.ZERO: continue
		boat.place(Map.route[i], ahead, 0.0)
		boat.anchored = true
		gear = 0
		world.arrive(boat.pos)
		return


## Two of the games on one phone need no engine: skipping stones, and jumping off the big raft.
func play_still(part: String) -> void:
	lesson.stop()
	if mode != "boat":
		mode = "boat"
		_set_player()
	waters = "belt"
	if _sail_to("belt", "play_still", [part]): return
	pursuit.stop()
	duty.stop()
	if duty.aboard:
		duty.aboard = false
		_set_player()
	game = "vrij"
	story.clear()
	world.mood("dag")
	racing = false
	_drop()
	to_start()
	_off()
	hud.chores.hide_now()
	countdown = 0.0
	if part == "bom":
		boat.place(Life.Feest.MID + Vector2(0.0, 13.0), Vector2(1, 0), 0.0)
		world.arrive(boat.pos)
		bom.begin(Life.Feest.MID)
		return
	if part == "touw":
		var there: Array = slinger.berth()
		boat.place(there[0], there[1], 0.0)
		world.arrive(boat.pos)
		slinger.begin()
		return
	if part == "fierljep":
		var there: Array = fierljep.berth()
		boat.place(there[0], there[1], 0.0)
		world.arrive(boat.pos)
		fierljep.begin()
		return
	if part == "steek":
		steek.begin()
		return
	if part == "helling":
		var there: Array = helling.berth()
		boat.place(there[0], there[1], 0.0)
		world.arrive(boat.pos)
		helling.begin()
		return
	_lie_still()
	keil.begin(keil.room(boat.pos, boat.dir(boat.vel_yaw)))


## The stones are gone, or everybody has seen the splash.
func still_over(value: int) -> void:
	started = false
	sound.one("finish")
	turns.came(value)


## Time is up: how wild was it?
func _banana_over() -> void:
	banaan.finish()
	_bank()
	started = false
	var had: float = Book.open().get_value("race", "banaan", 0.0)
	var better := score > had
	sound.one("finish", 1.0 if better else 0.8)
	if turns.on:
		turns.came(score)
		return
	if better:
		Book.open().set_value("race", "banaan", float(score))
		Book.keep()
	var n: int = banaan.stars(score)
	var rows := ["%d keer iemand eraf gegooid" % banaan.thrown]
	if banaan.most > 1: rows.append("Je beste worp: %s" % ["", "", "twee tegelijk", "drie tegelijk", "alle vier tegelijk"][banaan.most])
	if n < 3: rows.append("Nog %d punten tot de volgende ster" % (Banaan.STARS[n] - score))
	hud.menu_open(true)
	hud.menus.result({"title": "Nieuw record!" if better else "Uitgeteld!", "stars": n, "value": "%d punten" % score, "rows": rows, "radio": _to_radio(), "buttons": [["Nog een keer", true, play_banana], ["Menu", false, _main_menu]]})


## A water fight out on the lake.
func play_fight() -> void:
	lesson.stop()
	if mode != "boat":
		mode = "boat"
		_set_player()
	waters = "belt"
	if _sail_to("belt", "play_fight", []): return
	pursuit.stop()
	duty.stop()
	if duty.aboard:
		duty.aboard = false
		_set_player()
	game = "nat"
	story.clear()
	hud.chores.hide_now()
	world.mood("dag")
	racing = false
	_drop()
	to_start()
	_off()
	_onto_lake()
	if turns.on: nat.begin(boat, Beurt.TIME)
	else: nat.begin(boat)
	countdown = 3.0
	sound.one("beep")


func _fight_over() -> void:
	nat.finish()
	_bank()
	started = false
	if turns.on:
		sound.one("finish")
		turns.came(score)
		return
	var had: float = Book.open().get_value("race", "nat", 0.0)
	var better := score > had
	sound.one("finish", 1.0 if better else 0.8)
	if better:
		Book.open().set_value("race", "nat", float(score))
		Book.keep()
	var n: int = nat.stars(score)
	var rows := ["%d %s drijfnat gegooid" % [nat.drenched, "boot" if nat.drenched == 1 else "boten"], "Zelf %d keer nat geworden" % nat.mine if nat.mine > 0 else "Zelf kurkdroog gebleven!"]
	if nat.mine == 0: prizes.add("kurk")
	if nat.longest > 1: rows.append("Langste reeks zonder spetter: %d boten" % nat.longest)
	if n < 3: rows.append("Nog %d punten tot de volgende ster" % (Nat.STARS[n] - score))
	hud.menu_open(true)
	hud.menus.result({"title": "Nieuw record!" if better else "Handdoeken!", "stars": n, "value": "%d punten" % score, "rows": rows, "radio": _to_radio(), "buttons": [["Nog een keer", true, play_fight], ["Menu", false, _main_menu]]})


## Over a village in a balloon.
func play_air(to: String) -> void:
	lesson.stop()
	if mode != "boat":
		mode = "boat"
		_set_player()
	waters = to
	if _sail_to(to, "play_air", [to]): return
	pursuit.stop()
	duty.stop()
	if duty.aboard:
		duty.aboard = false
		_set_player()
	game = "vrij"
	story.clear()
	# By day, and the next time with the lamps on behind the windows.
	world.mood("dag" if turns.on else LIGHT[_rides % 2])
	_rides += 1
	racing = false
	_drop()
	to_start()
	_off()
	hud.chores.hide_now()
	countdown = 0.0
	mand.begin()


## Hide and seek, in any of the villages.
func play_hide(to: String) -> void:
	lesson.stop()
	if mode != "boat":
		mode = "boat"
		_set_player()
	waters = to
	if _sail_to(to, "play_hide", [to]): return
	pursuit.stop()
	duty.stop()
	if duty.aboard:
		duty.aboard = false
		_set_player()
	game = "zoek"
	story.clear()
	hud.chores.hide_now()
	world.mood(LIGHT[_rides % 2])
	_rides += 1
	racing = false
	_drop()
	to_start()
	_off()
	verstop.begin(boat)
	gear = 2
	hud.say("Acht, negen, tien!", "Wie niet weg is, is gezien")
	countdown = 3.0
	sound.one("beep")


## Out for the calendar, in the canoe of Truus.
func play_calendar(to: String) -> void:
	lesson.stop()
	waters = to
	if _sail_to(to, "play_calendar", [to]): return
	if _lent == "": _lent = kind
	mode = "boat"
	kind = "kanadees"
	pursuit.stop()
	duty.stop()
	duty.aboard = false
	_set_player()
	game = "kalender"
	story.clear()
	hud.chores.hide_now()
	world.mood("ochtend")
	racing = false
	_drop()
	to_start()
	_off()
	gear = 2
	kalender.begin(boat)
	hud.say("\"Zes stuks. En scherp!\"", "Vaar stil, kom dichtbij, en druk af")
	countdown = 3.0
	sound.one("beep")


## Two laps round the buoys, in a dinghy that is not yours.
func play_sailing() -> void:
	lesson.stop()
	waters = "belt"
	if _sail_to("belt", "play_sailing", []): return
	if _lent == "": _lent = kind
	mode = "boat"
	kind = "jol"
	pursuit.stop()
	duty.stop()
	duty.aboard = false
	_set_player()
	game = "zeilen"
	story.clear()
	hud.chores.hide_now()
	world.mood("dag")
	racing = false
	_drop()
	to_start()
	_off()
	gear = 2
	_wind_told = maxi(_wind_told, 1)
	_to_the_buoys(wedstrijd.begin())
	if wedstrijd.noble() and prizes.counts.get("zeil_barones", 0.0) < 1.0: hud.say("De barones doet mee", "\"Slof is ziek. Ik heb zijn plaats gekocht.\"")
	else: hud.say("Tegen de wind in!", "Vaar schuin, om en om, naar de gele ring")
	countdown = 3.0
	sound.one("beep")


func _sailed() -> void:
	if game == "story":
		wedstrijd.on = false
		story.sailed(wedstrijd.place, wedstrijd.beat_her())
		return
	wedstrijd.on = false
	_bank()
	started = false
	var won: bool = wedstrijd.place == 1
	var lady: bool = wedstrijd.with_lady
	if wedstrijd.beat_her(): prizes.add("zeil_barones")
	var had: float = wedstrijd.record()
	var better: bool = had <= 0.0 or wedstrijd.time < had
	if better: Book.open().set_value("race", "zeil", wedstrijd.time)
	if won:
		Book.open().set_value("race", "zeil_winst", wedstrijd.wins() + 1)
		prizes.add("zeil")
	Book.keep()
	prizes.save()
	var in_: Array = wedstrijd.order()
	var rows := [wedstrijd.says(), "1 %s, 2 %s, 3 %s, 4 %s" % in_]
	if better and had > 0.0: rows.append("Nieuw record. Het was %s" % Hud.clock(had))
	elif not lady and wedstrijd.noble(): rows.append("De barones heeft gehoord dat je wint. Zij doet voortaan mee.")
	hud.menu_open(true)
	hud.menus.result({"title": "Gewonnen!" if won else ["", "", "Tweede!", "Derde", "Laatste"][wedstrijd.place], "stars": wedstrijd.stars(), "value": Hud.clock(wedstrijd.time), "rows": rows, "radio": _to_radio(), "buttons": [["Nog een keer", true, play_sailing], ["Menu", false, _main_menu]]})


func _printed() -> void:
	hud.album.settle()
	kalender.on = false
	life.nature.keen = false
	course.stop()
	started = false
	kalender._box.visible = false
	kalender._ready_.visible = false
	var key := "kalender_" + Map.place
	var top: int = kalender.total()
	var better: bool = top > int(Book.open().get_value("race", key, 0.0))
	sound.one("finish", 1.0 if better else 0.8)
	if better:
		Book.open().set_value("race", key, float(top))
		Book.keep()
	if kalender.stars() == 3: prizes.add("kalender")
	prizes.save()
	_calendar(better)


func _calendar(better := false) -> void:
	menu_open = true
	hud.menu_open(true)
	var tale: bool = game == "story"
	hud.menus.calendar(kalender, better, Callable() if tale else play_calendar.bind(Map.place), story.pictured.bind(kalender.total()) if tale else _main_menu, func():
		hud.menus.stamp_only(true)
		for i in 2: await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		hud.menus.stamp_only(false)
		if img: _share(img))


func _all_found() -> void:
	var n: int = verstop.stars()
	var many: int = verstop.hidden.size()
	var all: bool = verstop.found == many
	verstop.on = false
	if game == "story":
		story.sought(n, many - verstop.found)
		return
	_bank()
	started = false
	var key := "zoek_" + Map.place
	var had: float = Book.open().get_value("race", key, 0.0)
	var better: bool = all and (had <= 0.0 or verstop.time < had)
	sound.one("finish", 1.0 if better else 0.8)
	if better:
		Book.open().set_value("race", key, verstop.time)
		Book.keep()
	prizes.add("gevonden", verstop.found)
	prizes.save()
	var rows := []
	if all: rows.append("Slof zat als eerste verstopt en als laatste stil." if n == 3 else "Drie sterren: binnen %s" % Hud.clock(verstop.par))
	else: rows.append("Nog weg: %s. Die komen vanzelf, als het eten klaar is." % _and(verstop.hidden.filter(func(h): return not h.found).map(func(h): return h.who.name)))
	hud.menu_open(true)
	hud.menus.result({"title": "Nieuw record!" if better and had > 0.0 else "Buut vrij!" if all else "Ze zitten te goed", "stars": n, "value": "Alle %d in %s" % [many, Hud.clock(verstop.time)] if all else "%d van de %d" % [verstop.found, many], "rows": rows, "radio": _to_radio(), "buttons": [["Nog een keer", true, play_hide.bind(Map.place)], ["Menu", false, _main_menu]]})


func _move_to() -> String: return begin_at if Verhuis.TRIPS.has(begin_at) else "belt"


## Moving house through the village, with everything on a barge.
func play_moving(to: String) -> void:
	lesson.stop()
	if mode != "boat":
		mode = "boat"
		_set_player()
	waters = to
	if _sail_to(to, "play_moving", [to]): return
	pursuit.stop()
	duty.stop()
	if duty.aboard:
		duty.aboard = false
		_set_player()
	game = "sjouw"
	story.clear()
	hud.chores.hide_now()
	world.mood(LIGHT[_rides % 2])
	_rides += 1
	racing = false
	_drop()
	to_start()
	_off()
	var from: int = Verhuis.TRIPS[to].from
	var at: Vector2 = Map.route[from]
	var way := (Map.route[from + 3] - at).normalized()
	boat.place(at, way, 0.0)
	_wet = at
	route_at = from
	trail.clear()
	world.arrive(at)
	life.arrive()
	cam.position = Vector3(at.x - way.x * 14.0, 6.0, at.y - way.y * 14.0)
	sjouw.begin(boat)
	hud.say("Niets staat vast", "Vlot rechtdoor, rustig door de bocht")
	countdown = 3.0
	sound.one("beep")


## At the door: what is still on it?
func _moved() -> void:
	var many: int = sjouw.aboard()
	var worth: int = sjouw.worth()
	var early: int = sjouw.early()
	var n: int = sjouw.stars()
	var gone: Array = sjouw.goods.filter(func(q): return not q.state in ["on", "climb"]).map(func(q): return Verhuis.GOODS[q.i][1])
	score = worth + early
	sjouw.on = false
	_bank()
	started = false
	var key: String = "sjouw_" + Map.place
	var better: bool = score > int(Book.open().get_value("race", key, 0.0))
	sound.one("finish", 1.0 if better else 0.8)
	if better:
		Book.open().set_value("race", key, float(score))
		Book.keep()
	prizes.add("sjouw", many)
	if many == Verhuis.GOODS.size() and sjouw.lost == 0: prizes.add("droog")
	prizes.save()
	var rows := ["Over in %s" % Hud.clock(sjouw.time), "%d punten: huisraad %d, op tijd %d" % [score, worth, early]]
	if gone.size() > 0: rows.append("Nog in het water: %s" % ", ".join(gone.map(func(q): return q.to_lower())))
	elif sjouw.lost > 0: rows.append("Alles is er. Een deel moet nog drogen.")
	else: rows.append("Niets nat geworden. Dat is hier nog nooit gelukt.")
	hud.menu_open(true)
	hud.menus.result({"title": "Nieuw record!" if better else "Uitgeladen!", "stars": n, "value": "%d van de %d over" % [many, Verhuis.GOODS.size()], "rows": rows, "radio": _to_radio(), "buttons": [["Nog een keer", true, play_moving.bind(Map.place)], ["Menu", false, _main_menu]]})


func play_chase() -> void:
	lesson.stop()
	if _sail_to(Pursuit.LEVELS[pursuit.level].get("place", "belt"), "play_chase", []): return
	duty.stop()
	var cop: bool = Pursuit.LEVELS[pursuit.level].has("cop")
	if duty.aboard != cop:
		duty.aboard = cop
		_set_player()
	game = "jacht"
	story.clear()
	world.mood(Pursuit.LEVELS[pursuit.level].mood)
	racing = false
	_drop()
	to_start()
	if not cop:
		# Work out the paint now, so the paint shop does not make the picture stutter.
		var spare := _model(body, kind, 0.0)
		Craft.paint(spare, kind, Color.WHITE)
		body.remove_child(spare)
		spare.free()
	_off()
	countdown = 3.0
	sound.one("beep")


## Away with the menu: the game runs.
func _off() -> void:
	bom.leave()
	keil.leave()
	slinger.leave()
	fierljep.leave()
	mand.leave()
	helling.leave()
	bak.leave()
	koor.leave()
	steek.leave()
	band.stop()
	knal.stop()
	resting = false
	shot = {}
	hud.menus.close()
	hud.menu_open(false)
	menu_open = false
	started = true
	race_time = 0.0
	if game != "run":
		goals.stop()
		hud.chores.other = Callable()
	# Where to put your thumbs: the first few times. After that you know, and it is only in the way.
	var known: float = prizes.counts.get("uitleg_" + mode, 0.0)
	hud.oars = mode == "boat" and boat.type.has("oars")
	hud.hint = 5.0 if known < HINTS else 0.0
	if known < HINTS: prizes.add("uitleg_" + mode)


## Whatever outing was still going on.
func _drop() -> void:
	banaan.stop()
	nat.stop()
	sjouw.stop()
	verstop.stop()
	kalender.stop()
	wedstrijd.stop()


func to_start() -> void:
	world.new_sky(randi())
	shower.begin()
	if not vlot.on: vlot.show_up(story.summer())
	day.stop()
	baan.stop()
	beside.stop()
	beside = pals[0]
	# On so short a rope you do not get out to the buoys.
	slalom.show_up(mode == "board" and Map.home() and plank != "surf")
	glij.show_up(slalom.on)
	double.show_up(mode == "board" and Map.home())
	run_high = 0.0
	_peak = 0.0
	if mode == "board":
		boat.rollers = double.rollers
		boat.slides = glij
	gardens.only = story.job.get("yard", []) if game == "story" else []
	gardens.show_up(mode == "board" and not Map.home(), world.yard)
	_wear_wash(false)
	if game == "story" and story.job.has("flag"): _wear_wash(true, INF)
	order.reset()
	if not chicks.led: chicks.reset()
	jury.reset()
	course.stop()
	strijd.stop()
	way_at = 0
	var today: bool = not Map.course.is_empty() and mode == "boat" and (game == "race" or menu_open and hud.menus.page != "home")
	route_at = Map.nearest_route(Map.way[0]) if today else posmod(Map.gates[TRACKS[track].from % Map.gates.size()].i - 8, Map.route.size())
	# For testing: free riding with #plek=118 behind the web address starts at that point of the lap.
	if OS.has_feature("web") and mode == "boat" and countdown <= 0.0:
		var spot := str(JavaScriptBridge.eval("location.hash"))
		if spot.begins_with("#plek="):
			route_at = posmod(int(spot.trim_prefix("#plek=")), Map.route.size() - 5)
	if game == "jacht" and mode == "boat": route_at = Pursuit.LEVELS[pursuit.level].at
	if game == "story" and mode == "boat": route_at = story.job.at
	var a: Vector2 = Map.route[route_at]
	if today:
		a = Map.way[0]
		boat.place(a, Map.way[4] - a)
	elif game == "vrij" and mode == "boat" and not duty.aboard and vlot.home():
		# Your own raft is where you live.
		a = vlot.MID + vlot.MOOR
		route_at = Map.nearest_route(a)
		boat.place(a, Vector2(1.0, -0.12))
	else: boat.place(a, Map.route[(route_at + 3) % Map.route.size()] - a)
	next_gate = TRACKS[track].from % Map.marks().size()
	score = 0
	pending = 0
	combo = 0
	trail.clear()
	if hud:
		# What was shouted in the last game is over.
		hud.praise.clear()
		hud._message = 0.0
		hud._gain = 0.0
	astray = {}
	gear = 2
	_town = false
	_wet = a
	_dry = 0.0
	_cut = {}
	lift = 0.0
	damage = 0.0
	if mode == "boat": boat.skill = _skill()
	world.bridges.reset()
	controls.clear()
	split = NAN
	shake = 0.0
	dip = 0.0
	dip_speed = 0.0
	if mode == "boat" and game in ["vrij", "race"]:
		ghost.fetch(_key(), kind)
		if foe and game == "race":
			var all := Map.marks()
			ghost.take(foe, range(_legs() + 1).map(func(k): return all[(TRACKS[track].from + k) % all.size()]))
			if _strange(): best = 0.0
	else:
		ghost.hide()
	world.arrive(boat.pos)
	life.arrive()
	var f := Boat.dir(boat.vel_yaw)
	cam.position = Vector3(boat.pos.x - f.x * 8.0, 3.6, boat.pos.y - f.y * 8.0)


func play(race: bool) -> void:
	lesson.stop()
	if foe and (not race or (mode != "boat" or lap != foe.track if foe.has("track") else mode != "board" or plank != foe.board or tow_where != foe.place)): _no_foe()
	if _sail_to(tow_where if mode == "board" else _place_of(lap) if race else waters, "play", [race]): return
	game = ("race" if mode == "boat" else "run") if race else "vrij"
	pursuit.stop()
	duty.stop()
	if duty.aboard:
		duty.aboard = false
		_set_player()
	story.clear()
	again.clear()
	hud.chores.board = mode == "board"
	jury.reset()
	if game == "vrij": hud.chores.show_all()
	else: hud.chores.hide_now()
	hud.chores.other = Callable()
	goals.stop()
	banaan.stop()
	nat.stop()
	verstop.stop()
	kalender.stop()
	wedstrijd.stop()
	sjouw.stop()
	if game != "run" or turns.on or foe: loose = false
	if game == "run" and not turns.on and not loose:
		goals.begin(tow_where)
		hud.chores.other = goals.rows
		if not goals.open().is_empty(): hud.chores.show_all(9.0)
	if game == "vrij" and mood == "oudjaar" and world.now == "oudjaar": world.jaar.show_up(true)
	world.mood(mood if game == "vrij" else TRACKS.dag.mood if game == "race" and lap == "dag" else "dag" if loose else LIGHT[_rides % LIGHT.size()] if game == "run" and not turns.on else "dag")
	if game == "run": _rides += 1
	_set_track(lap if game == "race" else _round())
	racing = false
	countdown = 0.0
	to_start()
	_off()
	countdown = 3.0 if race else 0.0
	if game == "race" and Strijd.wanted and not foe and not turns.on:
		ghost.hide()
		strijd.begin()
	if game == "vrij":
		# First a moment to feel the boat, then the rest of the world.
		life.nature.rest = 8.0
		life.mate._rest = 30.0
	if race and mode == "board" and Map.home() and plank != "surf":
		if letters(): beside = pals[1]
		beside.begin()
	if race:
		sound.one("beep")


## The next race of the cup, wherever that is.
func play_cup() -> void:
	mode = "boat"
	lap = Cup.lap()
	if _sail_to(_place_of(lap), "play_cup", []): return
	Strijd.wanted = true
	cup.on = true
	_no_foe()
	_set_player()
	play(true)


## The blocks lie on the Wijde, and every cup ends at home.
func _podium() -> void:
	strijd.stop()
	cup.finish(func(card):
		cup.on = false
		hud.menu_open(true)
		card["buttons"] = [["Nog een cup", true, _page.bind("cup")], ["Menu", false, _main_menu]]
		hud.menus.result(card))


## From the first light to the last, always at home in Belt-Schutsloot.
func play_day(kept := {}) -> void:
	mode = "boat"
	waters = "belt"
	if _sail_to("belt", "play_day", [kept]): return
	# Not through the snow first: it is summer.
	var was := mood
	mood = "ochtend" if kept.get("sort", day.next_sort()) != "kou" else "winter"
	play(false)
	mood = was
	day.begin(kept)


## Back to where you were when the phone (or you) stopped the game.
func go_on() -> void: Verder.go(self)


func _main_menu() -> void:
	cup.on = false
	Strijd.wanted = false
	slinger.leave()
	fierljep.leave()
	mand.leave()
	helling.leave()
	bak.leave()
	koor.leave()
	steek.leave()
	_no_foe()
	TRACKS.eigen = Baan.mine()
	again.clear()
	banaan.stop()
	nat.stop()
	verstop.stop()
	kalender.stop()
	wedstrijd.stop()
	if _lent != "":
		kind = _lent
		_lent = ""
		_set_player()
	sjouw.stop()
	turns.stop()
	vlot.stop()
	_from_shed = Callable()
	hud.album.settle()
	scene.stop()
	lesson.stop()
	resting = false
	shot = {}
	started = false
	racing = false
	countdown = 0.0
	menu_open = true
	pursuit.stop()
	duty.stop()
	story.clear()
	game = "vrij"
	world.mood("dag")
	to_start()
	_page("home")


## The weather behind the menu goes along with your story: a summer evening, autumn, a night with lanterns. When the year is
## over it goes along with the real one.
func _season() -> String:
	if not vlot.home(): return "avond"
	var done: Dictionary = story.summer()
	var last := -1
	for w in Story.WEEKENDS: if done.has(w * 4 + 3): last = w
	if last == Story.WEEKENDS - 1:
		if World.december(): return "winter"
		var month: int = Time.get_date_dict_from_system().month
		return "herfst" if month in [10, 11] else "lente" if month in [3, 4, 5] else "avond"
	return "avond" if last in [14, 15, 16, 17, 18] else "lente" if last in [12, 13] else "nacht" if last == 11 else "herfst" if last >= 7 else "avond"


## Back to the page where you choose the race.
func _elsewhere() -> void:
	var page := "cup" if cup.on else "race" if mode == "boat" else "plank"
	_main_menu()
	_page(page)


func _again() -> void:
	if turns.on:
		turns.go()
		return
	if lesson.on:
		lesson.again()
		return
	pursuit.stop()
	match game:
		"story": play_job(story.now, false)
		"jacht": play_chase()
		"banaan": play_banana()
		"nat": play_fight()
		"zoek": play_hide(Map.place)
		"kalender": play_calendar(Map.place)
		"zeilen": play_sailing()
		"sjouw": play_moving(Map.place)
		_:
			if day.on: play_day()
			else: play(game != "vrij")


func _best_text() -> String:
	return Hud.clock(best) if mode == "boat" else "%d punten" % best


func _pause() -> void:
	if vlot.sitting or day.tent.on: return
	hud.album.settle()
	# Out of the evening on the board: that is the end of the job, not a break in it.
	if bom.on and game == "story" and bom.best > 0.0:
		bom.leave()
		return
	bom.leave()
	keil.leave()
	slinger.leave()
	fierljep.leave()
	mand.leave()
	helling.leave()
	bak.leave()
	koor.leave()
	steek.leave()
	if not started:
		return
	_paused()


var card_ := {}      # the pause card, to come back to after a film
func _paused() -> void:
	started = true
	Verder.note(self)
	Book.keep()
	resting = true
	radio.save()
	prizes.save()
	started = false
	hud.menu_open(true)
	var rows := [HELP[mode] if mode != "board" or plank != "surf" else "Houd je duim halverwege en zoek de lichte plek op de golf\nBlijf erop, dan gaat het touw los en surf je door\nBeide duimen tegelijk: springen, en veeg voor een truc\nVeeg ook eens op het water"]
	if game == "story": rows = [story.job.goal] + ([Story.LEARN[story.job.name]] if Story.LEARN.has(story.job.name) else [])
	elif game == "jacht" and duty.aboard: rows = ["Blijf vlak achter de vluchter of ram hem. Spring over de zeep."]
	elif game == "jacht": rows = ["Blijf uit handen van de politie. Riet, boomstammen en paling helpen."]
	elif day.on: rows = [day.line()]
	elif baan.on: rows = ["Zet je eigen racebaan uit: tik op Start hier, vaar de baan voor en tik op Finish hier. Tussen %d en %d meter." % [int(Baan.LEAST), int(Baan.MOST)]]
	elif banaan.on: rows = ["Scherpe bochten op volle vaart, dan zwiept de banaan uit. Haal iedereen weer op met je gas los."]
	elif nat.on: rows = ["Je vrienden gooien vanzelf. Blijf uit de rode ringen. Rustig varen vult de emmer, een drift vlak langs een boot of een sprong eroverheen maakt alles nat."]
	elif verstop.on: rows = ["Luister naar het gegiechel, en kijk bovenaan hoe warm je bent. Zoek ook in de zijsloten. Wie je vindt, wijst de volgende aan."]
	elif wedstrijd.on: rows = ["Recht tegen de wind in kom je nauwelijks vooruit: vaar er schuin tegenin, om en om. Dwars op de wind ga je het hardst. Vlaag? Stuur de wind in."]
	elif kalender.on: rows = ["Zes dieren, twaalf foto's. Dichtbij en langzaam is het best: wacht tot het kader groen is. Van elk dier telt je beste."]
	elif sjouw.on: rows = ["Niets staat vast. Rustig door de bocht, en wat in het water ligt hijs je op met je gas los."]
	elif game == "vrij": rows = ["Klusjes"] + chores_now().map(func(c): return "%s   %d van %d" % c)
	var extra := {"film": func(): _film(card_)} if again.ready() and film.can() else {}
	if loose and game == "run":
		card_ = {"title": "Pauze", "rows": [Sloot.RULES if letters() else "%d punten in %s. Er zit geen klok op." % [score + pending * combo, Hud.clock(race_time)], HELP[mode]], "buttons": [["Verder", true, _resume], ["Klaar", false, _all_done], ["Foto", false, _photo], ["Opties", false, func(): hud.menus.options(options, "pauze")], ["Stoppen", false, _main_menu]]}
		card_.merge(extra)
		hud.menus.result(card_)
		return
	card_ = {"title": "Pauze", "rows": rows, "buttons": [["Verder", true, _resume], ["Foto", false, _photo], ["Kaart", false, _chart.bind(_paused)], ["Opties", false, func(): hud.menus.options(options, "pauze")], ["Opnieuw", false, _again], ["Stoppen", false, _main_menu]]}
	card_.merge(extra)
	hud.menus.result(card_)


## The three small jobs: [text, done so far, how many].
func chores_now() -> Array:
	return range(3).map(func(i):
		var each: int = prizes.chore_unit(i)
		return [prizes.chore_text(i), int(prizes.chores[i][1]) * each, prizes.chore_size(i) * each])


## No clock, so you say yourself when it was enough.
## Behind the boat for the letters: no clock, but somebody wins.
func letters() -> bool: return sloot and loose or game == "story" and story.job.get("type") == "sloot"


func over_sloot(card: Dictionary) -> void:
	_bank()
	racing = false
	started = false
	sound.one("finish", 0.9)
	hud.menu_open(true)
	hud.menus.result(card)


func _all_done() -> void:
	resting = false
	_result(score, false)


func _resume() -> void:
	resting = false
	shot = {}
	controls.clear()
	hud.menus.close()
	hud.menu_open(false)
	started = true


## Everything stands still, even in the middle of a jump, and you walk round it with the camera.
func _photo() -> void:
	if shot.is_empty(): shot = {"turn": boat.yaw + 0.7, "high": 0.25, "far": (7.0 if mode == "boat" else 5.0) * (1.5 if hud.tall else 1.0)}
	hud.menus.photo(func(d: Vector2):
		shot.turn -= d.x * 0.007
		shot.high = clampf(shot.high + d.y * 0.005, 0.04, 1.35), func(k: float): shot.far = clampf(shot.far * k, 3.2, 22.0), _snap)


func _snap() -> void:
	hud.menus.stamp()
	for i in 2: await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	sound.one("click", 0.7)
	_photo()
	if not img: return
	_share(img)
	# The album gets it without the name of the game across it.
	hud.album.take(cam.global_position, cam.global_position - cam.global_basis.z * 5.0, cam.fov * (0.7 if hud.tall else 1.0), "Zelf gemaakt.")
	for i in 3: await get_tree().process_frame
	hud.album.settle()


func _share(img: Image) -> void:
	if OS.has_feature("web"):
		# The phone's own share sheet, with "save picture" in it; otherwise an ordinary download.
		JavaScriptBridge.eval("(()=>{const b=Uint8Array.from(atob('%s'),c=>c.charCodeAt(0)),f=new File([b],'weerribben.jpg',{type:'image/jpeg'});const save=()=>{const a=document.createElement('a');a.href=URL.createObjectURL(f);a.download=f.name;a.click()};if(navigator.canShare&&navigator.canShare({files:[f]}))navigator.share({files:[f]}).catch(e=>{if(e.name!='AbortError')save()});else save()})()" % Marshalls.raw_to_base64(img.save_jpg_to_buffer(0.92)), true)
	else:
		img.save_jpg("user://foto.jpg", 0.92)


## What the radio still wants from you: text and how far along.
func _to_radio() -> Array:
	var n: int = radio.open()
	if n >= radio.stations.size(): return ["", 0.0]
	var from: int = radio.stations[n - 1].points if n > 0 else 0
	return ["Nog %d punten tot %s" % [radio.stations[n].points - radio.total, radio.stations[n].station], float(radio.total - from) / (radio.stations[n].points - from)]


## "a, b en c"
static func _and(list: Array) -> String:
	return str(list[0]) if list.size() == 1 else ", ".join(list.slice(0, -1)) + " en " + str(list[-1])


func _job_done(good: bool, stars: int, value: float, why: String) -> void:
	_bank()
	pursuit.stop()
	duty.stop()
	racing = false
	started = false
	hud.menu_open(true)
	sjouw.on = false
	banaan.on = false
	nat.on = false
	var i: int = story.now
	var j: Dictionary = story.job
	sound.one("finish", 1.0 if good else 0.7)
	var gifts := []
	var kinder := ""
	if not good and not story.done.has(i):
		if story.mercy(i) < Story.KINDEST: kinder = story.comfort(why)
		story.tries[i] = story.tries.get(i, 0) + 1
		_keep("story", "tries", story.tries)
	var show := func():
		var buttons := []
		var on_: int = story.after(i)
		if good and on_ >= 0: buttons.append(["Volgende", true, play_job.bind(on_)])
		# The end of the summer: off with the raft itself.
		elif good and i >= Story.FIRST and _owned("koffer"): buttons.append(["De Koffer varen", true, func():
			_main_menu()
			_choose("boat", "koffer")
			waters = "belt"
			play(false)])
		buttons.append(["Opnieuw", not good, play_job.bind(i, false)])
		buttons.append(["Verhaal", false, func():
			_main_menu()
			_page("verhaal" if i >= Story.FIRST else "dorp")])
		var rows := [j.goal] if not good else []
		if kinder != "": rows.append(kinder)
		if good and stars < 3: rows.append("Drie sterren: %s" % Story.wish(j))
		rows.append_array(gifts)
		if not held.is_empty(): rows.append("Onderweg: %s%s" % [", ".join(held.slice(0, 3)), " en nog %d" % (held.size() - 3) if held.size() > 3 else ""])
		hud.menus.result({"title": j.name if good else why, "stars": stars if good else -1, "value": story.text(value) if good else "", "rows": rows, "radio": _to_radio(), "buttons": buttons})
	if good:
		var first: bool = not story.done.has(i)
		radio.earn(500 * stars if first else 100 * stars)
		var had: int = story.total()
		story.done[i] = maxi(stars, story.done.get(i, 0))
		_keep("story", "done", story.done)
		# What is new, one line for every place where you find it.
		var shed := []
		var roam := []
		for k in Boat.TYPES:
			var need: int = Boat.TYPES[k].get("need", 0)
			if had < need and story.total() >= need and not all_boats: shed.append(Boat.TYPES[k].name if Boat.TYPES[k].name.begins_with("De ") else Boat.TYPES[k].name.to_lower())
		if first and i == Story.FIRST + Story.Zomer.SUMMER - 1: gifts.push_front("De motor doet het! De Koffer ligt in de schuur")
		var raft: String = vlot.PIECES[i - Story.FIRST][1] if i >= Story.FIRST else ""
		if raft != "" and first: gifts.append("Op het vlot: %s" % (raft.left(1).to_lower() + raft.substr(1)))
		var choice: String = vlot.news(story.summer().size()) if first and i >= Story.FIRST else ""
		if choice != "": gifts.append(choice)
		if first and Story.Zomer.OPENS.has(j.name): roam.append(Story.Zomer.OPENS[j.name].left(1).to_lower() + Story.Zomer.OPENS[j.name].substr(1))
		if first and story.after(i) >= 0 and Story.tune(Story.JOBS[story.after(i)].part) > Story.tune(j.part): gifts.append("Ome Geert heeft je motor opgevoerd")
		for q in MOODS:
			if had < q[2] and story.total() >= q[2] and not all_boats: roam.append(str(q[1]).to_lower())
		for where in Craft.PARTS:
			for k in Craft.PARTS[where]:
				var p: Dictionary = Craft.PARTS[where][k]
				if had < p.need and story.total() >= p.need and not all_boats: shed.append(str(p.name).to_lower())
		for p in PAINTS:
			if had < p.need and story.total() >= p.need: shed.append("verf " + p.name)
		if roam: gifts.append("Nieuw in Vrij varen: %s" % _and(roam))
		if shed: gifts.append("Nieuw in de schuur: %s" % _and(shed))
		menu_open = true
		# The summer: look at what the raft has got.
		var grow := func(then: Callable): vlot.reveal(i - Story.FIRST, story.summer(), j.raft.duplicate(), then)
		var last := func(): scene.begin(j.film, func():
			world.mood("nacht" if j.film != "jaar" else "avond")
			to_start()
			show.call())
		var then: Callable = last if j.has("film") else show
		hud.menus.talk(j.after, then if i < Story.FIRST else grow.bind(then), "Gelukt!")
	else: show.call()


## Weather for sailing around, and the stars that bring it.
const OUTINGS := [["dag", "Een hele dag"], ["vrij", "Vrij varen"], ["banaan", "De banaan"], ["nat", "Het watergevecht"], ["zoek", "Verstoppertje"], ["kalender", "De kalender"], ["zeilen", "De zeilwedstrijd"], ["sjouw", "De verhuizing"], ["mand", "De luchtballon"], ["gitaar", "Gitaar bij het vuur"], ["bak", "De barbecue"], ["koor", "Het beestenkoor"], ["steek", "Het steekspel"], ["fierljep", "Fierljeppen"], ["kamp", "De waterspelen"]]
## The same on cards: a line about each, the colour and the picture.
const OUTING_CARDS := {
	"dag": ["Met je vrienden, tot het vuur", Color(0.62, 0.40, 0.12), "dag"],
	"vrij": ["In vijf dorpen, bij elk weer", Color(0.28, 0.42, 0.20), "vrij"],
	"banaan": ["Gooi ze er alle vier af", Color(0.80, 0.52, 0.08), "banaan"],
	"nat": ["Vier boten, en een emmer ballonnen", Color(0.10, 0.44, 0.66), "nat"],
	"zoek": ["Hoor je dat? Iemand giechelt", Color(0.36, 0.46, 0.10), "zoek"],
	"zeilen": ["Om de boeien, tegen de wind in", Color(0.12, 0.34, 0.52), "zeilen"],
	"kalender": ["Zes dieren op de foto. Sst!", Color(0.10, 0.42, 0.34), "kalender"],
	"sjouw": ["Een piano achter je boot", Color(0.62, 0.26, 0.20), "sjouw"],
	"gitaar": ["Speel zo dat iedereen meezingt", Color(0.52, 0.26, 0.10), "gitaar"],
	"bak": ["Goudbruin, en niet voor de eend", Color(0.60, 0.20, 0.12), "bak"],
	"koor": ["Kwak, boe, woef, bè. En nu jij", Color(0.40, 0.24, 0.46), "koor"],
	"mand": ["Broodjes gooien, van boven", Color(0.72, 0.32, 0.10), "mand"],
	"fierljep": ["Over de sloot. Of erin", Color(0.30, 0.44, 0.14), "fierljep"],
	"steek": ["Stoot ze van hun plank", Color(0.12, 0.42, 0.40), "steek"],
	"kamp": ["Zeven spelletjes, één beker", Color(0.16, 0.28, 0.58), "kamp"]}
const MOODS := [["dag", "Overdag", 0], ["avond", "Avondzon", 3], ["lente", "Lente", 5], ["mist", "Mist", 7], ["nacht", "Nacht", 12], ["storm", "Storm", 18], ["herfst", "Herfst", 22], ["winter", "Winter", 25], ["kerstnacht", "Kerstnacht", 32], ["oudjaar", "Oudejaarsnacht", 40]]


func _mood_open(which: String) -> bool:
	return all_boats or which == "oudjaar" and Jaar.season() or which == "winter" and World.december() or MOODS.any(func(q): return q[0] == which and q[2] <= story.total())


func _next_mood() -> String:
	for q in MOODS:
		if not _mood_open(q[0]): return " %s krijg je bij %d sterren." % [q[1], q[2]]
	return ""


func _owned(which: String) -> bool:
	return all_boats or (story.summer_over() if Boat.TYPES[which].has("summer") else story.total() >= Boat.TYPES[which].get("need", 0))


## Your shift with the police is over.
func _off_duty() -> void:
	_bank()
	started = false
	sound.one("finish", 0.8)
	var n: int = duty.count
	var limits: Array = Pursuit.LEVELS.dienst.times
	var stars := 0
	for k in limits:
		if n >= k: stars += 1
	radio.earn(duty.points)
	var better: bool = n > jacht_times.get("dienst", 0.0)
	if better:
		jacht_times.dienst = float(n)
		_keep("jacht", "times", jacht_times)
	if stars > jacht_medals.get("dienst", 0):
		jacht_medals.dienst = stars
		_keep("jacht", "medals", jacht_medals)
		prizes.most("jacht", _chase_stars())
	hud.menu_open(true)
	hud.menus.result({"title": "Nieuw record!" if better else "Dienst erop!", "stars": stars, "value": "%d aangehouden" % n, "rows": ["%d punten" % (duty.points + score), "Nog %d tot de volgende ster" % (limits[stars] - n) if stars < 3 else "\"Brigadier Wouter wil zijn pet terug.\""], "radio": _to_radio(), "buttons": [["Nog een keer", true, play_chase], ["Menu", false, _main_menu]]})


## The police has you: end of the chase.
func _caught(_yes: bool) -> void:
	shake = 0.8
	sound.one("finish", 0.55, 0.8)
	if game == "story":
		_bank()
		story.note("gepakt")
		return
	if game == "vrij":
		var near: Array = pursuit.units.filter(func(u): return not u.block)
		near.sort_custom(func(a, b): return a.pos.distance_squared_to(boat.pos) < b.pos.distance_squared_to(boat.pos))
		var at: Vector2 = near[0].pos if not near.is_empty() else boat.pos + Boat.dir(boat.yaw + PI * 0.5) * 4.0
		_end_free()
		life.nabbed(pursuit.stars, at, near[0].yaw if not near.is_empty() else boat.yaw)
		return
	_chase_over(false)


## The chase in free sailing is over: you keep what you earned on the way.
func _end_free() -> void:
	score += int(pursuit.points)
	radio.earn(int(pursuit.points))
	pursuit.points = 0.0
	pursuit.on = false
	pursuit.stop.call_deferred()


## Shaken off once more; the third time you have escaped.
func _shook() -> void:
	jacht_skill[kind] = jacht_skill.get(kind, 0) + 1
	_keep("jacht", "skill", jacht_skill)
	var had: int = boat.skill
	if mode == "boat": boat.skill = _skill()
	_on_event("Afgeschud!", 400)
	cheer = 2.4
	punch = 1.0
	var goal : bool = game == "jacht" and not Pursuit.LEVELS[pursuit.level].has("drops")
	hud.praise.praise("Afgeschud!", "%d van de %d" % [pursuit.shakes, Pursuit.NEED] if goal else "+%d" % pursuit.prize, Color(0.16, 0.60, 0.52), 80)
	hud.say("Je truc wordt beter!" if boat.skill > had else "Even rustig varen", TRICK_OF[like()] if boat.skill > had else "Straks komen ze terug")
	if game == "vrij":
		hud.say("Ontsnapt!", "Ze geven het op. Voor nu")
		sound.one("finish", 1.0)
		prizes.add("vrij_los")
		_end_free()
		life.loose()
		return
	if goal and pursuit.shakes >= Pursuit.NEED:
		pursuit.on = false
		sound.one("finish", 1.0)
		_chase_over(true)


func _skill() -> int:
	var n: int = jacht_skill.get(kind, 0)
	return 3 if n >= 25 else 2 if n >= 10 else 1 if n >= 3 else 0


func _chase_over(won: bool) -> void:
	_bank()
	started = false
	var lv: String = pursuit.level
	var drops: bool = Pursuit.LEVELS[lv].has("drops")
	var t: float = pursuit.dropped if drops else pursuit.time
	var stars: int = mini(pursuit.shakes, 3)
	if drops: stars = Pursuit.LEVELS[lv].times.filter(func(k): return t >= k).size()
	radio.earn(int(pursuit.points))
	var better := false
	if drops:
		better = t > jacht_times.get(lv, 0.0)
		if better:
			jacht_times[lv] = t
			_keep("jacht", "times", jacht_times)
	elif won:
		better = not jacht_free.has(lv) or t < jacht_free[lv]
		if better:
			jacht_free[lv] = t
			_keep("jacht", "free", jacht_free)
	var opened := ""
	if stars > jacht_medals.get(lv, 0):
		var closed: Array = Pursuit.LEVELS.keys().filter(func(k): return not _chase_open(k))
		jacht_medals[lv] = stars
		_keep("jacht", "medals", jacht_medals)
		for k in closed:
			if _chase_open(k): opened = Pursuit.LEVELS[k].name
		prizes.most("jacht", _chase_stars())
	var rows := ["%d punten, %d blokkades, %d keer Wouter overboord" % [int(pursuit.points) + score, pursuit.blocks_passed, pursuit.wouter.thrown]]
	if opened != "": rows.append("Nieuw niveau: %s!" % opened)
	elif won: rows.append("Nieuw record!" if better else "Je record is %s" % Hud.clock(jacht_free[lv]))
	elif drops and stars < 3: rows.append("Nog %d tot de volgende ster" % ceili(Pursuit.LEVELS[lv].times[stars] - t))
	elif drops: rows.append("\"Papieren graag. En een servetje, u ruikt naar vis.\"")
	elif pursuit.motor_off: rows.append("Wouter zette je motor uit. Slinger of spring hem eraf!")
	elif pursuit.open > 0.5: rows.append("Ze haalden je in op open water. Zoek een slootje op!")
	else: rows.append("Ze lagen te lang naast je. Blijf varen en sla af!")
	hud.menu_open(true)
	hud.menus.result({"title": "Ontsnapt!" if won else "Nieuw record!" if better else "Gepakt!", "stars": stars, "value": "%d bezorgd" % int(t) if drops else Hud.clock(t) if won else "%d van %d afgeschud" % [pursuit.shakes, Pursuit.NEED], "rows": rows, "radio": _to_radio(), "buttons": [["Nog een keer", true, play_chase], ["Menu", false, _main_menu]]})


# --- Lost, stranded or sunk: back to good water --------------------------------

## Metres to the edge of the map.
func _to_edge(p: Vector2) -> float:
	var a := p - Map.origin
	var b := Map.origin + Map.size - p
	return minf(minf(a.x, a.y), minf(b.x, b.y))


func _watch(dt: float) -> void:
	if not boat.on_land and not boat.airborne and boat.bank < -1.8: _wet = boat.pos
	if boat.on_land: _dry += dt * (0.1 if Map.icy(boat.pos) else 1.0)
	elif not boat.airborne: _dry = 0.0
	_moo = maxf(0.0, _moo - dt)
	if boat.on_land and mode == "boat" and _moo <= 0.0 and not boat.airborne and fmod(boat.time, 0.25) < dt and world.cows_near(boat.pos) > 0:
		_moo = 9.0
		var wool: bool = World._sheep(Vector3(boat.pos.x, 0, boat.pos.y))
		sound.one("bee" if wool else "boe", randf_range(0.9, 1.15), 0.8)
		if game == "vrij" and boat.speed > 3.0: _on_event("Schapen aan de kant" if wool else "Koeien aan de kant", 60)
	# Going nowhere for four seconds: help out.
	damage = maxf(0.0, damage - dt / 45.0)
	_still += dt
	if boat.pos.distance_to(_spot_was) > 3.5:
		_spot_was = boat.pos
		_still = 0.0
	if boat.hold >= 0.0: _still = 0.0
	if _still > 4.0 and not boat.brake and not (mode == "boat" and boat.anchored) and life.police.holding <= 0.0:
		_still = 0.0
		_lift_out("vast")
	elif _to_edge(boat.pos) < 40.0 and (Map.origin + Map.size * 0.5 - boat.pos).dot(Boat.dir(boat.vel_yaw)) < 0.0: _lift_out("rand")
	elif _dry > (9.0 if boat.type.has("land") else 3.2): _lift_out("land")


## A hard blow against another boat: the first ones make a leak, then you go down. A leak heals while you sail.
func leak() -> void:
	if not astray.is_empty() or mode != "boat": return
	damage += 0.45 * boat.type.get("soft", 1.0)
	shake = maxf(shake, 0.9)
	_blow_water(0.7)
	if damage > 1.0:
		damage = 0.0
		_lift_out("zink")
	else: hud.say("Lek!", "Je maakt water. Nog zo\'n klap en je zinkt" if damage > 0.6 else "Een deuk erin. Pas op met andere boten")


## why: "rand" the edge of the map, "land" too long on the grass, "zink" sunk.
func _lift_out(why: String) -> void:
	if not astray.is_empty() or mode != "boat" or not started: return
	var to := _wet
	if why == "rand":
		var inward : Vector2 = (Map.origin + Map.size * 0.5 - boat.pos).normalized()
		var c := -1
		# Rather on open water than in a ditch that is hardly wider than the boat.
		for room in [3.5, 0.0]:
			for step in 8:
				if c >= 0: break
				c = Pursuit.Nav.afloat(boat.pos + inward * (70.0 + 30.0 * step), 8)
				if c >= 0 and Map.water_distance(Pursuit.Nav.place(c)) > -room: c = -1
		to = Pursuit.Nav.place(c) if c >= 0 else Map.route[Map.nearest_route(boat.pos)]
	if why == "vast" or to == Vector2.ZERO or to.distance_to(boat.pos) > 400.0 and why != "rand": to = Map.route[Map.nearest_route(boat.pos)]
	# Look along the water, as much as possible the way you were going; from the edge back into the map.
	var way := Boat.dir(boat.vel_yaw)
	if why == "rand": way = (Map.origin + Map.size * 0.5 - to).normalized()
	elif racing:
		var r := Map.nearest_route(to)
		way = (Map.route[(r + 4) % Map.route.size()] - to).normalized()
	var best := way
	var most := -INF
	for i in 24:
		var d := Vector2.from_angle(i * TAU / 24.0)
		var free := 0.0
		while free < 40.0 and Map.water_distance(to + d * (free + 4.0)) < -1.4: free += 4.0
		var v := free + 16.0 * d.dot(way)
		if v > most:
			most = v
			best = d
	astray = {"t": 0.0, "why": why, "from": boat.pos, "to": to, "way": best, "y": boat.y}
	_dry = 0.0
	boat.boost = 0.0
	boat.brake = false
	_bank()
	hud.say({"rand": "Hier houdt de kaart op", "land": "Dit is een weiland", "zink": "Gezonken!", "vast": "Vastgelopen"}[why], {"rand": "Terug naar het water dat je kent", "vast": "Een duwtje van de buurman", "land": "Een boot hoort in het water", "zink": ["Rustig aan met andere boten", "Dat was een zeilles", "Je telefoon ligt op de bodem"].pick_random()}[why])
	sound.one("whoosh" if why != "zink" else "splash", 0.6, 0.9)
	if why == "zink":
		shake = 1.0
		_blow_water(1.0)


## First the camera goes up (or the boat goes down), then the boat glides back, and you sail on.
func _bring_back(dt: float) -> void:
	var a: Dictionary = astray
	a.t += dt
	boat.time += dt
	var one: float = 1.3 if a.why == "zink" else 0.8
	if a.t < one:
		if a.why == "zink": boat.y = a.y - 2.6 * smoothstep(0.1, 1.0, a.t / one)
		else: boat.pos += Boat.dir(boat.vel_yaw) * 4.0 * dt
		a.from = boat.pos
		boat.speed = move_toward(boat.speed, 0.0, 26.0 * dt)
		return
	var f := smoothstep(0.0, 1.0, (a.t - one) / 0.9)
	var was: Vector2 = boat.pos
	boat.pos = a.from.lerp(a.to, f)
	cam.position += Vector3(boat.pos.x - was.x, 0, boat.pos.y - was.y)
	boat.yaw = lerp_angle(boat.yaw, atan2(-a.way.x, -a.way.y), 1.0 - exp(-7.0 * dt))
	boat.vel_yaw = boat.yaw
	boat.y = 5.0 * sin(PI * f)
	if f < 1.0: return
	astray = {}
	boat.place(a.to, a.way, 9.0)
	boat.immune = 1.2
	route_at = Map.nearest_route(boat.pos)
	trail.clear()
	pursuit.grip = minf(pursuit.grip, 0.4)
	_blow_water(0.6)


# --- Short cuts ----------------------------------------------------------------

## Off the lap through a ditch and back on it further along: that is worth something.
func _shortcut(dt: float) -> void:
	_cut_rest = maxf(0.0, _cut_rest - dt)
	if boat.airborne and _cut_rest <= 0.0:
		for r in Map.near(boat.pos, "ramp"):
			if r.has("cut") and (boat.pos - r.p).dot(r.d) > 2.0:
				_cut_rest = 6.0
				boat.boost = maxf(boat.boost, 2.2)
				_on_event("Binnendoor!", 300)
	var n := Map.route.size()
	var i := Map.nearest_route(boat.pos)
	var gap: float = boat.pos.distance_to(Map.route[i])
	if gap < 7.0:
		if _cut.has("off"):
			var won := posmod(i - int(_cut.at), n) * Map.route[0].distance_to(Map.route[1])
			if won < n * 2.0 and won > _cut.far + 45.0 and _cut.far < 260.0:
				_cut_rest = 6.0
				boat.boost = maxf(boat.boost, 2.2)
				_on_event("Afgesneden!", 300)
				hud.praise.praise("Afgesneden!", "%d meter korter" % int(won - _cut.far))
		_cut = {"at": i, "far": 0.0}
	elif not _cut.is_empty():
		_cut.far += boat.speed * dt
		if gap > 14.0: _cut.off = true


func _notification(what: int) -> void:
	if not hud or not OS.has_feature("web"):
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		away = true
		_pause()
		Book.write()
		sound.hush()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		away = false


func _physics_process(dt: float) -> void:
	_remember()
	if not started:
		boat.time += dt
		life.step(dt, false)
		bom.step(dt)
		keil.step(dt)
		slinger.step(dt)
		fierljep.step(dt)
		mand.step(dt)
		helling.step(dt)
		band.step(dt)
		knal.step(dt)
		bak.step(dt)
		koor.step(dt)
		steek.step(dt)
		day.idle(dt)
		if game == "story" and day.tent.on: day.tent.step(dt)
		return
	if countdown > 0.0:
		var number := ceili(countdown)
		countdown -= dt
		boat.time += dt
		if countdown > 0.0 and ceili(countdown) < number:
			sound.one("beep")
		if countdown <= 0.0:
			sound.one("go")
			life.clock = 0.0
			if game == "jacht" and duty.aboard: duty.start()
			elif game == "jacht": pursuit.start(Pursuit.LEVELS[pursuit.level].from)
			if game == "story": story.go()
			boat.speed = boat.type.cruise * 0.6
			hud.say("Varen!" if mode == "boat" else "Gaan!", "Over het gras mag ook" if mode == "board" and not Map.home() else "")
			if mode == "board":
				boat.tow_speed = 5.0
				_blow_water(0.45)
				racing = game == "run"
		return
	if not astray.is_empty():
		life.step(dt, false)
		pursuit.hold(dt)
		_bring_back(dt)
		return
	_read_controls()
	lesson.step(dt)
	if not started: return
	world.bridges.step(dt, boat, world.people.folk)
	_noted -= dt
	if _noted <= 0.0:
		_noted = 4.0
		Verder.note(self)
	life.step(dt, true)
	toss.step(dt, pursuit.units)
	vissen.step(dt, self)
	_throttle(dt)
	shower.step(dt)
	# Not in a lesson: the message would stay unseen, and the first animal on the card deserves better.
	if game != "race" and mode == "boat" and not duty.aboard and not pursuit.on and not lesson.on: life.nature.step(dt, boat, life.birds.groups)
	boat.step(dt)
	_still_wanted(dt)
	if mode == "board":
		_peak = maxf(_peak, boat.y) if boat.airborne else 0.0
		slalom.step(boat)
		if glij.on and not _glij_told and prizes.counts.get("glij", 0.0) < 1.0 and glij.rails.any(func(r): return r[0].distance_to(boat.pos) < 62.0 and (r[0] - boat.pos).dot(r[1]) > 30.0):
			_glij_told = true
			hud.say("Glijbaan!", "Vaar ertegenop, links of rechts. En veeg als je erop staat")
		double.step(boat)
		gardens.step(boat)
		if boat.rail > 0.0 and not _on_rail: sound.one("krat", 1.6, 0.6)
		_on_rail = boat.rail > 0.0
		goals.step(dt, boat.airborne, score, combo)
		if game == "run": again.record(boat)
	else:
		world.ijs.step(dt, boat)
		if _filmed(): again.record(boat)
	pursuit.step(dt)
	duty.step(dt)
	if banaan.on:
		banaan.step(dt, boat)
		if game == "banaan" and banaan.left <= 0.0 and not boat.airborne:
			_banana_over()
			return
	if nat.on:
		nat.step(dt, boat)
		if game == "nat" and nat.left <= 0.0 and not boat.airborne:
			_fight_over()
			return
	if verstop.on:
		verstop.step(dt, boat)
		if verstop.done() and not boat.airborne:
			_all_found()
			return
	if wedstrijd.on:
		wedstrijd.step(dt, boat)
		if wedstrijd.done() and not boat.airborne:
			_sailed()
			return
	if kalender.on:
		kalender.step(dt, boat)
		if course.on: course.step(dt, boat.pos)
		if kalender.done() and not boat.airborne:
			_printed()
			return
	if sjouw.on:
		sjouw.step(dt, boat)
		if game == "sjouw" and sjouw.there(boat):
			_moved()
			return
	if _to_lock():
		if not course.on: course.begin(life.Sluis.at(Map.LOCK_LONG * 0.5, 0.0))
		course.step(dt, boat.pos)
	strijd.step(dt)
	if game == "story":
		story.step(dt)
		if course.on: course.step(dt, boat.pos)
	if not started: return
	prizes.step(dt, boat)
	jury.step(dt)
	if mode == "boat":
		if game == "vrij":
			life.passage.step(boat.pos)
			day.step(dt)
			baan.step(dt)
			order.step(dt)
			chicks.step(dt)
			if course.step(dt, boat.pos):
				course.stop()
				sound.one("bank", 1.0, 0.8)
				if day.on or order.state != "" or chicks.state != "": pass
				elif life.guests.state == "on": hud.say("Je bent er!", "Leg rustig aan, dan stapt iedereen uit")
				else: hud.say("Je bent er!", "Tik op het kaartje voor een nieuwe pin")
		if not started: return
		_watch(dt)
		_shortcut(dt)
		route_at = Map.nearest_route(boat.pos, route_at)
		if game == "race": _race(dt)
	elif racing:
		beside.step(dt)
		_run(dt)
	elif day.on: day.step(dt)
	if combo > 0 and not boat.airborne:
		combo_left -= dt
		if combo_left <= 0.0:
			_bank()


## Steps from beautiful to quick: [sharpness, detail, banks in the water].
const STEPS := [[1.0, 0, true], [0.92, 0, false], [0.80, 1, false], [0.70, 1, false], [0.62, 2, false]]


func _quality(n: int) -> void:
	step_ = clampi(n, 0, STEPS.size() - 1)
	sharp = STEPS[step_][0]
	if world.plants:
		world.detail(STEPS[step_][1])
		world.mirror(STEPS[step_][2])
	_layout()


## Three seconds in a row below about 42 pictures a second: one step quicker. If two steps change nothing (a phone that
## saves its battery never draws more than 30), go back and leave it.
func _keep_up(dt: float) -> void:
	if options.beeld > 0.0 or _enough or not started or away or countdown > 0.0 or dt > 0.25:
		_slow = 0.0
		return
	_pace = lerpf(_pace, dt, 0.02)
	_slow = maxf(0.0, _slow + (dt if dt > 0.024 else -2.0 * dt))
	if _slow < 3.0: return
	_slow = 0.0
	_vain = _vain + 1 if _was > 0.0 and _pace > _was * 0.94 else 0
	if _vain >= 2:
		_enough = true
		_quality(step_ - 2)
		return
	_was = _pace
	if step_ + 1 < STEPS.size(): _quality(step_ + 1)
	else: _enough = true


## The loading page (shell.html) goes away once there is really something to see.
func _shown() -> void:
	if not OS.has_feature("web"):
		ready_.look()
		return
	await get_tree().process_frame
	ready_.boats()
	ready_.look()
	ready_.all()
	# The paint is mixed behind the loading page. Only a slow machine needs more than a moment; what is left follows in the menu.
	var since := Time.get_ticks_msec()
	while ready_.wet() and Time.get_ticks_msec() - since < 8000:
		ready_.paint(4)
		await get_tree().process_frame
	for i in 4: await get_tree().process_frame
	JavaScriptBridge.eval("window.spelKlaar&&spelKlaar()")


## The screen and the boat do not tick together: what is drawn lies between the last two ticks, or it stutters.
func _remember() -> void:
	_then = [boat, boat.pos, boat.y, boat.yaw, boat.vel_yaw, boat.trick, boat.trick_t, boat.get("tow_pos"), boat.get("tow_yaw"), boat.time]
	var others := []
	for b in life.traffic.boats:
		if b.node: others.append([b, b.pos, b.yaw])
	for b in pursuit.units + [life.police, life.fisher] + ([duty.it] if duty.it else []): others.append([b, b.pos, b.yaw])
	_then.append(others)


func _process(dt: float) -> void:
	if _then.is_empty() or _then[0] != boat or not started or countdown > 0.0 or not is_physics_processing():
		_show(dt)
		return
	var k := Engine.get_physics_interpolation_fraction()
	var real := [boat.pos, boat.y, boat.yaw, boat.vel_yaw, boat.trick_t, boat.get("tow_pos"), boat.get("tow_yaw"), boat.time]
	var near: bool = _then[1].distance_to(boat.pos) < 3.0
	if near:
		boat.pos = _then[1].lerp(boat.pos, k)
		boat.y = lerpf(_then[2], boat.y, k)
		boat.yaw = lerp_angle(_then[3], boat.yaw, k)
		boat.vel_yaw = lerp_angle(_then[4], boat.vel_yaw, k)
		boat.time = lerpf(_then[9], boat.time, k)
		if boat.trick == _then[5] and boat.trick_t > _then[6]: boat.trick_t = lerpf(_then[6], boat.trick_t, k)
		if _then[7] != null and mode == "board":
			boat.tow_pos = _then[7].lerp(boat.tow_pos, k)
			boat.tow_yaw = lerp_angle(_then[8], boat.tow_yaw, k)
	var back := []
	for o in _then[10]:
		var b = o[0]
		if not is_same(b, null) and (b is Dictionary or is_instance_valid(b)) and o[1].distance_to(b.pos) < 3.0:
			back.append([b, b.pos, b.yaw])
			b.pos = o[1].lerp(b.pos, k)
			b.yaw = lerp_angle(o[2], b.yaw, k)
	var who = boat
	_show(dt)
	for o in back:
		o[0].pos = o[1]
		o[0].yaw = o[2]
	if near and who == boat:
		boat.pos = real[0]
		boat.y = real[1]
		boat.yaw = real[2]
		boat.vel_yaw = real[3]
		boat.trick_t = real[4]
		boat.time = real[7]
		if mode == "board":
			boat.tow_pos = real[5]
			boat.tow_yaw = real[6]


func _show(dt: float) -> void:
	if show.on: show.step(dt, boat)
	if again.on:
		var was: int = again.shot
		again.step(dt, boat)
		if again.on and again.film:
			if again.shot != was: trail.clear()
			hud.menus.clip_show([again.shot != again.END, again.shot == again.SIDE, again.shot == again.END])
			match again.moment():
				"up": sound.one("whoosh", 0.8 if again.shot == again.SIDE else 1.0, 0.7)
				"down":
					sound.one("splash", 0.8 if again.shot == again.SIDE else 1.0, 0.9)
					if again.shot == again.PHONE and not again.helm:
						for k in 3: get_tree().create_timer(0.12 + 0.17 * k).timeout.connect(func(): sound.one("brabbel_" + "oeo"[k], [1.25, 1.5, 0.95][k], 0.7))
	if OS.has_feature("web"):
		_keep_up(dt)
	var board := mode == "board"
	_trail()
	world.update(boat, trail, next_gate if not board and (racing or countdown > 0.0) else -1)
	boat_node.position = Vector3(boat.pos.x, boat.y, boat.pos.y)
	boat_node.rotation.y = boat.yaw
	var slip: float = boat.slip
	var steer: float = boat.steer
	# The bow rises with speed and on slopes.
	var pitch: float = clampf(boat.vy * 0.05, -0.35, 0.45) if boat.airborne else 0.03 + 0.05 * boat.speed / 28.0
	var spin := Vector3.ZERO
	if boat.trick != "":
		spin = boat.tricks[boat.trick][1] * boat.trick_t * TAU
	elif boat.small != "": spin = boat.tricks[boat.small][1] * 0.55 * sin(PI * boat.small_t)
	if board:
		# Broken off by a jump: the rest of the turn runs out in the air.
		_flat_yaw = boat.skim_yaw() if boat.skim != "" else wrapf(_flat_yaw, -PI, PI) * exp(-12.0 * dt)
		spin.y += _flat_yaw
	if boat.immune <= 0.0 and boat.trick != "": _tumble = spin
	_tumble_t += dt
	if _tumble_t < 1.2:
		# Not all the way round: it slaps on the water and rocks until it lies right again.
		var left := exp(-4.5 * _tumble_t) * cos(9.0 * _tumble_t)
		spin = Vector3(wrapf(_tumble.x, -PI, PI), wrapf(_tumble.y, -PI, PI), wrapf(_tumble.z, -PI, PI)) * left
	var lean: float = 0.0 if boat.airborne else -(boat.edge * 0.62 if board else steer * boat.type.lean)
	if not board and boat.type.has("sail"):
		lean += boat.heel
		zeil.update(dt, boat)
	# 0 when slow, 1 flat out. Everything that shows speed hangs on this.
	var pace: float = boat.tow_speed * 1.12 if board else boat.speed
	var fast := smoothstep(9.0, 31.0, pace) if started and countdown <= 0.0 else 0.0
	pull_away = lerpf(pull_away, clampf((pace - last_speed) / maxf(dt, 0.001), -8.0, 12.0), 1.0 - exp(-3.0 * dt))
	last_speed = pace
	var floating: float = 0.0 if boat.airborne or boat.on_land else 1.0
	beat += dt * (3.0 + 0.30 * pace)
	var chop := (sin(beat) + 0.6 * sin(beat * 1.73 + 1.0)) * fast * floating
	var k := 1.0 - exp(-10.0 * dt)
	body.set_meta("pitch", lerpf(body.get_meta("pitch", 0.0), pitch, k))
	body.set_meta("lean", lerpf(body.get_meta("lean", 0.0), lean, k))
	body.rotation = Vector3(body.get_meta("pitch") + spin.x + 0.030 * chop, spin.y, spin.z + body.get_meta("lean") + 0.022 * fast * floating * sin(beat * 0.61))
	var pull := -170.0 * dip - 13.0 * dip_speed
	dip_speed += pull * minf(dt, 0.03)
	dip += dip_speed * minf(dt, 0.03)
	# Rollers in a storm: the boat lies the way the water does.
	var tip_ := Vector2.ZERO
	if Map.swell > 1.0 and floating > 0.0 and Map.rough(boat.pos) > 0.0:
		var f_ := Boat.dir(boat.yaw)
		var s_ := Vector2(-f_.y, f_.x)
		tip_ = Vector2(Map.wave(boat.pos + f_ * 2.2, boat.time) - Map.wave(boat.pos - f_ * 2.2, boat.time), Map.wave(boat.pos + s_ * 1.1, boat.time) - Map.wave(boat.pos - s_ * 1.1, boat.time)) / Vector2(4.4, 2.2)
	_tip = _tip.lerp(tip_, 1.0 - exp(-7.0 * dt))
	body.rotation += Vector3(atan(_tip.x) * 1.15, 0, atan(_tip.y) * 1.15)
	body.position.y = dip + 0.055 * chop - 0.30 * damage
	_rise(dt)
	body.rotation.z += 0.16 * damage * (0.7 + 0.3 * sin(boat.time * 2.3))
	fluff.emitting = started and boat.in_reeds and boat.speed > 3.0
	# Sliding or edging throws a sheet of water to the outside.
	var moving: bool = (started and countdown <= 0.0 or show.on) and boat.speed > 4.0
	spray.emitting = moving and not boat.airborne and not boat.on_land and not (board and boat.deck > 0.0)
	spray.direction = Vector3(clampf(slip * 3.2, -1.6, 1.6), 1.0, 0.7)
	spray.initial_velocity_max = 4.0 + 6.0 * minf(absf(slip), 0.8)
	spray.scale_amount_max = 1.4 + 1.6 * minf(absf(slip), 0.8)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		bow[i].emitting = moving and not board and floating > 0.0 and boat.speed > 13.0
		# The outside of the turn throws up the most water.
		bow[i].direction = Vector3(side * 1.2, 0.8 + 0.5 * fast, 0.5)
		bow[i].initial_velocity_max = 2.0 + 4.5 * fast * (1.0 + 0.8 * maxf(0.0, side * slip))
	_move_crew(dt, fast, floating)
	var overboard := doll.update(dt, boat.time, crew.global_transform * (crew.who.now.hip as Vector3))
	if board and not overboard and not crew.who.visible and up >= 1.0: up = 0.3      # back at the handle after a fall
	crew.who.visible = not overboard
	if crew.bottle and overboard: crew.bottle.visible = false
	var turn_rate := angle_difference(_yaw_was, boat.vel_yaw) / maxf(dt, 0.001)
	_yaw_was = boat.vel_yaw
	# Thrown to the outside of the turn, and it slides down when the boat lies over.
	crate.update(dt, clampf(turn_rate * boat.speed * 0.30, -14.0, 14.0) - 9.8 * sin(clampf(body.rotation.z, -0.6, 0.6)) if boat.trick == "" else 0.0, boat.vy, boat.airborne)
	if board:
		_place_tow()
	lamp.update(dt)
	cup.update(dt, boat.time)
	strijd.update(dt, boat.time, Vector3(boat.pos.x, boat.y + 1.0, boat.pos.y))
	if workshop.on and not menu_open: workshop.leave()
	workshop.update(dt)
	ready_.work(dt)
	Book.tick(dt, not started or absf(boat.speed) < 3.0 and mode == "boat")
	life.update(dt)
	hond.update(dt)
	gans.update(dt)
	sky.update(dt)
	vissen.update(dt, boat.time, boat)
	banaan.update(dt, boat)
	nat.update(dt, boat)
	verstop.update(dt, boat)
	wedstrijd.update(dt, boat)
	kalender.update(dt)
	if mode == "boat" and boat.type.has("sail"): _windy()
	# The first time in the canoe: how to paddle. Until you have found the rhythm yourself.
	if started and _oars_told < 2 and mode == "boat" and boat.type.has("oars") and countdown <= 0.0 and not menu_open:
		if boat.stroke > 0.6: _oars_told = 2
		elif _oars_told == 0 and boat.time > 3.0 and hud._message <= 0.0:
			_oars_told = 1
			hud.say("Peddelen maar", "Tik links en rechts om en om, op de maat")
	sjouw.update(dt, boat)
	world.jaar.update(dt, boat.time, boat, started and game == "vrij" and countdown <= 0.0)
	if absf(boat.speed) < 5.0 and hud.album.waiting(): hud.album.settle()
	beside.update(dt)
	slalom.update(dt, boat.time)
	double.update(boat.time, world)
	gardens.update(dt)
	_flap(dt)
	world.ijs.update(dt, boat.time, boat)
	fire.update(dt)
	band.update()
	knal.update()
	bak.update(dt)
	koor.update(dt)
	steek.update(dt)
	day.other.update(dt, boat.time, Vector3(boat.pos.x, boat.y + 1.0, boat.pos.y))
	bom.offer(dt)
	bom.update(dt)
	baan.update()
	keil.offer(dt)
	keil.update(dt)
	slinger.offer(dt)
	slinger.update(dt)
	fierljep.offer(dt)
	fierljep.update(dt)
	mand.offer(dt)
	mand.update(dt)
	helling.offer(dt)
	steek.offer(dt)
	helling.update(dt)
	day.tent.update(dt)
	if course.on and not started: course.work(boat.pos, 7.0)
	if menu_open:
		# In the menu nobody sails between you and the camera.
		for b in life.traffic.boats:
			if b.node and Vector2(cam.position.x, cam.position.z).distance_to(b.pos) < 13.0: b.node.visible = false
	prizes.update(boat.time, boat.pos, not board)
	var eye := Vector3(boat.pos.x, boat.y + 1.0, boat.pos.y)
	pursuit.update(dt, boat.time, eye)
	for u in pursuit.units:
		# The camera would be in the middle of this one.
		if u.has_meta("inside"): u.remove_meta("inside")
		if u.visible and cam.position.y < 3.4 and Vector2(cam.position.x, cam.position.z).distance_to(u.pos) < 2.6 and not menu_open:
			u.set_meta("inside", true)
			u.visible = false
	duty.update(dt, boat.time, eye)
	if game == "story": story.update(dt, boat.time, eye)
	ring.set_meta("age", minf(ring.get_meta("age", 1.0) + dt / 0.8, 1.0))
	ring.visible = ring.get_meta("age") < 1.0
	ring.material_override.set_shader_parameter("age", ring.get_meta("age"))
	for l in _lamps:
		if is_instance_valid(l): l.visible = world.now in ["avond", "nacht", "mist", "kerstnacht", "oudjaar", "storm"]
	chicks.update(boat.time)
	sound.update(dt, boat, like(), board, started and countdown <= 0.0 or again.on and again.film, started and countdown > 0.0, away)
	var others: Array = []
	if started and not menu_open and not away and countdown <= 0.0:
		for list in [strijd.rivals, story.rivals, pursuit.units]:
			for b in list: if is_instance_valid(b) and b.visible: others.append(b)
	sound.beside(dt, boat.pos, others)
	radio.soft = life.stil.calm if started and not menu_open else 0.0
	radio.update(dt, sound.on and not away and not band.on and not band.hums)
	hud.set_radio(dt, radio.now, radio.text(), started)
	ghost.visible = false
	if racing and not board:
		ghost.show_at(race_time, boat_node.position)

	var fwd := Boat.dir(boat.vel_yaw)
	var here := Vector3(boat.pos.x, boat.y, boat.pos.y)
	var portrait: bool = hud.tall
	if scene.on:
		scene.update(dt, boat.time)
	if scene.on:
		scene.shoot(cam, portrait)
		arrow.visible = false
	elif vlot.on or vlot.sitting:
		vlot.view(cam, portrait)
		arrow.visible = false
	elif bom.on:
		bom.view(cam, portrait, dt)
		arrow.visible = false
	elif keil.on:
		keil.view(cam, portrait, dt)
		arrow.visible = false
	elif slinger.on:
		slinger.view(cam, portrait, dt)
		arrow.visible = false
	elif fierljep.on:
		fierljep.view(cam, portrait, dt)
		arrow.visible = false
	elif mand.on:
		mand.view(cam, portrait, dt)
		arrow.visible = false
	elif helling.on:
		helling.view(cam, portrait, dt)
		arrow.visible = false
	elif day.tent.on and not started and not (fire.on and not fire.told):
		day.tent.view(cam, portrait, dt)
		arrow.visible = false
	elif steek.on:
		steek.view(cam, portrait, dt)
		arrow.visible = false
	elif koor.on:
		koor.view(cam, portrait, dt)
		arrow.visible = false
	elif bak.on:
		bak.view(cam, portrait, dt)
		arrow.visible = false
	elif fire.on and not started:
		fire.view(cam, portrait)
		arrow.visible = false
	elif not shot.is_empty() and not started:
		var mid := here + Vector3(0, 0.9, 0)
		cam.fov = 48.0
		cam.h_offset = 0.0
		cam.v_offset = 0.0
		cam.position = mid + Vector3(sin(shot.turn) * cos(shot.high), sin(shot.high), cos(shot.turn) * cos(shot.high)) * float(shot.far)
		cam.position.y = maxf(cam.position.y, 0.6)
		cam.look_at(mid)
		arrow.visible = false
	elif menu_open and workshop.on:
		workshop.view(cam, portrait)
		hud.menus.show_rings(_rings(), slot)
		arrow.visible = false
	elif again.on:
		again.view(cam, boat, portrait)
		# Your best jump ever goes into the album, right in the middle of it.
		if again.halfway() and again.worth > float(Book.open().get_value("last", "jump", 0.0)):
			Book.open().set_value("last", "jump", again.worth)
			Book.keep()
			_told.append("Mooiste sprong tot nu toe: in je album")
			hud.album.take(cam.position, again.eye_on, cam.fov * (0.7 if portrait else 1.0), "%s, %s." % [again.name_, Map.PLACES[Map.place].name])
		arrow.visible = false
	elif menu_open and show.on:
		show.view(cam, boat, portrait, dt)
		arrow.visible = false
	elif menu_open and game == "story" and life.stil.calm > 0.0:
		# The talk is about the otters: look at them.
		cam.fov = 52.0 if not portrait else 66.0
		cam.position = life.stil.eye(boat.pos)
		cam.look_at(life.stil.eye(boat.pos, true))
		cam.h_offset = 0.0
		cam.v_offset = -1.6 if portrait else -0.75
		arrow.visible = false
	elif menu_open:
		# Walk around the boat while choosing; the menu covers the other half of the screen.
		menu_turn += dt * 0.25
		var round_ := menu_turn
		if game == "vrij" and not board and vlot.home() and boat.pos.distance_to(vlot.MID) < 20.0:
			# Where you pick a boat you look at the boat, with the raft behind it.
			if not hud.menus.page in ["race", "vrij", "jacht"]:
				vlot.look(cam, portrait, menu_turn)
				arrow.visible = false
				return
			round_ = PI + 0.8 * sin(menu_turn * 0.6)
		var far := (6.4 if board else 8.2) * (1.35 if portrait else 1.0)
		cam.fov = 50.0
		cam.position = here + Vector3(sin(round_) * far, 5.2 if portrait else 2.6, cos(round_) * far)
		var narrow: bool = board and not Map.home()
		if game == "story" and narrow:
			# You may hang in a garden: the boat is always on the water.
			here = Vector3(boat.tow_pos.x, 0.4, boat.tow_pos.y)
			fwd = Boat.dir(boat.tow_yaw)
		if game == "story" or narrow:
			# In a canal there is only room to look along the water.
			var sway := 0.32 + 0.10 * sin(menu_turn) if game == "story" else 0.12 * sin(menu_turn)
			cam.position = here + Vector3(fwd.x, 0, fwd.y).rotated(Vector3.UP, sway) * far * 0.9 + Vector3(0, 3.4 if portrait else 2.3, 0)
		cam.look_at(here + Vector3(0, 0.7, 0))
		cam.h_offset = 0.0 if portrait or game == "story" else 2.5
		cam.v_offset = (-2.2 if portrait else 0.0) if game != "story" else (-1.6 if portrait else -1.2)
		arrow.visible = false
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
		# At speed the camera drops towards the water and the view gets wider; pulling away leaves it behind.
		# It does so early on: at a normal pace the water already races past just under the lens.
		var rush: float = fast if board else smoothstep(6.0, 23.0, pace) if started and countdown <= 0.0 else 0.0
		var alive: float = options.schudden
		if boat.boost > 0.0 and not _boosting: punch = 1.0
		_boosting = boat.boost > 0.0
		punch = maxf(0.0, punch - 1.6 * dt)
		_flat = lerpf(_flat, 0.0 if board or boat.y > 0.6 else Map.lying(boat.pos, fwd, boat.high()), 1.0 - exp(-11.0 * dt)) if not board else 0.0
		roof = lerpf(roof, 0.0 if board or boat.y > 1.4 else Map.roof(boat.pos, fwd), 1.0 - exp(-9.0 * dt))
		graze = lerpf(graze, 0.0 if board or boat.airborne else smoothstep(-4.5, -1.6, boat.bank) * rush, 1.0 - exp(-4.0 * dt))
		var back := (6.4 if portrait else 5.4) if board else lerpf(9.6 if portrait else 8.0, 6.7 if portrait else 5.3, rush)
		back += 0.16 * maxf(pull_away, 0.0) + (0.8 if boat.boost > 0.0 else 0.0)
		var height := 2.3 if board else lerpf(3.6, 1.95, rush) - 0.25 * graze
		if not board and boat.type.name == "Consoleboot": height += 0.35
		# The police boat has a roof: look over it.
		if duty.aboard:
			back += 1.9
			height += 2.5
		# Near the edge of the map, or on the way back to the water, the camera goes up.
		var up := 0.0
		if not board:
			if not astray.is_empty(): up = 0.25 if astray.why == "zink" else 1.0
			elif _to_edge(boat.pos) < 85.0: up = 0.45 * smoothstep(85.0, 42.0, _to_edge(boat.pos))
		lift = lerpf(lift, up, 1.0 - exp(-3.5 * dt))
		back += 24.0 * lift
		# In tall reed it looks over the plumes.
		if boat.in_reeds and not board: height += 0.9
		height += 25.0 * lift
		# Somebody right behind you: look over them, never from inside their boat.
		var eye_at: Vector2 = boat.pos - fwd * back
		var full := 0.0
		for u in pursuit.units + [life.police, life.fisher]:
			if u.visible or u.has_meta("inside"): full = maxf(full, 1.0 - smoothstep(3.5, 7.5, u.pos.distance_to(eye_at)))
		crowd = lerpf(crowd, full, 1.0 - exp(-5.0 * dt))
		var look_: int = int(options.kijk)
		# A friend on the rope: far enough back to see them swing.
		towing = lerpf(towing, maxf(life.mate.room(), maxf(maxf(banaan.room(), nat.room()), maxf(sjouw.room(), chicks.room()))), 1.0 - exp(-1.6 * dt))
		back += (12.0 if portrait else 9.6) * towing
		height += (4.4 if portrait else 3.6) * towing
		# And whoever hangs there swings from bank to bank: go along with them, or they leave a phone held upright.
		var hung: Node3D = _hanging() if _hanging() else life.mate if life.mate.state == "tow" else null
		var out_ := Vector2.ZERO
		if hung == banaan and not portrait:
			# On its side a phone sees little of the water behind the boat: further back and higher for something so long.
			back += 4.5 * towing
			height += 2.6 * towing
		if hung:
			out_ = hung.pos - boat.pos
			out_ = (out_ - fwd * out_.dot(fwd)).limit_length(11.0)
		swung = swung.lerp(out_ * towing, 1.0 - exp(-4.0 * dt))
		height += 2.7 * crowd
		back += 0.7 * crowd
		# Under a tree or a bridge the camera ducks along.
		if look_ == 1:
			back = back * 1.75 + 1.5
			height = height * 1.6 + 1.6
		elif look_ == 2:
			back = 6.0 + 2.0 * rush
			height = 19.0 + 5.0 * rush + (6.0 if portrait else 0.0)
		else:
			# So far back a bridge comes in between: go under it as well.
			var over_ := 0.0
			if towing > 0.1:
				for part in 5: over_ = maxf(over_, Map.roof(boat.pos - fwd * (back - 1.0) * (0.3 + 0.2 * part), fwd))
			under = lerpf(under, over_, 1.0 - exp(-(9.0 if over_ > under else 4.0) * dt))
			height = lerpf(height, 1.35, maxf(roof, under) * 0.95)
		var want := Vector3(boat.pos.x - fwd.x * back, maxf(boat.y, 0.0) * 0.7 + height, boat.pos.y - fwd.y * back)
		# In a turn it swings out, so that you see the side of the boat and the bank sweep by.
		if not board: want += Vector3(-fwd.y, 0, fwd.x) * (-0.75 * steer - 0.9 * clampf(slip, -0.8, 0.8)) * rush * alive * (1.0 - roof)
		if not board: want += Vector3(swung.x, 0, swung.y) * (0.62 if portrait else 0.3)
		# Stay with the boat at speed; only the turning lags a little.
		cam.position += Vector3(fwd.x, 0, fwd.y) * (boat.speed * dt if moving else 0.0) * 0.8
		# Banged his head: stay behind him, so that you see him go.
		_behind = move_toward(_behind, 1.0 if doll.on and _bump and doll.t < doll.fly else 0.0, 3.0 * dt)
		if _behind > 0.0 and doll.on:
			var he := doll.place()
			want = want.lerp(Vector3(he.x - fwd.x * 6.2, 2.5, he.z - fwd.y * 6.2), smoothstep(0.0, 1.0, _behind))
		# Lying still at the otters: creep up to the nest.
		var still := smoothstep(0.25, 1.0, life.stil.calm)
		if still > 0.0: want = want.lerp(life.stil.eye(boat.pos), still)
		# Never under the rollers of a storm.
		if Map.swell > 1.0: want.y = maxf(want.y, Map.wave(Vector2(want.x, want.z), boat.time) + 1.1)
		cam.position = cam.position.lerp(want, 1.0 - exp(-8.0 * dt))
		# Round the corner after a bridge the boat is out, but the camera still hangs under it.
		if look_ == 0 and boat.y < 1.4 and not boat.on_land: cam.position.y = minf(cam.position.y, maxf(_eye - 11.0 * dt, maxf(1.2, minf(Map.below(Vector2(cam.position.x, cam.position.z)), Map.below(Vector2(cam.position.x, cam.position.z) + fwd * 2.5)))))
		_eye = cam.position.y
		var gaze := fwd if board else Boat.dir(lerp_angle(boat.vel_yaw, boat.yaw, 0.35))
		var ahead := 6.0 if board else lerpf(6.0, 9.0, rush) - (6.5 if portrait else 14.0 if banaan.on else 10.0) * towing
		# Hanging high because they are close: look down more, or your own boat hides behind the dials.
		ahead -= 6.0 * crowd
		var goal := Vector3(boat.pos.x + gaze.x * ahead, boat.y * 0.7 + 1.15, boat.pos.y + gaze.y * ahead)
		if not board: goal += Vector3(swung.x, 0, swung.y) * (0.55 if portrait else 0.25)
		if still > 0.0: goal = goal.lerp(life.stil.eye(boat.pos, true), still)
		cam.look_at(goal)
		var fov: float = (70.0 if portrait else 57.0) + (19.0 if portrait else 24.0) * rush + (8.0 * smoothstep(21.0, 31.0, pace) + 3.0 * graze + 5.0 * roof if not board else 0.0) + (9.0 if boat.boost > 0.0 else 0.0)
		cam.fov = minf(lerpf(cam.fov, fov, 1.0 - exp(-3.5 * dt)) + 22.0 * punch * punch * dt * alive, 104.0)
		# Lean into the turn, shake after a blow, and a fine tremble at top speed.
		roll = lerpf(roll, 0.0 if boat.airborne else (-0.05 * boat.edge) if board else (-0.075 * steer - 0.07 * slip) * (1.0 + 0.55 * alive), 1.0 - exp(-5.0 * dt))
		shake = maxf(0.0, shake - 1.7 * dt)
		var hit: float = (shake * shake + floating * (fast * fast * (0.10 if boat.boost > 0.0 else 0.055) + 0.05 * graze + 0.08 * punch)) * options.schudden
		var now: float = boat.time * 31.0
		cam.rotate_object_local(Vector3.BACK, roll + 0.055 * hit * sin(now * 1.13))
		cam.rotate_object_local(Vector3.RIGHT, 0.045 * hit * sin(now * 1.37 + 1.0))
		cam.rotate_object_local(Vector3.RIGHT, 0.0045 * chop)
		cam.h_offset = 0.28 * hit * sin(now * 0.91 + 2.0)
		cam.v_offset = (0.35 * dip - 0.035 * chop) * options.schudden + 0.28 * hit * sin(now + 4.0)
		_helm_view = look_ == 3 and not overboard and _behind <= 0.0
		if _helm_view:
			# Through the eyes of whoever is at the helm or on the board: you turn over with it.
			crew.who.visible = false
			if crew.bottle: crew.bottle.visible = false
			var head: Transform3D = crew.global_transform.orthonormalized()
			cam.global_transform = Transform3D(head.basis, head * ((crew.who.now.hip as Vector3) + Vector3(0, 0.80, -0.05)))
			cam.rotate_object_local(Vector3.RIGHT, -0.10 if board else -0.05)
			cam.fov = minf(cam.fov + 6.0, 104.0)
			cam.h_offset = 0.0
			cam.v_offset = 0.0
		var spot = _spot()
		var target := _lead(spot)
		arrow.visible = started and not board and (racing or spot != null)
		beam.visible = arrow.visible and spot != null
		# Goal in sight right behind the arrow: the pin says enough.
		if beam.visible: beam.position = Vector3(spot.x, 8.0 if not (game == "story" and story.friends()) else -90.0, spot.y)      # not over your own friends
		pin = _pin(spot) if beam.visible and countdown <= 0.0 else {}
		if countdown > 0.0 or wedstrijd.on: arrow.visible = false      # the number stands there, or straight at it is the wrong way
		if not pin.is_empty() and pin.seen and (pin.far < 80 or absf(pin.at.x - hud.play_ui.size.x * 0.5) < 130.0): arrow.visible = false
		# The lock helps you, but you do not have to: sail away from it for a while and only the pin at the edge stays.
		# The same for friends and other goals in free roam, a bit later: you are out for fun.
		var loose_goal: bool = game == "vrij" and not duty.on and not lesson.on and not day.on
		if not _to_lock() and not loose_goal: _away = 0.0
		else:
			var off: float = Vector2(-sin(boat.vel_yaw), -cos(boat.vel_yaw)).dot((target - boat.pos).normalized())
			_away = 0.0 if off > 0.35 else _away + dt if off < 0.0 or _away > 3.0 else _away
			if _away > (3.0 if _to_lock() else 5.0): arrow.visible = false
		if arrow.visible:
			# On the right track it draws back, so that you see your boat. Something to steer for: there it is again.
			var track: float = Vector2(-sin(boat.vel_yaw), -cos(boat.vel_yaw)).dot((target - boat.pos).normalized())
			_sure = clampf(_sure + (dt if track > 0.94 and boat.speed > 3.0 else -5.0 * dt if track < 0.90 else 0.0), 0.0, 2.6)
			var clear := lerpf(1.0, 0.16, smoothstep(1.4, 2.6, _sure))
			for m in _arrow_paint: m.albedo_color.a = clear
			arrow.position = boat_node.position + Vector3(0, 2.5, 0)
			var to: Vector2 = target - boat.pos
			# It always leans towards you: flat it would be a needle as soon as it points aside.
			var way := Vector3(to.x, 0, to.y).normalized() if to != Vector2.ZERO else Vector3.FORWARD
			var me := cam.position - arrow.position
			var face := (Vector3(me.x, 0, me.z).normalized() * 0.60 + Vector3.UP * 0.80).normalized()
			var nose := (way - face * way.dot(face)).normalized()
			arrow.basis = Basis(face.cross(-nose), face, -nose).scaled(Vector3.ONE * (0.55 + 0.45 * clear) * (1.0 + 0.06 * sin(boat.time * 6.0)))
			if duty.on and to.length() < 70.0:
				arrow.position = Vector3(target.x, 3.6 + 0.25 * sin(boat.time * 5.0), target.y)
				arrow.rotation = Vector3(-PI * 0.5, 0, 0)

	var clock := ""
	if game == "jacht": clock = Hud.clock(duty.left if duty.aboard else pursuit.time)
	elif game == "story" and story.now >= 0: clock = Hud.clock(story.clock())
	elif banaan.on: clock = Hud.clock(maxf(banaan.left, 0.0))
	elif nat.on and game == "nat": clock = Hud.clock(maxf(nat.left, 0.0))
	elif sjouw.on: clock = Hud.clock(sjouw.time)
	elif verstop.on: clock = Hud.clock(verstop.time)
	elif wedstrijd.on: clock = Hud.clock(wedstrijd.time)
	elif racing and not (loose and board):
		clock = Hud.clock(maxf(run_time() - race_time, 0.0) if board else race_time)
	hud.praise.quiet = lesson.on
	hud.update(dt, {
		"way": slalom.way(boat) if board and game == "run" else Map.way if racing or countdown > 0.0 else course.line if course.on else PackedVector2Array(), "boat": boat, "speed": boat.tow_speed if board else boat.speed, "score": score + int(pursuit.points) + (duty.points if duty.on else 0), "pending": pending, "combo": combo, "clock": clock,
		"cones": pursuit.cones() if pursuit.on else life.cones(), "still": vissen.title, "anchor": ("Je ligt stil en ze zoeken je. Tik om te varen" if pursuit.on else vissen.line if vissen.on() else "Je ligt stil. Tik om te varen, of pak je hengel" if vissen.may(self) else "Je ligt stil. Tik om te varen") if mode == "boat" and boat.anchored else "",
		"wait": countdown > 0.0, "record": turns.line() if turns.on else "Plek %d van 5" % strijd.place if strijd.on else foe.name + (" %d" % foe.score if foe.has("score") else " " + Hud.clock(foe.time)) if foe and game in ["race", "run"] else "Record " + _best_text() if racing and best > 0.0 and not loose else "", "strain": sjouw.strain if sjouw.on else sky.strain, "show_next": (racing or arrow.visible or beam.visible) and not board, "goal": story.line() if game == "story" else order.line() if order.state in ["haal", "breng"] else chicks.line() if chicks.state not in ["", "thuis"] else _hanging().line() if _hanging() else nat.line() if nat.on else verstop.line() if verstop.on else wedstrijd.line() if wedstrijd.on else kalender.line() if kalender.on else gans.line() if gans.state == "boos" else "Aangehouden %d" % duty.count if duty.on else "Bezorgd %d" % pursuit.dropped if not pursuit.drop.is_empty() else "Afgeschud %d van %d" % [pursuit.shakes, Pursuit.NEED] if game == "jacht" and pursuit.on else " · ".join([day.line()] if day.on and life.guests._wish < 0 else [life.guests.line(), life.mate.line()].filter(func(q): return q != "")), "heat": [pursuit.stars, pursuit.grip, pursuit.wouter.swing, pursuit.wouter.left / 9.0] if pursuit.on and pursuit.wouter.aboard() else [pursuit.stars, pursuit.grip] if pursuit.on else [-1, duty.grip] if duty.on else [], "pin": pin if started and not menu_open else {}, "danger": smoothstep(0.30, 1.0, pursuit.grip) if pursuit.on and calm_eyes() else 0.0, "chase": [pursuit.rising(), pursuit.shakes, Pursuit.NEED], "hiding": pursuit.hiding(), "zone": [pursuit.known, 16.0 + minf(pursuit.unseen, 9.0) * 5.0] if pursuit.on and pursuit.hiding()[0] == 1 else [], "item": "vuurpijl" if _rockets() else kalender.item() if kalender.on else "hengel" if vissen.on() or vissen.may(self) else pursuit.item if pursuit.on else "", "touches": controls.touches.values(),
		"blur": 0.0 if board or step_ >= 2 or menu_open else clampf(smoothstep(0.35, 1.0, fast) * 0.7 + 0.35 * punch + 0.25 * graze + 0.3 * roof * fast, 0.0, 1.0) * minf(options.schudden, 1.0) * (1.0 - 0.85 * towing),
		"rush": clampf(smoothstep(0.40, 1.0, fast) * 0.75 + 0.3 * punch + (0.45 if boat.boost > 0.0 else 0.0), 0.0, 1.0) if started else 0.0,
		"split": split if racing else NAN, "ghost": Vector2(ghost.position.x, ghost.position.z) if ghost.visible else null,
		"dots": (slalom.dots(boat) + double.dots(boat.pos) if board and game == "run" else []) + (glij.dots(boat.pos) if board and glij.on else []) + life.dots() + gans.dots() + sky.dots() + banaan.dots() + verstop.dots() + nat.dots() + wedstrijd.dots() + sjouw.dots() + strijd.dots(), "alarm": life.alarm(), "count": str(ceili(countdown)) if countdown > 0.0 else "", "target": _spot() if _spot() != null else Map.marks()[next_gate].p,
		"progress": 0.0 if not racing else float(posmod(next_gate - 1 - TRACKS[track].from, Map.marks().size())) / _legs(),
	})
	lesson.update(dt)
	landing.update(dt)


func calm_eyes() -> bool:
	return pursuit.calm <= 0.0 and started and countdown <= 0.0


const HINTS := 4.0


## The pin over the goal: on the screen, or at the edge of it.
var _pin_low := 158.0
## Right behind you it stays on the side where it was.
var _pin_side := 1.0
## What you won during a job of the story: medals, animals, stations. Told when it is over.
var held: Array = []
var _pin_sung := 0.0
func _pin(spot: Vector2) -> Dictionary:
	var size: Vector2 = hud.play_ui.size
	var at := Vector3(spot.x, 2.6, spot.y)
	var behind := cam.is_position_behind(at)
	var q := cam.unproject_position(at)
	var mid := size * 0.5
	if behind: q = mid + (mid - q)
	var room := Rect2(Vector2.ZERO, size).grow_individual(-70, -170, -70, -190)
	var seen := not behind and Rect2(Vector2.ZERO, size).grow_individual(-40, -100, -40, -100).has_point(q)
	var way := (q - mid).normalized()
	if behind and way.y < 0.3: way = Vector2(signf(way.x) if way.x != 0.0 else 1.0, 0.3).normalized()
	if not seen:
		var k := minf(room.size.x * 0.5 / maxf(absf(way.x), 0.001), room.size.y * 0.5 / maxf(absf(way.y), 0.001))
		q = room.get_center() + way * k
		# Behind you is not on top of you: beside the boat, on the side where you turn.
		if absf(way.x) > 0.18: _pin_side = signf(way.x)
		if absf(q.x - mid.x) < 250.0 and q.y > mid.y: q.x = mid.x + 250.0 * _pin_side
		# A fresh photo lies in the corner: the pointer goes beside it.
		if hud.album.visible and Rect2(hud.album.position, hud.album.size).grow_individual(20, 90, 40, 30).has_point(q): q.x = hud.album.position.x + hud.album.size.x + 62.0
		# Nor on top of the buttons, or of what the radio says below them.
		if Rect2(0, 0, 470, 320).has_point(q): q.y = 330.0
	elif hud.goal.text != "" and absf(q.x - mid.x) < 330.0:
		# Not through the line at the top.
		var line: Rect2 = hud.goal.get_global_rect()
		# Lower still while something is written there.
		_pin_low = move_toward(_pin_low, (330.0 if hud.tall and hud.hint > 0.0 else 248.0) if hud._message > 0.0 else 158.0, 9.0)
		q.y = maxf(q.y, line.position.y + _pin_low)
	# What the radio sings stays readable: the pointer hangs lower there, straight above the same place.
	var sung := 0.0
	if seen and hud.radio_words.visible and hud.radio_words.modulate.a > 0.2 and hud.radio_words.text != "":
		var words: Rect2 = hud.radio_words.get_global_rect()
		if words.grow_individual(46, 34, 46, 96).has_point(q): sung = words.end.y + 100.0 - q.y
	_pin_sung = move_toward(_pin_sung, maxf(sung, 0.0), 9.0)
	q.y += _pin_sung
	# The card with the little jobs lies on the right: the pointer goes below it.
	if hud.chores.visible and Rect2(hud.chores.position, hud.chores.size).grow_individual(50, 40, 90, 0).has_point(q): q.y = hud.chores.position.y + hud.chores.size.y + 52.0
	return {"at": q, "seen": seen, "way": way, "far": int(boat.pos.distance_to(spot))}


## Where you should go, when there is such a place.
## The last goal, and where on the lap that is.
var _lead_to := Vector2.INF
var _lead_at := 0


## How long you have been sailing away from a goal you may leave alone.
var _away := 0.0

## Where the arrow points: straight at the goal when there is only water in between and it is near, else along the lap.
func _lead(spot) -> Vector2:
	if spot == null: return _aim()
	var far: float = boat.pos.distance_to(spot)
	if (game == "vrij" or course.on) and far > 45.0: return course.ahead(boat.pos)
	if game == "vrij" or course.on or far < 14.0: return spot
	var n := Map.route.size()
	if _lead_to.distance_squared_to(spot) > 9.0:
		_lead_to = spot
		_lead_at = Map.nearest_route(spot)
	var left := posmod(_lead_at - route_at, n)
	var race: bool = game == "story" and story.job.type == "race"
	if far > 45.0 and (left < n / 2 or race) or left > 3 and left < n / 2 and not course.straight(boat.pos, spot): return Map.route[(route_at + mini(left, course.sight(route_at))) % n]
	# Behind you, round the corner: back the way you came.
	if far > 45.0 and boat.pos.distance_to(Map.route[route_at]) < 45.0 and spot.distance_to(Map.route[_lead_at]) < 30.0 and not course.straight(boat.pos, spot):
		var back := mini(11, n - left)
		while back > 3 and course.sight(posmod(route_at - back, n)) < back: back -= 1
		return Map.route[posmod(route_at - back, n)]
	return spot


## The chase where the keeper of the lock is your friend: the arrow shows the way there.
func _to_lock() -> bool: return game == "jacht" and mode == "boat" and pursuit.on and pursuit.level == "sluis" and Map.place == "zwartsluis"


func _spot():
	if lesson.on: return lesson.target()
	if duty.on: return duty.target()
	if pursuit.on and not pursuit.drop.is_empty(): return pursuit.drop.goal
	if course.on and (_to_lock() and not pursuit.lock_used() or game == "vrij" and mode == "boat"): return course.goal
	if _hanging(): return _hanging().target()
	if nat.on: return nat.target()
	if verstop.on: return verstop.target()
	if wedstrijd.on: return wedstrijd.target()
	if kalender.on: return kalender.target()
	return story.target() if game == "story" else null


## Behind the boat you start in the water: 0 lying there, 1 up and riding. The rope pulls you out.
var up := 1.0
## Per board how far the nose stands up while you wait, how deep you are in, and how far behind it.
const WAIT := {"kneeboard": [0.10, 0.10, 0.0], "plank": [0.95, 0.40, 0.15], "wakeboard": [0.95, 0.40, 0.15], "deur": [0.85, 0.40, 0.20], "surf": [0.95, 0.40, 0.15], "band": [0.08, 0.05, 0.0]}
func _rise(dt: float) -> void:
	body.position.z = 0.0
	if mode != "board": return
	if menu_open or show.on or again.on or not started: up = 1.0
	elif countdown > 0.0: up = 0.0
	else: up = minf(1.0, up + dt / 1.15)
	var under := down()
	if under <= 0.0: return
	var w: Array = WAIT[plank]
	body.rotation.x += w[0] * under + (0.03 * sin(boat.time * 2.1) if countdown > 0.0 else 0.0)
	body.position.y -= w[1] * under
	body.position.z = w[2] * under


## How much of you is still in the water.
func down() -> float: return 1.0 - smoothstep(0.12, 1.0, up)


## The boat in front, and the rope from its tow point to the rider's hands.
var _flat_yaw := 0.0
## How far to the side whoever hangs behind the boat is, for the camera.
var swung := Vector2.ZERO
func _place_tow() -> void:
	tow_node.position = Vector3(boat.tow_pos.x, Map.wave(boat.tow_pos, boat.time) + 0.6 * boat.roller(boat.tow_pos), boat.tow_pos.y)
	tow_node.rotation = Vector3(0.03 + 0.04 * boat.tow_speed / 24.0, boat.tow_yaw, 0)
	var from: Vector3 = tow_node.transform * (boat.type.tow as Vector3)
	var hands: Vector3 = crew.global_transform * crew.tie()
	# A real rope: it hangs through a little when the pull is off, most of all in a jump or a fall.
	var slack := 0.10 + 0.9 * clampf(boat.immune, 0.0, 1.0) + (0.25 if boat.airborne else 0.0)
	rope.visible = not boat.loose
	_light_spot()
	if not boat.loose: Line.lay(rope.mesh, from, hands, slack)


## Surfing: a light patch on the wave, there it carries you.
var _sweet: MeshInstance3D
func _light_spot() -> void:
	var on: bool = boat.board.has("surf") and started and countdown <= 0.0 and boat.immune <= 0.0 and not show.on
	if not on:
		if _sweet: _sweet.visible = false
		return
	if not _sweet:
		var quad := World.puff(1.0, Color.WHITE)
		quad.orientation = PlaneMesh.FACE_Y
		quad.size = Vector2(1.25, 2.7)
		_sweet = World.add(self, quad, quad.material, Vector3.ZERO)
		_sweet.material_override = (quad.material as StandardMaterial3D).duplicate()
		_sweet.material_override.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		_sweet.material_override.render_priority = 2
		_sweet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var at: Vector2 = boat.sweet()
	var side := Boat.dir(boat.tow_yaw).orthogonal()
	var left: float = boat.surface(at - side * 0.4)
	var right: float = boat.surface(at + side * 0.4)
	_sweet.visible = true
	_sweet.position = Vector3(at.x, (left + right) * 0.5 + 0.16, at.y)
	_sweet.rotation = Vector3(0, boat.tow_yaw, 0)
	_sweet.material_override.albedo_color = Color(0.85, 1.0, 0.92, 0.30 + 0.08 * sin(boat.time * 5.0)).lerp(Color(1.0, 0.80, 0.25, 0.75), smoothstep(0.35, 0.85, boat.grip))


## Off something that was never meant for it: five kinds of them, and now and then somebody has an opinion.
const RAMPS := {"romp": ["Van de omgeslagen boot", ["Die ligt daar al sinds 1998!", "Hij is niet gezonken. Hij rust."]], "steiger": ["Van de halve steiger", ["Daar lag ik aan!", "De andere helft ligt verderop!"]], "bord": ["Van de frietreclame", ["Mijn reclame! Die is NIEUW!", "Zestien procent korting op mayo!"]],
	"hooi": ["Van de hooiwagen", ["Mijn hooi! Dat was droog!", "Heb je de tractor ook gezien?"]], "wake": ["Van de wakeschans", ["Die is alleen voor leden!", "Zeven van de tien!"]]}
var _quip := 0.0
var _after := ""   # to say once you are down again: in the air you are looking at the ring
func _off_ramp(r: Dictionary) -> void:
	if game == "story": story.pasted(r)
	var d: Array = RAMPS[r.look]
	var key := "van_" + String(r.look)
	if prizes.counts.get(key, 0.0) < 1.0:
		prizes.counts[key] = 1.0
		prizes.add("schansen")
		_after = d[0] + "!"
	if boat.time - _quip < 25.0 and boat.time > _quip: return
	_quip = boat.time
	life.shout.call_out(d[1][randi() % 2], Vector3(r.p.x + r.d.y * 3.0, 2.4, r.p.y - r.d.x * 3.0))


func _let_go() -> void:
	hud.say("Touw los!", "Blijf op de lichte plek, die schuift over de golf")
	sound.one("whoosh", 1.1, 0.6)
	cheer = 1.6


func _lost_wave() -> void:
	_bank()
	hud.say("Golf kwijt", "Pak het touw en zoek de lichte plek weer op")
	sound.one("plop", 0.8, 0.7)


## Which way the wind is, the first time, and every gust in time.
func _windy() -> void:
	var blows: bool = boat.gust > 0.0
	if blows and not _gusty and started:
		hud.say("Vlaag!", "Stuur naar %s, de wind in" % ("rechts" if boat.windward > 0.0 else "links"))
		sound.one("whoosh", 0.7, 0.7)
	_gusty = blows
	if _wind_told == 1 and started and not menu_open and countdown <= 0.0 and boat.open > 0.8 and hud._message <= 0.0 and Map.WIND.dot(Boat.dir(boat.yaw)) < -0.86 and boat.speed < 10.5:
		_wind_told = 2
		hud.say("Recht in de wind", "Vaar er schuin tegenin, om en om")
	if _wind_told > 0 or not started or menu_open or countdown > 0.0 or boat.time < 3.0 or hud._message > 0.0: return
	_wind_told = 1
	hud.say("De wimpel wijst", "Dwars op de wind ga je het hardst")


## Tells the people on board what the boat is doing.
func _move_crew(dt: float, fast: float, floating: float) -> void:
	cheer = maxf(0.0, cheer - dt)
	var s := {"steer": boat.steer, "slip": boat.slip, "speed": fast, "air": boat.airborne, "dip": dip, "boost": boat.boost > 0.0 and not boat.airborne, "brake": boat.brake, "trick": boat.trick.get_slice("_", 0) if boat.trick != "" else "", "fall": boat.immune > 0.9, "cheer": cheer > 0.0, "empty": toss.gone or toss.rest > 0.0, "duck": roof if mode != "board" and not boat.airborne else 0.0, "flat": _flat}
	if mode != "board" and boat.type.has("sail"): s.merge({"windward": boat.windward, "hang": 1.0 if boat.gust > 0.0 else 0.6 if boat.boost > 0.0 else 0.25 * boat.open})
	if mode != "board" and boat.type.has("oars"): s.merge({"oar": boat.oar, "side": boat.side, "stroke": boat.stroke})
	if mode != "board":
		if menu_open and not show.on:
			s = {"steer": 0.35 * sin(boat.time * 0.6), "oar": boat.time * 1.1, "side": 1.0 if fmod(boat.time * 1.1, TAU * 4.0) < TAU * 2.0 else -1.0}
		crew.helm_pose(dt, s)
		return
	s.edge = boat.edge
	s.loose = boat.loose
	s.down = down()
	s.ready = countdown > 0.35 and countdown < 1.5
	if boat.skim != "":
		s.wave = boat.skim == "up"
		s.trick = "left" if boat.skim in ["left", "up"] else "right"
	var tow: Vector3 = tow_node.transform * (boat.type.tow as Vector3)
	var to: Vector3 = crew.global_transform.affine_inverse() * tow
	crew.ride_pose(dt, s, to.normalized())
	# Your mate keeps an eye on you, and more so when you jump.
	var glance := 1.0 if boat.airborne or boat.immune > 0.0 or fmod(boat.time, 5.0) < 1.3 else 0.25
	tow_crew.helm_pose(dt, {"steer": clampf(-angle_difference(boat.tow_yaw, boat._path_yaw()) * 20.0, -0.6, 0.6), "speed": 0.6, "back": -glance if boat.angle > 0.0 else glance, "cheer": cheer > 0.0})


## Point on the route a little ahead, never beyond the next gate: the arrow follows the water.
func _aim() -> Vector2:
	if not Map.course.is_empty():
		way_at = Daily.along(boat.pos, way_at)
		return Map.way[mini(way_at + 7, Map.way.size() - 1)] if boat.pos.distance_to(Map.way[way_at]) < 25.0 else Map.course[next_gate].p
	var n := Map.route.size()
	var left := posmod(Map.gates[next_gate].i - route_at, n)
	return Map.route[(route_at + mini(left, course.sight(route_at))) % n] if left < n / 2 and boat.pos.distance_to(Map.route[route_at]) < 25.0 else Map.gates[next_gate].p


## Recent positions of the boat, newest first: x, z, time, 1 when touching the water.
func _trail() -> void:
	var board := mode == "board"
	var at: Vector2 = boat.tow_pos if board else boat.pos
	var now := Vector4(at.x, at.y, boat.time, 0.0 if not board and (boat.airborne or boat.on_land) else boat.wake() if board else Wash.power(boat))
	if trail.size() < 2 or Vector2(trail[1].x, trail[1].y).distance_to(at) > Wash.SPACE:
		trail.push_front(now)
		if trail.size() > Wash.COUNT:
			trail.pop_back()
	else:
		trail[0] = now


# --- Input -------------------------------------------------------------------

func _input(e: InputEvent) -> void:
	if not started:
		return
	if e is InputEventScreenTouch:
		if not e.pressed:
			controls.release(e.index)
			if _tap.size() == 3 and _tap[0] == e.index and _tap[1].distance_to(e.position) < 30.0 and boat.airborne and boat.air_time - _tap[2] < 0.28 and boat.trick == "": _toss()
			_tap = []
		elif not hud.on_button(e.position):
			_tap = [e.index, e.position, boat.air_time] if mode == "boat" and boat.airborne else []
			controls.press(e.index, e.position)
			if mode == "boat":
				boat.helm = false
				boat.anchored = false
	elif e is InputEventScreenDrag:
		controls.move(e.index, e.position, boat.airborne, mode == "board")
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_SPACE: _jump()
			KEY_E: _use()
			KEY_F: _toss()
			KEY_ESCAPE, KEY_P: _pause()
			KEY_LEFT, KEY_A: _trick("left")
			KEY_RIGHT, KEY_D: _trick("right")
			KEY_UP, KEY_W: _trick("up")
			KEY_DOWN, KEY_S: _trick("down")


func _read_controls() -> void:
	var dt := get_physics_process_delta_time()
	var read := controls.read(dt)
	var steer: float = read[0]
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		steer = -1.0
	elif Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		steer = 1.0
	if mode == "boat":
		if boat.anchored and (Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W) or controls.touches.is_empty() and steer != 0.0): boat.anchored = false
	boat.steer = lerpf(boat.steer, steer, 1.0 - exp(-14.0 * dt))
	boat.brake = read[1] or Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)


## Thumbs are a little early more often than late. Just before you touch the water, or just before a ramp: it waits for the right moment.
var _want := 0.0
var _up := false   # waiting for a slope, not for the water
func _jump() -> void:
	if countdown > 0.0: return
	_up = _ramp_soon()
	_want = 0.55 if _up else 0.2 if boat.airborne else 0.0
	if not _up and not boat.airborne: _leap()


func _ramp_soon() -> bool:
	if mode != "boat" or boat.airborne or boat._since_slope < 0.1: return false
	var way := Boat.dir(boat.vel_yaw)
	for r in Map.near(boat.pos, "ramp"):
		if not r.has("look") or way.dot(r.d) < 0.6: continue
		var to: Vector2 = boat.pos - r.p
		var left: float = -Map.RAMP.l * 0.5 - to.dot(r.d)
		if left > 0.0 and left < boat.speed * 0.22 and absf(to.cross(r.d)) < Map.RAMP.w * 0.5: return true
	return false


func _still_wanted(dt: float) -> void:
	if _after != "" and not boat.airborne:
		if game in ["vrij", "race"]: hud.say(_after, "%d van de %d soorten schansen gehad" % [int(prizes.counts.schansen), RAMPS.size()])
		_after = ""
	if _want <= 0.0: return
	_want -= dt
	if boat.airborne or boat._since_ground > 0.12: return
	if _up and Map.ramp(boat.pos) < 1.0 and _want > 0.0: return
	_want = 0.0
	_leap()


func _leap() -> void:
	if countdown <= 0.0 and boat.jump():
		sound.one("plop", 0.9 if boat.launched else 1.25, 0.8 if boat.launched else 0.45)


func _trick(which: String) -> bool:
	if not boat.do_trick(which):
		return false
	sound.one("whoosh", randf_range(0.92, 1.1), 0.9)
	return true


## In the canals of a village you sail quietly by yourself, so that there is something to see. The button says otherwise.
func _throttle(dt: float) -> void:
	if mode != "boat":
		hud.show_gas(false, gear)
		return
	_town_t -= dt
	if _town_t <= 0.0:
		_town_t = 0.4
		var houses := {}
		for d in [Vector2.ZERO, Vector2(24, 0), Vector2(-24, 0), Vector2(0, 24), Vector2(0, -24)]:
			for h in Map.near(boat.pos + d, "house"): houses[h] = true
		var now: bool = houses.size() >= (3 if _town else 5)
		if now != _town and game == "vrij" and not lesson.on and gear > 0: gear = 1 if now else 2
		_town = now
	var may: bool = game in ["vrij", "story", "zoek", "kalender"] and not lesson.on and not pursuit.on and not duty.on and countdown <= 0.0
	hud.show_gas(may, gear)
	boat.calm = move_toward(boat.calm, 0.52 if may and gear < 2 else 1.0, 0.9 * dt)
	boat.crawl = may and gear == 0


# --- Score and race ----------------------------------------------------------

## The bottle goes overboard; only in the air, and not on duty.
func _toss() -> void:
	if mode != "boat" or duty.aboard or not boat.airborne or not started or not toss.ready(): return
	toss.throw(boat, pursuit.units)
	sound.one("whoosh", 1.7, 0.6)


## Tricks flat on the water since the last jump.
var _flat_row := 0
func _on_event(kind: String, points: int) -> void:
	# On the banana only the banana counts, and nobody pays for tricks with a piano.
	if _hanging(): return
	toss.note(kind, boat.is_trick(kind))
	if game == "story" and kind.begins_with("Glijden over"): story.note(kind)
	if boat.is_trick(kind) and not kind.contains(": "):
		lesson.note()
		prizes.add("truc")
		beside.saw.call_deferred(kind)
	if mode == "board" and kind.begins_with("Op de golf"):
		# The ride itself: it keeps a combo alive and fills it, slowly.
		prizes.most("golf", boat.surfed)
		combo = maxi(combo, 1)
		pending += points
		combo_left = COMBO_TIME
		hud.say(kind, "+%d" % points)
		sound.one("point", 0.7, 0.4)
		return
	if mode == "board" and boat.skims.values().any(func(q): return q[0] == kind):
		if kind == "Aanbellen":
			sound.one("bel", 1.0, 0.9)
			if game == "story": story.note("bel")
		# Flat on the water you hold on to a combo, but it does not grow, and not for longer than two of them.
		prizes.add("plat")
		_flat_row += 1
		combo = maxi(combo, 1)
		pending += points
		if _flat_row <= 2: combo_left = COMBO_TIME
		hud.say(kind, "+%d" % points)
		sound.one("point", 0.84, 0.5)
		return
	_flat_row = 0
	if game == "run" or _filmed(): again.note(kind, points, boat.is_trick(kind))
	goals.note(kind, boat.is_trick(kind))
	if game == "story" and kind == "Over de brug": story.note("brug")
	combo += 1
	pending += points
	combo_left = COMBO_TIME
	life.scored(points)
	for k in COUNTS:
		if kind.begins_with(k):
			prizes.add(COUNTS[k])
			break
	prizes.most("combo", combo)
	if points >= 200:
		cheer = 1.6
	# Something good deserves more than a line of text.
	if points >= 250:
		hud.labels.message.text = kind
		hud._fit()
		hud._message = 0.0
		hud.praise.praise(kind, "+%d" % points, Color(1.0, 0.55, 0.13), 30 + mini(points / 20, 50))
	elif boat.is_trick(kind) and hud._message <= 0.3: hud.say(kind, "+%d" % points)
	else: hud.gain(kind, points)
	# Whatever you can do and they cannot, throws them off.
	if points >= 200 and boat.is_trick(kind): pursuit.stunt(1.0)
	elif kind.begins_with("Over "): pursuit.stunt(0.6)
	elif kind == "Mooie drift" and like() == "boat": pursuit.stunt(0.4 + 0.2 * boat.skill)
	if kind == "Mooie drift" or kind == "Strakke bocht": pursuit.corner()
	life.deed(kind, points, boat.is_trick(kind))
	if boat.is_trick(kind): jury.note(kind, points)
	if kind.begins_with("Onder de stam") or kind.begins_with("Rakelings"):
		punch = maxf(punch, 0.7)
		sound.one("whoosh", randf_range(0.8, 1.0), 0.9)
	# Every next one in a row sounds a step higher.
	sound.one("point", pow(2.0, mini(combo - 1, 8) / 6.0), 0.7)


## The round button: something against the police, or the rod.
## On New Year's Eve you have a crate of rockets on board.
func _rockets() -> bool: return world.jaar.on and started and game == "vrij" and mode == "boat" and not pursuit.on and not duty.on


func _new_year() -> void:
	var j = world.jaar
	j.sounded.connect(func(what, pitch, volume): sound.one(what, pitch, volume))
	j._shout.connect(func(text, p): life.shout.call_out(text, p))
	j.counting.connect(func(n):
		sound.one("beep", 1.0, 0.5)
		hud.say(str(n)))
	j.midnight.connect(func():
		sound.one("klok", 1.0, 0.7)
		hud.praise.praise("Gelukkig nieuwjaar!", "Truus heeft oliebollen", Color(0.86, 0.36, 0.24), 80)
		prizes.add("nieuwjaar")
		cheer = 3.0)
	j.bang.connect(func(first, p):
		shake = maxf(shake, 0.35 * clampf(1.3 - Vector2(p.x, p.z).distance_to(boat.pos) / 50.0, 0.0, 1.0))
		prizes.add("carbid")
		if first: _on_event("Carbid!", 100))
	j.header.connect(func():
		sound.one("thud", 1.4, 0.6)
		cheer = 1.6
		prizes.add("kopbal")
		_on_event("Kopbal!", 400))
	j.rocket.connect(func():
		prizes.add("vuurpijl")
		cheer = maxf(cheer, 0.7))


func _use() -> void:
	if _rockets(): world.jaar.fire(boat)
	elif kalender.on: kalender.snap()
	elif vissen.on() or vissen.may(self): vissen.tap(boat)
	else: pursuit.use()


func _fish(what: String, cm: int, best: bool) -> void:
	var f: Array = vissen.FISH[what]
	var junk: bool = what in vissen.JUNK
	if not junk:
		if prizes.counts.get("vis_" + what, 0.0) < 1.0: prizes.add("vissoort")
		prizes.add("vis")
	if best: prizes.best("vis_" + what, cm)
	life.guests.fished(vissen.WOW.pick_random())
	story.fished(what)
	score += f[4] + (cm if not junk else 0)
	sound.one("bank", 1.1 if not junk else 0.7, 0.8)
	hud.say("%s! %d cm" % [f[0], cm] if not junk else "%s!" % f[0], f[7].pick_random())


func _on_crash(reason: String) -> void:
	hond.saw(-1.0)
	toss.reset()
	goals.fell()
	if racing: lost.hit(reason)
	_tumble_t = 0.0 if boat.verdict == "mis" else 9.0
	# A blow stops the boat and not him: over the bow. A bump on the head and he goes over backwards, feet in the air.
	var ahead := Boat.dir(boat.vel_yaw)
	var head: bool = reason == "Hoofd stoten!" or reason == "Boomstam!" and boat.airborne
	hud.say(reason, "\"%s\"" % ["Au!", "Mijn hoofd!", "Wie zet dat hier neer?"].pick_random() if head else ("combo kwijt, +%d" % pending) if pending > 0 else "")
	_bump = head
	# Nobody at the helm: the boat drifts on slowly and leaves him behind.
	if head: boat.speed *= 0.6
	var fast_: float = -1.5 if head else clampf(last_speed * 0.52, 5.0, 12.0)
	var aside := Vector2(-ahead.y, ahead.x) * randf_range(-2.2, 2.2) * (0.5 if head else 1.0)
	var over := Vector3(ahead.y, 0, -ahead.x) * (-10.0 if head else randf_range(4.0, 8.0))
	if not menu_open: doll.throw(crew.who, Vector3(ahead.x * fast_ + aside.x, 4.9 if head else randf_range(4.2, 5.6), ahead.y * fast_ + aside.y), over + Vector3(0, randf_range(-5.0, 5.0) * (0.3 if head else 1.0), 0), 1.75 if head else Doll.FLY)
	shake = 0.62
	life.guests.bump()
	prizes.add("plons")
	if game == "story": story.note("klap")
	if reason == "Plons!":
		_blow_water(1.0)
		sound.one("splash", 0.85)
	else:
		sound.one("thud", randf_range(0.92, 1.08))
		_blow_water(0.5)
	# The points themselves you keep; what is gone is what the row would have made of them.
	score += pending
	pending = 0
	combo = 0


## air: seconds off the water. A hop only plops, a real jump comes down with a wall of water.
## The highest jump of this run and ever, in metres. Only one that you landed counts.
var _peak := 0.0
var run_high := 0.0
func _measure() -> void:
	if racing and mode == "board" and not turns.on and _peak > run_high:
		run_high = _peak
		var ever: float = Book.open().get_value("last", "hoog", 0.0)
		if _peak > ever + 0.05 and _peak >= 2.0:
			Book.open().set_value("last", "hoog", _peak)
			Book.keep()
			if ever > 0.0: hud.say(("%.1f meter hoog!" % _peak).replace(".", ","), "Je hoogste sprong ooit")
	_peak = 0.0


func _on_landed(air: float) -> void:
	_measure()
	hond.saw(air)
	if game == "run" and mode == "board" or _filmed(): again.landed(air)
	toss.landed()
	var power := clampf((air - 0.3) / 0.9, 0.0, 1.0)
	dip_speed -= 1.2 + 2.6 * power
	shake = maxf(shake, 0.2 + 0.35 * power if power > 0.3 else 0.10)
	if mode == "boat" and boat.bank > 0.0 or mode == "board" and boat.on_land:
		sound.one("thud", 1.3, 0.35 + 0.4 * power)
		return
	_blow_water(power)
	if power > 0.45:
		sound.one("splash", 1.15 - 0.3 * power, 0.55 + 0.45 * power)
	else:
		sound.one("plop", 0.8, 0.5 + 0.4 * power)


## A small splash somewhere on the water.
func _drip(at: Vector3, hard: float) -> void:
	if _drops.is_empty():
		for i in 3:
			var one: CPUParticles3D = splash.duplicate()
			one.amount = 34
			one.emission_box_extents = Vector3(0.3, 0.05, 0.3)
			add_child(one)
			_drops.append(one)
	var p: CPUParticles3D = _drops.pop_front()
	_drops.append(p)
	p.position = at
	p.initial_velocity_max = 2.5 + 4.5 * hard
	p.scale_amount_max = 0.8 + 0.8 * hard
	p.restart()
	p.emitting = true


func _in_the_garden(kind: String) -> void:
	var what: Array = gardens.WHAT[kind]
	_on_event(what[0], what[1])
	hud.say(what[0], gardens.CRY[kind].pick_random())
	prizes.add("tuin")
	goals.hit(kind)
	if game == "story": story.note(kind)
	shake = maxf(shake, 0.25)
	match kind:
		"laundry":
			sound.one("whoosh", 0.8, 0.7)
			_wear_wash(true)
		"trampoline": sound.one("thud", 0.6, 0.8)
		"zwembad":
			sound.one("splash", 1.2, 0.8)
			_blow_water(0.8)
		"terrace": sound.one("krat", 1.3, 0.7)


## Somebody's sheet, on your back until the wind takes it.
var _wash: MeshInstance3D
var _wash_t := 0.0
## Somebody's front door, across the bow. It goes when the boat is dressed again.
func _load_door() -> void:
	var d: Node3D = load("res://models/deur.glb").instantiate()
	d.name = "krat_deur"
	for c in body.get_children():
		if c.has_meta("model"): c.add_child(d)
	d.position = Vector3(0, 0.80, -0.62)
	d.rotation = Vector3(-0.16, PI * 0.5 + 0.14, 0)


func _wear_wash(on: bool, long := 6.0) -> void:
	_wash_t = long if on else 0.0
	if on and not _wash:
		var m := PlaneMesh.new()
		m.size = Vector2(0.62, 1.05)
		m.orientation = PlaneMesh.FACE_Y
		_wash = MeshInstance3D.new()
		_wash.mesh = m
		var paint: StandardMaterial3D = World.material(Color(0.95, 0.94, 0.90)).duplicate()
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		_wash.material_override = paint
	if _wash and _wash.get_parent() != boat_node:
		if _wash.get_parent(): _wash.get_parent().remove_child(_wash)
		boat_node.add_child(_wash)
	if _wash:
		_wash.visible = on
		_wash.material_override.albedo_color = Color(0.95, 0.45, 0.10) if long == INF else Color(0.95, 0.94, 0.90)


func _flap(dt: float) -> void:
	if _wash_t <= 0.0 or not _wash: return
	_wash_t -= dt
	# Blown off the shoulders at the end.
	var off := smoothstep(0.7, 0.0, _wash_t)
	_wash.position = Vector3(0.08 * sin(boat.time * 7.0), (0.75 if plank in ["kneeboard", "band"] else 1.25) + 0.05 * sin(boat.time * 11.0) + 1.6 * off, 0.75 + 5.0 * off)
	_wash.rotation = Vector3(0.55 + 0.22 * sin(boat.time * 13.0) - 2.0 * off, 0.12 * sin(boat.time * 8.0), 0.15 * sin(boat.time * 9.0))
	if _wash_t <= 0.0: _wash.visible = false


func _blow_water(power: float) -> void:
	splash.initial_velocity_max = 3.0 + 5.5 * power
	splash.scale_amount_max = 0.9 + 1.1 * power
	splash.restart()
	ring.position = Vector3(boat.pos.x, 0.22, boat.pos.y)
	ring.scale = Vector3.ONE * (2.6 + 3.4 * power)
	ring.set_meta("age", 0.0)
	ring.material_override.set_shader_parameter("power", randf())


func _bank() -> void:
	score += pending * combo
	if combo > 1:
		sound.one("bank", 1.0, 0.7)
		if hud._message <= 0.3 and pending * combo >= 1000: hud.say("Combo x%d" % combo, "+%d" % (pending * combo))
		else: hud.gain("Combo x%d" % combo, pending * combo)
	radio.earn(pending * combo)
	pending = 0
	combo = 0


func _race(dt: float) -> void:
	if racing:
		race_time += dt
		ghost.record(race_time, boat)
		lost.step(dt, boat)
		if turns.on and race_time >= Beurt.LONG:
			_turn_raced(Beurt.LONG)
			return
		if race_time > 420.0:
			racing = false
			next_gate = TRACKS[track].from
			hud.say("Race gestopt")
			return
	var g: Dictionary = Map.marks()[next_gate]
	if boat.pos.distance_to(g.p) > g.half + 5.0:
		return
	if racing and next_gate == TRACKS[track].to:
		_finish()
		return
	if not racing:
		if next_gate != TRACKS[track].from: return
		if Boat.dir(boat.vel_yaw).dot(g.d) < 0.3:
			return
		if strijd.on: hud.say("Race!", "Wie het eerst over de lijn is")
		else: hud.say("Tijdrace!", "Volg de pijl")
		racing = true
		race_time = 0.0
		lost.begin()
		ghost.begin()
		ghost.record(0.0, boat)
	else:
		split = ghost.split(race_time)
		sound.one("gate", 1.0 if is_nan(split) else (1.19 if split < 0.0 else 0.84), 0.7)
	next_gate = (next_gate + 1) % Map.marks().size()


func _finish() -> void:
	if turns.on:
		_turn_raced(race_time)
		return
	if not _strange(): ghost.finish(race_time, _key())
	_result(race_time, not _strange() and (best <= 0.0 or race_time < best))


# --- A race against a friend, in a link --------------------------------------

## A race of the day of another day: nice to sail, but no record of today.
func _strange() -> bool: return not foe.is_empty() and (foe.get("track") == "dag" and foe.day != Prizes.today() or foe.get("track") == "eigen" and foe.pts != Baan.mine().get("pts"))


func _challenged(text: String) -> void:
	var run := Uitdaging.unpack(Uitdaging.find(text))
	if run.is_empty():
		hud.menus.result({"title": "Hm...", "rows": ["Dat is geen uitdaging uit dit spel, of er is een stukje van de link af. Laat hem nog eens sturen."], "buttons": [["Menu", true, _main_menu]]})
		return
	if run.has("score"):
		hud.menus.result({"title": "Uitgedaagd!", "value": "%d punten" % run.score, "rows": [
			"%s haalde dat in %d tellen achter de boot, op %s, in %s." % [run.name, int(RUN_TIME), Uitdaging.THINGS[run.board], Map.PLACES[run.place].name],
			"Zelfde spullen, zelfde water. Kun jij meer?"],
			"buttons": [["Kom maar op!", true, _duel_run.bind(run)], ["Later", false, _main_menu]]})
		return
	var where: String = run.place if run.track == "eigen" else Daily.card(run.day).place if run.track == "dag" else TRACKS[run.track].get("place", "belt")
	hud.menus.result({"title": "Uitgedaagd!", "value": Hud.clock(run.time), "rows": [
		"%s voer %s in %s." % [run.name, "de dagrace" + ("" if run.day == Prizes.today() else " van een andere dag") if run.track == "dag" else "een zelf uitgezette baan van %d meter" % [int(Baan.card(run.place, run.pts).far / 10.0) * 10] if run.track == "eigen" else TRACKS[run.track].name, Daily.WHERE.get(where, Map.PLACES[where].name)],
		"Jij krijgt dezelfde boot (%s) en ziet hun rit als geest voor je uit varen. Wie is er sneller?" % Boat.TYPES[run.kind].name],
		"buttons": [["Varen!", true, _duel.bind(run)], ["Later", false, _main_menu]]})


func _duel(run: Dictionary) -> void:
	if run.track == "dag": TRACKS.dag = Daily.card(run.day)
	if run.track == "eigen": TRACKS.eigen = Baan.card(run.place, run.pts)
	if _sail_to(_place_of(run.track), "_duel", [run]): return
	if run.track == "eigen" and not Baan.wet(run.pts):
		TRACKS.eigen = Baan.mine()
		_challenged("")
		return
	if foe.is_empty(): _mine = [mode, kind, lap]
	foe = run
	mode = "boat"
	kind = run.kind
	lap = run.track
	_set_player()
	play(true)


func _duel_run(run: Dictionary) -> void:
	if _sail_to(run.place, "_duel_run", [run]): return
	if foe.is_empty(): _mine = [mode, kind, lap, plank, tow_where]
	mode = "board"
	plank = run.board
	tow_where = run.place
	foe = run
	_set_player()
	play(true)


func _no_foe() -> void:
	if foe.is_empty(): return
	var theirs: String = foe.get("track", "")
	foe = {}
	mode = _mine[0]
	if _mine.size() > 3:
		plank = _mine[3]
		tow_where = _mine[4]
	kind = _mine[1]
	lap = _mine[2]
	TRACKS.dag = Daily.card(Prizes.today())
	TRACKS.eigen = Baan.mine()
	# Their course is not yours: put your own back.
	if theirs in ["dag", "eigen"]: _set_track(lap)
	_set_player()


# --- A course of your own ------------------------------------------------------

func play_lay() -> void:
	_no_foe()
	if _sail_to(waters, "play_lay", []): return
	mode = "boat"
	play(false)
	baan.begin()


## Laid out: this run is the first ghost. With more than four the oldest one makes way, and its records.
func laid(new_card: Dictionary, sec: float) -> void:
	var cfg := Book.open()
	for old in Baan.keep(new_card):
		for k in Boat.TYPES:
			var key: String = TRACK + "boat_" + k + "_eigen" + old.id
			if cfg.has_section_key("race", key): cfg.erase_section_key("race", key)
			if FileAccess.file_exists(ghost.path(key)): DirAccess.remove_absolute(ghost.path(key))
	lap = "eigen"
	cfg.set_value("last", "lap", lap)
	TRACKS.eigen = new_card
	_set_track("eigen")
	cfg.set_value("race", _key(), sec)
	Book.keep()
	ghost.keep_as(sec, _key(), Map.course)
	_bank()
	started = false
	race_time = sec
	best = sec
	sound.one("finish", 1.0)
	prizes.add("eigenbaan")
	prizes.save()
	hud.menu_open(true)
	hud.menus.result({"title": "Baan ligt klaar!", "value": "%d meter" % (int(new_card.far / 10.0) * 10), "rows": ["Jij deed er %s over. Dat is de tijd om te verslaan." % Hud.clock(sec), "%d poorten door %s. Stuur hem naar een vriend, dan vaart jouw geest mee." % [new_card.to + 1, Map.PLACES[Map.place].name]], "buttons": [["Racen", true, play.bind(true)], ["Uitdagen", false, _dare], ["Menu", false, _main_menu]]})


## The race you have just sailed, for a friend.
func _dare() -> void:
	if mode == "board":
		_send(Uitdaging.pack_run({"place": tow_where, "board": plank, "score": score, "name": boat_name}), Uitdaging.tell_run(boat_name, plank, Map.PLACES[tow_where].name, score))
		return
	var code := Uitdaging.pack({"track": track, "place": Map.place, "pts": TRACKS[track].get("pts", PackedVector2Array()), "day": TRACKS.dag.day if track == "dag" else 0, "kind": kind, "time": race_time, "name": boat_name, "frames": ghost._new})
	_send(code, Uitdaging.tell(boat_name, TRACKS[track].name if track != "eigen" else "een eigen baan van %d meter door %s" % [int(TRACKS.eigen.far / 10.0) * 10, Map.PLACES[Map.place].name], Hud.clock(race_time)))


func _send(code: String, text: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(()=>{const u=location.href.split('#')[0].split('?')[0]+'#u=%s',t=%s;if(navigator.share)navigator.share({text:t,url:u}).catch(()=>{});else if(navigator.clipboard)navigator.clipboard.writeText(t+' '+u).then(()=>alert('De link staat op je klembord. Plak hem in een berichtje.'))})()" % [code, JSON.stringify(text)], true)
	else: DisplayServer.clipboard_set(text + " #u=" + code)


## Got a link, but the game is on your home screen: paste it here.
func _paste_dare() -> void:
	var said = JavaScriptBridge.eval("prompt('Plak hier de link van je vriend')") if OS.has_feature("web") else DisplayServer.clipboard_get()
	if said != null and str(said).strip_edges() != "": _challenged(str(said))


func run_time() -> float: return Beurt.TIME if turns.on else INF if loose else RUN_TIME


## Between friends a race is worth its time, and nothing is written down.
func _turn_raced(sec: float) -> void:
	_bank()
	racing = false
	started = false
	next_gate = TRACKS[track].from
	sound.one("finish", 0.9)
	turns.came(-int(sec * 100.0))


## Trick run behind the boat: as many points as you can before the time is up.
func _run(dt: float) -> void:
	race_time += dt
	if loose and race_time > 45.0 and race_time < 226.0 and fmod(race_time, 0.2) < dt and world.now in ["dag", "avond"]:
		# No clock, but the sun does go down.
		world.between("dag", "avond", clampf((race_time - 45.0) / 180.0, 0.0, 1.0))
	if race_time < run_time() or boat.airborne and race_time < run_time() + 3.0:
		return
	_bank()
	_result(score, score > best)


func _result(value: float, better: bool) -> void:
	_bank()
	racing = false
	started = false
	next_gate = TRACKS[track].from
	sound.one("finish", 1.0 if better else 0.8)
	if turns.on:
		turns.came(int(value))
		return
	var rows := []
	var came: Array = strijd.over() if strijd.on else []
	if came: rows.append(came[2])
	if best > 0.0:
		rows.append((("%+.1f s ten opzichte van je record" if mode == "boat" else "%+d punten ten opzichte van je record") % (value - best)).replace(".", ","))
	if mode == "boat":
		var n := _race_stars(value)
		var more := Tijd.next(value, n, _race_goal(n + 1) if n < 3 else 0.0)
		if more != "": rows.append(more)
		var tip := lost.tip()
		rows.append(tip if tip != "" else "Score %d" % score)
	if mode == "board" and goals.on:
		goals.most("punten", score)
		for t in goals.got: rows.append("Doel gehaald: " + t.to_lower())
		if goals.got.is_empty() and not goals.open().is_empty(): rows.append(Doelen.next(goals.place).strip_edges())
		goals.stop()
	if mode == "board" and run_high >= 1.0: rows.append(("Hoogste sprong %.1f m" % run_high + ("" if run_high >= float(Book.open().get_value("last", "hoog", 0.0)) - 0.05 else ", je record is %.1f m" % Book.open().get_value("last", "hoog", 0.0))).replace(".", ","))
	if mode == "board" and beside.asked > 0: rows.append("%d van de %d trucs van %s nagedaan" % [beside.done, beside.asked, beside.name_()])
	if foe.has("score"):
		rows.push_front("%d punten %s dan %s" % [absi(int(value) - foe.score), "meer" if value >= foe.score else "minder", foe.name])
	elif foe:
		var gap: float = value - foe.time
		rows.push_front("%s s %s dan %s" % [("%.1f" % maxf(0.1, absf(gap))).replace(".", ","), "sneller" if gap < 0.0 else "langzamer", foe.name])
	if better and value > 0.0 and not loose:
		best = value
		var cfg := Book.open()
		cfg.set_value("race", _key(), best)
		Book.keep()
	if mode == "boat" and track == "dag" and not _strange():
		var row := _streak()
		var cfg := Book.open()
		if cfg.get_value("daily", "last", 0) != TRACKS.dag.day:
			row += 1
			cfg.set_value("daily", "row", row)
			cfg.set_value("daily", "last", TRACKS.dag.day)
			Book.keep()
		rows.append("%d %s op rij de dagrace gevaren" % [row, "dag" if row == 1 else "dagen"])
	hud.menu_open(true)
	if cup.on and came:
		var q: Array = cup.score(strijd.order())
		# The last boats come in behind the card.
		hud.menus.result({"title": q[0], "rows": [came[2]] + q[1], "buttons": [["Naar het podium", true, _podium]] if q[2] else [["Volgende race", true, play_cup], ["Later verder", false, _elsewhere]]})
		_told = rows
		return
	var card := {"title": ("Gewonnen!" if (value > foe.score if foe.has("score") else value < foe.time) else "Net niet!") if foe else ("Gewonnen van alle vier!" if came[0] == 1 else "%s van de vijf" % ["Tweede", "Derde", "Vierde", "Vijfde"][came[0] - 2]) if came else "Lekker gevaren!" if loose and mode == "board" else "Nieuw record!" if better and value > 0.0 else "Gehaald!", "value": Hud.clock(value) if mode == "boat" else "%d punten" % value, "rows": rows, "stars": _race_stars(value) if mode == "boat" else -1, "radio": _to_radio(), "buttons": [["Nog een keer", true, play.bind(true)]] + ([["Stuur terug" if foe else "Daag vriend uit", false, _dare]] if mode == "boat" or score >= 10 and not loose else []) + [["Andere baan" if mode == "boat" else "Ander plankje", false, _elsewhere], ["Menu", false, _main_menu]]}
	if again.ready() and film.can(): card["film"] = func(): _film(card)
	var page: Callable = hud.menus.result.bind(card)
	if mode != "board" or not again.ready():
		page.call()
		return
	# First your best jump again. A tap skips it.
	trail.clear()
	again.begin(boat, func():
		trail.clear()
		page.call())
	hud.menus.again(again.name_ + again.high(), func(): again.done(boat))
	_told = rows


## Jumps with the boat that are kept for a film.
func _filmed() -> bool: return mode == "boat" and film.can() and (game == "vrij" or racing) and not day.on and not pursuit.on


## Your best jump as a film of some eight seconds, recorded while it plays. A tap stops it.
func _film(card: Dictionary) -> void:
	var back: Callable = hud.menus.result.bind(card)
	trail.clear()
	hud.album.visible = false
	again.begin(boat, func():
		trail.clear()
		hud.album.visible = true
		if again.shot != again.END:
			film.drop()
			back.call()
			return
		film.stop()
		hud.menus.result({"title": "Filmpje klaar", "rows": ["Even opslaan"], "buttons": []})
		var wait := 0.0
		while film.state() == "bezig" and wait < 8.0:
			wait += get_process_delta_time()
			await get_tree().process_frame
		if started or hud.menus.page != "uitslag": return
		if film.state() != "klaar":
			hud.menus.result({"title": "Net niet", "rows": ["Je telefoon kreeg het filmpje niet rond. Een foto maken kan wel, onder pauze."], "buttons": [["Terug", true, back]]})
			return
		hud.menus.result({"title": "Filmpje klaar", "rows": [("%s, vanaf de kant en nog eens langzaam." if again.helm else "%s, vanaf de boot en nog eens langzaam.") % again.name_], "buttons": [["Delen", true, film.share], ["Nog eens", false, _film.bind(card)], ["Terug", false, back]]}), true)
	hud.menus.clip(Map.PLACES[Map.place].name, again.name_ + again.high(), func(): again.done(boat))
	film.begin()


# --- Building ----------------------------------------------------------------

func _build_boat() -> void:
	boat_node = Node3D.new()
	add_child(boat_node)
	body = Node3D.new()
	boat_node.add_child(body)
	tow_node = Node3D.new()
	add_child(tow_node)
	rope = World.add(self, ImmediateMesh.new(), World.material(Color(0.95, 0.80, 0.25), 0.2), Vector3.ZERO)
	rope.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	rope.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 40, 6000))
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	spray = CPUParticles3D.new()
	spray.amount = 90
	spray.lifetime = 0.8
	spray.local_coords = false
	spray.position = Vector3(0, 0.1, 2.1)
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(0.5, 0.05, 0.2)
	spray.direction = Vector3(0, 1, 0.7)
	spray.spread = 32.0
	spray.initial_velocity_min = 1.5
	spray.initial_velocity_max = 4.0
	spray.gravity = Vector3(0, -9, 0)
	spray.scale_amount_min = 0.5
	spray.scale_amount_max = 1.4
	spray.angle_min = -180.0
	spray.angle_max = 180.0
	spray.mesh = World.drops(0.44, Color(0.95, 0.98, 1.0, 0.85))
	boat_node.add_child(spray)

	splash = spray.duplicate()
	splash.emitting = false
	splash.one_shot = true
	splash.explosiveness = 0.95
	splash.amount = 70
	splash.position = Vector3.ZERO
	splash.emission_box_extents = Vector3(1.1, 0.05, 1.8)
	splash.direction = Vector3.UP
	splash.spread = 55.0
	splash.initial_velocity_min = 2.5
	splash.initial_velocity_max = 6.5
	boat_node.add_child(splash)

	for side in [-1.0, 1.0]:
		var b: CPUParticles3D = spray.duplicate()
		b.emitting = false
		b.amount = 34
		b.lifetime = 0.55
		b.position = Vector3(side * 0.75, 0.12, -0.7)
		b.emission_box_extents = Vector3(0.08, 0.03, 0.7)
		b.spread = 20.0
		b.scale_amount_max = 1.0
		boat_node.add_child(b)
		bow.append(b)

	fluff = spray.duplicate()
	fluff.emitting = false
	fluff.amount = 40
	fluff.lifetime = 1.3
	fluff.position = Vector3(0, 0.9, -1.2)
	fluff.emission_box_extents = Vector3(1.1, 0.6, 0.6)
	fluff.direction = Vector3(0, 1, 0)
	fluff.spread = 80.0
	fluff.initial_velocity_max = 3.0
	fluff.gravity = Vector3(0.6, -2.2, 0)
	fluff.mesh = World.puff(0.14, Color(0.86, 0.74, 0.50, 0.9))
	boat_node.add_child(fluff)

	ring = MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	ring.mesh = flat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = RING
	ring.material_override = paint
	add_child(ring)

	arrow = Node3D.new()
	add_child(arrow)
	# A flat arrow with a dark edge, drawn over everything: trees and bridges do not hide it.
	for k in 2:
		var e := 0.17 if k == 0 else 0.0
		var pts := [Vector3(0, 0, -1.15 - e * 1.6), Vector3(0.85 + e * 1.7, 0, 0.10 + e), Vector3(0.36 + e, 0, 0.10 + e), Vector3(0.36 + e, 0, 1.0 + e), Vector3(-0.36 - e, 0, 1.0 + e), Vector3(-0.36 - e, 0, 0.10 + e), Vector3(-0.85 - e * 1.7, 0, 0.10 + e)]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in [[0, 1, 6], [2, 3, 4], [2, 4, 5]]:
			for q in t: st.add_vertex(pts[q])
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.no_depth_test = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.render_priority = 20 + k
		m.disable_fog = true
		m.albedo_color = [Color(0.07, 0.10, 0.10), Color(1.0, 0.56, 0.10)][k]
		_arrow_paint.append(m)
		World.add(arrow, st.commit(), m, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam = World.add(self, World.cyl(1.5, 16.0, 1.5), world._shader(BEAM), Vector3.ZERO)
	for n in [arrow, beam]: preload("res://scripts/album.gd").aside(n)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.visible = false


## The buttons at the end of a game stand where they were put. Turn the phone then, and they would be off the screen.
func _ends() -> void:
	var view_: Vector2 = hud.menus.view
	for g in [keil, slinger, bom, fierljep, mand, helling, steek, bak, koor, band]:
		var all: Array = g._end.get_children().filter(func(c): return c is Button and not c.is_queued_for_deletion())
		var n := all.size()
		if not g.on or n == 0: continue
		var pile: bool = n > 2 and hud.tall
		var w := minf(view_.x - 40.0, 560.0 if n < 3 else 760.0)
		var one := w if pile else (w - 12.0 * (maxi(n, 2) - 1)) / maxi(n, 2)
		var y: float = view_.y - 110.0 - hud.menus.edge.y if g in [bak, koor, band] and not pile else view_.y * (0.60 if hud.tall else 0.70)
		for i in n:
			all[i].size = Vector2(one, 74.0 if pile else 80.0)
			all[i].position = Vector2((view_.x - w) * 0.5, y + i * 86.0) if pile else Vector2(view_.x * 0.5 + (i - n * 0.5) * (one + 12.0) + 6.0, y)


var _glass := Vector2.ZERO
func _layout() -> void:
	var win := get_window()
	var is_tall := win.size.y > win.size.x
	win.content_scale_size = Vector2i(720, 1280) if is_tall else Vector2i(1280, 720)
	# Phones report very dense pixels: draw the 3D part at a size they can keep up with.
	get_viewport().scaling_3d_scale = maxf(clampf(1500.0 / maxf(win.size.x, win.size.y), 0.5, 1.0) * sharp, 0.35)
	var turned: bool = hud.tall != is_tall
	var grown: bool = _glass != Vector2.ZERO and (_glass - get_viewport().get_visible_rect().size).length() > 24.0
	controls.size = get_viewport().get_visible_rect().size
	if OS.has_feature("web"):
		# The notch and the line at the bottom, measured by the page.
		var said = JavaScriptBridge.eval("window.spelRand?spelRand():''")
		if said is String and said.count(",") == 4:
			var n: PackedFloat64Array = said.split_floats(",")
			hud.room = Vector4(n[0], n[1], n[2], n[3]) * (controls.size.x / maxf(n[4], 1.0))
	_glass = controls.size
	hud.layout(controls.size, is_tall)
	if turned or grown: _ends()
	# The same way up, but another size: the bar of the browser came or went, or somebody pulls at the window.
	if grown and not turned and (menu_open or not started) and not get_viewport().gui_get_focus_owner() is LineEdit:
		var at: String = hud.menus.page
		if at == "uitslag": hud.menus.fit_card()
		elif at == "kalender": _calendar()
		elif at == "foto": _photo()
		elif at not in ["", "foto", "stempel", "praat"]: _page.call_deferred(at)
	# Turned over in a menu: build the same page again. A conversation or a result starts again as the list.
	if turned and (menu_open or not started):
		var at: String = hud.menus.page
		if at == "kalender":
			_calendar()
			return
		if at in ["foto", "stempel"]:
			_photo()
			return
		if resting:
			_paused()
			return
		if at in ["praat", "uitslag"]:
			if started or countdown > 0.0: return
			if at == "uitslag" and not menu_open: _main_menu()
			else: _turned()
		elif at != "": _page(at)


## A phone that is turned during a conversation: say it again, in the new shape.
func _turned() -> void:
	var m = hud.menus
	if m.page == "praat": m.talk(m._talk, m._after)
	else: _main_menu()
