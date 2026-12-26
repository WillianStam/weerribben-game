extends RefCounted
## Now and then, on a free ride by day: a shower blows over, it clears up, and there is a rainbow. Sail towards it and it pays.

const Map = preload("res://scripts/map.gd")
const COMES := 10.0        # seconds
const LASTS := 24.0
const GOES := 8.0
const BOW := 75.0
const DEEP := 0.66         # how far towards a real storm

var main
## Seconds until the next one.
var wait := 170.0
## Seconds into the shower, or -1.
var t := -1.0
## How well you see the rainbow, 0 to 1.
var bow := 0.0
var _shown := -1.0
var _to := 0.0
var _paid := false


func begin() -> void:
	t = -1.0
	bow = 0.0
	wait = randf_range(150.0, 240.0)
	main.world.rainbow(0.0)


func _fits() -> bool:
	return main.game == "vrij" and main.started and main.mood == "dag" and not main.day.on


func step(dt: float) -> void:
	if t < 0.0:
		if not _fits() or main.pursuit.on or main.duty.on: return
		if wait > 6.0 and wait - dt <= 6.0: main.world.storm.warm()
		wait -= dt
		if wait <= 0.0: _start()
		return
	if not _fits():
		# Another time of the day was chosen, or another game: that one sets its own light.
		begin()
		return
	t += dt
	var end := COMES + LASTS + GOES
	if t < end + 1.0:
		var k := smoothstep(0.0, 1.0, minf(t / COMES, (end - t) / GOES))
		_light(snappedf(k * DEEP, 0.0125))
	if main.world.storm.on:
		main.world.storm.hush()
		Map.swell = 1.2
	_rainbow(dt, end)


func _start() -> void:
	t = 0.0
	_shown = -1.0
	_to = 0.0
	_paid = false
	main.hud.say("Een buitje", "\"Dat waait zo over.\"")


func _light(k: float) -> void:
	if k == _shown: return
	_shown = k
	if k <= 0.0:
		main.world.mood("dag")
		return
	main.world.between("dag", "storm", k)
	main.world.rain(smoothstep(0.42, DEEP, k))


func _rainbow(dt: float, end: float) -> void:
	var from := end - GOES * 0.6
	if t < from: return
	var was := bow
	bow = snappedf(smoothstep(from, from + 7.0, t) * (1.0 - smoothstep(from + BOW - 14.0, from + BOW, t)), 0.02)
	if bow != was: main.world.rainbow(bow)
	if was < 0.5 and bow >= 0.5 and not _paid and t < from + BOW * 0.5: main.hud.say("Een regenboog!", "Vaar erop af")
	if not _paid and bow > 0.4:
		var b = main.boat
		var way := Vector2(-sin(b.vel_yaw), -cos(b.vel_yaw))
		_to = _to + dt if b.speed > 6.0 and way.dot(main.world.bow_way()) > 0.92 else 0.0
		if _to > 3.0:
			_paid = true
			main._on_event("Regenboog achterna", 300)
	if t > from + BOW:
		t = -1.0
		bow = 0.0
		wait = randf_range(280.0, 460.0)
