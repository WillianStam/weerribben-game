extends Translation
## Your friends by their own names. Everything the game says passes the translator of the engine, and there one name is
## swapped for the other: the story itself knows nothing of it. The names stay on your own phone.

const Book = preload("res://scripts/boek.gd")
const WHO := ["Sproet", "Lange", "Krullie", "Bolle", "Slof"]
const MOST := 10
static var _on = null

var _names := {}
var _find: RegEx
var _said := {}


## Letters only, a hyphen or a space in the middle, and never longer than fits on a card.
static func clean(text: String) -> String:
	var out := ""
	for ch in text.strip_edges():
		if ch.to_upper() != ch.to_lower() or ch in " -'": out += ch
	while "  " in out: out = out.replace("  ", " ")
	out = out.left(MOST).strip_edges()
	return out.left(1).to_upper() + out.substr(1)


static func of(who: String) -> String: return Book.open().get_value("namen", who, who)


static func give(who: String, name: String) -> void:
	name = clean(name)
	if name == "" or name == who:
		if Book.open().has_section_key("namen", who): Book.open().erase_section_key("namen", who)
	else: Book.open().set_value("namen", who, name)
	Book.keep()
	start()


## Without names of your own there is no translator at all, and it costs nothing.
static func start() -> void:
	if _on: TranslationServer.remove_translation(_on)
	_on = null
	var names := {}
	for who in WHO:
		if of(who) != who: names[who] = of(who)
	if not names.is_empty():
		_on = load("res://scripts/namen.gd").new()
		_on._names = names
		_on._find = RegEx.create_from_string("\\b(%s)\\b(?! mensen)" % "|".join(names.keys()))
		_on.locale = "nl"
		TranslationServer.set_locale("nl")
		TranslationServer.add_translation(_on)
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root: tree.root.propagate_notification(Node.NOTIFICATION_TRANSLATION_CHANGED)


func _get_message(what: StringName, _context: StringName) -> StringName:
	if _said.has(what): return _said[what]
	var text := String(what)
	var out := ""
	var at := 0
	for hit in _find.search_all(text):
		out += text.substr(at, hit.get_start() - at) + _names[hit.get_string()]
		at = hit.get_end()
	# The clock is a new text every tick: do not keep them all.
	if _said.size() > 600: _said.clear()
	_said[what] = StringName(out + text.substr(at)) if at > 0 else what
	return _said[what]
