extends Control
## The photo album. When friends ask for a photo, or somebody does something fine behind your boat, there really is one:
## a second camera takes a single picture, it slides into view as a print, and it stays on the phone. Nothing is sent
## anywhere, unless you share one yourself.

const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/map.gd")
const SIZE := Vector2i(800, 600)
const MANY := 24
const SHOW := 3.6
const ASIDE := 1 << 9
const DAYS := ["januari", "februari", "maart", "april", "mei", "juni", "juli", "augustus", "september", "oktober", "november", "december"]
const BOARD := ["Iedereen droog. Nog wel.", "Niemand keek in de lens.", "Vlak voor de golf.", "De bitterballen waren net op.", "Wie had het roer eigenlijk?", "Past makkelijk, zeiden ze."]
const PLANK := ["%s, vlak voor het water.", "%s zegt dat het hoger was.", "Hier ging het nog goed met %s.", "%s, in volle vlucht."]

## Where the prints are kept; a test puts them somewhere else.
var folder := "user://album"
## Newest first: {"file", "say", "day"}.
var photos: Array = []
var _small := {}
var _print: Texture2D
var _say := ""
var _t := 99.0
var _room: SubViewport
var _eye: Camera3D
## What is still in the camera, and for how many pictures.
var _fresh := ""
var _age := 0
## Who gets it, when it is not for the album.
var _whose := Callable()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	fetch()


func fetch() -> void:
	photos = []
	_small.clear()
	var book := FileAccess.open(folder + "/album.json", FileAccess.READ)
	if not book: return
	var list = JSON.parse_string(book.get_as_text())
	if list is Array: photos = list.filter(func(q): return q is Dictionary and q.has("file") and FileAccess.file_exists(folder + "/" + str(q.file)))


func _save() -> void:
	var book := FileAccess.open(folder + "/album.json", FileAccess.WRITE)
	if book: book.store_string(JSON.stringify(photos))


static func today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%d %s %d" % [d.day, DAYS[d.month - 1], d.year]


## The second camera. It is there from the start: getting it out costs a moment, and that you would feel in a jump.
func ready_up() -> void:
	if _room: return
	_room = SubViewport.new()
	_room.size = SIZE
	_room.world_3d = get_viewport().find_world_3d()
	_room.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_room)
	_eye = Camera3D.new()
	_eye.far = 420.0
	# Arrows and what people say (see aside) are for you, not for the picture.
	_eye.cull_mask &= ~ASIDE
	_room.add_child(_eye)
	_eye.current = true


## A picture nobody sees, before you set off: after that the real ones cost nothing extra.
func warm(at: Vector3) -> void:
	if _fresh != "" or DisplayServer.get_name() == "headless": return
	ready_up()
	_eye.look_at_from_position(at + Vector3(6, 3, 6), at)
	_room.render_target_update_mode = SubViewport.UPDATE_ONCE


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]: settle()


## One picture from this place, looking at that place. It shows at once; it goes into the album when there is time (settle).
## near: whatever is closer than this is left out, like the reeds that the photographer pushes aside.
func take(from: Vector3, at: Vector3, fov: float, say: String, near := 0.05, whose := Callable()) -> void:
	if DisplayServer.get_name() == "headless": return
	settle()
	ready_up()
	_eye.fov = fov
	_eye.near = near
	_eye.look_at_from_position(from, at)
	_room.render_target_update_mode = SubViewport.UPDATE_ONCE
	_fresh = say
	_whose = whose
	_age = 0
	_print = _room.get_texture()
	_say = say
	_t = 0.0
	visible = true


func waiting() -> bool: return _fresh != "" and _t > 0.6


## Reading a picture back and writing it down takes a while: only when you lie still, stop, or when the next one comes.
func settle() -> void:
	if _fresh == "" or _age < 2: return
	var img := _room.get_texture().get_image()
	var say := _fresh
	_fresh = ""
	if not img or img.is_empty(): return
	if _whose.is_valid(): _whose.call(img)
	else: keep(img, say)


## Never on a photo: this and all that hangs under it.
static func aside(n: Node) -> void:
	if n is VisualInstance3D: n.layers = ASIDE
	for c in n.find_children("*", "VisualInstance3D", true, false): c.layers = ASIDE


## Into the album with it. The oldest makes room when it is full.
func keep(img: Image, say: String) -> void:
	var k := maxf(float(SIZE.x) / img.get_width(), float(SIZE.y) / img.get_height())
	if absf(k - 1.0) > 0.01: img.resize(ceili(img.get_width() * k), ceili(img.get_height() * k))
	if img.get_size() != SIZE: img = img.get_region(Rect2i((img.get_size() - SIZE) / 2, SIZE))
	img.convert(Image.FORMAT_RGB8)
	DirAccess.make_dir_recursive_absolute(folder)
	var file := "foto_%d.jpg" % Time.get_ticks_usec()
	while photos.any(func(q): return q.file == file): file = "foto_%d.jpg" % (Time.get_ticks_usec() + randi() % 9999)
	if img.save_jpg(folder + "/" + file, 0.86) != OK: return
	photos.push_front({"file": file, "say": say, "day": today() + ", " + Map.PLACES[Map.place].name})
	while photos.size() > MANY: _burn(photos.pop_back())
	_save()


func _burn(q: Dictionary) -> void:
	_small.erase(q.file)
	DirAccess.remove_absolute(folder + "/" + q.file)


