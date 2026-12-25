extends RefCounted
## Everything that is kept between two visits, in one file. It is read once and then lives in memory. Writing it down makes a
## phone stand still for a moment, so that waits until you lie still, stop, or have not done it for a long time.

const FILE := "user://best.cfg"
## Longest that something new stays unwritten, in seconds: a phone may close the game without a word.
const LATEST := 30.0

static var _cfg: ConfigFile
static var _due := false
static var _age := 0.0
static var written := 0


static func open() -> ConfigFile:
	if not _cfg:
		_cfg = ConfigFile.new()
		_cfg.load(FILE)
	return _cfg


## Was there anything the last time? Someone who is here for the first time has nothing.
static func used() -> bool: return not open().get_sections().is_empty()


## There is something new in it.
static func keep() -> void:
	if not _due: _age = 0.0
	_due = true


## quiet: nobody notices if it takes a moment.
static func tick(dt: float, quiet: bool) -> void:
	if not _due: return
	_age += dt
	if quiet and _age > 0.4 or _age > LATEST: write()


static func write() -> void:
	if not _due: return
	_due = false
	written += 1
	_cfg.save(FILE)
