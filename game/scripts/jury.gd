extends Node3D
## The jury on your own raft: do a trick close by, in the boat or behind it, and three numbers go up on sticks.
## The same trick again counts for less. Wouter gives a six. Always.

const Look = preload("res://scripts/look.gd")
const Book = preload("res://scripts/boek.gd")
const REACH := 56.0
const FAR := 80.0        # behind the boat you cannot choose when you come by: they look from further away
const CALL := 125.0
const WAIT := 0.9       # the best trick of a row counts, so they wait for a moment
const SHOWN := 3.6
const ASK := ["Doe eens een truc!", "Laat eens wat zien!", "Wij geven cijfers!", "Wie durft er wat?"]
const TOP := ["Zagen jullie dat?", "Nog nooit vertoond!", "Een tien! Bijna!"]
const LOW := ["Mijn oma kan het beter.", "Die ken ik al.", "Was dat een truc?"]

var main: Node
var best := 0.0
## What they held up last: numbers.
var last: Array = []
var t := 99.0
var _wait := 0.0
var _trick := []            # name, points
var _done: Array = []      # the last few tricks, for whoever does the same one all the time
var _cards: Array = []     # [node, label]
var _asked := false
var _photo := 0            # frames that the cards face the photographer instead of you
var _say := ""
var _rng := RandomNumberGenerator.new()


func setup(new_main: Node) -> void:
	main = new_main
	best = Book.open().get_value("vlot", "jury", 0.0)


func reset() -> void:
	t = 99.0
	_wait = 0.0
	_trick = []
	_say = ""
	_photo = 0
	_done.clear()
	_asked = false
	for c in _cards: c[0].visible = false


## Whoever has a hand free. They need to be with three.
func _people() -> Array:
	return main.vlot._folk.filter(func(w): return w.get_meta("f")[1] in ["zit", "sta", "bank", "stoel"])


func can() -> bool:
	return main.game == "vrij" and main.started and not main.pursuit.on and not main.day.on and _there(FAR if main.mode == "board" else REACH)


func _there(far: float) -> bool:
	return main.vlot.visible and not main.vlot.on and not main.vlot.sitting and main.vlot.MID.distance_to(main.boat.pos) < far and _people().size() >= 3


func note(kind: String, points: int) -> void:
	if t < SHOWN or not can(): return
	if _trick.is_empty(): _wait = WAIT
	if _trick.is_empty() or points > _trick[1]: _trick = [kind, points]


## What a trick is worth, before anybody has an opinion.
func worth(kind: String, points: int) -> float:
	return clampf(4.6 + 4.4 * (1.0 - exp(-points / 260.0)), 1.0, 9.4) - 1.4 * _done.count(kind)


static func opinion(who, about: float, luck: float) -> int:
	if who is String and who == "wouter": return 6
	var mild: float = {"oma": 1.6, "truus": 0.8, "siem": -1.6, "loes": 0.4}.get(who, [0.4, -0.5, 0.2, 0.9, -0.2][who % 5] if who is int else 0.0)
	return clampi(roundi(about + mild + luck), 1, 10)


