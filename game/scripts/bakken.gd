extends Node3D
## The barbecue at the fire. Sausages, burgers and corn on half an oil drum: tap when the bottom is done and it turns over,
## tap again and it flies to whoever is hungry. Fat catches fire, and a duck would like some too. Tapping is all there is:
## everything that needs you, you tap.

const Look = preload("res://scripts/look.gd")
const Book = preload("res://scripts/boek.gd")
const Map = preload("res://scripts/map.gd")
const Vuur = preload("res://scripts/vuur.gd")

## seconds a side takes, how high it lies, what it is called
const FOOD := {"worst": [5.2, 0.034, "worst"], "burger": [6.4, 0.022, "burger"], "mais": [4.5, 0.040, "maïskolf"]}
const RAW := {"worst": Color(0.86, 0.40, 0.36), "burger": Color(0.78, 0.24, 0.20), "mais": Color(0.98, 0.88, 0.42)}
const DONE := {"worst": Color(0.60, 0.25, 0.08), "burger": Color(0.36, 0.17, 0.08), "mais": Color(0.90, 0.56, 0.10)}
const MANY := 18
const GRID := 0.815
## How far a side is: from here it lets go, from here it is right, until here, and here it is coal.
const LOOSE := 0.45
const RIGHT := 0.80
const DARK := 1.25
const COAL := 1.75
const STARS := [0.50, 0.72, 0.88]
const SAYS := [["We bellen De Natte Hap wel.", "De eend wilde het ook niet.", "Als je er genoeg mosterd op doet, proef je de mosterd."],
	["De ene kant was heel lekker.", "Ik had honger. Dat helpt."],
	["Mag ik er nog een? Voor mijn broer. Die is er niet.", "Zeg maar niks tegen de slager."],
	["Jij doet dit volgende week weer. Dat is besloten.", "Heerlijk. Maar vertel Berta niet wat we aten."]]

var main: Node
var on := false
## "bak" or "klaar"
var state := ""
var t := 0.0
var stars := 0
var served := 0
var lost := 0
var perfect := 0
var good := 0.0
## What lies there: {kind, slot, node, mat, done: [a, b], down, turn (0 to 1, 1 lies still), fly}
var food: Array = []
## Slot -> seconds that it burns.
var flames := {}
var duck_slot := -1
var came := 0
var _next := 0.0
var _flare := 0.0
var _duck_t := 0.0
var _ducks := 0
var _after: Callable
var _say := ["", 0.0, Look.CREAM, Vector2.ZERO]
var _meshes := {}
var _shader: Shader
var _fire_mats: Array = []
var _fire_nodes: Array = []
var _coal: StandardMaterial3D
var _tongs: MeshInstance3D
var _tong_to := Vector3.ZERO
var _tong_t := 9.0
var _duck: Node3D
var _glow: OmniLight3D
var _cheer := [9.0, 9.0, 9.0, 9.0, 9.0]
var _box: Control
var _tap: Control
var _end: Control
var _verdict := ""
var _new := false
var _spot := Vector3.ZERO
var _calm := 0.0

const CODE := "
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 raw : source_color; uniform vec3 brown : source_color; uniform vec2 done;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float up = smoothstep(-0.012, 0.012, at.y);
	float d = mix(done.x, done.y, up);
	float lines = smoothstep(0.35, 0.75, sin(at.x * 134.0)) * smoothstep(0.35, 0.95, d) * smoothstep(0.004, 0.016, abs(at.y));
	vec3 c = mix(raw, brown, smoothstep(0.10, 0.95, d));
	c = mix(c, vec3(0.022, 0.017, 0.014), smoothstep(1.15, 1.75, d));
	ALBEDO = mix(c, vec3(0.07, 0.03, 0.015), lines * 0.72);
	ROUGHNESS = mix(0.42, 0.95, smoothstep(1.2, 1.7, d));
	SPECULAR = 0.55;
}
"


