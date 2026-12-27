extends Node3D
## The real water way between the places. In free sailing you simply carry on past the edge of one map into the next:
## Belt-Schutsloot, Blauwe Hand on the Beulakerwijde, and Giethoorn.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Look = preload("res://scripts/look.gd")
const Nav = preload("res://scripts/nav.gd")
const Trip = preload("res://scripts/trip.gd")
## at: middle of the water close to the edge, out: the way out of the map, wide: how far to either side still counts.
const EXITS := {
	"belt": [{"to": "beulaker", "at": Vector2(1060, -576), "out": Vector2(0.8, -0.6), "wide": 40.0},
		{"to": "zwartsluis", "at": Vector2(-490, 878), "out": Vector2(0.05, 1.0), "wide": 75.0}],
	"beulaker": [{"to": "belt", "at": Vector2(788, 876), "out": Vector2(0.4, 1.0), "wide": 50.0},
		{"to": "giethoorn", "at": Vector2(560, -588), "out": Vector2(0.15, -1.0), "wide": 70.0},
		{"to": "kalenberg", "at": Vector2(-480, -588), "out": Vector2(-0.3, -1.0), "wide": 220.0}],
	"giethoorn": [{"to": "beulaker", "at": Vector2(-436, 890), "out": Vector2(0.0, 1.0), "wide": 150.0}],
	"zwartsluis": [{"to": "belt", "at": Vector2(-470, -588), "out": Vector2(-0.2, -1.0), "wide": 60.0}],
	"kalenberg": [{"to": "beulaker", "at": Vector2(1378, 70), "out": Vector2(0.72, -0.69), "wide": 40.0}]}
const VIA := {"beulaker": "Giethoorn via Beulakerwijde", "giethoorn": "Belt-Schutsloot via Beulakerwijde", "zwartsluis": "Zwartsluis, met sluis"}
const FETCH := 700.0      # start fetching the next map from this far
const TELL := 170.0

signal near(to: String)
signal through(to: String)

var exits: Array = []
var _trip: Node
var _told := {}
var _was := {}       # how far it was a moment ago: only when you are on your way there is it worth telling
var _again := 0      # no second try before this moment (milliseconds)


func setup() -> void:
	for e in EXITS[Map.place]:
		var out: Vector2 = e.out.normalized()
		exits.append({"to": e.to, "at": e.at, "out": out, "wide": e.wide})
		var name_: String = Map.PLACES[e.to].name
		_sign(e.at - out * 30.0, out, name_)
		_sign(e.at - out * 170.0, out, VIA[Map.place if Map.place == "giethoorn" else e.to] if Map.place == "giethoorn" or Map.place == "belt" else name_)
	# On the lap, where you turn off.
	if Map.place == "belt": _sign(Map.route[322], (Map.route[325] - Map.route[321]).normalized(), "Giethoorn: linksaf")


## A board on two posts, on the bank to the right of the water.
func _sign(p: Vector2, way: Vector2, text: String) -> void:
	var side := Vector2(-way.y, way.x)
	var spot := Vector2.INF
	for k in range(3, 60):
		for s in [1.0, -1.0]:
			var q: Vector2 = p + side * s * k
			if spot == Vector2.INF and Map.water_distance(q) > 1.4: spot = q
	# Out on a lake it stands in the water, beside the way.
	if spot == Vector2.INF: spot = p + side * 16.0
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(spot.x, maxf(Map.ground(spot), 0.15), spot.y)
	n.rotation.y = atan2(-way.x, -way.y)
	var wide := Look.big().get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * 0.0085 + 0.5
	var pole := World.material(Color(0.62, 0.64, 0.66))
	for s in [-1.0, 1.0]: World.add(n, World.cyl(0.06, 3.4, 0.06), pole, Vector3(s * (wide * 0.5 - 0.2), 1.7, 0))
	World.add(n, World.box(wide + 0.10, 0.94, 0.05), World.material(Color(0.95, 0.95, 0.94)), Vector3(0, 3.0, 0))
	World.add(n, World.box(wide, 0.84, 0.08), World.material(Color(0.05, 0.16, 0.46)), Vector3(0, 3.0, 0))
	World.melt(n)
	var w := Label3D.new()
	w.text = text
	w.font = Look.big()
	w.font_size = 64
	w.outline_size = 0
	w.pixel_size = 0.0085
	w.double_sided = false
	w.position = Vector3(0, 3.0, 0.05)
	n.add_child(w)


## Only in free sailing.
func step(p: Vector2) -> void:
	for e in exits:
		var rel: Vector2 = p - e.at
		var far := rel.length()
		if far < FETCH and not _trip and Time.get_ticks_msec() > _again and not Map.aboard(e.to):
			_trip = Trip.new()
			add_child(_trip)
			_trip.failed.connect(func():
				_trip.queue_free()
				_trip = null
				_again = Time.get_ticks_msec() + 15000)
			_trip.fetch(e.to)
		var closer: bool = far < _was.get(e.to, 0.0)
		_was[e.to] = far
		if far < TELL and closer and not _told.has(e.to):
			_told[e.to] = true
			near.emit(e.to)
		elif far > TELL * 2.0: _told.erase(e.to)
		if rel.dot(e.out) > 0.0 and absf(rel.cross(e.out)) < e.wide:
			if _trip:
				_trip.queue_free()
				_trip = null
			through.emit(e.to)
			return


## Where you come out when you arrive from that place: [spot, way].
func arrival(from: String) -> Array:
	for e in exits:
		if e.to == from: 
			# The middle of the water there.
			var c := Nav.afloat(e.at - e.out * 14.0, 6)
			return [Nav.place(c) if c >= 0 else e.at - e.out * 14.0, -e.out]
	return []
