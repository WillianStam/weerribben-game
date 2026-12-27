extends Node3D
## Cannonballs off the big raft. Lie still beside it and there is a button. A tap starts the run, a tap at the end of the
## board is the jump, and in the air you hold your thumb down to roll up: rolled up you turn quickly, stretched slowly.
## Hit the water rolled up and right side up and the whole raft gets wet. Three jumps, the highest splash counts.
## Off a bridge it goes without a run: two friends stand on the railing beside you and count down, and you jump with them.

const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/map.gd")
const Person = preload("res://scripts/person.gd")
const Dress = preload("res://scripts/dress.gd")
const Feest = preload("res://scripts/feest.gd")
const Mate = preload("res://scripts/mate.gd")

const LANE := 3.1          # metres east of the middle of the raft
const START := -0.6
## The slide beside your own raft: its lane, where you sit down at the top and where it ends.
const CHUTE := -2.3
const TOP := 2.75
const EDGE := 5.55         # end of the board
const BOARD := 0.66        # height of its top
const RUN := 4.6
const G := 11.0
const SLOW := 1.5          # turning, stretched and rolled up
const QUICK := 6.2
const TURNS := 3
const JURY := ["geert", "truus", "oma"]
const SAYS := {
	"bom": ["Mijn bier is nu water met bier.", "De barbecue is uit.", "Dat voelden ze in Giethoorn.", "Nu is het vlot schoon."],
	"half": ["Een halve bom. Wel nat.", "Bijna rond.", "Meer een grote kikker."],
	"plat": ["AU. Dat hoorde ik.", "Rood is ook een kleur.", "Dat wordt vannacht op je rug slapen."],
	"potlood": ["Is hij al gesprongen?", "Netjes. Te netjes.", "De vissen sliepen erdoor."],
	"duik": ["Een snoekduik! Verkeerde wedstrijd.", "Mooi. Maar niemand is nat."],
	"laat": ["Hij was nog aan het nadenken.", "Dat was geen sprong, dat was vallen."],
}
## Off the railing: height of its top above the deck, for each kind of bridge, and when everybody goes.
const RAILING := {"path": 0.96, "foot": 1.05, "road": 0.89}
const NOW := 2.1
const CALLS := ["Drie!", "Twee!", "Eén!", "NU!"]
const BRIDGE := {
	"bom": ["Van de brug mag niet. Maar het was wel een mooie.", "Mijn koffie is nu slootwater.", "Ik deed dit vroeger in mijn trouwpak."],
	"laat": ["Je vrienden hielpen een handje.", "Dat was geen sprong, dat was een duw."],
}
const NAMES := {"bom": "Bommetje!", "half": "Half bommetje", "plat": "Platte!", "potlood": "Potlood", "duik": "Snoekduik", "laat": "Vergeten te springen"}

var main: Node
## The middle of the raft you jump from.
var mid_ := Feest.MID
var on := false
## "sta" waiting for a tap, "ren", "lucht", "nat", "klaar"
var state := ""
var t := 0.0
var turn := 0
var held := false
var angle := 0.0
var metres := 0.0
var best := 0.0
## The best ever, kept with the medals.
var marks: Array = []
var what := ""
var who: Person
## Where you stand: +z is the way you jump. Straight for a raft, turned for a bridge.
var _frame := Transform3D()
## The bridge you stand on, empty on a raft, and how high its railing is above the water.
var bridge := []
var _high := 0.0
## The two beside you: {p, x, y, vy, z, go, angle, wet}
var pals: Array = []
var _pal_spray: Array = []
var _together := false
var _here := []
## Down the slide instead of off the board.
var slide := false
var _lane := LANE
var _pick: Button
var _z := 0.0
var _x := 0.0
var _y := 0.0
var _vy := 0.0
var _vz := 0.0
var _quality := 0.0
var _ask: Button
var _box: Control
var _tap: Control
var _end: Control
var _spray: CPUParticles3D
var _near := 0.0
var _look := 0.0
var _shot := false
var _eye := Vector3.ZERO
var _record := 0.0
var _word := ""
var _faces: Array = []


func setup(new_main: Node) -> void:
	main = new_main
	_ask = Look.button("Bommetje doen!", Look.ORANGE, 30, func(): begin(_where(), _here))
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
	_end = Control.new()
	_end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_end)


## The big raft, or your own if it already has a board; whichever is near.
func _where() -> Vector2:
	if main.boat.pos.distance_to(Feest.MID) < 26.0: return Feest.MID
	if main.vlot.visible and main.vlot.shown.has("vaten") and main.boat.pos.distance_to(main.vlot.MID) < 26.0: return main.vlot.MID
	return Vector2.INF