func setup(new_main: Node) -> void:
	main = new_main
	visible = false
	_box = Control.new()
	_box.visible = false
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.hud.add_child(_box)
	_tap = Control.new()
	_tap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tap.mouse_filter = Control.MOUSE_FILTER_STOP
	_tap.gui_input.connect(_touch)
	_tap.draw.connect(_paint)
	_box.add_child(_tap)
	_end = Control.new()
	_end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_end)


static func record() -> int: return int(Book.open().get_value("race", "bak", 0))


static func place(slot: int) -> Vector3: return Vector3(-0.48 + 0.32 * (slot % 4), GRID, -0.155 if slot < 4 else 0.155)


## The fire burns already. after: when you have had enough of it.
func begin(after: Callable) -> void:
	leave()
	_after = after
	on = true
	visible = true
	main.fire.stays = true
	main.fire.band = self
	main.hud.menus.close()
	var f = main.fire
	var p: Vector2 = f.at + f.out * 2.3
	_spot = Vector3(p.x, maxf(Map.ground(p), 0.1), p.y)
	position = _spot
	rotation.y = atan2(f.out.x, f.out.y)
	_build()
	_box.visible = true
	_again()


func _build() -> void:
	if _meshes.is_empty():
		var whole: Node = load("res://models/rooster.glb").instantiate()
		for m in whole.find_children("*", "MeshInstance3D", true, false): _meshes[str(m.name)] = m.mesh
		whole.free()
		_shader = Shader.new()
		_shader.code = CODE
	for n in ["romp", "tafel"]:
		var m := MeshInstance3D.new()
		m.mesh = _meshes[n]
		add_child(m)
	_tongs = MeshInstance3D.new()
	_tongs.mesh = _meshes.tang
	add_child(_tongs)
	# Glowing through the grid.
	var bed := QuadMesh.new()
	bed.size = Vector2(1.30, 0.50)
	_coal = StandardMaterial3D.new()
	_coal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_coal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_coal.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_coal.albedo_texture = _embers()
	var m := MeshInstance3D.new()
	m.mesh = bed
	m.material_override = _coal
	m.position.y = 0.665
	m.rotation.x = -PI * 0.5
	add_child(m)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.62, 0.32)
	_glow.omni_range = 2.6
	_glow.position = Vector3(0.1, 1.55, 0.45)
	add_child(_glow)
	_fire_mats.clear()
	_fire_nodes.clear()
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)
	for k in 8:
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new() if k == 0 else _fire_mats[0].shader
		if k == 0: mat.shader.code = Vuur.FLAME
		_fire_mats.append(mat)
		var q := MeshInstance3D.new()
		q.mesh = quad
		q.material_override = mat
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = place(k) + Vector3(0, -0.06, 0.02)
		q.scale = Vector3(0.24, 0.42, 1)
		q.visible = false
		add_child(q)
		_fire_nodes.append(q)
	# One of the drakes that lie around everywhere.
	_duck = Node3D.new()
	add_child(_duck)
	var drake := MeshInstance3D.new()
	drake.mesh = main.life.birds._multi.drake.mesh
	var plume := StandardMaterial3D.new()
	plume.vertex_color_use_as_albedo = true
	plume.vertex_color_is_srgb = true
	drake.material_override = plume
	drake.scale = Vector3.ONE * 0.66
	_duck.add_child(drake)
	_duck.visible = false


## A handful of orange spots, soft at the edges.
static func _embers() -> ImageTexture:
	var img := Image.create(96, 40, false, Image.FORMAT_RGB8)
	var n := FastNoiseLite.new()
	n.seed = 5
	n.frequency = 0.11
	for y in 40:
		for x in 96:
			var e := minf(1.0, minf(minf(x, 95 - x) / 12.0, minf(y, 39 - y) / 9.0))
			var h := clampf(n.get_noise_2d(x, y) * 1.6 + 0.55, 0.0, 1.0) * e
			img.set_pixel(x, y, Color(h, h * h * 0.42, h * h * h * 0.10))
	return ImageTexture.create_from_image(img)


