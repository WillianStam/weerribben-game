extends Node3D
## Friends on the bank who want to come along, while you sail around freely. Lie still beside them and they hop in, sit on
## the benches, lean into the bends and throw their arms up in a jump. Bring them where they want to go: the more there was
## to laugh about on the way, the more it is worth. A flat old boat full of people, that is what the lake is for.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Person = preload("res://scripts/person.gd")
const Feest = preload("res://scripts/feest.gd")
const Album = preload("res://scripts/album.gd")
const Snack = preload("res://scripts/snack.gd")
const Mate = preload("res://scripts/mate.gd")
const Crew = preload("res://scripts/crew.gd")

const NEAR := 6.5
const STILL := 5.0
## Per boat: where they sit, which way they look (0: forward, PI: at you), how high the floor is.
const SEATS := {
	"boat": [[Vector3(-0.38, 0.39, -0.30), 0.0, 0.07], [Vector3(0.38, 0.39, -0.30), 0.0, 0.07], [Vector3(0, 0.58, -1.50), PI, 0.07]],
	"fluister": [[Vector3(-0.48, 0.37, 0.0), -PI * 0.5, 0.06], [Vector3(0.48, 0.37, 0.35), PI * 0.5, 0.06], [Vector3(-0.48, 0.37, 0.95), -PI * 0.5, 0.06]],
	"punter": [[Vector3(0, 0.56, -0.95), PI, 0.24], [Vector3(0, 0.53, -0.10), PI, 0.22]],
	"kanadees": [[Vector3(0, 0.30, -1.10), 0.0, 0.03]],
	"jol": [[Vector3(-0.36, 0.44, 0.12), 0.0, 0.07], [Vector3(0.36, 0.44, 0.12), 0.0, 0.07]],
	"zwaan": [[Vector3(0, 0.47, -0.32), PI, 0.08]],
	"visser": [[Vector3(-0.45, 0.36, -0.35), -PI * 0.5, 0.06], [Vector3(0.45, 0.42, 0.30), PI * 0.5, 0.06]],
	"console": [[Vector3(-0.42, 0.63, -1.62), PI, 0.22], [Vector3(0.42, 0.63, -1.62), PI, 0.22], [Vector3(0, 0.42, -0.95), 0.0, 0.18]],
	"rubber": [[Vector3(-0.32, 0.44, 0.30), 0.0, 0.05], [Vector3(0.32, 0.44, 0.30), 0.0, 0.05], [Vector3(0, 0.38, -0.95), PI, 0.05]],
	"sloep": [[Vector3(-0.42, 0.64, -0.90), PI, 0.10], [Vector3(0.42, 0.64, -0.90), PI, 0.10]],
	"moeras": [[Vector3(0, 0.29, -1.05), PI, 0.0], [Vector3(-0.45, 0.37, -0.60), 0.0, -0.05]],
	"koffer": [[Vector3(-0.62, 0.36, -0.40), -0.9, 0.36], [Vector3(0.62, 0.36, -0.45), 0.9, 0.36], [Vector3(-0.62, 0.36, -1.35), -1.2, 0.36], [Vector3(0.62, 0.36, -1.40), 1.2, 0.36]],
	"ton": [[Vector3(-0.62, 0.36, -0.55), -0.9, 0.36], [Vector3(0.62, 0.36, -0.75), 0.9, 0.36], [Vector3(0, 0.36, -1.60), PI, 0.36], [Vector3(-0.62, 0.36, 0.65), -1.2, 0.36]],
	"speed": [[Vector3(-0.38, 0.41, 0.46), 0.0, 0.08], [Vector3(0, 0.79, 1.78), 0.0, 0.57]],
	"ski": [[Vector3(0, 0.86, 0.90), 0.0, 0.28]],
}
const LOOKS := [
	["eyes", "crop", "sleeves", "palms", "shorts", "calves", "feet"], ["shades", "long", "bare", "palms", "shorts", "calves", "feet"], ["eyes", "krul", "sleeves", "palms", "shorts", "calves", "sneakers"],
	["shades", "straw", "hair", "sleeves", "palms", "shorts", "calves", "feet"], ["eyes", "staart", "bare", "palms", "shorts", "calves", "feet"], ["eyes", "beard", "cap", "hair", "bare", "palms", "shorts", "calves", "feet"],
]
const ASK := ["Hé! Mag ik mee?", "Heb je nog plek?", "Hierheen!", "Hallo, veerman!", "Wij hebben bitterballen!"]
const IN := ["\"Schuif eens op!\"", "\"Waar is het bier?\"", "\"Is dit ding verzekerd?\"", "\"Ik zit vooraan!\""]
const WHEE := ["WOEHOE!", "Nog een keer!", "Mijn haar!", "Mijn bier!", "Hahaha!", "Handjes omhoog!"]
## What they want on the way, in the order of _does: a jump, a drift, full speed, standing still, reeds, a round turn, a fish.
const WISH := ["Spring eens!", "Doe eens een drift!", "Vol gas!", "Stop even, een foto!", "Door het riet!", "Maak eens een rondje!", "Gooi een lijntje uit!"]
const GLAD := ["\"Dat bedoel ik!\"", "\"Nu mag ik nooit meer lopen!\"", "\"Die zet ik op internet!\"", "\"Mijn moeder mag dit niet weten!\""]
const OW := ["\"Mijn bier!\"", "\"Kijk dan uit!\"", "\"Ik word zeeziek!\"", "\"Wie heeft jou leren varen?\""]
const BYE := ["\"Topschipper!\"", "\"Zelfde tijd morgen?\"", "\"Ik loop terug, hoor.\"", "\"Vijf sterren!\""]

