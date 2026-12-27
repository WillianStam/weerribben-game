extends Node3D
## Truus wants a calendar with the animals of the village on it. She lends you her canoe and a film with twelve pictures.
## Go quietly, get close, and choose your moment: the button takes a real picture. The best one of every animal goes on the
## calendar, and that you can send round.

const Map = preload("res://scripts/map.gd")
const Look = preload("res://scripts/look.gd")
const Nature = preload("res://scripts/nature.gd")
const Birds = preload("res://scripts/birds.gd")

const FILM := 12
const MANY := 6
const STARS := [200, 340, 470]
## How big the animal is, in metres: for the frame around it, and for how far the lens has to go.
const TALL := {"eend": 0.9, "meerkoet": 0.8, "zwaan": 1.7, "reiger": 1.3, "ooievaar": 1.5, "ijsvogel": 0.8, "otter": 1.3, "ringslang": 1.1, "roerdomp": 1.1, "ree": 1.7, "zeearend": 3.6, "vuurvlinder": 0.5}
const SAYS := [["Is dat een %s of een steen?", "Een vlek. Met een mening.", "Mijn duim stond er ook op."], ["Die kan bij november.", "Netjes. Voor een neef.", "Hij kijkt of hij huur moet betalen."], ["Voorop! Die komt voorop!", "Daar huil ik van. Bijna.", "Alsof hij ervoor betaald is!"]]
const GONE := ["Mooi water. Heel mooi water.", "Je hebt de plek waar hij zat."]
const MONTHS := ["januari", "maart", "mei", "juli", "september", "november"]

var main: Node
var on := false
var left := FILM
## {kind, best, img, tex, said}
var wishes: Array = []
var shot := {}               # what there is to take right now: {kind, p, d, far, gone}
var _went := Vector2.INF     # what the pin is on
var _box: Control
var _ready_: Button
var _flash := 0.0
var _rest := 0.0
var _over := 0.0
var _mix := 0


func setup(new_main: Node) -> void:
	main = new_main
	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.visible = false
	main.hud.play_ui.add_child(_box)
	main.hud.play_ui.move_child(_box, 0)
	_box.draw.connect(_paint)
	_ready_ = Look.button("Naar Truus", Look.ORANGE, 30, func():
		if on and _over <= 0.0:
			_over = 0.01
			_ready_.visible = false)
	_ready_.visible = false
	main.hud.play_ui.add_child(_ready_)
	main.hud.extra.append(_ready_)


func begin(boat) -> void:
	stop()
	on = true
	left = FILM
	_went = Vector2.INF
	_rest = 0.0
	_over = 0.0
	_mix = randi() % 90
	_told = false
	_shy = false
	_warned = Vector2.INF
	main.life.nature.keen = true
	# The one nearest to where you lie, from there the next one, and so on: a trip, not a chase.
	var at: Vector2 = boat.pos
	var all := _all()
	for k in MANY:
		var best := {}
		var least := INF
		for a in all:
			if wishes.any(func(w): return w.kind == a.kind): continue
			var d: float = at.distance_to(a.at) * (1.0 if a.wild else 1.8)
			if d > 40.0 and d < least:
				least = d
				best = a
		if best.is_empty(): break
		wishes.append({"kind": best.kind, "best": 0, "img": null, "tex": null})
		at = best.at
	_box.visible = true


func stop() -> void:
	on = false
	shot = {}
	wishes.clear()
	if main: main.life.nature.keen = false
	if _box:
		_box.visible = false
		_ready_.visible = false


## The middle of the animal itself: the kingfisher sits at the end of a branch, metres from where its model stands.
func _middle(a: Dictionary) -> Vector3:
	if not a.has("mid"):
		var all := AABB()
		var from: Node3D = a.body if a.body else a.node
		var back: Transform3D = a.node.global_transform.affine_inverse()
		var parts := from.find_children("*", "MeshInstance3D", true, false)
		if from is MeshInstance3D: parts.append(from)
		for m in parts:
			var box: AABB = (back * m.global_transform) * m.get_aabb()
			all = box if all.size == Vector3.ZERO else all.merge(box)
		a.mid = all.get_center()
		a.big = (all.size * a.node.scale).length()
	return a.node.transform * a.mid


## Every animal there is: {kind, at, p, gone, wild}.
func _all() -> Array:
	var out := []
	for a in main.life.nature.list:
		if main.life.nature._winter and not Nature.KINDS[a.kind].has("winter"): continue
		out.append({"kind": a.kind, "at": a.at, "p": _middle(a), "gone": a.gone, "wild": true})
	for g in main.life.birds.groups:
		if not g.has("at"): continue
		# They swim about, so where the first one is right now.
		var b: Dictionary = g.birds[0]
		var p: Vector3 = b.p if b.p != Vector3.ZERO else Vector3(g.at.x, 0.0, g.at.y)
		out.append({"kind": Nature.BIRD[b.kind], "at": g.at, "p": p + Vector3(0, TALL[Nature.BIRD[b.kind]] * 0.3, 0), "gone": 0.0 if g.get("calm", true) else 1.0, "wild": false})
	return out