func _again() -> void:
	for q in food: q.node.queue_free()
	food.clear()
	flames.clear()
	for n in _fire_nodes: n.visible = false
	state = "bak"
	t = 0.0
	stars = 0
	served = 0
	lost = 0
	perfect = 0
	good = 0.0
	came = 0
	_next = 0.6
	_flare = 17.0
	duck_slot = -1
	_duck.visible = false
	_ducks = 0
	_calm = 0.0
	_say = ["", 0.0, Look.CREAM, Vector2.ZERO]
	for c in _end.get_children(): c.queue_free()
	var away := Look.button("Stoppen", Color(Look.INK, 0.8), 20, done)
	away.size = Vector2(130, 56)
	away.position = main.hud.menus.edge + Vector2(14, 14)
	_end.add_child(away)


func _free() -> Array:
	return range(8).filter(func(s): return duck_slot != s and not food.any(func(q): return q.slot == s and q.fly < 0.0))


func _lay() -> void:
	var room := _free()
	if room.is_empty(): return
	var kind: String = "worst" if came < 3 else ["burger", "worst", "mais", "worst", "burger", "mais"][came % 6]
	# The middle first: the thumbs reach that easily, and it is where you look.
	room.sort_custom(func(a, b): return absf(place(a).x) < absf(place(b).x))
	var slot: int = room[0] if came < 4 else room.pick_random()
	var node := MeshInstance3D.new()
	node.mesh = _meshes[kind]
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("raw", RAW[kind])
	mat.set_shader_parameter("brown", DONE[kind])
	node.material_override = mat
	node.position = place(slot) + Vector3(0, FOOD[kind][1], 0)
	add_child(node)
	food.append({"kind": kind, "slot": slot, "node": node, "mat": mat, "done": [0.0, 0.0], "down": 0, "turn": 1.0, "fly": -1.0, "to": Vector3.ZERO, "who": 0, "crook": randf_range(-0.12, 0.12), "born": t})
	came += 1
	_grab(slot)
	main.sound.one("sis", randf_range(1.3, 1.6), 0.22)


func _grab(slot: int) -> void:
	_tong_to = place(slot) + Vector3(0, 0.05, 0.03)
	_tong_t = 0.0


func _call(text: String, paint: Color, slot := -1) -> void:
	_say = [text, 1.1, paint, _on_screen(place(slot)) if slot >= 0 else Vector2.ZERO]


func _on_screen(p: Vector3) -> Vector2: return main.cam.unproject_position(global_transform * p) * _tap.size / Vector2(_tap.get_viewport_rect().size)


## What that side is worth.
static func worth(d: float) -> float: return 1.0 if d >= RIGHT and d <= DARK else 0.5 if d > 0.6 and d < 1.5 else 0.15


## A finger on this slot. The duck first, then the fire, then the food.
func press(slot: int) -> void:
	if state != "bak": return
	if duck_slot == slot:
		_shoo()
		return
	if flames.has(slot):
		flames.erase(slot)
		_fire_nodes[slot].visible = false
		main.sound.one("sis", 0.9, 0.8)
		_call("Pssst!", Color(0.70, 0.90, 1.0), slot)
		return
	for q in food:
		if q.slot != slot or q.fly >= 0.0 or q.turn < 1.0: continue
		var d: float = q.done[q.down]
		if d < LOOSE:
			q.turn = 0.999      # it wobbles, and stays
			_call("Nog even", Look.CREAM, slot)
			main.sound.one("click", 0.8, 0.3)
			return
		_grab(slot)
		var w := worth(d)
		_call("Goudbruin!" if w == 1.0 else "Bleek" if d < RIGHT else "Donker", Color(0.98, 0.80, 0.30) if w == 1.0 else Look.CREAM if d < RIGHT else Color(1.0, 0.62, 0.45), slot)
		main.sound.one("point" if w == 1.0 else "plop", 1.1 if q.down == 0 else 1.4, 0.5)
		if q.down == 0:
			q.down = 1
			q.turn = 0.0
			main.sound.one("sis", 1.2, 0.4)
		else: _serve(q)
		return


