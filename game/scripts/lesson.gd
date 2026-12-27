extends Node
## Lessons of about ten seconds that you do yourself: the boat sails, a card says what to do and two ghost thumbs show it.
## A lesson cannot be lost: miss it and you simply get another go. They come up by themselves the first time a job needs
## them, and can always be found again behind the button on the page of the story.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Look = preload("res://scripts/look.gd")
## at: where on the lap. slow: top speed while learning. again: metres after which you start over. show: what the thumbs do.
const LIST := {
	"varen": {"name": "Sturen en springen", "at": 432, "slow": 14.0, "tip": "Laag op het scherm stuur je scherp, halverwege flauw", "steps": [
		["Duim links", "Vasthouden tot de boot omdraait", "links"], ["En nu rechts", "Andere duim, zelfde verhaal", "rechts"], ["Beide duimen tegelijk", "Tik: springen!", "spring"]]},
	"stil": {"name": "Stilliggen", "at": 432, "slow": 14.0, "tip": "Stil in het riet of tegen de kant vaart de politie je voorbij", "steps": [
		["Eerst een duim, dan de ander erbij", "Vasthouden: de boot remt tot hij stilligt", "stil"], ["Je ligt stil. Laat maar los", "Even rust. Tik dan een keer om weer te varen", "weg"]]},
	"truc": {"name": "Een truc in de lucht", "at": 445, "again": 110.0, "tip": "Druppel in het groen: goed geland. Rood: niet rond op tijd", "steps": [
		["Vaar over de schans", "Veeg in de lucht: een veeg is een draai", "veeg"]]},
	"plank": {"name": "Achter de boot", "at": 432, "mode": "board", "tip": "Land netjes en je maat trekt harder. Dan ga je nog hoger", "steps": [
		["Duim links, laag op het scherm", "Vasthouden: je snijdt over de golf naar buiten", "uit"],
		["Nu terug, dwars op de golf af", "Precies op de golf beide duimen: hoog!", "golf"],
		["Weer zo'n sprong, en dan vegen", "Een veeg in de lucht is een draai", "draai"]]},
	"fles": {"name": "Flesje gooien", "at": 432, "slow": 17.0, "tip": "Over een brug of tegen een politieboot levert het meer op", "steps": [
		["Spring, en tik een keer in de lucht", "Niet vegen, alleen tikken. Daar gaat het flesje", "tik"]]},
	"ogen": {"name": "De ogen van Wouter", "at": 8, "slow": 11.5, "again": 125.0, "tip": "Twee keer betrapt is een achtervolging. In het riet ziet hij je niet", "steps": [
		["De kegel op het kaartje is zijn blik", "Spring maar eens als hij rood is", "gezien"], ["Betrapt! Nu netjes", "Rem af en vaar rustig langs hem", "rustig"]]},
	"spuit": {"name": "Siems spuiterij", "at": 113, "slow": 14.0, "again": 75.0, "tip": "Alleen als niemand kijkt. Ze staan roze op je kaartje", "steps": [
		["Achtervolgd? Vaar onder het afdak door", "Nieuwe kleur, twee sterren minder", "spuit"]]},
}
## Which job needs which lesson.
const BEFORE := {"De rolkoffer": "varen", "Planken van niemand": "stil", "De bank van Truus": "truc", "De plank met de zes": "ogen", "Licht uit, neef uit": "spuit", "Aangespoeld": "varen", "Zes is zes": "stil", "Truus wil een show": "truc", "Foldertje erbij": "fles", "Het verdwenen bord": "ogen", "Zwaailicht in de nacht": "spuit"}
const THANKS := 2.4

signal learnt(id: String)

var main: Node
var on := false
var id := ""
var step_ := 0
var known := {}
var card: Control
var skip_button: Button
var _t := 0.0           # in this step
var _done := 0.0        # everything is done: time left for the tip
var _hold := 0.0
var _yaw := 0.0
var _went := 0.0
var _tricks := 0
var _tries := 0
var _then := Callable()
var _was := []


