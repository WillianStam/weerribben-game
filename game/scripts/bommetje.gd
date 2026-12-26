extends Node3D
## Cannonballs off the big raft. Lie still beside it and there is a button. A tap starts the run, a tap at the end of the
## board is the jump, and in the air you hold your thumb down to roll up: rolled up you turn quickly, stretched slowly.
## Hit the water rolled up and right side up and the whole raft gets wet. Three jumps, the highest splash counts.

const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/map.gd")
const Person = preload("res://scripts/person.gd")
const Dress = preload("res://scripts/dress.gd")
const Feest = preload("res://scripts/feest.gd")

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
var _shot := false
var _eye := Vector3.ZERO
var _record := 0.0
var _word := ""
var _faces: Array = []


func setup(new_main: Node) -> void:
	main = new_main
	_ask = Look.button("Bommetje doen!", Look.ORANGE, 30, func(): begin(_where()))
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


## The button is there as long as you hang around beside the raft, slowly.
func offer(dt: float) -> void:
	if on: return
	var near: bool = Map.place == "belt" and main.started and main.game == "vrij" and main.mode == "boat" and main.countdown <= 0.0 and not main.pursuit.on and absf(main.boat.speed) < 7.5 and _where() != Vector2.INF
	_near = _near + dt if near else 0.0
	_ask.visible = _near > 0.6
	if _ask.visible:
		var view: Vector2 = main.hud.play_ui.size
		_ask.size = Vector2(310, 78)
		_ask.position = Vector2((view.x - 310.0) * 0.5, view.y - (330.0 if main.hud.tall else 214.0))


func begin(at := Feest.MID) -> void:
	if on: return
	on = true
	mid_ = at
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
	_record = main.prizes.counts.get("bom", 0.0)
	if not who:
		who = Person.new()
		add_child(who)
	var mine: Array = Dress.parts(true)
	# Swimming gear, and here nobody wears a vest.
	var ink: Dictionary = mine[1].duplicate()
	if Dress.me.kleren[0] != "hawaii": ink[1] = ink[0]
	who.wear("jij_nat", ink, mine[2], mine[0].filter(func(p): return p not in ["vest", "blok"]), mine[3])
	if _faces.is_empty(): _faces = JURY.map(func(n): return load("res://ui/%s.jpg" % n))
	if not _spray:
		_spray = main.splash.duplicate()
		_spray.amount = 210
		_spray.lifetime = 1.5
		_spray.emission_box_extents = Vector3(0.5, 0.1, 0.5)
		_spray.spread = 17.0
		_spray.gravity = Vector3(0, -G, 0)
		add_child(_spray)
	visible = true
	_eye = Vector3.ZERO
	_next()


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
	if best > 0.0:
		main._on_event("Bommetje: %.1f m" % best, int(best * 10.0) * 10)
		main.boat.flow = 1.0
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
func chute() -> bool: return mid_ == main.vlot.MID and main.vlot.beside == "glijbaan" and main.vlot.shown.has("naam")


static func slope(z: float) -> float:
	var k := clampf((z - TOP) / 2.75, 0.0, 1.0)
	return 1.72 - 1.62 * k + 0.16 * sin(TAU * k) + 0.22 * maxf(0.0, k - 0.72)


func _place() -> void:
	_lane = CHUTE if slide else LANE
	_z = TOP if slide else START
	_x = 0.0
	_y = slope(_z) if slide else Feest.DECK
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


func step(dt: float) -> void:
	if not on: return
	t += dt
	match state:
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
	best = maxf(best, metres)
	state = "nat"
	t = 0.0
	held = false
	# What the three of them think of it. Your grandmother is not objective.
	var fair := clampi(roundi(metres * 1.35), 1, 10)
	marks = [clampi(fair - 1, 1, 10), clampi(fair + (1 if what in ["bom", "plat"] else 0), 1, 10), clampi(maxi(fair, 8), 1, 10)]
	main.prizes.most("bom", metres)
	var at := Vector3(mid_.x + _lane + _x, 0.1, mid_.y + _z)
	var up := sqrt(2.0 * G * maxf(metres, 0.6))
	_spray.position = at
	_spray.initial_velocity_min = up * 0.45
	_spray.initial_velocity_max = up * 1.12
	_spray.scale_amount_max = 0.9 + 0.16 * metres
	_spray.restart()
	_spray.emitting = true
	main.ring.position = Vector3(at.x, 0.22, at.z)
	main.ring.scale = Vector3.ONE * (1.6 + 0.8 * metres)
	main.ring.set_meta("age", 0.0)
	main.sound.one("splash", 1.35 - 0.10 * metres, 1.0)
	if what == "plat": main.sound.one("thud", 1.3, 0.9)
	if metres > 3.0:
		main.life.feest.bash()
		main.vlot._glad = 3.0
		main.life.shout.call_out(["WOEHOE!", "Hahaha!", "Mijn haar!", "Mijn bier!"].pick_random(), Vector3(mid_.x + 0.5, 2.6, mid_.y + 2.5))