func _serve(q: Dictionary) -> void:
	var w: float = (worth(q.done[0]) + worth(q.done[1])) * 0.5
	good += w
	served += 1
	if w == 1.0: perfect += 1
	q.fly = 0.0
	q.from = q.node.position
	q.good = w
	var many: int = main.fire._folk.size()
	q.who = (served - 1) % maxi(many, 1)
	if many > 0: q.to = global_transform.affine_inverse() * (main.fire._folk[q.who].global_position + Vector3(0, 0.95, 0))
	main.sound.one("whoosh", 1.5, 0.35)


func _shoo() -> void:
	duck_slot = -1
	_duck_t = 0.0
	main.sound.one("quack", 1.1, 0.9)
	_call("Ksst!", Look.CREAM)


## It is gone, one way or another.
func _lose(q: Dictionary) -> void:
	lost += 1
	q.node.queue_free()
	food.erase(q)


func step(dt: float) -> void:
	if not on or main.away: return
	dt = minf(dt, 0.1)
	t += dt
	_tong_t += dt
	_say[1] = maxf(0.0, _say[1] - dt)
	for k in _cheer.size(): _cheer[k] += dt
	for q in food.duplicate():
		if q.fly >= 0.0:
			q.fly += dt / 0.75
			if q.fly >= 1.0:
				_cheer[q.who] = 0.0 if q.good >= 0.5 else 9.0
				main.sound.one("plop", 1.3, 0.4)
				q.node.queue_free()
				food.erase(q)
			continue
		if q.turn < 1.0:
			q.turn = minf(1.0, q.turn + dt / 0.42)
			continue
		if state != "bak": continue
		q.done[q.down] += dt / FOOD[q.kind][0] * (2.4 if flames.has(q.slot) else 1.0)
		if q.done[q.down] >= COAL:
			_call("Houtskool", Color(1.0, 0.62, 0.45), q.slot)
			main.sound.one("krak", 0.8, 0.5)
			flames.erase(q.slot)
			_fire_nodes[q.slot].visible = false
			_lose(q)
	if state != "bak": return
	_next -= dt
	if came < MANY and _next <= 0.0:
		_lay()
		_next = lerpf(3.4, 1.9, clampf(came / 12.0, 0.0, 1.0))
	# Fat in the fire, never two at a time in the beginning.
	_flare -= dt
	if _flare <= 0.0:
		_flare = randf_range(5.0, 8.0)
		var may: Array = food.filter(func(q): return q.fly < 0.0 and q.kind != "mais" and not flames.has(q.slot) and q.slot != duck_slot)
		if not may.is_empty() and flames.size() < 2:
			var s: int = may.pick_random().slot
			flames[s] = 0.0
			_fire_nodes[s].visible = true
			main.sound.one("whoosh", 0.7, 0.6)
	for s in flames: flames[s] += dt
	# Whoever lies there while the duck is hungry.
	if duck_slot >= 0:
		_duck_t += dt
		if _duck_t > 3.4:
			for q in food.duplicate():
				if q.slot == duck_slot and q.fly < 0.0:
					_lose(q)
					main.sound.one("quack", 0.8, 1.0)
					_call("De eend heeft gegeten", Color(1.0, 0.62, 0.45))
			duck_slot = -1
			_duck_t = 0.0
	elif _ducks < 2 and came >= [6, 13][_ducks]:
		var may: Array = food.filter(func(q): return q.fly < 0.0 and q.slot % 4 in [0, 3] and not flames.has(q.slot))
		if not may.is_empty():
			_ducks += 1
			duck_slot = may.pick_random().slot
			_duck_t = 0.0
			main.sound.one("quack", 1.0, 0.8)
	if came >= MANY and food.is_empty():
		_calm += dt
		if _calm > 0.6: finish()