func setup(new_main: Node) -> void:
	main = new_main
	card = Control.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.draw.connect(_draw)
	main.hud.play_ui.add_child(card)
	skip_button = Look.button("Overslaan", Look.INK, 20)
	skip_button.pressed.connect(func():
		main.sound.one("click")
		_finish())
	card.add_child(skip_button)
	main.hud.extra.append(skip_button)
	card.visible = false
	main.pursuit.sprayed.connect(func():
		if on and _what() == "spuit": _next())


func begin(new_id: String, then: Callable) -> void:
	if not on: _was = [main.mode, main.kind]
	on = true
	id = new_id
	_then = then
	step_ = 0
	_done = 0.0
	_tries = 0
	main.pursuit.stop()
	main.duty.stop()
	main.duty.aboard = false
	main.story.clear()
	main.turns.stop()
	main.goals.stop()
	main.again.clear()
	var behind: bool = LIST[id].get("mode", "boat") == "board"
	main.mode = "board" if behind else "boat"
	if not behind: main.kind = "boat"
	main._set_player()
	main.game = "run" if behind else "vrij"
	main.hud.chores.hide_now()
	main.racing = false
	main.countdown = 0.0
	main.world.mood("dag")
	main.to_start()
	main._off()
	main.hud.hint = 0.0
	card.visible = true
	_place()


func again() -> void: begin(id, _then)


func stop() -> void:
	if not on: return
	on = false
	card.visible = false
	Engine.time_scale = 1.0
	main.pursuit.stop()
	main.life._calm = 6.0
	main.life.rap = 0.0
	if not _was.is_empty():
		main.mode = _was[0]
		main.kind = _was[1]
		main.duty.aboard = false
		main._set_player()


func _finish() -> void:
	known[id] = true
	learnt.emit(id)
	var f := _then
	_then = Callable()
	stop()
	if f.is_valid(): f.call()


func _place() -> void:
	var l: Dictionary = LIST[id]
	if l.has("mode"):
		main.boat.place(Vector2.ZERO, Vector2.ZERO, 11.0)
		main.trail.clear()
		main.controls.clear()
		_t = 0.0
		return
	main.route_at = l.at
	var from: Vector2 = Map.route[l.at]
	var way: Vector2 = Map.route[l.at + 3] - from
	if id in ["truc", "spuit"]:
		# Straight in front of it, as far back as there is water.
		way = _aim()[1]
		from = _aim()[0]
		for i in 45:
			var back: Vector2 = from - way.normalized()
			if Map.water_distance(back) > -1.8: break
			from = back
		main.route_at = Map.nearest_route(from)
	main.boat.place(from, way, l.get("slow", 20.0))
	main.trail.clear()
	main.controls.clear()
	main.world.arrive(main.boat.pos)
	main.life.arrive()
	var f := Boat.dir(main.boat.vel_yaw)
	main.cam.position = Vector3(main.boat.pos.x - f.x * 8.0, 3.6, main.boat.pos.y - f.y * 8.0)
	_yaw = main.boat.vel_yaw
	_went = 0.0
	_t = 0.0
	_hold = 0.0
	if id == "spuit":
		main.pursuit.start(3, 3)


func _what() -> String: return LIST[id].steps[step_][2] if on and _done <= 0.0 else ""


func _next() -> void:
	main.sound.one("gate", 1.0 + 0.12 * step_, 0.9)
	step_ += 1
	_t = 0.0
	_hold = 0.0
	_yaw = main.boat.vel_yaw
	if step_ >= LIST[id].steps.size():
		step_ -= 1
		_done = THANKS
		main.cheer = 2.0
		main.sound.one("finish", 1.3, 0.5)


## A trick has been landed.
func note() -> void:
	_tricks += 1


## Metres outside the wave, behind the boat. Below zero: between the two waves.
func _out() -> float:
	return absf(sin(main.boat.angle)) * main.boat.reach - main.boat.crest() if main.mode == "board" else 0.0


## Coming in to the wave, and close: this is the moment.
func _now() -> bool:
	var b = main.boat
	return main.mode == "board" and not b.airborne and b.immune <= 0.0 and absf(_out()) < 1.6 and absf(b.swing) > 0.12