var main: Node
## "" nobody, "wait" on the bank, "in" hopping in, "on" on board, "out" hopping off.
var state := ""
var at := Vector2.ZERO
var to := Vector2.ZERO
var where := ""
var fun := 0.0
var _who: Array[Person] = []
var _t := 0.0
var _still := 0.0
var _rest := 25.0
var _quays: Array = []
var _asked := false
var _said := 0.0
var _up := 0.0
var _lean := 0.0
var _from: Array = []
var _model: Node3D
var _left := Vector2.INF
var _beat := 0
const FISHING := 6
var _fish := 0
var _wish := -1
var _had: Array = []
var _wish_t := 0.0
var _done := 0.0
var _spin := 0.0
var _was_yaw := 0.0
var _asks := 0
## What it says under the next photo, when it should be something in particular.
var caption := ""
var _shot := false
var _smile := 0.0
## Where the boat was when somebody called for a picture.
var _was_at := Vector2.ZERO
var _from_there := Vector3.INF
## How often you sailed on: then they ask less.
var _passed := 0
var _rng := RandomNumberGenerator.new()


func setup(new_main: Node) -> void:
	main = new_main
	_rng.randomize()
	visible = false
	for i in range(8, Map.route.size() - 4, 4):
		var p: Vector2 = Map.route[i]
		var half := -Map.water_distance(p)
		if half < 2.2 or half > 9.0: continue
		var d := (Map.route[i + 2] - Map.route[i - 2]).normalized()
		for side in [Vector2(-d.y, d.x), Vector2(d.y, -d.x)]:
			var q: Vector2 = p + side * (half + 0.9)
			var w := Map.water_distance(q)
			if w < 0.4 or w > 2.5 or Map.cover(q, 0) > 0.08 or Map.cover(p + side * (half - 0.8), 0) > 0.1: continue
			if Map.near(q, "house").any(func(h): return Vector2(h[0], h[1]).distance_to(q) < maxf(h[3], h[4]) * 0.5 + 1.8): continue
			if Map.near(q, "bridge").any(func(b): return Vector2(b[0], b[1]).distance_to(q) < 9.0): continue
			if not _quays.is_empty() and q.distance_to(_quays[-1]) < 24.0: continue
			_quays.append(q)
			break


