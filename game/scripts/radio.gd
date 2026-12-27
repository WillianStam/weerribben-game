extends Node
## The boat radio: stations you unlock with all the points you ever scored. Songs come from sound/make_radio.py.

const Book = preload("res://scripts/boek.gd")
const VOLUME := 0.75

signal unlocked(station: Dictionary)

var _book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://sounds/radio.json"))
var stations: Array = _book.stations
var ads: Array = _book.ads
var total := 0
## Station that is on, or -1.
var now := -1
var time := 0.0
var volume := 0.7
## What plays now: the song, or a presenter or advertisement ({file, seconds, text}) between two rounds of it.
var chat: Dictionary = {}
var _turn := 0
var _saved := 0
var _player := AudioStreamPlayer.new()
var _fade := 0.0
## 0 to 1: turned down, for a moment of silence.
var soft := 0.0
## The web version fetches a song when you want it, so the game itself starts sooner. File -> stream, newest last.
var _have := {}
var _asked := ""
var _want := ""
var _web := ""
var _http: HTTPRequest
var _pause := 0.0
const KEEP := 8


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_player)
	if not ResourceLoader.exists(_path(stations[0].name)):
		_http = HTTPRequest.new()
		add_child(_http)
		_http.request_completed.connect(_came)
		_web = str(JavaScriptBridge.eval("new URL('radio/',location.href).href")) if OS.has_feature("web") else OS.get_environment("RADIO")
	var cfg := Book.open()
	if Book.used():
		total = cfg.get_value("radio", "total", 0)
		now = mini(cfg.get_value("radio", "station", 0), open() - 1)
		# The theme song is for everybody, also for whoever had the radio locked until now.
		if not cfg.has_section_key("radio", "theme"): now = 0
	else: now = 0
	_saved = total


static func _path(file: String) -> String:
	return "res://sounds/radio_%s.ogg" % file


## The sound of a file, or null when it still has to come.
func _sound(file: String) -> AudioStreamOggVorbis:
	if not _http: return load(_path(file))
	if _have.has(file): return _have[file]
	if _asked == "" and _pause <= 0.0:
		_asked = file
		if _http.request(_web + "radio_%s.ogg" % file) != OK: _failed()
	return null


func _failed() -> void:
	_asked = ""
	_pause = 4.0


func _came(result: int, code: int, _head: PackedStringArray, data: PackedByteArray) -> void:
	var s: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_buffer(data) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if not s:
		_failed()
		return
	_have[_asked] = s
	_asked = ""
	if _have.size() > KEEP: _have.erase(_have.keys()[0])


func waiting() -> bool:
	return now >= 0 and _http != null and not _player.playing


## A browser stays silent until the first tap: start the song again then, so the words keep pace.
func _input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and not e.pressed:
		set_process_input(false)
		_turn = 0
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
	var cfg := Book.open()
	cfg.set_value("radio", "total", total)
	cfg.set_value("radio", "station", now)
	cfg.set_value("radio", "theme", true)
	Book.keep()


func tune(station: int) -> void:
	now = station
	_turn = 0
	chat = {}
	_want = ""
	_player.stop()
	save()


## The button: next station, and off after the last one.
func next() -> void:
	var to := now + 1
	while to < open() and not fits(to): to += 1
	tune(-1 if to >= open() else to)


## A song about beer does not go with a crate of lemonade.
func fits(station: int) -> bool:
	return stations[station].words.all(func(w): return preload("res://scripts/namen.gd").dry(w[1]))


## may: sound is on and the game is in view.
func update(dt: float, may: bool) -> void:
	_pause = maxf(0.0, _pause - dt)
	if now < 0 or not may:
		if _player.playing:
			_player.stop()
		return
	if not fits(now):
		next()
		return
	if not _player.playing:
		# Song, presenter, song, advertisement, and so on. A station that you have just tuned in begins with its jingle.
		var st: Dictionary = stations[now]
		var talk: Array = st.talk
		if _want == "":
			_turn += 1
			_plan(st, talk)
		var s := _sound(_want)
		if not s: return
		_want = ""
		s.loop = false
		_player.stream = s
		_player.play()
		time = 0.0
		_fade = 0.0
	elif _http: _sound(stations[now].name)   # on its way while the presenter is talking
	time += dt
	_fade = minf(1.0, _fade + dt * 6.0)
	_player.volume_db = linear_to_db(maxf(VOLUME * volume * _fade * (1.0 - 0.92 * soft), 0.001))


## What comes next.
func _plan(st: Dictionary, talk: Array) -> void:
	# A station without a presenter starts with its song, and has advertisements in between.
	if talk.is_empty(): chat = ads[randi() % ads.size()] if _turn % 2 == 0 and not ads.is_empty() else {}
	elif _turn % 2 == 1: chat = talk[(_turn / 4) % talk.size()] if _turn % 4 == 1 or ads.is_empty() else ads[randi() % ads.size()]
	else: chat = {}
	_want = chat.file if not chat.is_empty() else st.name


## Two lines for the screen: station with title, and what is being sung.
func text() -> Array:
	if now < 0:
		if open() == 0:
			return ["Radio op slot", "nog %d punten" % (int(stations[0].points) - total)]
		return ["Radio uit", ""]
	var s: Dictionary = stations[now]
	if waiting(): return [s.station, "(even zoeken naar de zender...)"]
	if not chat.is_empty(): return [s.station, chat.text]
	var bar: float = fmod(time, s.seconds) / s.seconds * s.bars
	var words: String = ""
	for w in s.words:
		if bar >= w[0]: words = w[1]
	return [s.station + ": " + s.title, words]