func score() -> float: return clampf(good / MANY, 0.0, 1.0)


func finish() -> void:
	state = "klaar"
	flames.clear()
	for n in _fire_nodes: n.visible = false
	var got := score()
	stars = STARS.filter(func(q): return got >= q).size()
	var points := roundi(got * 100.0)
	if main.turns.on:
		_verdict = ""
		var many := points
		leave()
		main.fire.stop()
		main.still_over(many)
		return
	_new = points > record()
	if _new:
		Book.open().set_value("race", "bak", points)
		Book.keep()
	main.prizes.add("bak", served)
	main.prizes.most("bak_ster", points)
	main.prizes.save()
	_verdict = SAYS[stars].pick_random()
	main.sound.one("finish" if stars > 0 else "boe", 1.0, 0.7)
	for c in _end.get_children(): c.queue_free()
	var view_: Vector2 = main.hud.menus.view
	var w := minf(view_.x - 40.0, 520.0)
	var todo := [["Nog eens", Look.ORANGE, _again], ["Klaar", Look.TEAL, done]]
	for i in 2:
		var b := Look.button(todo[i][0], todo[i][1], 28, todo[i][2])
		b.size = Vector2((w - 12.0) * 0.5, 80)
		b.position = Vector2((view_.x - w) * 0.5 + i * (b.size.x + 12.0), view_.y - 110.0 - main.hud.menus.edge.y)
		_end.add_child(b)


## Enough of it.
func done() -> void:
	if not on: return
	var after := _after
	leave()
	after.call()


func leave() -> void:
	if not on: return
	on = false
	visible = false
	state = ""
	_box.visible = false
	food.clear()
	flames.clear()
	duck_slot = -1
	main.fire.stays = false
	main.fire.band = main.band
	main.sound.extra.erase("braden")
	for c in get_children(): c.queue_free()


## How they sit at the fire meanwhile: whoever gets something is glad with it.
func sits(i: int, p: Dictionary) -> Dictionary:
	if i < _cheer.size() and _cheer[i] < 1.6:
		var k := sin(_cheer[i] * 11.0)
		p.hl = Vector3(-0.30, 1.38 + 0.07 * k, -0.12)
		p.hr = Vector3(0.30, 1.38 - 0.07 * k, -0.12)
		p.look = Vector3(0.1, 0, 0)
	elif state == "klaar" and stars > 1:
		p.hl = Vector3(-0.32, 1.40 + 0.07 * sin(t * 9.0 + i), -0.12)
		p.hr = Vector3(0.32, 1.40 - 0.07 * sin(t * 9.0 + i), -0.12)
	return p