func reset() -> void:
	_clear()
	_rest = 14.0
	if main.game == "vrij" or main.game == "story" and main.story.friends(): main.hud.album.warm(Vector3(main.boat.pos.x, 1.0, main.boat.pos.y))
	_passed = 0
	_left = Vector2.INF


func _clear() -> void:
	for w in _who:
		if is_instance_valid(w): w.queue_free()
	_who.clear()
	state = ""
	visible = false
	_t = 0.0


## Somebody else decides who stands where: the story, or the day.
func _led() -> bool: return main.game == "story" or main.day.on


func seats() -> Array: return SEATS.get(main.kind, []) if not main.duty.aboard else []


## So many friends on the bank at this place.
func appear(where_: Vector2, many := -1) -> void:
	_clear()
	at = where_
	var room := seats().size()
	if room == 0: return
	if many < 0: many = _rng.randi_range(mini(2, room), room)
	var first := _rng.randi()
	for i in mini(many, room):
		var who := Person.new()
		add_child(who)
		if main.day.on: Mate.dress(who, main.day.group[i % main.day.group.size()], true)
		elif main.game == "story" and main.story.job.has("pal"): Mate.dress(who, main.story.job.pal, true)
		elif main.game == "story" and main.story.now >= main.story.FIRST: Mate.dress(who, [0, 2, 4][i % 3], true)
		else: _random(who, first, i)
		who.visibility_range_end = 120.0
		_who.append(who)
	state = "wait"
	_asked = false
	_still = 0.0


func _random(who: Person, first: int, i: int) -> void:
	var n: int = (first + i) % LOOKS.size()
	var skin: Color = Feest.SKINS[(first / 7 + i * 3) % 5]
	who.wear("feest", {0: skin, 1: Feest.TINTS[(first + i * 2) % 6] if LOOKS[n].has("sleeves") else skin, 2: Feest.TINTS[(first + i * 2 + 3) % 6], 3: Color(0.9, 0.88, 0.84), 4: Feest.HAIRS[(first / 3 + i * 2) % 5], 5: Feest.TINTS[(first + i + 4) % 6]}, false, LOOKS[n], (first + i) % 4)


## boat: yours. may: sailing around freely. chased: somebody is after you; whoever is on board thinks that is wonderful.
func step(dt: float, boat, may: bool, chased: bool) -> void:
	_t += dt
	_said = maxf(0.0, _said - dt)
	if state in ["in", "on"] and (not is_instance_valid(_model) or not _model.is_inside_tree()):
		_clear()
		_rest = 20.0
	if not may:
		if state != "": _clear()
		_rest = 10.0
		return
	match state:
		"":
			_rest -= dt
			if _led(): return
			if _rest <= 0.0 and not chased and main.life.mate.state != "wait":
				_rest = 1.0
				_look(boat)
		"wait": _wait(dt, boat, chased)
		"in":
			if _t > 0.7:
				state = "on"
				_t = 0.0
		"on": _ride(dt, boat, chased)
		"out":
			if _t > 1.1:
				_clear()
				_rest = 30.0


func _look(boat) -> void:
	var ahead := Boat.dir(boat.vel_yaw)
	var best := Vector2.INF
	var len := 140.0
	for q in _quays:
		var d: float = q.distance_to(boat.pos)
		if d > 45.0 and d < len and (q - boat.pos).dot(ahead) > d * 0.3 and q.distance_to(_left) > 120.0:
			len = d
			best = q
	if best != Vector2.INF: appear(best)


func _wait(dt: float, boat, chased: bool) -> void:
	var d := at.distance_to(boat.pos)
	if d > 170.0 and not _led():
		_left = at
		_clear()
		_passed = mini(_passed + 1, 4)
		_rest = 20.0 * _passed
		return
	if d < 45.0 and not _asked:
		_asked = true
		main.hud.say("%s mee" % ("Een vriend wil" if _who.size() == 1 else "%d vrienden willen" % _who.size()), "Stapvoets erlangs, dan stappen ze in" if main.gear > 0 else "Kruip maar naar ze toe")
		main.life.shout.call_out(ASK[_rng.randi() % ASK.size()], Vector3(at.x, Map.ground(at) + 2.3, at.y))
	if d > 60.0: _asked = false
	if chased or d > NEAR + minf(boat.type.get("half", 1.0), 1.5) or absf(boat.speed) > STILL or boat.airborne:
		_still = 0.0
		return
	_still += dt
	if _still > 0.35: board()