func remove(i: int) -> void:
	_burn(photos[i])
	photos.remove_at(i)
	_save()


func image(i: int) -> Image:
	return Image.load_from_file(folder + "/" + str(photos[i].file))


## What a friend gets to see when you share one: the print, the name of the game, and where to find it.
const CARD := Vector2i(1080, 1350)

func card(i: int) -> Image:
	if DisplayServer.get_name() == "headless": return image(i)
	var t := texture(i, true)
	var q: Dictionary = photos[i]
	var room := SubViewport.new()
	room.size = CARD
	room.disable_3d = true
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c := Control.new()
	c.size = CARD
	room.add_child(c)
	c.draw.connect(_card.bind(c, t, str(q.say), str(q.get("day", ""))))
	add_child(room)
	for k in 2: await RenderingServer.frame_post_draw
	var img := room.get_texture().get_image()
	room.queue_free()
	if img: img.convert(Image.FORMAT_RGB8)
	return img


func _card(c: Control, t: Texture2D, say: String, day: String) -> void:
	# Evening over the water, in bands like on a poster.
	var sky := [Color(1.0, 0.80, 0.47), Color(1.0, 0.68, 0.34), Color(0.97, 0.53, 0.27)]
	c.draw_rect(Rect2(Vector2.ZERO, CARD), sky[2])
	for k in 2: c.draw_circle(Vector2(540, 800), 760.0 - 250.0 * k, sky[1 - k])
	for k in 3:
		var line := PackedVector2Array()
		for x in 28: line.append(Vector2(x * 41.0 - 10.0, 905.0 + 118.0 * k + 13.0 * sin(x * 0.85 + k * 2.1)))
		line.append_array([Vector2(1100, 1360), Vector2(-20, 1360)])
		c.draw_colored_polygon(line, Look.TEAL.lightened(0.16 - 0.08 * k))
	Look.logo(c, Vector2(236, 44), 1.28)
	print_on(c, t, Vector2(540, 725), 900.0, -0.028, say, day)
	var where := address()
	c.draw_string(Look.big(), Vector2(40, 1262), TranslationServer.translate("Vaar mee, gratis in je browser"), HORIZONTAL_ALIGNMENT_CENTER, 1000, 42, Look.CREAM)
	if where != "": c.draw_string(Look.body(), Vector2(40, 1310), where, HORIZONTAL_ALIGNMENT_CENTER, 1000, 32, Look.GOLD)


## Where the game is being played from right now: so it stays right when it moves to a place of its own.
static func address() -> String:
	if not OS.has_feature("web"): return ""
	var at = JavaScriptBridge.eval("location.host+location.pathname.replace(/index\\.html$/,'').replace(/\\/$/,'')", true)
	return at if at is String and not at.begins_with("localhost") else ""


## For on the page: small ones for the wall, the real one when you hold it in your hand.
func texture(i: int, big := false) -> Texture2D:
	var f: String = photos[i].file
	if not big and _small.has(f): return _small[f]
	var img := image(i)
	if not img: return null
	if not big: img.resize(400, 300, Image.INTERPOLATE_BILINEAR)
	var t := ImageTexture.create_from_image(img)
	if not big: _small[f] = t
	return t


func hide_now() -> void:
	_t = 99.0
	visible = false


func _process(dt: float) -> void:
	_age += 1
	if not visible: return
	_t += dt
	if _t > SHOW:
		visible = false
		_print = null
		return
	queue_redraw()


## A print with a white border. at: the middle. wide: of the photo itself.
static func print_on(on: Control, t: Texture2D, at: Vector2, wide: float, turn: float, say: String, day := "") -> void:
	var s := Vector2(wide, wide * 0.75)
	var b := wide * 0.045
	var low := wide * (0.17 if day == "" else 0.20)
	var r := Rect2(-s * 0.5 - Vector2(b, b), s + Vector2(2 * b, b + low))
	on.draw_set_transform(at - Vector2(0, (low - b) * 0.5), turn)
	on.draw_rect(Rect2(r.position + Vector2(5, 7), r.size), Color(0, 0, 0, 0.28))
	on.draw_rect(r, Color(0.98, 0.97, 0.93))
	if t: on.draw_texture_rect(t, Rect2(-s * 0.5, s), false)
	var size := int(wide * 0.066)
	on.draw_string(Look.big(), Vector2(-s.x * 0.5, s.y * 0.5 + low * (0.62 if day == "" else 0.46)), TranslationServer.translate(say), HORIZONTAL_ALIGNMENT_CENTER, s.x, size, Look.INK)
	if day != "": on.draw_string(Look.body(), Vector2(-s.x * 0.5, s.y * 0.5 + low * 0.84), TranslationServer.translate(day), HORIZONTAL_ALIGNMENT_CENTER, s.x, int(size * 0.72), Color(Look.INK, 0.7))
	on.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if not _print: return
	var into := 1.0 - pow(1.0 - clampf(_t / 0.35, 0.0, 1.0), 3.0)
	var out := smoothstep(SHOW - 0.35, SHOW, _t)
	var wide := size.x - 20.0
	var at := Vector2(lerpf(-wide, size.x * 0.5, into) - out * wide * 2.0, size.y * 0.5)
	print_on(self, _print, at, wide, -0.05 - 0.25 * (1.0 - into), _say)