## The bridge beside you that you can jump off, with deep water next to it: [bridge, foot of the railing, way out], or empty.
func _bridge_near() -> Array:
	if main.day.on or not main.astray.is_empty(): return []
	var seen := {}
	for d in [Vector2.ZERO, Vector2(11, 0), Vector2(-11, 0), Vector2(0, 11), Vector2(0, -11)]:
		for b in Map.near(main.boat.pos + d, "bridge"):
			if seen.has(b): continue
			seen[b] = true
			if main.boat.pos.distance_to(Vector2(b[0], b[1])) > 17.0: continue
			var spot := edge(b)
			if not spot.is_empty(): return spot
	return []


## The middle of the water under the railing, on the side with the most room to land.
static func edge(b: Array) -> Array:
	if b[5] < 2.2 or b[5] > 4.2 or not RAILING.has(b[6]): return []
	if not Map.raised.is_empty() and Map.raised.has(Vector2i(int(b[0]), int(b[1]))): return []
	var along := Vector2(sin(b[2]), cos(b[2]))
	var best := []
	var deep := -1.5
	for s: float in [-1.0, 1.0]:
		var out := along.orthogonal() * s
		for k in range(-4, 5):
			var foot: Vector2 = Vector2(b[0], b[1]) + along * k * 0.8 + out * (b[4] * 0.5 + 0.06)
			if absf(k * 0.8) > b[3] * 0.5 - 1.6: continue
			var d := maxf(maxf(Map.water_distance(foot + out * 2.0), Map.water_distance(foot + out * 4.5)), Map.water_distance(foot + out * 8.0) + 0.6) + absf(k) * 0.02
			if d < deep and not Map.near(foot, "trunk").any(func(l): return Vector2(l[0], l[1]).distance_to(foot + out * 4.0) < 8.0):
				deep = d
				best = [b, foot, out]
	return best


## The button is there as long as you hang around beside the raft, slowly.
func offer(dt: float) -> void:
	if on: return
	var near: bool = main.started and main.game == "vrij" and main.mode == "boat" and main.countdown <= 0.0 and not main.pursuit.on and absf(main.boat.speed) < 7.5
	if near:
		var raft: bool = Map.place == "belt" and _where() != Vector2.INF
		_look -= dt
		if raft or absf(main.boat.speed) > 3.0 and not main.boat.crawl: _here = []
		elif _look <= 0.0:
			_look = 0.25
			_here = _bridge_near()
		near = raft or not _here.is_empty()
		_ask.text = "Bommetje doen!" if raft else "Van de brug!"
	_near = _near + dt if near else 0.0
	_ask.visible = _near > 0.6
	if _ask.visible:
		var view: Vector2 = main.hud.play_ui.size
		_ask.size = Vector2(310, 78)
		_ask.position = Vector2((view.x - 310.0) * 0.5, view.y - (330.0 if main.hud.tall else 214.0))


func begin(at := Feest.MID, off := []) -> void:
	if on: return
	on = true
	mid_ = at
	bridge = []
	_frame = Transform3D(Basis(), Vector3(at.x, 0, at.y))
	if not off.is_empty():
		bridge = off[0]
		mid_ = off[1]
		_high = bridge[5] + RAILING[bridge[6]]
		if Map.place == "giethoorn" and bridge[6] in ["path", "foot"]: _high += minf(0.075 * bridge[3], 0.55)
		_frame = Transform3D(Basis(Vector3.UP, atan2(off[2].x, off[2].y)), Vector3(mid_.x, 0, mid_.y))
		_friends()
	_ask.visible = false
	main.controls.clear()
	main.started = false
	main.hud.play_ui.visible = false
	main.boat.speed = 0.0
	main.boat_node.visible = false      # it would lie in front of the camera
	_box.visible = true
	turn = 0
	best = 0.0
	_shot = false
	_record = main.prizes.counts.get(_book(), 0.0)
	if not who:
		who = Person.new()
		add_child(who)
	var mine: Array = Dress.parts(true)
	# Swimming gear, and here nobody wears a vest.
	var ink: Dictionary = mine[1].duplicate()
	if Dress.me.kleren[0] != "hawaii": ink[1] = ink[0]
	who.wear("jij_nat", ink, mine[2], mine[0].filter(func(p): return p not in ["vest", "blok"]), mine[3])
	if main.turns.on: Mate.dress(who, main.turns.who[main.turns.now], true)
	if _faces.is_empty(): _faces = JURY.map(func(n): return load("res://ui/%s.jpg" % n))
	if not _spray:
		_spray = main.splash.duplicate()
		_spray.amount = 210
		_spray.lifetime = 1.5
		_spray.emission_box_extents = Vector3(0.5, 0.1, 0.5)
		_spray.spread = 17.0
		_spray.gravity = Vector3(0, -G, 0)
		add_child(_spray)
		for i in 2:
			var s: CPUParticles3D = _spray.duplicate()
			s.amount = 90
			add_child(s)
			_pal_spray.append(s)
	visible = true
	_eye = Vector3.ZERO
	_next()