func update(_dt: float) -> void:
	if not on: return
	_tap.queue_redraw()
	main.sound.extra["braden"] = minf(0.55, 0.12 * food.size())
	var beat := 0.80 + 0.10 * sin(t * 5.0) + 0.08 * sin(t * 8.3)
	_coal.albedo_color = Color(1.5 * beat, 1.35 * beat, 1.2 * beat)
	_glow.light_energy = 0.70 + 0.10 * beat + 0.35 * flames.size()
	for m in _fire_mats: m.set_shader_parameter("t", t)
	for q in food:
		q.mat.set_shader_parameter("done", Vector2(q.done[0], q.done[1]))
		var flat: float = place(q.slot).y + FOOD[q.kind][1]
		var over: float = (q.down - 1.0 + smoothstep(0.0, 1.0, q.turn)) * PI if q.down == 1 else 0.0
		if q.fly >= 0.0:
			var k: float = q.fly
			q.node.position = q.from.lerp(q.to, k) + Vector3(0, 1.3 * k * (1.0 - k) * 2.0, 0)
			q.node.rotation = Vector3(over + k * 7.0, q.crook, 0)
			continue
		q.node.position.y = flat + (0.16 * sin(q.turn * PI) if q.down == 1 else 0.0)
		# Straight after it is laid down it drops the last bit.
		q.node.position.y += 0.20 * maxf(0.0, 1.0 - (t - q.born) * 5.0)
		q.node.rotation = Vector3(over, q.crook + 0.03 * sin(t * 26.0 + q.slot) * smoothstep(RIGHT, DARK, q.done[q.down]), 0)
	var k := clampf(_tong_t / 0.45, 0.0, 1.0)
	var away := Vector3(1.00, 0.83, 0.17)
	var there := smoothstep(0.0, 0.18, k) * (1.0 - smoothstep(0.35, 1.0, k))
	_tongs.position = away.lerp(_tong_to, there)
	_tongs.rotation.y = lerpf(1.45, 0.15, there)
	# The duck sticks its neck out from the side.
	_duck.visible = duck_slot >= 0
	if duck_slot >= 0:
		var left := duck_slot % 4 == 0
		var s := place(duck_slot)
		var up := smoothstep(0.0, 0.35, _duck_t)
		_duck.position = Vector3((-1.0 if left else 1.0) * ((0.68 if main.hud.tall else 0.80) - 0.08 * smoothstep(2.4, 3.4, _duck_t)), 0.50 + 0.31 * up + 0.02 * absf(sin(t * 9.0)), s.z)
		_duck.rotation = Vector3(0.10 * sin(t * 9.0) - 0.12, -PI * 0.5 if left else PI * 0.5, 0)


func view(cam: Camera3D, tall: bool, _dt: float) -> void:
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.fov = 71.0 if tall else 50.0
	var b := global_transform
	cam.position = b * (Vector3(0.0, 2.75, 1.65) if tall else Vector3(0.12, 2.02, 1.48))
	cam.look_at(b * (Vector3(0.0, 0.98, -0.80) if tall else Vector3(0.12, 1.00, -0.55)))