func total() -> int: return wishes.reduce(func(s, w): return s + w.best, 0)
func stars() -> int: return STARS.filter(func(s): return total() >= s).size()
func had() -> int: return wishes.filter(func(w): return w.best > 0).size()
func done() -> bool: return on and _over > 2.2


func step(dt: float, boat) -> void:
	if not on: return
	_rest = maxf(0.0, _rest - dt)
	if _over > 0.0:
		_over += dt
		return
	if left <= 0 and _rest <= 0.0: _over = 0.01
	var ahead: Vector2 = boat.dir(boat.yaw)
	var best := {}
	var most := 0.0
	var near := {}
	var least := INF
	var hidden := {}
	var nearest := INF
	for a in _all():
		var far: float = Nature.KINDS[a.kind].far
		var to: Vector2 = Vector2(a.p.x, a.p.z) - boat.pos
		var d := to.length()
		var wanted := {}
		for w in wishes: if w.kind == a.kind: wanted = w
		if not wanted.is_empty() and wanted.best == 0 and a.gone <= 0.0 and d < least:
			least = d
			near = a
		# Frightened away, but by the time you get there it is back.
		if not wanted.is_empty() and wanted.best == 0 and a.gone > 0.0 and d > 40.0 and d < nearest:
			nearest = d
			hidden = a
		if d > far * 1.1 or a.gone > 0.9 or to.dot(ahead) < -0.35 * d: continue
		# Rather what is on the list, rather what is close.
		var worth := (2.0 if not wanted.is_empty() else 1.0) - d / (far * 1.2)
		if worth > most:
			most = worth
			best = {"kind": a.kind, "p": a.p, "d": d, "far": far, "gone": a.gone, "wanted": not wanted.is_empty()}
	shot = best
	if near.is_empty() and not hidden.is_empty():
		near = hidden
		if not _shy:
			_shy = true
			main.hud.say("Allemaal weggejaagd", "Vaar rustig, dan komen ze terug")
	# The way there, over the water, until you can see it.
	if not near.is_empty() and near.at.distance_to(_went) > 12.0:
		_went = near.at
		main.course.begin(near.at)
	# Said in time: once you see it, it has already heard you.
	if not near.is_empty() and near.gone <= 0.0 and Nature.KINDS[near.kind].has("shy") and near.at.distance_to(boat.pos) < 70.0 and boat.speed > Nature.QUIET * 0.75 and near.at.distance_to(_warned) > 12.0:
		_warned = near.at
		main.hud.say("Sst!", "Verderop zit een %s. Gas los" % Nature.KINDS[near.kind].name.to_lower())
	if near.is_empty() and main.course.on: main.course.stop()
	_ready_.visible = had() == wishes.size() and left > 0
	if _ready_.visible:
		var s: Vector2 = main.hud.play_ui.size
		_ready_.size = Vector2(290, 78)
		_ready_.position = Vector2((s.x - 290.0) * 0.5, s.y - (420.0 if main.hud.tall else 214.0))


## How good it would be, right now: close by counts most, then a steady hand.
func worth() -> int:
	if shot.is_empty(): return 0
	if shot.gone > 0.0: return 5
	var close := 1.0 - clampf((shot.d - 0.30 * shot.far) / (0.75 * shot.far), 0.0, 1.0)
	var still := 1.0 - clampf((absf(main.boat.speed) - 2.0) / 12.0, 0.0, 1.0)
	return int(round(20.0 + 55.0 * close + 25.0 * still))


func may() -> bool: return on and left > 0 and _rest <= 0.0 and _over <= 0.0 and not shot.is_empty() and main.countdown <= 0.0


