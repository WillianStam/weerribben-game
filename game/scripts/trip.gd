extends Node
## Fetches the map of another village when it is not here yet, and then builds the scene again at that place.

const Map = preload("res://scripts/map.gd")
const AT_ONCE := 3
signal moved(part: float)
signal failed

var _to := ""
var _todo: Array = []
var _busy := {}          # HTTPRequest -> file
var _got := 0
var _done := false
var _lost := false
var _web := ""
var _tries := {}


func go(to: String) -> void:
	fetch(to)
	_wait()


## Only the files, quietly, while you are still sailing here.
func fetch(to: String) -> void:
	_to = to
	if not Map.aboard(to):
		_web = str(JavaScriptBridge.eval("new URL('%s/',location.href).href" % to)) if OS.has_feature("web") else OS.get_environment("PLAATSEN")
		if not Map.cargo.has(to): Map.cargo[to] = {}
		_todo = Map.PLACES[to].files.filter(func(f): return not Map.cargo[to].has(f))
		_got = 0
		for f in Map.cargo[to]: _got += Map.cargo[to][f].size()
		for i in AT_ONCE:
			var h := HTTPRequest.new()
			# A web server may send files packed. The browser has already unpacked them by the time they get here.
			if OS.has_feature("web"): h.accept_gzip = false
			add_child(h)
			h.request_completed.connect(_came.bind(h))
			_next(h)


func _next(h: HTTPRequest) -> void:
	if _todo.is_empty(): return
	var f: String = _todo.pop_front()
	_busy[h] = f
	if h.request(_web + f) != OK: _again(h)


func _came(result: int, code: int, _head: PackedStringArray, data: PackedByteArray, h: HTTPRequest) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_again(h)
		return
	Map.cargo[_to][_busy[h]] = data
	_got += data.size()
	_busy.erase(h)
	_next(h)


func _again(h: HTTPRequest) -> void:
	var f: String = _busy[h]
	_busy.erase(h)
	_tries[f] = _tries.get(f, 0) + 1
	if _tries[f] >= 3:
		_lost = true
		failed.emit()
		return
	_todo.append(f)
	_next.call_deferred(h)


func _wait() -> void:
	var t := 0.0
	while is_inside_tree():
		await get_tree().process_frame
		if not is_inside_tree(): return
		t += minf(get_process_delta_time(), 0.1)
		if _lost: return
		var part := 1.0
		if not Map.aboard(_to):
			var n := _got
			for h in _busy: n += h.get_downloaded_bytes()
			part = minf(0.97, n / 1024.0 / Map.PLACES[_to].size)
		moved.emit(minf(part, t / 0.7))
		if part >= 1.0 and t > 0.9: break
	# The bar must be drawn full before the picture stands still for a moment.
	for i in 2: await get_tree().process_frame
	var tree := get_tree()
	get_parent().process_mode = Node.PROCESS_MODE_DISABLED
	Map.go(_to)
	tree.reload_current_scene()