## The boat they are in: yours, or the one that pulls you when you are on the board yourself.
func _under() -> Node3D: return main.tow_node if main.mode == "board" else main.body


## Somebody of the story who sits in your boat from the start.
func along(who_: String) -> void:
	_clear()
	_model = null
	for c in main.body.get_children():
		if c.has_meta("model") and c is Node3D: _model = c
	if not _model or seats().is_empty(): return
	var who := Person.new()
	_model.add_child(who)
	who.wear(main.scene.CAST[who_][1], main.scene.CAST[who_][2])
	_who.append(who)
	_wish = -1
	fun = 0.5
	to = Vector2.INF
	state = "on"


## All aboard.
func board() -> void:
	_model = null
	for c in _under().get_children():
		if c.has_meta("model") and c is Node3D: _model = c
	if not _model: return
	_from.clear()
	for w in _who:
		var g := w.global_transform
		w.get_parent().remove_child(w)
		_model.add_child(w)
		_from.append(_model.global_transform.affine_inverse() * g)
	state = "in"
	_t = 0.0
	fun = 0.0
	_passed = 0
	_asks = 0
	_shot = false
	_wish = -1
	_had.clear()
	_wish_t = 9.0
	if main.game == "story":
		to = main.story.place()
		where = main.story.job.get("where", "")
		if main.story.job.type == "wish": _wish_t = 3.0
		else: main.course.begin(to)
	elif main.day.on:
		to = main.day.place()
		where = ""
		main.course.stop()
	else:
		_choose()
		main.course.begin(to)
	main.sound.one("thud", 1.3, 0.5)
	main.hud.say("Iedereen zit!" if _who.size() > 1 else "Aan boord!", ("Naar %s. " % where if where != "" else "") + IN[_rng.randi() % IN.size()])


func _choose() -> void:
	var list := []
	if Map.place == "belt": list.append([Feest.MID + Vector2(0.0, 13.0), "het grote vlot"])
	if main.vlot.home() and main.vlot.shown.has("vaten"): list.append([main.vlot.MID + Vector2(-9, -3), "jullie vlot"])
	list.append([Snack.at, "De Natte Hap"])
	var far := Vector2.INF
	for k in 30:
		var q: Vector2 = _quays[_rng.randi() % _quays.size()]
		var d := q.distance_to(main.boat.pos)
		if d > 220.0 and d < 520.0: far = q
	if far != Vector2.INF: list.append([far, "een feestje aan de kant"])
	list = list.filter(func(q): return (q[0] as Vector2).distance_to(main.boat.pos) > 120.0)
	var pick: Array = list[_rng.randi() % list.size()] if not list.is_empty() else [Snack.at, "De Natte Hap"]
	to = pick[0]
	where = pick[1]


func _ride(dt: float, boat, chased: bool) -> void:
	fun = maxf(0.0, fun - 0.006 * dt)
	if chased: fun = minf(1.0, fun + 0.02 * dt)
	if main.mode == "board" or main.game == "story" and main.story.job.has("rider"): return
	# In a race against another boat they only shout.
	if main.day.on and main.day.other.state in ["klaar", "vaart"]: _wish = -1
	else: _want(dt, boat, chased)
	# At the raft there is all the room in the world: turning in slowly is good enough.
	var raft: bool = where in ["het grote vlot", "jullie vlot"] or main.day.on
	if to.distance_to(boat.pos) < (24.0 if raft else 15.0) and absf(boat.speed) < (8.0 if raft else STILL):
		if not _led() or (main.day.may_land() if main.day.on else main.story.may_land()): land()