## In which list the height goes: off a bridge is something else than off a raft.
func _book() -> String: return "bom" if bridge.is_empty() else "brugbom"


## Nobody sails through the place where you come down.
func _clear_water(yes: bool) -> void:
	var at := _frame * Vector3(0, 0, 4.0)
	for b in main.life.traffic.boats:
		if b.node and is_instance_valid(b.node) and b.pos.distance_squared_to(Vector2(at.x, at.z)) < 169.0: b.node.visible = not yes


## Two of the five, one on either side.
func _friends() -> void:
	for p in pals: p.p.queue_free()
	pals.clear()
	var five := range(Mate.FRIENDS.size())
	five.shuffle()
	if main.day.on: five = main.day.group
	# In the story it is these two.
	if main.game == "story": five = [0, 1]
	for i in 2:
		var p := Person.new()
		add_child(p)
		Mate.dress(p, five[i])
		pals.append({"p": p, "who": five[i], "x": [-0.95, 0.95][i], "y": _high, "vy": 0.0, "z": 0.0, "go": 0.0, "angle": 0.0, "wet": -1.0})


## Back to the boat.
func leave() -> void:
	if not on: return
	on = false
	visible = false
	_box.visible = false
	for c in _end.get_children(): c.queue_free()
	main.hud.play_ui.visible = true
	main.started = true
	main.boat_node.visible = true
	_near = -4.0
	for p in pals: p.p.queue_free()
	pals.clear()
	_clear_water(false)
	if main.turns.on:
		if state == "klaar": main.still_over(roundi(best * 10.0))
		return
	if best > 0.0:
		main._on_event(("Bommetje: %.1f m" if bridge.is_empty() else "Van de brug: %.1f m") % best, int(best * 10.0) * 10)
		main.boat.flow = 1.0
		if not bridge.is_empty():
			var key := "brug_%s_%d_%d" % [Map.place, int(bridge[0]), int(bridge[1])]
			if main.prizes.counts.get(key, 0.0) < 1.0:
				main.prizes.counts[key] = 1.0
				main.prizes.add("bruggen")
			main.prizes.add("brugsprong")
			main.day.jumped(best)
			main.story.jumped(best)
			return
		main.day.jumped(best)
		main.story.jumped(best)


func _next() -> void:
	for c in _end.get_children(): c.queue_free()
	state = "sta"
	t = 0.0
	turn += 1
	held = false
	if not chute(): slide = false
	_place()
	angle = 0.0
	what = ""
	marks = []


## Is there a slide here?
func chute() -> bool: return bridge.is_empty() and mid_ == main.vlot.MID and main.vlot.beside == "glijbaan" and main.vlot.shown.has("naam")


static func slope(z: float) -> float:
	var k := clampf((z - TOP) / 2.75, 0.0, 1.0)
	return 1.72 - 1.62 * k + 0.16 * sin(TAU * k) + 0.22 * maxf(0.0, k - 0.72)


func _place() -> void:
	_lane = CHUTE if slide else LANE
	_z = TOP if slide else START
	_x = 0.0
	_y = slope(_z) if slide else Feest.DECK
	if not bridge.is_empty():
		_lane = 0.0
		_z = 0.0
		_y = _high
		_together = false
		for p in pals:
			p.y = _high
			p.vy = 0.0
			p.z = 0.0
			p.go = NOW + randf_range(-0.05, 0.12)
			p.angle = 0.0
			p.wet = -1.0
	for c in _end.get_children(): c.queue_free()
	if not chute(): return
	var view_: Vector2 = main.hud.play_ui.size
	_pick = Look.button("Van de plank" if slide else "Van de glijbaan", Look.TEAL, 26, func():
		if state != "sta": return
		slide = not slide
		t = 0.0
		_place())
	_pick.size = Vector2(300, 76)
	_pick.position = Vector2((view_.x - 300.0) * 0.5, view_.y - (260.0 if main.hud.tall else 130.0))
	_end.add_child(_pick)


