extends RefCounted
## Records what is on the screen, with sound, and hands it to the share sheet of the phone. The browser does the work
## (spelFilm in shell.html); elsewhere, or in a browser that cannot do it, the button is simply not there.

## For the tests: as if the browser can do it.
var pretend := false
var on := false
var _can := -1


func can() -> bool:
	if _can < 0: _can = 1 if OS.has_feature("web") and str(_ask("window.spelFilm&&spelFilm.kan?'ja':'nee'")) == "ja" else 0
	return pretend or _can == 1


func begin() -> void:
	on = true
	_ask("spelFilm.begin()")


func stop() -> void:
	on = false
	_ask("spelFilm.stop()")


## Thrown away halfway.
func drop() -> void:
	on = false
	_ask("spelFilm.weg()")


## "bezig", "klaar" or "mis".
func state() -> String:
	if pretend: return "klaar"
	var said = _ask("spelFilm.staat")
	return said if said is String else "mis"


## Straight from a tap, or the phone refuses.
func share() -> void: _ask("spelFilm.deel()")


func _ask(what: String):
	return JavaScriptBridge.eval(what, true) if OS.has_feature("web") else null
