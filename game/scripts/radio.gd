extends Node
## The boat radio: stations you unlock with all the points you ever scored. Songs come from sound/make_radio.py.

const SAVE := "user://best.cfg"
const VOLUME := 0.5

signal unlocked(station: Dictionary)

var stations: Array = JSON.parse_string(FileAccess.get_file_as_string("res://sounds/radio.json"))
var total := 0
## Station that is on, or -1.
var now := -1
var time := 0.0
var _saved := 0
var _player := AudioStreamPlayer.new()
var _fade := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_player)
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		total = cfg.get_value("radio", "total", 0)
		now = mini(cfg.get_value("radio", "station", -1), open() - 1)
	_saved = total


## A browser stays silent until the first tap: start the song again then, so the words keep pace.
func _input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and not e.pressed:
		set_process_input(false)
		_player.stop()


## How many stations are unlocked.
func open() -> int:
	return stations.filter(func(s): return total >= s.points).size()


func earn(points: int) -> void:
	var had := open()
	total += points
	if open() > had:
		tune(open() - 1)
		unlocked.emit(stations[now])
	elif total - _saved > 400:
		save()


func save() -> void:
	_saved = total
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	cfg.set_value("radio", "total", total)
	cfg.set_value("radio", "station", now)
	cfg.save(SAVE)


func tune(station: int) -> void:
	now = station
	_player.stop()
	save()


## The button: next station, and off after the last one.
func next() -> void:
	tune(-1 if now + 1 >= open() else now + 1)


## may: sound is on and the game is in view.
func update(dt: float, may: bool) -> void:
	if now < 0 or not may:
		if _player.playing:
			_player.stop()
		return
	if not _player.playing:
		var s: AudioStreamOggVorbis = load("res://sounds/radio_%s.ogg" % stations[now].name)
		s.loop = true
		_player.stream = s
		_player.play()
		time = 0.0
		_fade = 0.0
	time += dt
	_fade = minf(1.0, _fade + dt * 1.5)
	_player.volume_db = linear_to_db(maxf(VOLUME * _fade, 0.001))


## Two lines for the screen: station with title, and what is being sung.
func text() -> Array:
	if now < 0:
		if open() == 0:
			return ["Radio op slot", "nog %d punten" % (int(stations[0].points) - total)]
		return ["Radio uit", ""]
	var s: Dictionary = stations[now]
	var bar: float = fmod(time, s.seconds) / s.seconds * s.bars
	var words: String = ""
	for w in s.words:
		if bar >= w[0]: words = w[1]
	return [s.station + ": " + s.title, words]