func _touch(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or not e.pressed: return
	if e is InputEventMouseButton and e.device == InputEvent.DEVICE_ID_EMULATION: return
	touch(e.position)


## The nearest one that has something for you, within a thumb.
func touch(at: Vector2) -> void:
	if state != "bak": return
	var best := -1
	var least := _size() * 0.75
	for s in 8:
		if not flames.has(s) and duck_slot != s and not food.any(func(q): return q.slot == s and q.fly < 0.0): continue
		var far := _on_screen(place(s)).distance_to(at)
		if duck_slot == s: far = minf(far, _on_screen(_duck.position + Vector3(0, 0.12, 0)).distance_to(at))
		if far < least:
			least = far
			best = s
	if best >= 0: press(best)


## From one place to the next on the screen.
func _size() -> float: return _on_screen(place(1)).distance_to(_on_screen(place(2)))


func _paint() -> void:
	if state == "": return
	var c := _tap
	var tall: bool = main.hud.tall
	var m: Vector2 = main.hud.menus.edge
	var v := c.size
	var f := Look.big()
	var small := Look.body()
	var top := m.y + (74.0 if tall else 8.0)
	var put := func(text: String, y: float, size: int, colour: Color, font: Font):
		var wide := font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if wide > v.x - 30.0: size = int(size * (v.x - 30.0) / wide)
		c.draw_string_outline(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, v.x, size, 10, Color(Look.INK, 0.85 * colour.a))
		c.draw_string(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, v.x, size, colour)
	if state == "klaar":
		put.call("Aan tafel!", top + 30, 34, Look.CREAM, f)
		for k in 3: Look.star(c, Vector2(v.x * 0.5 + (k - 1) * 76.0, top + 86), 30, k < stars)
		put.call("\"%s\"" % _verdict, top + 156, 24, Look.CREAM, small)
		put.call("%d punten, %d van de %d goudbruin%s" % [roundi(score() * 100.0), perfect, MANY, ". Je beste tot nu toe!" if _new else ""], top + 190, 21, Look.GOLD, small)
		return
	put.call("%d / %d" % [served + lost, MANY], top + 30, 32, Look.CREAM, f)
	if t < 7.0 and served == 0: put.call("Tik als het rondje goud is: eerst draait het om, dan is het klaar", top + 62, 22, Color(Look.CREAM, minf(1.0, 7.0 - t)), small)
	var r := _size() * (0.40 if not tall else 0.44)
	for q in food:
		if q.fly >= 0.0: continue
		var at := _on_screen(place(q.slot) + Vector3(0, 0.03, 0))
		var d: float = q.done[q.down]
		# Smoke, from the moment it is done.
		for k in 4:
			var u := fmod(t * 0.6 + k * 0.25 + q.slot * 0.13, 1.0)
			var a := (0.10 + 0.35 * smoothstep(DARK, COAL, d)) * smoothstep(0.5, 1.0, d) * (1.0 - u) * smoothstep(0.0, 0.2, u)
			if a > 0.01: c.draw_circle(at + Vector2(10.0 * sin(u * 5.0 + k * 2.0), -u * r * 1.9), r * (0.16 + 0.30 * u), Color(Color(0.92, 0.90, 0.86).lerp(Color(0.18, 0.17, 0.16), smoothstep(DARK, COAL, d)), a), true, -1.0, true)
		if q.turn < 1.0: continue
		# How far the bottom is: once round is done, and then it goes on in red.
		var gold := d >= RIGHT and d <= DARK
		var paint: Color = Color(0.99, 0.82, 0.25) if gold else Color(1.0, 0.34, 0.20) if d > DARK else Color(Look.CREAM, 0.85)
		var wide := (7.0 if gold else 5.0) * (1.0 if not gold else 1.0 + 0.25 * sin(t * 12.0))
		c.draw_arc(at, r, 0, TAU, 40, Color(Look.INK, 0.45), wide + 3.0, true)
		c.draw_arc(at, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(d / RIGHT if d <= DARK else (d - DARK) / (COAL - DARK), 0.02, 1.0), 40, paint, wide, true)
		# The second side gets a dot: next time it goes to the plate.
		if q.down == 1: c.draw_circle(at + Vector2(0, -r), 7.0, paint, true, -1.0, true)
	for s in flames:
		if fmod(t, 0.5) < 0.34: c.draw_arc(_on_screen(place(s) + Vector3(0, 0.03, 0)), r * 1.12, 0, TAU, 40, Color(0.60, 0.88, 1.0), 6.0, true)
	if duck_slot >= 0:
		c.draw_arc(_on_screen(_duck.position + Vector3(0, 0.12, 0)), r * 0.95, -PI * 0.5, -PI * 0.5 + TAU * clampf(1.0 - _duck_t / 3.4, 0.0, 1.0), 40, Color(1.0, 0.45, 0.25), 6.0, true)
	if _say[1] > 0.0:
		var ink := Color(_say[2], minf(1.0, _say[1] * 2.5))
		if _say[3] == Vector2.ZERO: put.call(_say[0], v.y - 60.0 - m.y, 30, ink, f)
		else:
			var size := 25
			var wide := f.get_string_size(tr(_say[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			var x := clampf(_say[3].x - wide * 0.5, 14.0, v.x - wide - 14.0)
			var y: float = _say[3].y - r - 10.0 - 34.0 * (1.1 - _say[1])
			c.draw_string_outline(f, Vector2(x, y), tr(_say[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, size, 9, Color(Look.INK, 0.85 * ink.a))
			c.draw_string(f, Vector2(x, y), tr(_say[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