func press() -> void:
	match state:
		"sta":
			if t > 0.25:
				state = "ren"
				for c in _end.get_children(): c.queue_free()
				t = 0.0
				main.sound.one("click", 1.2, 0.5)
		"ren": _jump()
		"lucht": held = true
		"nat":
			if t > 1.6: _on()


func release() -> void: held = false


func _touch(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		# A finger also arrives as a mouse: count it once.
		if e is InputEventMouseButton and e.device == InputEvent.DEVICE_ID_EMULATION: return
		if e.pressed: press()
		else: release()


func _unhandled_key_input(e: InputEvent) -> void:
	if not on or e.is_echo() or e.physical_keycode != KEY_SPACE: return
	if e.pressed: press()
	else: release()


func _jump() -> void:
	if not bridge.is_empty():
		_go_along()
		return
	# The closer to the end, the more the board gives back.
	_quality = 1.0 - clampf((EDGE - _z) / 2.4, 0.0, 1.0)
	if _z < 2.6 or slide and _z < TOP + 1.0: _quality *= 0.5
	_vy = 5.2 + 4.1 * _quality
	_vz = 3.0
	if slide:
		# Lower than the board, but you come down with speed.
		_vy = 4.6 + 4.2 * _quality
		_vz = 3.4
	state = "lucht"
	t = 0.0
	_word = "Perfecte afzet!" if _quality > 0.88 else "Goede afzet" if _quality > 0.6 else "Vroeg gesprongen"
	main.sound.one("whoosh", 0.9 + 0.3 * _quality, 0.6)
	held = false


## Off the railing. The nearer to "NU!", the more push you give each other.
func _go_along() -> void:
	var off := t - NOW
	if off < -1.5: return      # still counting: that was only a nervous thumb
	_quality = 1.0 - clampf((absf(off) - 0.05) / 0.75, 0.0, 1.0)
	_together = absf(off) < 0.24
	_vy = 3.6 + 2.6 * _quality
	_vz = 2.6
	state = "lucht"
	# The two beside you go on counting: their clock starts again with yours.
	for p in pals: p.go = maxf(0.0, p.go - t)
	t = 0.0
	_word = "Tegelijk!" if _together else "Net te vroeg" if off < 0.0 else "Net te laat"
	main.sound.one("whoosh", 0.9 + 0.3 * _quality, 0.6)
	held = false


## Your friends jump when they said they would, whatever you do.
func _pals(dt: float) -> void:
	if state not in ["ren", "lucht", "nat"]: return
	for p in pals:
		if p.wet >= 0.0:
			p.wet += dt
			continue
		if p.go > 0.0 and t < p.go: continue
		if p.vy == 0.0: p.vy = 5.2
		p.vy -= G * dt
		p.y += p.vy * dt
		p.z += 2.4 * dt
		p.angle += QUICK * dt * (1.0 if p.angle < TAU else 0.0)
		if p.y <= 0.0:
			p.wet = 0.0
			_splash(_pal_spray[pals.find(p)], _frame * Vector3(p.x, 0.1, p.z), 2.2)
			main.sound.one("splash", 1.25, 0.7)


func _splash(s: CPUParticles3D, at: Vector3, high: float) -> void:
	var up := sqrt(2.0 * G * maxf(high, 0.6))
	s.position = at
	s.initial_velocity_min = up * 0.45
	s.initial_velocity_max = up * 1.12
	s.scale_amount_max = 0.9 + 0.16 * high
	s.restart()
	s.emitting = true


func step(dt: float) -> void:
	if not on: return
	var was := t
	t += dt
	if not bridge.is_empty(): _pals(dt)
	match state:
		"ren" when not bridge.is_empty():
			for k in 4:
				if was <= k * 0.7 and t > k * 0.7: main.sound.one("beep", 1.5 if k == 3 else 1.0, 0.6)
			if t > NOW + 0.85:
				# Too long: a friendly hand in your back.
				_quality = 0.0
				_vy = 1.2
				_vz = 2.4
				state = "lucht"
				what = "laat"
				_word = "Geduwd!"
				t = 0.0
		"ren":
			if slide:
				_z += (0.8 + 3.4 * t) * dt
				_y = slope(_z)
			else:
				_z += RUN * minf(1.0, 0.4 + t * 1.6) * dt
				_y = lerpf(Feest.DECK, BOARD, smoothstep(2.6, 3.2, _z))
			if _z > EDGE:
				# Too late: over the end, arms going round.
				_quality = 0.0
				_vy = 1.4
				_vz = 2.6
				state = "lucht"
				what = "laat"
				_word = "Te laat!"
				t = 0.0
		"lucht":
			_vy -= G * dt
			_y += _vy * dt
			_z += _vz * dt
			angle += (3.4 if what == "laat" else QUICK if held else SLOW) * dt
			if _y <= 0.0 and _vy < 0.0: _down()
			elif not _shot and turn >= 2 and _vy < 0.5 and what == "": _photo()


func _down() -> void:
	var off := absf(wrapf(angle, -PI, PI))
	if what == "":
		if held: what = "bom" if off < 0.75 else "half"
		else: what = "potlood" if off < 0.5 else "duik" if off > PI - 0.6 else "plat"
	var power: float = {"bom": 1.0 - 0.35 * off, "half": 0.45, "plat": 0.62, "potlood": 0.10, "duik": 0.16, "laat": 0.30}[what]
	var full := floorf((angle + 0.75) / TAU)
	metres = snappedf(0.5 + (1.4 + 3.4 * _quality) * power + (1.1 * full if what == "bom" else 0.3 * full if what in ["half", "duik", "potlood"] else 0.0), 0.1)
	if _together and what == "bom": metres += 1.0
	best = maxf(best, metres)
	state = "nat"
	t = 0.0
	held = false
	# What the three of them think of it. Your grandmother is not objective.
	var fair := clampi(roundi(metres * 1.35), 1, 10)
	marks = [clampi(fair - 1, 1, 10), clampi(fair + (1 if what in ["bom", "plat"] else 0), 1, 10), clampi(maxi(fair, 8), 1, 10)]
	if not main.turns.on: main.prizes.most(_book(), metres)
	var at := _frame * Vector3(_lane + _x, 0.1, _z)
	_splash(_spray, at, metres)
	main.ring.position = Vector3(at.x, 0.22, at.z)
	main.ring.scale = Vector3.ONE * (1.6 + 0.8 * metres)
	main.ring.set_meta("age", 0.0)
	main.sound.one("splash", 1.35 - 0.10 * metres, 1.0)
	if what == "plat": main.sound.one("thud", 1.3, 0.9)
	if not bridge.is_empty():
		if metres > 3.0: main.life.shout.call_out(["WOEHOE!", "Hahaha!", "Dat mag niet!", "Nog een keer!"].pick_random(), _frame * Vector3(0.9 if main.hud.tall else 2.9, _high - 0.6, 0.0))
	elif metres > 3.0:
		main.life.feest.bash()
		main.vlot._glad = 3.0
		main.life.shout.call_out(["WOEHOE!", "Hahaha!", "Mijn haar!", "Mijn bier!"].pick_random(), Vector3(mid_.x + 0.5, 2.6, mid_.y + 2.5))


func _photo() -> void:
	_shot = true
	var at := who.global_transform * Vector3(0, 0.9, 0)
	if not bridge.is_empty():
		main.hud.album.take(_frame * Vector3(-2.6, 1.0, 8.4), _frame * Vector3(0.1, _high + 0.3, 0.4), 46.0, ["Drie, twee, één...", "Van de brug. Met zijn drieën.", "Wie bedacht dit ook alweer?"].pick_random())
		return
	main.hud.album.take(at + Vector3(-4.6, -0.6, 3.4), at + Vector3(0.8, -0.3, 0), 42.0, ["Vlak voor de plons.", "Bommetje, poging %d." % turn, "Niemand bleef droog."].pick_random())


func _on() -> void:
	if turn < TURNS: _next()
	else: _finish()


func _finish() -> void:
	state = "klaar"
	t = 0.0
	var view: Vector2 = main.hud.play_ui.size
	var w := minf(view.x - 60.0, 560.0)
	var y := view.y * (0.60 if main.hud.tall else 0.70)
	if main.turns.on:
		var on_ := Look.button("Verder", Look.ORANGE, 28, leave)
		on_.size = Vector2(w * 0.5, 80)
		on_.position = Vector2((view.x - w * 0.5) * 0.5, y)
		_end.add_child(on_)
		return
	for d in [["Nog eens", Look.ORANGE, func():
		turn = 0
		_record = maxf(_record, best)
		_next()], ["Weer varen", Look.TEAL, leave]]:
		var b := Look.button(d[0], d[1], 28, d[2])
		b.size = Vector2(w * 0.5 - 8.0, 80)
		b.position = Vector2((view.x - w) * 0.5 + (0.0 if d[0] == "Nog eens" else w * 0.5 + 8.0), y)
		_end.add_child(b)


## Every picture.
func update(dt: float) -> void:
	if not on: return
	_tap.queue_redraw()
	if not bridge.is_empty(): _clear_water(true)
	var p := {}
	var turn_ := Basis(Vector3.UP, PI)
	var at := Vector3(_lane + _x, _y, _z)
	if not bridge.is_empty(): _show_pals(dt)
	who.visible = true
	match state:
		"sta":
			var wave := sin(t * 3.0)
			p = {"hip": Vector3(0, 0.90 + 0.02 * wave, 0), "hl": Vector3(-0.32, 0.95, -0.10), "hr": Vector3(0.32, 0.95, -0.10), "bend": Vector3(-0.12, 0, 0)}
		"ren" when not bridge.is_empty(): p = _poised(t)
		"ren" when slide:
			# On your seat, feet first, arms up.
			var a := t * 9.0
			p = {"hip": Vector3(0, 0.16, 0.10), "bend": Vector3(0.35, 0, 0), "fl": Vector3(-0.13, 0.06, -0.78), "fr": Vector3(0.13, 0.06, -0.78), "knee": Vector3(0, 0.9, -0.4), "hl": Vector3(-0.42, 1.12 + 0.06 * sin(a), 0.05), "hr": Vector3(0.42, 1.12 - 0.06 * sin(a), 0.05)}
			turn_ = turn_ * Basis(Vector3.RIGHT, -atan2(slope(_z) - slope(_z + 0.2), 0.2))
		"ren":
			var a := t * 11.0
			p = {"hip": Vector3(0, 0.90 + 0.05 * absf(sin(a)), 0), "bend": Vector3(-0.22, 0, 0), "fl": Vector3(-0.12, 0.10 + 0.28 * maxf(0.0, cos(a)), -0.42 * sin(a)), "fr": Vector3(0.12, 0.10 + 0.28 * maxf(0.0, -cos(a)), 0.42 * sin(a)),
				"hl": Vector3(-0.28, 1.15, 0.34 * sin(a) - 0.1), "hr": Vector3(0.28, 1.15, -0.34 * sin(a) - 0.1)}
		"lucht":
			if what == "laat":
				var a := t * 14.0
				p = {"hl": Vector3(-0.6, 1.4 + 0.4 * sin(a), 0.3 * cos(a)), "hr": Vector3(0.6, 1.4 - 0.4 * sin(a), -0.3 * cos(a)), "fl": Vector3(-0.2, 0.15, -0.2), "fr": Vector3(0.2, 0.05, 0.2)}
			elif held:
				# Knees under the chin, arms round them.
				p = ROLLED
			else: p = {"hip": Vector3(0, 0.95, 0), "hl": Vector3(-0.45, 1.85, -0.05), "hr": Vector3(0.45, 1.85, -0.05), "fl": Vector3(-0.10, 0.02, 0.05), "fr": Vector3(0.10, 0.02, 0.05)}
			# Turning about the middle of the body, not about the feet.
			turn_ = turn_ * Basis(Vector3.RIGHT, -angle)
			at += Vector3(0, 0.9, 0) - turn_ * Vector3(0, 0.9, 0)
		"nat", "klaar":
			who.visible = t > 0.75 or state == "klaar"
			var rise := smoothstep(0.75, 1.1, t) if state == "nat" else 1.0
			at.y = -1.25 - 0.6 * (1.0 - rise) + Map.wave(Vector2((_frame * at).x, (_frame * at).z), main.boat.time) + 0.03 * sin(t * 2.6)
			turn_ = Basis.IDENTITY.rotated(Vector3.UP, 2.4)
			var hi := 0.12 * sin(t * 9.0)
			p = {"hl": Vector3(-0.46, 1.17, -0.3), "hr": Vector3(0.36 + hi, 1.95, -0.1) if what != "plat" else Vector3(0.10, 1.25, -0.25)}
	who.global_transform = _frame * Transform3D(turn_, at)
	who.pose(p, dt, 16.0)


## Rolled up: knees under the chin, arms round them.
const ROLLED := {"hip": Vector3(0, 0.80, 0.10), "bend": Vector3(-0.75, 0, 0), "look": Vector3(-0.3, 0, 0), "fl": Vector3(-0.12, 0.62, -0.42), "fr": Vector3(0.12, 0.62, -0.42), "knee": Vector3(0, 1.0, -0.5), "hl": Vector3(-0.14, 0.92, -0.52), "hr": Vector3(0.14, 0.92, -0.52)}


## On the railing: a little deeper through the knees with every number.
func _poised(at: float) -> Dictionary:
	var dip := 0.05 + 0.13 * absf(sin(clampf(at / 0.7, 0.0, 3.0) * PI))
	return {"hip": Vector3(0, 0.92 - dip, 0), "bend": Vector3(-0.25 - dip, 0, 0), "fl": Vector3(-0.10, 0.02, 0.0), "fr": Vector3(0.10, 0.02, 0.0), "hl": Vector3(-0.34, 0.95 + 0.5 * dip, 0.20), "hr": Vector3(0.34, 0.95 + 0.5 * dip, 0.20)}


func _show_pals(dt: float) -> void:
	for i in pals.size():
		var q: Dictionary = pals[i]
		var turn_ := Basis(Vector3.UP, PI)
		var at := Vector3(q.x, q.y, q.z)
		var p := {}
		if q.wet >= 0.0:
			q.p.visible = q.wet > 0.8
			turn_ = Basis(Vector3.UP, 2.4 + i * 1.2)
			at.y = -1.25 - 0.6 * (1.0 - smoothstep(0.8, 1.2, q.wet)) + 0.03 * sin(q.wet * 2.4 + i)
			p = {"hl": Vector3(-0.40, 1.85 + 0.1 * sin(q.wet * 8.0), -0.1), "hr": Vector3(0.40, 1.85 - 0.1 * sin(q.wet * 8.0), -0.1)}
		elif q.vy != 0.0:
			q.p.visible = true
			turn_ = turn_ * Basis(Vector3.RIGHT, -q.angle)
			at += Vector3(0, 0.9, 0) - turn_ * Vector3(0, 0.9, 0)
			p = ROLLED
		else:
			q.p.visible = true
			p = _poised(t if state == "ren" else 0.0) if state != "sta" else {"hip": Vector3(0, 0.90 + 0.02 * sin(t * 3.0 + i), 0), "hl": Vector3(-0.32, 0.95, -0.10), "hr": Vector3(0.36, 1.75 + 0.12 * sin(t * 7.0), -0.1) if i == int(t / 1.6) % 2 else Vector3(0.32, 0.95, -0.10)}
		q.p.global_transform = _frame * Transform3D(turn_, at)
		q.p.pose(p, dt, 16.0)


func view(cam: Camera3D, portrait: bool, dt: float) -> void:
	if not bridge.is_empty():
		# From the water, looking up at the three of them.
		var to := _frame * Vector3(0.1, 0.9 + 0.62 * clampf(_y, 0.0, 6.0), clampf(_z, 0.0, 6.0) * 0.6)
		# After the splash down to the three heads above the water.
		if state in ["nat", "klaar"]: to = _frame * Vector3(0.0, lerpf(1.3 + 0.15 * metres, 0.9 if portrait else 0.35, smoothstep(0.7, 1.5, t) if state == "nat" else 1.0), 2.6)
		if _eye == Vector3.ZERO: _eye = to
		_eye = _eye.lerp(to, 1.0 - exp(-6.0 * dt))
		cam.h_offset = 0.0
		cam.v_offset = 0.0
		cam.fov = 58.0 if portrait else 45.0
		cam.position = _frame * (Vector3(-1.4, 1.5, 11.5) if portrait else Vector3(-1.6, 1.35, 10.0))
		if state in ["nat", "klaar"] and t < 0.35: cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.018 * metres
		cam.look_at(_eye)
		return
	var mid := Vector3(mid_.x, 0, mid_.y)
	var look := mid + Vector3(_lane, 1.7, clampf(_z, 1.0, 11.0) * 0.72 + 1.6)
	if state in ["nat", "klaar"]: look.y = 1.5 + 0.2 * metres
	elif state == "lucht": look.y = 1.7 + 0.80 * maxf(_y - 0.4, 0.0)
	if _eye == Vector3.ZERO: _eye = look
	_eye = _eye.lerp(look, 1.0 - exp(-6.0 * dt))
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.fov = 62.0 if portrait else 42.0
	cam.position = mid + (Vector3(-6.0, 2.7, 14.5) if portrait else Vector3(-5.2, 2.3, 12.4))
	# From the other side, and further back: the slide throws you out a bit further.
	if slide: cam.position = mid + (Vector3(5.4, 3.0, 17.5) if portrait else Vector3(5.0, 2.6, 14.6))
	if state in ["nat", "klaar"] and t < 0.35: cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.018 * metres
	cam.look_at(_eye)


func _paint() -> void:
	var c := _tap
	var tall: bool = main.hud.tall
	var m: Vector2 = main.hud.menus.edge
	var view_ := c.size
	var f := Look.big()
	var small := Look.body()
	var mid := view_.x * 0.5
	var top := m.y + (8.0 if not tall else 60.0)
	var put := func(text: String, y: float, size: int, colour: Color, font: Font):
		var wide := font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if wide > view_.x - 40.0: size = int(size * (view_.x - 40.0) / wide)
		c.draw_string_outline(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, view_.x, size, 12, Color(Look.INK, 0.85 * colour.a))
		c.draw_string(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, view_.x, size, colour)
	if state != "klaar": put.call("%sprong %d van %d" % ["S" if not main.turns.on else main.turns.name_(main.turns.now) + "   s", turn, TURNS], top + 26, 24, Look.CREAM, f)
	match state:
		"sta":
			put.call("Tik en tel af" if not bridge.is_empty() else "Tik om te glijden" if slide else "Tik om te rennen", top + 82, 46, Look.CREAM, f)
			if not bridge.is_empty(): put.call(["Eerst kijken: is het diep genoeg, en komt er niets aan?", "Spring op 'NU!', tegelijk met je vrienden", "Vasthouden is oprollen. Tegelijk en opgerold is het hoogst"][turn - 1], top + 118, 23, Look.GOLD, small)
			else: put.call(["Tik nog eens onder aan de glijbaan" if slide else "Tik nog eens aan het eind van de plank", "Vasthouden is oprollen. Rol op en raak rechtop het water", "Een hele salto erbij geeft een meter extra"][turn - 1], top + 118, 23, Look.GOLD, small)
		"ren" when not bridge.is_empty():
			var k := clampi(int(t / 0.7), 0, 3)
			var pop := 1.0 - clampf(fmod(t, 0.7) / 0.25, 0.0, 1.0) if k < 3 else 0.0
			put.call(CALLS[k], top + 92, int(58 + 26 * pop), Look.GOLD if k == 3 else Look.CREAM, f)
			put.call("Tik op 'NU!'", top + 126, 23, Look.GOLD, small)
		"ren": put.call("Tik aan het eind!", top + 82, 46, Look.GOLD if _z > EDGE - 1.0 else Look.CREAM, f)
		"lucht":
			put.call(_word, top + 82, 40, Look.CREAM, f)
			if what == "": put.call("Vasthouden: oprollen" if not held else "Los: strekken", top + 118, 23, Look.GOLD, small)
		"nat", "klaar":
			var last := state == "klaar"
			put.call(("Beste plons" if last else NAMES[what]), top + (26 if last else 70), 40, Look.CREAM, f)
			put.call("%.1f meter" % (best if last else metres), top + (92 if last else 128), 60, Look.GOLD, f)
			if last:
				if not main.turns.on: put.call("Je record!" if best > _record + 0.05 else "Record: %.1f meter" % maxf(_record, best), top + 126, 24, Look.CREAM, small)
				return
			# The jury, one after the other.
			var wide := 92.0
			var y := view_.y - (300.0 if tall else 178.0)
			for i in 3:
				var k := clampf((t - 0.9 - i * 0.28) * 6.0, 0.0, 1.0)
				if k <= 0.0: continue
				var x := mid + (i - 1) * 190.0 - 82.0
				c.draw_set_transform(Vector2(x, y + 60.0 * (1.0 - k)))
				c.draw_style_box(Look.plate(Look.WOOD, 16, 0), Rect2(-6, -6, 176, wide + 12))
				c.draw_texture_rect(_faces[i], Rect2(0, 0, wide, wide), false)
				c.draw_string(f, Vector2(wide, 66), str(marks[i]), HORIZONTAL_ALIGNMENT_CENTER, 74, 54, Look.CREAM)
				c.draw_set_transform(Vector2.ZERO)
			if t > 1.5:
				var says: Array = BRIDGE.get(what, SAYS[what]) if not bridge.is_empty() else SAYS[what]
				put.call("\"%s\"" % says[(turn + int(metres * 10.0)) % says.size()], y - 26, 26, Look.CREAM, small)
			if t > 2.2: put.call("Tik om verder te gaan", view_.y - (150.0 if tall else 26.0), 21, Color(Look.CREAM, 0.6 + 0.4 * sin(t * 4.0)), small)