## Now and then somebody wants something. No harm if you do not.
func _want(dt: float, boat, chased: bool) -> void:
	var all: bool = main.game == "story" and main.story.job.type == "wish"
	_wish_t -= dt
	if _wish < 0:
		if _wish_t > 0.0 or chased or not all and to.distance_to(boat.pos) < 80.0: return
		# The second thing they want is a photo, if there is none yet.
		var many := WISH.size() if main.game == "vrij" else FISHING
		_wish = 3 if _asks == 1 and not _shot else _rng.randi() % many
		# Not the same thing twice in a row.
		while _wish in _had: _wish = (_wish + 1) % many
		_asks += 1
		# No reeds in a village, and no standing still for who lies still already.
		if _wish == 4 and not range(12).any(func(i): return Map.reeds(boat.pos + Vector2.from_angle(i * TAU / 6.0) * (12.0 if i < 6 else 30.0))): _wish = 0
		if _wish == 3 and (boat.speed < 6.0 or main.life.mate.state == "tow"): _wish = 1
		_had.append(_wish)
		if _had.size() > 3: _had.pop_front()
		_wish_t = 24.0 if _wish != FISHING else 60.0
		_fish = main.vissen.catches
		_done = 0.0
		_spin = 0.0
		_was_yaw = boat.yaw
		main.life.shout.call_out(WISH[_wish], main.body.global_position + Vector3(0, 3.9 if main.hud.play_ui.size.y > main.hud.play_ui.size.x else 2.2, 0))
		return
	if _wish_t <= 0.0 or chased:
		_wish = -1
		_wish_t = 3.0 if all else 12.0
		return
	match _wish:
		0: _done = 1.0 if boat.airborne else 0.0
		1: _done += dt / 0.7 if absf(boat.slip) > (0.15 if boat.type.grip > 9.0 else 0.25) and boat.speed > 7.0 else 0.0
		2: _done = _done + dt / 2.5 if boat.speed > boat.type.cruise * 0.92 else 0.0
		3: _done = _done + dt / 1.6 if absf(boat.speed) < 1.5 else 0.0
		4: _done += dt / 0.8 if boat.in_reeds else 0.0
		5:
			_spin = _spin * (1.0 - 0.05 * dt) + angle_difference(_was_yaw, boat.yaw)
			_was_yaw = boat.yaw
			_done = absf(_spin) / 5.6
		FISHING: _done = 1.0 if main.vissen.catches > _fish else 0.0
	if _done < 1.0: return
	if _wish == 3: _photo(boat)
	_wish = -1
	_wish_t = 3.0 if all else 14.0
	fun = minf(1.0, fun + 0.25)
	main._on_event("Goede schipper", 250)
	main.hud.labels.sub.text = GLAD[_rng.randi() % GLAD.size()]
	main.day.wish()
	if main.game == "story": main.story.note("wens")


## How much stands between the boat and somebody with a camera over there: 0 is a clear view.
func _hidden(here: Vector2, eye: Vector2) -> float:
	var bad := 0.0 if Map.water_distance(eye) < -0.4 else 10.0
	for k in range(2, 6):
		var q := here.lerp(eye, k / 5.0)
		if q.distance_to(Snack.at) < 4.6: bad += 12.0
		if Map.reeds(q): bad += 3.0
		if (Map.near(q, "house") + Map.near(q, "block")).any(func(h): return Vector2(h[0], h[1]).distance_to(q) < minf(h[3], h[4]) * 0.5 + 0.8): bad += 12.0
	for b in main.life.traffic.near(eye, 4.0): bad += 6.0
	return bad


## Everybody on it, seen from the bow, from wherever there is water to stand on.
func _photo(boat) -> void:
	_shot = true
	_up = 1.6
	_smile = 1.6
	_from_there = Vector3.INF
	var here := Vector2(boat.pos)
	var far := 5.6 if main.kind in ["boat", "rubber", "zwaan", "ski"] else 6.8
	# Rather from the bow, but not through a wall or from behind the counter of the chip shop.
	var best := Boat.dir(boat.yaw)
	var least := INF
	for a in [0.5, -0.5, 0.25, -0.25, 0.85, -0.85, 1.3, -1.3, 1.9, -1.9, 2.6]:
		var way := Boat.dir(boat.yaw).rotated(a)
		var bad: float = absf(a) + _hidden(here, here + way * far)
		if bad < least:
			least = bad
			best = way
	var p := here + best * far
	main.sound.one("click", 0.7)
	_from_there = Vector3(p.x, 2.1, p.y)
	_was_at = here