func _photo() -> void:
	_shot = true
	var at := who.global_transform * Vector3(0, 0.9, 0)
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
	var p := {}
	var turn_ := Basis(Vector3.UP, PI)
	var at := Vector3(mid_.x + _lane + _x, _y, mid_.y + _z)
	who.visible = true
	match state:
		"sta":
			var wave := sin(t * 3.0)
			p = {"hip": Vector3(0, 0.90 + 0.02 * wave, 0), "hl": Vector3(-0.32, 0.95, -0.10), "hr": Vector3(0.32, 0.95, -0.10), "bend": Vector3(-0.12, 0, 0)}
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
				p = {"hip": Vector3(0, 0.80, 0.10), "bend": Vector3(-0.75, 0, 0), "look": Vector3(-0.3, 0, 0), "fl": Vector3(-0.12, 0.62, -0.42), "fr": Vector3(0.12, 0.62, -0.42), "knee": Vector3(0, 1.0, -0.5), "hl": Vector3(-0.14, 0.92, -0.52), "hr": Vector3(0.14, 0.92, -0.52)}
			else: p = {"hip": Vector3(0, 0.95, 0), "hl": Vector3(-0.45, 1.85, -0.05), "hr": Vector3(0.45, 1.85, -0.05), "fl": Vector3(-0.10, 0.02, 0.05), "fr": Vector3(0.10, 0.02, 0.05)}
			# Turning about the middle of the body, not about the feet.
			turn_ = turn_ * Basis(Vector3.RIGHT, -angle)
			at += Vector3(0, 0.9, 0) - turn_ * Vector3(0, 0.9, 0)
		"nat", "klaar":
			who.visible = t > 0.75 or state == "klaar"
			var rise := smoothstep(0.75, 1.1, t) if state == "nat" else 1.0
			at.y = -1.25 - 0.6 * (1.0 - rise) + Map.wave(Vector2(at.x, at.z), main.boat.time) + 0.03 * sin(t * 2.6)
			turn_ = Basis.IDENTITY.rotated(Vector3.UP, 2.4)
			var hi := 0.12 * sin(t * 9.0)
			p = {"hl": Vector3(-0.46, 1.17, -0.3), "hr": Vector3(0.36 + hi, 1.95, -0.1) if what != "plat" else Vector3(0.10, 1.25, -0.25)}
	who.global_transform = Transform3D(turn_, at)
	who.pose(p, dt, 16.0)


func view(cam: Camera3D, portrait: bool, dt: float) -> void:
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
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if wide > view_.x - 40.0: size = int(size * (view_.x - 40.0) / wide)
		c.draw_string_outline(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, view_.x, size, 12, Color(Look.INK, 0.85))
		c.draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, view_.x, size, colour)
	if state != "klaar": put.call("Sprong %d van %d" % [turn, TURNS], top + 26, 24, Look.CREAM, f)
	match state:
		"sta":
			put.call("Tik om te glijden" if slide else "Tik om te rennen", top + 82, 46, Look.CREAM, f)
			put.call(["Tik nog eens onder aan de glijbaan" if slide else "Tik nog eens aan het eind van de plank", "Vasthouden is oprollen. Rol op en raak rechtop het water", "Een hele salto erbij geeft een meter extra"][turn - 1], top + 118, 23, Look.GOLD, small)
		"ren": put.call("Tik aan het eind!", top + 82, 46, Look.GOLD if _z > EDGE - 1.0 else Look.CREAM, f)
		"lucht":
			put.call(_word, top + 82, 40, Look.CREAM, f)
			if what == "": put.call("Vasthouden: oprollen" if not held else "Los: strekken", top + 118, 23, Look.GOLD, small)
		"nat", "klaar":
			var last := state == "klaar"
			put.call(("Beste plons" if last else NAMES[what]), top + (26 if last else 70), 40, Look.CREAM, f)
			put.call("%.1f meter" % (best if last else metres), top + (92 if last else 128), 60, Look.GOLD, f)
			if last:
				put.call("Je record!" if best > _record + 0.05 else "Record: %.1f meter" % maxf(_record, best), top + 126, 24, Look.CREAM, small)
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
				put.call("\"%s\"" % SAYS[what][(turn + int(metres * 10.0)) % SAYS[what].size()], y - 26, 26, Look.CREAM, small)
			if t > 2.2: put.call("Tik om verder te gaan", view_.y - (150.0 if tall else 26.0), 21, Color(Look.CREAM, 0.6 + 0.4 * sin(t * 4.0)), small)