## What you have to sail over or through, and which way it lies.
func _aim() -> Array:
	if id == "spuit": return [main.pursuit.sheds.spots[1].pos, main.pursuit.sheds.spots[1].d]
	var best: Dictionary = Map.ramps[0]
	for q in Map.ramps:
		if q.p.distance_squared_to(Map.route[459]) < best.p.distance_squared_to(Map.route[459]): best = q
	return [best.p, best.d]


## Where to go, for the pin on the screen.
func target():
	if _what() == "spuit": return _aim()[0]
	if _what() == "veeg" and not main.boat.airborne: return _aim()[0]
	return null


## Every tick, before the rest of the world.
func step(dt: float) -> void:
	if not on: return
	var boat = main.boat
	var l: Dictionary = LIST[id]
	main.life.rap = 0.0
	main.life._watched = true
	main.life._calm = 0.0 if id == "ogen" and _done <= 0.0 else 20.0
	main.life.fisher.stop()
	if _what() == "gezien":
		# He looks your way, so that you need not wait for it.
		var to: Vector2 = boat.pos - main.life.police.pos
		main.life.clock = asin(clampf(angle_difference(main.life.police.yaw, atan2(-to.x, -to.y)) / 1.1, -1.0, 1.0)) / 0.45
	if main.pursuit.on:
		# Nobody comes: this is only about the shed.
		main.pursuit._wait = 99.0
		main.pursuit._next_block = 99.0
		main.pursuit._next_rope = 99.0
		main.pursuit.unseen = 0.0
	if l.has("slow") and not boat.airborne: boat.speed = minf(boat.speed, l.slow)
	if _done > 0.0:
		_done -= dt
		if _done <= 0.0: _finish()
		return
	_t += dt
	_went += boat.speed * dt
	var ok := false
	match _what():
		"links": ok = angle_difference(_yaw, boat.vel_yaw) > 0.55
		"rechts": ok = angle_difference(_yaw, boat.vel_yaw) < -0.55
		"spring": ok = boat.airborne and boat.y > 0.5
		"stil": ok = boat.anchored
		"weg":
			# First let go, then a tap.
			ok = not boat.anchored and boat.speed > 3.0
		"veeg":
			ok = _tricks > 0
		"tik": ok = main.toss.gone
		"gezien": ok = boat.airborne and boat.y > 0.4 and main.life.seen()
		"uit": ok = _out() > 1.2 and not boat.airborne
		"golf": ok = boat.airborne and boat.launched and boat.timing > 0.35 and boat.y > 0.5
		"draai": ok = _tricks > 0
		"rustig":
			_hold = _hold + dt if boat.speed < 6.0 else 0.0
			ok = _hold > 0.6
	_tricks = 0
	if ok:
		_next()
		return
	if l.has("again") and _went > l.again and not boat.airborne:
		_tries += 1
		_place()


## The air lasts longer while you are looking for the right move.
func update(_dt: float) -> void:
	if not on: return
	var slow: bool = main.started and main.boat.airborne and _what() in ["veeg", "tik", "draai"] and main.boat.trick == ""
	# On the crest there is time to find both your thumbs.
	Engine.time_scale = 0.4 if slow else 0.45 if main.started and _what() in ["golf", "draai"] and _now() else 1.0
	main.hud.heat.visible = false
	main.hud.siren.visible = false
	# The card does the talking.
	main.hud.labels.message.visible = false
	main.hud.labels.sub.visible = false
	var tall: bool = main.hud.tall
	var s := card.size
	skip_button.size = Vector2(150, 50)
	var r := _paper()
	skip_button.position = Vector2(r.end.x - 160, r.end.y + 10)
	card.queue_redraw()


func _paper() -> Rect2:
	var s := card.size
	return Rect2(28, s.y * 0.315, s.x - 56, 132) if main.hud.tall else Rect2(s.x * 0.5 - 300, 20, 600, 118)