## They have turned round and their arms are up.
func _click() -> void:
	# The photographer sails along: they need a moment to turn round, and the boat does not wait.
	var gone: Vector2 = main.boat.pos - _was_at
	var from := _from_there + Vector3(gone.x, 0.0, gone.y)
	_from_there = Vector3.INF
	main.hud.album.take(from, main.body.global_position + Vector3(0, 0.95, 0), 40.0, caption if caption != "" else Album.BOARD[_rng.randi() % Album.BOARD.size()])
	caption = ""


## Something happened that is worth a scream.
func cheer(points: int) -> void:
	if state != "on": return
	fun = minf(1.0, fun + points / 2500.0)
	if points >= 100: _up = 1.3
	if points >= 150 and _said <= 0.0:
		_said = 4.0
		main.life.shout.call_out(WHEE[_rng.randi() % WHEE.size()], _under().global_position + Vector3(0, 2.2, 0))


## Something came up on the line.
func fished(what: String) -> void:
	if state != "on": return
	fun = minf(1.0, fun + 0.08)
	_up = 1.3
	_said = 4.0
	main.life.shout.call_out(what, _under().global_position + Vector3(0, 2.2, 0))


func bump() -> void:
	if state != "on": return
	fun *= 0.6
	main.day.bump()
	main.hud.labels.sub.text = OW[_rng.randi() % OW.size()]


## Everybody off.
func land() -> void:
	var n := _who.size()
	var points := roundi(n * (150.0 + 450.0 * fun) / 10.0) * 10
	_from.clear()
	for w in _who:
		var g := w.global_transform
		w.get_parent().remove_child(w)
		add_child(w)
		w.global_transform = g
		_from.append(g)
	state = "out"
	_t = 0.0
	if main.course.on and main.course.goal.distance_to(to) < 30.0: main.course.stop()
	main.prizes.add("gast", n)
	var glad := fun
	var off := "Afgezet: %d %s" % [n, "vriend" if n == 1 else "vrienden"]
	main._on_event(off, points)
	# Few points: no board, but what they say still belongs in the middle.
	if not main.hud.praise.busy():
		main.hud._gain = 0.0
		main.hud.say(off, "+%d" % points)
	main.hud.labels.sub.text = BYE[_rng.randi() % BYE.size()]
	main.sound.one("bank", 1.0, 0.8)
	_left = to
	if main.game == "story": main.story.home(glad)
	elif main.day.on: main.day.done()


## One line for the corner of the screen, or nothing.
func line() -> String:
	# On a day out you know who is asking.
	if state == "on" and _wish >= 0: return ("Wens" if not main.day.on else str(Mate.FRIENDS[main.day.group[_asks % main.day.group.size()]].name)) + ": %s   Sfeer %d%%" % [WISH[_wish], roundi(fun * 100.0)]
	if state not in ["in", "on"]: return ""
	return ("Naar %s   " % where if where != "" else "") + "Sfeer %d%%" % roundi(fun * 100.0)


func dots() -> Array:
	if state == "wait": return [[at, Color(1.0, 0.55, 0.13), 6.0]]
	return [[to, Color(1.0, 0.55, 0.13), 6.0]] if state == "on" else []


