extends Node3D
## A sign along the lap with somebody's name on it: open the game with ?bord=Name behind the address and there it stands.
## Made to show an owner of a boat hire or a pancake house what their place looks like in the game. Nothing is kept.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Look = preload("res://scripts/look.gd")
const LONGEST := 26
const MANY := 6
## What it says, or empty: then there are no signs at all.
static var name_ := ""
static var asked := false
var spots: Array = []


## Only letters, numbers and what a shop has in its name; no line breaks, not too long.
static func clean(raw: String) -> String:
	var out := ""
	for c in raw.strip_edges():
		if c.to_lower() != c.to_upper() or c in "0123456789 &'-.,!+": out += c
	while "  " in out: out = out.replace("  ", " ")
	return out.strip_edges().left(LONGEST).strip_edges()


static func ask() -> void:
	if asked: return
	asked = true
	if OS.has_feature("web"):
		name_ = clean(str(JavaScriptBridge.eval("(new URLSearchParams(location.search).get('bord')||'').slice(0,80)")))


func setup(landmarks) -> void:
	ask()
	if name_ == "": return
	var n := Map.route.size()
	for i in MANY:
		# The first one comes soon after the start.
		var p := Vector2.INF
		for step in 12:
			p = landmarks._spot((16 + i * n / MANY + step * 9) % n, 0.8, 5.0, 1.0)
			if p != Vector2.INF and _seen(p): break
			p = Vector2.INF
		if p == Vector2.INF or spots.any(func(q): return q.distance_to(p) < 60.0): continue
		spots.append(p)
		_stand(p, Map.nearest_route(p))


## No reed between the sign and the water.
func _seen(p: Vector2) -> bool:
	var to: Vector2 = Map.route[Map.nearest_route(p)] - p
	for k in 12: if Map.reeds(p + to.normalized() * k): return false
	return true


func _stand(p: Vector2, at: int) -> void:
	var n := Map.route.size()
	var way: Vector2 = (Map.route[(at + 3) % n] - Map.route[at]).normalized()
	# Turned towards whoever comes sailing up, and a little to the water.
	var to: Vector2 = (Map.route[posmod(at - 7, n)] - p).normalized()
	var post := Node3D.new()
	add_child(post)
	post.position = Vector3(p.x, maxf(Map.ground(p), 0.15), p.y)
	post.rotation.y = atan2(to.x, to.y)
	var wood := World.material(Color(0.34, 0.25, 0.16))
	# Not lighter than this: in full sun it would bleach.
	var cream := World.material(Color(0.74, 0.70, 0.60))
	var orange := World.material(Color(0.66, 0.24, 0.04))
	for x in [-1.55, 1.55]: World.add(post, World.box(0.15, 2.9, 0.15), wood, Vector3(x, 1.45, -0.12))
	World.add(post, World.box(4.00, 1.50, 0.07), orange, Vector3(0, 2.10, -0.01))
	World.add(post, World.box(3.84, 1.34, 0.07), cream, Vector3(0, 2.10, 0.01))
	World.melt(post)
	var size := 120
	var wide := Look.big().get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_say(post, name_, size, minf(3.56 / maxf(wide, 1.0), 0.0052), Vector3(0, 2.24, 0.052), Color(0.03, 0.09, 0.08))
	_say(post, "vaart mee", 80, 0.0046, Vector3(0, 1.68, 0.052), Color(0.55, 0.16, 0.02))
	if way.length() > 0.0: World._until(post, 190.0)


func _say(post: Node3D, text: String, size: int, pixel: float, at: Vector3, c: Color) -> void:
	var w := Label3D.new()
	w.text = text
	w.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	w.font = Look.big()
	w.font_size = size
	w.outline_size = 0
	w.pixel_size = pixel
	w.modulate = c
	w.double_sided = false
	w.shaded = true
	w.position = at
	post.add_child(w)