func step(dt: float) -> void:
	if _wait > 0.0:
		_wait -= dt
		if _wait <= 0.0: _show()
	# Once every time you set off you hear that they are looking, while there is still time to do something.
	if not _asked and main.boat.speed > 6.0 and main.hud._message <= 0.0 and main.game == "vrij" and main.order.state == "" and not main.pursuit.on and not main.day.on and _there(CALL if main.mode == "board" else REACH):
		_asked = true
		main.hud.say("De jury zit klaar", "\"%s\"" % ASK[_rng.randi() % ASK.size()])
	t += dt
	if t > SHOWN + 1.0: return
	# In a row above the roof, on sticks, and the further away you are the bigger: they are there to be read.
	var cam: Vector3 = main.cam.global_position
	# Your best one so far is worth a picture: from the water in front of the raft, once all three are up.
	var eye := Vector3(main.vlot.MID.x - 5.6, 3.4, main.vlot.MID.y + 11.4)
	if _say != "" and t > 0.9:
		_photo = 3
		main.hud.album.take(eye, Vector3(main.vlot.MID.x, 2.5, main.vlot.MID.y), 31.0, _say)
		_say = ""
	if _photo > 0:
		_photo -= 1
		cam = eye
	var mid := Vector3(main.vlot.MID.x, 3.0, main.vlot.MID.y)
	var to := Vector2(cam.x - mid.x, cam.z - mid.z)
	var big := clampf(to.length() / 15.0, 1.0, 3.6)
	var side := Vector3(to.y, 0, -to.x).normalized()
	for i in _cards.size():
		var node: Node3D = _cards[i][0]
		var age := t - 0.22 * i
		node.visible = t < SHOWN and age > 0.0
		if not node.visible: continue
		var up := clampf(age * 6.0, 0.0, 1.0) * clampf((SHOWN - t) * 5.0, 0.0, 1.0)
		node.scale = Vector3.ONE * big
		node.position = mid + side * (i - 1) * 1.12 * big + Vector3(0, big * (lerpf(-1.1, 0.75, up) + 0.18 * sin(minf(age * 6.0, PI))), 0)
		node.rotation = Vector3(0, atan2(to.x, to.y), 0.08 * sin(t * 6.0 + i * 1.4))


func _show() -> void:
	if _trick.is_empty() or not main.vlot.visible: return
	var all := _people()
	if all.size() < 3: return
	all.sort_custom(func(a, b): return a.get_instance_id() < b.get_instance_id())
	var from := _rng.randi() % all.size()
	var three := [all[from], all[(from + 1) % all.size()], all[(from + 2) % all.size()]]
	var about := worth(_trick[0], _trick[1])
	last = three.map(func(w): return opinion(w.get_meta("f")[4], about, _rng.randf_range(-0.6, 0.6)))
	_done.push_front(_trick[0])
	if _done.size() > 5: _done.pop_back()
	_trick = []
	t = 0.0
	if _cards.is_empty(): _make()
	for i in 3: _cards[i][1].text = str(last[i])
	var mean: float = (last[0] + last[1] + last[2]) / 3.0
	main.vlot._glad = SHOWN
	main.score += roundi(mean * 5.0) * 10
	main.hud.say("Jury: %d, %d, %d" % last, "Je beste cijfer!   +%d" % (roundi(mean * 5.0) * 10) if mean > best else "+%d" % (roundi(mean * 5.0) * 10))
	main.sound.one("bank" if mean >= 6.0 else "point", 1.0 if mean >= 6.0 else 0.6, 0.7)
	if mean > best:
		_say = "%s: %d, %d, %d." % ([_done[0]] + last)
		best = mean
		Book.open().set_value("vlot", "jury", best)
	if mean >= 8.5: main.prizes.add("jury")
	if mean >= 8.0 or mean < 4.5:
		var say: Array = TOP if mean >= 8.0 else LOW
		main.life.shout.call_out(say[_rng.randi() % say.size()], Vector3(main.vlot.MID.x, 3.9, main.vlot.MID.y))


func _make() -> void:
	var board := BoxMesh.new()
	board.size = Vector3(0.92, 0.92, 0.05)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Look.CREAM
	board.material = paint
	var pole := BoxMesh.new()
	pole.size = Vector3(0.07, 0.8, 0.03)
	var wood := StandardMaterial3D.new()
	wood.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wood.albedo_color = Color(0.45, 0.30, 0.17)
	pole.material = wood
	for i in 3:
		var node := MeshInstance3D.new()
		node.mesh = board
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var l := Label3D.new()
		l.font = Look.big()
		l.font_size = 96
		l.outline_size = 0
		l.pixel_size = 0.0088
		l.modulate = Color(0.55, 0.08, 0.05)
		l.position.z = 0.04
		node.add_child(l)
		var stick := MeshInstance3D.new()
		stick.mesh = pole
		stick.position = Vector3(0, -0.86, -0.02)
		stick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(stick)
		_cards.append([node, l])