func update(dt: float, boat) -> void:
	visible = state != ""
	if state == "": return
	_up = maxf(0.0, _up - dt)
	_smile = maxf(0.0, _smile - dt)
	if _smile < 1.0 and _from_there != Vector3.INF and state == "on": _click()
	var t: float = boat.time
	if state == "wait":
		var side: Vector2 = Map.to_bank(at).orthogonal()
		var close := at.distance_to(boat.pos) < 70.0
		for i in _who.size():
			var p := at + side * (i - (_who.size() - 1) * 0.5) * 0.85
			var me: Vector2 = boat.pos - p
			_who[i].transform = Transform3D(Basis(Vector3.UP, atan2(-me.x, -me.y)), Vector3(p.x, maxf(Map.ground(p), 0.12), p.y))
			var ph := t * 9.0 + i * 1.8
			var hop := 0.06 * maxf(0.0, sin(ph * 0.7)) if close else 0.0
			_who[i].pose({"hip": Vector3(0, 0.93 + hop, 0), "fl": Vector3(-0.12, 0.08 + hop, 0), "fr": Vector3(0.12, 0.08 + hop, 0), "hl": Vector3(-0.30, 0.86, -0.06) if i % 2 == 0 or not close else Vector3(-0.40 + 0.14 * sin(ph), 1.85, -0.1),
				"hr": Vector3(0.40 + 0.14 * sin(ph), 1.85, -0.1) if close else Vector3(0.30, 0.86, -0.06)}, dt, 10.0)
		return
	if state == "out":
		var goal := Vector3(to.x, 0.5, to.y)
		if where == "het grote vlot": goal = Vector3(Feest.MID.x, 0.45, Feest.MID.y)
		elif where == "jullie vlot": goal = Vector3(main.vlot.MID.x, 0.45, main.vlot.MID.y)
		elif where != "De Natte Hap": goal.y = maxf(Map.ground(to), 0.12)
		for i in _who.size():
			var f := clampf((_t - i * 0.12) / 0.75, 0.0, 1.0)
			var a: Transform3D = _from[i]
			var p := a.origin.lerp(goal + Vector3((i - 1) * 0.9, 0, 0), f) + Vector3(0, 5.0 * f * (1.0 - f), 0)
			_who[i].global_transform = Transform3D(Basis(Vector3.UP, atan2(a.origin.x - goal.x, a.origin.z - goal.z)), p)
			_leap(_who[i], dt)
		return
	if not is_instance_valid(_model): return
	var list := seats()
	var fast := clampf(boat.speed / 24.0, 0.0, 1.0)
	_lean = lerpf(_lean, clampf(boat.steer * 0.7 + boat.slip * 0.7, -1.0, 1.0) * (0.3 + 0.7 * fast), 1.0 - exp(-6.0 * dt))
	_beat += 1
	for i in mini(_who.size(), list.size()):
		var s: Array = list[i]
		# Once they sit, half of them move in one picture and the other half in the next: nobody sees it, the phone feels it.
		if state == "on" and _t > 0.5 and _who.size() > 1:
			if (_beat + i) % 2 == 0: _sit(_who[i], s, i, t, dt * 2.0, boat, fast)
			continue
		if state == "in" and _t < 0.65:
			var f := clampf((_t - i * 0.08) / 0.5, 0.0, 1.0)
			var a: Transform3D = _from[i]
			_who[i].transform = Transform3D(a.basis.slerp(Basis.IDENTITY, f), a.origin.lerp((s[0] as Vector3) - Vector3(0, 0.5, 0), f) + Vector3(0, 3.2 * f * (1.0 - f), 0))
			_leap(_who[i], dt)
			continue
		_who[i].transform = Transform3D.IDENTITY
		_sit(_who[i], s, i, t, dt, boat, fast)


func _leap(who: Person, dt: float) -> void:
	who.pose({"hip": Vector3(0, 0.95, 0), "turn": Vector3.ZERO, "bend": Vector3(-0.3, 0, 0), "hl": Vector3(-0.5, 1.7, -0.3), "hr": Vector3(0.5, 1.7, -0.3), "fl": Vector3(-0.2, 0.35, 0.25), "fr": Vector3(0.2, 0.25, -0.2)}, dt, 16.0)