func _draw() -> void:
	if not on: return
	var l: Dictionary = LIST[id]
	var r := _paper()
	card.draw_style_box(Look.plate(Look.PAPER, 22, 0, 8, Look.WOOD), r)
	var n: int = l.steps.size()
	var good := _done > 0.0
	var words := ["Goed zo!", l.tip] if good else [l.steps[step_][0], l.steps[step_][1]]
	var air: bool = main.boat.airborne
	if _tries > 0 and _t < 2.5 and not good: words = ["Nog een keer", l.steps[step_][0]]
	if _what() == "veeg" and air: words = ["Veeg!", "Een keer, naar welke kant je wilt"] if main.boat.trick == "" and main.boat.tricks_in_air == 0 else ["Kijk naar de druppel", "In het groen: je landt goed"]
	if _what() == "tik" and air: words = ["Tik!", "Een keer, waar je maar wilt"]
	if _what() == "tik" and not air: words[1] = "Beide duimen tegelijk om te springen, dan nog een tik"
	if _what() in ["golf", "draai"] and not air and _now(): words = ["Nu! Beide duimen", "Precies op de golf"]
	if _what() == "golf" and air: words = ["Hop, dat was er een", "Nu precies op de golf"]
	if _what() == "draai" and air: words = ["Veeg!", "Een keer, naar welke kant je wilt"] if main.boat.trick == "" and main.boat.tricks_in_air == 0 else ["Kijk naar de druppel", "In het groen: je landt goed"]
	_line(Look.big(), words[0], r.position.y + 48, r, 33, Look.WOOD if not good else Color(0.12, 0.46, 0.38))
	_line(Look.body(), words[1], r.position.y + 82, r, 22, Look.INK)
	for i in n:
		var c := Vector2(r.get_center().x + (i - (n - 1) * 0.5) * 28.0, r.end.y - 18)
		card.draw_circle(c, 8.0, Look.WOOD)
		if i < step_ or good: card.draw_circle(c, 5.0, Color(0.36, 0.78, 0.62))
		elif i == step_: card.draw_circle(c, 5.0, Look.ORANGE)
	if not good: _thumbs(air)


func _line(font: Font, text: String, y: float, r: Rect2, size: int, c: Color) -> void:
	while font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > r.size.x - 36.0 and size > 14: size -= 1
	card.draw_string(font, Vector2(r.position.x, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size, c)


## Ghost thumbs that do it for you to copy.
func _thumbs(air: bool) -> void:
	var s := card.size
	var left := Vector2(s.x * 0.13, s.y * 0.80)
	var right := Vector2(s.x * 0.87, s.y * 0.80)
	var beat := fmod(Time.get_ticks_msec() * 0.001, 1.4) / 1.4
	var down := beat < 0.55
	match _what():
		"links": _thumb(left, true)
		"rechts": _thumb(right, true)
		"spring":
			_thumb(left, down)
			_thumb(right, down)
		"stil":
			_thumb(left, true)
			_thumb(right, beat > 0.25)
		"weg":
			if main.controls.touches.is_empty(): _thumb(right, beat < 0.25)
		"gezien":
			if main.life.seen():
				_thumb(left, down)
				_thumb(right, down)
		"rustig":
			_thumb(left, true)
			_thumb(right, beat > 0.25)
		"tik":
			if air: _thumb(right, down)
			else:
				_thumb(left, down)
				_thumb(right, down)
		"uit": _thumb(left, true)
		"golf", "draai":
			if air and _what() == "draai": _swipe(right, beat)
			elif _now():
				_thumb(left, down)
				_thumb(right, down)
			# Whichever side you are on: back to the other.
			elif not air: _thumb(right if main.boat.angle < 0.0 else left, true)
		"veeg":
			if air: _swipe(right, beat)


func _swipe(right: Vector2, beat: float) -> void:
	var k := smoothstep(0.1, 0.7, beat)
	var from := right + Vector2(-60, 0)
	var to := right + Vector2(60, -170)
	card.draw_line(from, from.lerp(to, k), Color(Look.ORANGE, 0.75), 16.0, true)
	_thumb(from.lerp(to, k), true)


func _thumb(at: Vector2, down: bool) -> void:
	var c: Color = Look.ORANGE if down else Look.CREAM
	card.draw_circle(at, 46.0 if down else 54.0, Color(c, 0.55 if down else 0.18))
	card.draw_arc(at, 60.0 if down else 66.0, 0, TAU, 40, Color(c, 0.9 if down else 0.45), 6.0, true)