func snap() -> void:
	if not may(): return
	left -= 1
	_rest = 1.5
	_flash = 1.0
	_ready_.visible = false
	var pts := worth()
	var kind: String = shot.kind
	var n := 0 if pts < 55 else 1 if pts < 80 else 2
	var name: String = Nature.KINDS[kind].name.to_lower()
	main.sound.one("click", 0.6)
	main.sound.one("point", 0.8 + 0.25 * n, 0.6)
	_mix += 1
	var said: String = GONE[_mix % GONE.size()] if shot.gone > 0.0 else SAYS[n][_mix % 3]
	if "%s" in said: said = said % name
	var w = null
	for q in wishes: if q.kind == kind: w = q
	var better: bool = w != null and pts > w.best
	if better: w.best = pts
	main.score = total()
	main.hud.say("%d punten%s" % [pts, "" if w == null or better else ". Je had een betere"], "\"%s\"" % said if w != null else "Mooi, maar een %s staat niet op het lijstje" % name)
	main.prizes.add("foto")
	# From just above the bow, with a long lens. What is closer than half way is reed that somebody holds aside.
	var eye := Vector3(main.boat.pos.x, 1.15, main.boat.pos.y)
	var d: float = maxf(eye.distance_to(shot.p), 1.5)
	var fov := clampf(rad_to_deg(2.0 * atan(TALL[kind] * (1.6 - 0.006 * pts) / d)), 7.0, 60.0)
	# As far as you can without cutting away the water below it.
	var low: float = shot.p.y - d * tan(deg_to_rad(fov * 0.5))
	var near := maxf(0.05, d * (0.86 if low >= 0.0 else minf(0.86, 0.96 * eye.y / (eye.y - low))))
	main.hud.album.take(eye, shot.p, fov, "%s, %d punten" % [Nature.KINDS[kind].name, pts], near, func(img: Image): if w != null and better: _keep(w, img))
	if had() == wishes.size() and left > 0 and not _told:
		_told = true
		get_tree().create_timer(2.4, false).timeout.connect(func(): if on: main.hud.say("Alle %d erop!" % wishes.size(), "Nog %d foto's om er een beter te maken" % left))


var _told := false
var _shy := false
var _warned := Vector2.INF
func _keep(w: Dictionary, img: Image) -> void:
	w.img = img
	w.tex = ImageTexture.create_from_image(img)


func update(dt: float) -> void:
	if not on: return
	_flash = maxf(0.0, _flash - 3.5 * dt)
	_box.visible = main.countdown <= 0.0
	_box.queue_redraw()


## Four corners around what you see, and how good it would be.
func _paint() -> void:
	if _flash > 0.0: _box.draw_rect(Rect2(Vector2.ZERO, _box.size), Color(1, 1, 1, 0.75 * _flash))
	if may():
		var cam: Camera3D = main.cam
		if not cam.is_position_behind(shot.p):
			var at := cam.unproject_position(shot.p)
			var size: float = TALL[shot.kind] * 0.75
			var r := clampf(at.distance_to(cam.unproject_position(shot.p + cam.global_basis.x * size)), 34.0, 170.0)
			var pts := worth()
			var ink: Color = Color(0.92, 0.92, 0.88, 0.9) if pts < 55 else Look.GOLD if pts < 80 else Color(0.55, 0.95, 0.45)
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					var c := at + Vector2(sx, sy) * r
					for pass_ in [[9.0, Color(Look.INK, 0.55)], [4.5, ink]]:
						_box.draw_line(c, c - Vector2(sx * r * 0.45, 0), pass_[1], pass_[0])
						_box.draw_line(c, c - Vector2(0, sy * r * 0.45), pass_[1], pass_[0])
			var say := "%s  %d" % [Nature.KINDS[shot.kind].name, pts]
			var f := Look.big()
			var x := clampf(at.x - 110.0, 8.0, _box.size.x - 228.0)
			_box.draw_string_outline(f, Vector2(x, at.y + r + 32.0), tr(say), HORIZONTAL_ALIGNMENT_CENTER, 220, 23, 8, Color(Look.INK, 0.75))
			_box.draw_string(f, Vector2(x, at.y + r + 32.0), tr(say), HORIZONTAL_ALIGNMENT_CENTER, 220, 23, ink)


func item() -> String: return "foto" if may() else ""


func target() -> Variant:
	# In sight: then the frame shows where, and the pin would only be in front of it.
	if not on or not main.course.on or not shot.is_empty() and shot.wanted: return null
	return main.course.goal


func line() -> String:
	var w := wishes.filter(func(q): return q.best == 0)
	return "%d foto%s" % [left, "" if left == 1 else "'s"] + ("   %s" % ", ".join(w.slice(0, 2).map(func(q): return Nature.KINDS[q.kind].name.to_lower())) + (" en %d meer" % (w.size() - 2) if w.size() > 2 else "") if not w.is_empty() else "")


## All six, as they hang in the kitchen.
func draw_on(c: Control, tall: bool) -> void:
	var wide := 2 if tall else 3
	var rows := ceili(wishes.size() / float(wide))
	var cell := Vector2(c.size.x / wide, c.size.y / rows)
	var w := minf(cell.x * 0.80, cell.y * 0.92)
	for i in wishes.size():
		var q: Dictionary = wishes[i]
		var at := Vector2((i % wide + 0.5) * cell.x, (i / wide + 0.5) * cell.y)
		main.hud.album.print_on(c, q.tex, at, w, [-0.02, 0.015, -0.01, 0.02, -0.015, 0.01][i % 6], Nature.KINDS[q.kind].name if q.best > 0 else "Niet gezien", "%s  %s" % [MONTHS[i % 6], "%d punten" % q.best if q.best > 0 else "leeg"])