func _sit(who: Person, s: Array, i: int, t: float, dt: float, boat, fast: float) -> void:
	var seat: Vector3 = s[0]
	var yaw: float = s[1]
	# For a photo everybody turns to the bow.
	var flip := _smile > 0.0 and absf(yaw) > 2.0
	if flip: yaw = 0.35 if i % 2 == 0 else -0.35
	var b := Basis(Vector3.UP, yaw)
	var drop: float = s[2] + 0.07 - seat.y
	var ph := t * 1.0 + i * 2.3
	var wide := 0.36 if main.kind == "ski" else 0.13
	var flat := drop > -0.12
	var air := 0.12 if boat.airborne else 0.0
	# Everybody falls to the outside of the bend together, whichever way they look.
	var over := b.inverse() * Vector3(-_lean * 0.32, 0, 0)
	var p := {}
	p.hip = seat + Vector3(-0.05 * _lean, 0.105 + air + 0.008 * sin(t * 27.0 + i) * fast, 0)
	p.turn = Vector3(0.06 + over.z, yaw, -over.x)
	p.bend = Vector3(-0.08 - over.z * 0.5, 0, over.x * 0.5)
	p.look = Vector3(0.05, 0.35 * sin(ph * 0.45), 0)
	p.knee = b * Vector3(0, 0.7, -0.7)
	p.fl = seat + b * Vector3(-wide, drop, 0.05 if main.kind == "ski" else -0.60 if flat else -0.42)
	p.fr = seat + b * Vector3(wide, drop, 0.05 if main.kind == "ski" else -0.55 if flat else -0.38)
	p.hl = seat + b * Vector3(-0.20, 0.22, -0.34)
	p.hr = seat + b * Vector3(0.20, 0.22, -0.34)
	if main.kind == "ski":
		p.hl = seat + Vector3(-0.17, 0.32, -0.36)
		p.hr = seat + Vector3(0.17, 0.32, -0.36)
	if flip:
		# Feet under the bench: in front of them there is only the bow.
		p.fl = seat + b * Vector3(-wide, maxf(drop, -0.30), -0.10)
		p.fr = seat + b * Vector3(wide, maxf(drop, -0.30), -0.06)
	if _up > 0.0 or boat.airborne:
		p.hl = seat + b * Vector3(-0.34 + 0.06 * sin(t * 13.0 + i), 1.10, -0.10)
		p.hr = seat + b * Vector3(0.34 + 0.06 * sin(t * 12.0 + i), 1.12, -0.10)
	elif absf(_lean) > 0.45:
		# Quick, hold on to something.
		p.hl = seat + b * Vector3(-0.42, 0.05, -0.05)
	elif fmod(ph, 7.0) < 1.6:
		p.hr = seat + b * Vector3(0.10, 0.70, -0.26)
	if main.kind == "kanadees":
		# In the bow you get a paddle too. In time with you, most of the time, and not always on the side that helps.
		if not who.has_node("peddel"):
			var n := Crew.paddle()
			n.name = "peddel"
			who.add_child(n)
		var side: float = boat.side if fmod(t, 23.0) < 17.0 else -boat.side
		var beat: float = boat.oar - 0.35 if fmod(t, 31.0) < 24.0 else boat.oar * 0.7
		var up := seat + Vector3(-0.42, 1.18 + 0.05 * sin(t * 13.0), -0.12)
		var low := seat + Vector3(0.42, 1.18 + 0.05 * sin(t * 12.0), -0.12)
		if _up <= 0.0 and not boat.airborne:
			up = seat + Vector3(side * 0.16, 0.88 - 0.08 * sin(beat), -0.42 - 0.16 * cos(beat))
			low = seat + Vector3(side * 0.50, 0.40 - 0.10 * sin(beat), -0.40 - 0.34 * cos(beat))
			p.turn += Vector3(0.10 * cos(beat) - 0.10, -0.16 * side * cos(beat), 0)
		var left: bool = side < 0.0 and _up <= 0.0 and not boat.airborne
		p.hl = low if left else up
		p.hr = up if left else low
		Crew.grab(who.get_node("peddel"), who.now.hr if left else who.now.hl, who.now.hl if left else who.now.hr)
	who.pose(p, dt, 12.0)
	who.blow(fast, 0.0, dt)
