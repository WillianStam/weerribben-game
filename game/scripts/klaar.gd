extends RefCounted
## Whatever would have to be made in the middle of sailing is made beforehand: police boats, the boards of your friends and
## their clothes. One small thing at a time, and only while nobody notices: in the menu, or lying still.
## Every new boat is also drawn once, as a speck, so that the phone has its paint ready before the chase begins.

const Person = preload("res://scripts/person.gd")
const Mate = preload("res://scripts/mate.gd")
const Guests = preload("res://scripts/guests.gd")
const BOARDS := ["kneeboard", "plank", "band", "wakeboard", "deur", "surf"]
const Shout = preload("res://scripts/shout.gd")
const PAUSE := 0.12

var main: Node
## Held on to, or they are read again every time.
var kept := {}
var _jobs: Array[Callable] = []
var _rest := 1.5
var _speck: Node3D
var _seen := 0
## The kinds of paint that have been on the screen, those that still have to, and the specks that are there now.
var _dry := {}
var _wet: Array = []
## What is hidden for now: one by one in the menu, as long as the phone makes light work of it.
var _later: Array = []
var _sip := 0.0
var _dots: Array[Node] = []
var _dots_for := 0
var _at := []


func setup(new_main: Node) -> void:
	main = new_main
	for b in BOARDS: _jobs.append(func(): kept[b] = load("res://models/%s.glb" % b))
	for f in Mate.FRIENDS: _jobs.append(func(): Person._dress("", f.parts))
	for n in Mate.FRIENDS.size(): _jobs.append(func(): Person._dress("", Person.WHO.get(Mate.FRIENDS[n].name.to_lower(), [Mate.shirt(n)])[0]))
	for l in Guests.LOOKS: _jobs.append(func(): Person._dress("", l))
	for k in 5: _jobs.append(func(): _police(k))
	_jobs.append(_others)
	# Two voices at a time; everything that anybody can shout at you.
	var words := []
	for who in Shout.TEXT: words.append_array(Shout.TEXT[who])
	for i in range(0, words.size(), 2): _jobs.append(func(): for w in words.slice(i, i + 2): main.sound.learn(w))


## The boats that sail about here. A model nobody holds on to is read again for every boat that comes into sight.
func _others() -> void:
	var names := []
	for b in main.life.traffic.boats:
		if not b.kind in names: names.append(b.kind)
	if not main.life.regatta.boats.is_empty(): names.append("zeilboot")
	for r in main.life.surfers.riders:
		for n in ["wakeboard", "vlieger_" + r.colour] if r.kind == "vlieger" else ["surf_" + r.colour]:
			if not n in names: names.append(n)
	for n in names: _jobs.push_front(func(): kept[n] = load("res://models/%s.glb" % n))
	for o in ["man", "woman", "tourist"]: _jobs.push_front(func(): Person._dress(o, []))


func left() -> int: return _jobs.size()


## The boats of this place at once, behind the loading page: the first ones sail by as soon as you leave.
func boats() -> void:
	var was := _jobs.size()
	_jobs.erase(_others)
	if _jobs.size() == was: return
	_others()
	for i in _jobs.size() - was + 1: _jobs.pop_front().call()


## Every kind of paint is mixed by the phone the first time it is needed: a hitch, each time something new comes into
## sight. So look for one thing of every kind, to be drawn beforehand as a speck. What you are about to see goes first.
func look() -> void:
	if DisplayServer.get_name() == "headless": return
	if _dry.is_empty():
		_wet = main.hud.spare()
		# The nets are only knotted when you come near.
		var net := MeshInstance3D.new()
		net.material_override = main.world._shader(main.life.NET)
		_wet.append(net)
	# Boats and boards that have been read but are not in the water yet.
	for name_ in kept:
		if _dry.has(name_) or not kept[name_] is PackedScene: continue
		_dry[name_] = true
		var model: Node = kept[name_].instantiate()
		for n in model.find_children("*", "MeshInstance3D", true, false):
			for s in n.mesh.get_surface_count():
				var key := [_kind(n.get_active_material(s)), false]
				if _dry.has(key): continue
				_dry[key] = true
				var one := MeshInstance3D.new()
				one.mesh = n.mesh
				_wet.append(one)
				break
		model.free()
	if main.world.now in ["avond", "herfst"]: main.sky._hatch()
	if main.world.now in ["dag", "avond", "lente", "herfst"] and not main.sky._basket: main.sky._blow_up()
	for n in main.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null
		if n is MeshInstance3D or n is CPUParticles3D: mesh = n.mesh
		elif n is MultiMeshInstance3D and n.multimesh: mesh = n.multimesh.mesh
		# The wake has no shape yet while you lie still, but its paint is there already.
		var many := mesh.get_surface_count() if mesh else 0
		var fresh := false
		for s in maxi(many, 1 if n.material_override else 0):
			var m: Material = n.material_override
			if not m and n is MeshInstance3D: m = n.get_active_material(s)
			if not m: m = mesh.surface_get_material(s)
			for paint in [m, n.material_overlay]:
				if not paint: continue
				var key := [_kind(paint), not n is MeshInstance3D]
				if _dry.has(key): continue
				_dry[key] = true
				fresh = true
		if fresh: (_wet if n.is_visible_in_tree() or n.get_parent() in [main, main.world] or n is CPUParticles3D else _later).append(n)
	for n in main.find_children("*", "Label3D", true, false) + main.find_children("*", "Label", true, false):
		var key := _type(n)
		if _dry.has(key): continue
		_dry[key] = true
		(_wet if n.is_visible_in_tree() else _later).append(n)
	# What lies over the glass: the speed lines, the ring, the little map.
	for n in main.find_children("*", "CanvasItem", true, false):
		if not n.material is ShaderMaterial or _dry.has(n.material.shader): continue
		_dry[n.material.shader] = true
		(_wet if n.is_visible_in_tree() else _later).append(n)


const LETTERS := "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,!?:;'-+/%()éëïóèü×"
## Letters are drawn once for every size: a hitch at the first shout with a new letter in it.
static func _type(l: Node) -> Array:
	if l is Label3D: return ["3d", l.font, l.font_size, l.outline_size]
	if l.label_settings: return ["2d", l.label_settings.font, l.label_settings.font_size, l.label_settings.outline_size]
	return ["2d", l.get_theme_font("font"), l.get_theme_font_size("font_size"), l.get_theme_constant("outline_size")]


## The same again on the glass, just outside of it.
func _flat(n: CanvasItem) -> Node:
	var d: Control
	if n is Label:
		d = Label.new()
		d.label_settings = n.label_settings
		d.text = LETTERS
		d.add_theme_font_override("font", n.get_theme_font("font"))
		d.add_theme_font_size_override("font_size", n.get_theme_font_size("font_size"))
		d.add_theme_constant_override("outline_size", n.get_theme_constant("outline_size"))
		d.position = Vector2(0, -4000)
	else:
		d = ColorRect.new()
		d.material = n.material
		d.size = Vector2.ONE
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.hud.add_child(d)
	return d


static func _kind(m: Material) -> Variant:
	if m is ShaderMaterial: return m.shader
	if m is BaseMaterial3D:
		return [m.transparency, m.shading_mode, m.cull_mode, m.blend_mode, m.depth_draw_mode, m.no_depth_test, m.billboard_mode, m.billboard_keep_scale,
			m.vertex_color_use_as_albedo, m.vertex_color_is_srgb, m.emission_enabled, m.normal_enabled, m.rim_enabled, m.clearcoat_enabled, m.albedo_texture != null,
			m.texture_filter, m.texture_repeat, m.uv1_triplanar, m.diffuse_mode, m.specular_mode, m.distance_fade_mode, m.proximity_fade_enabled]
	return m


func wet() -> int: return _wet.size()


func _drop() -> void:
	for n in _wet: if is_instance_valid(n) and not n.is_inside_tree(): n.queue_free()
	_wet.clear()


## There is time now: what is still hidden may be mixed as well.
func all() -> void:
	_wet.append_array(_later)
	_later.clear()


## Draws so many of them, this picture and the next.
func paint(many: int) -> void:
	if _dots:
		_dots_for += 1
		if _dots_for < 2: return
		for d in _dots: d.queue_free()
		_dots.clear()
	_dots_for = 0
	while many > 0 and not _wet.is_empty():
		many -= 1
		var n = _wet.pop_front()
		if not is_instance_valid(n): continue
		if n is CanvasItem:
			_dots.append(_flat(n))
			if not n.is_inside_tree(): n.queue_free()
			continue
		var d: GeometryInstance3D
		if n is MultiMeshInstance3D or n is CPUParticles3D:
			# One of them is enough, and there may be none at all just now.
			var from = n.multimesh if n is MultiMeshInstance3D else null
			d = MultiMeshInstance3D.new()
			d.multimesh = MultiMesh.new()
			d.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			d.multimesh.use_colors = from.use_colors if from else true
			d.multimesh.use_custom_data = from.use_custom_data if from else true
			d.multimesh.mesh = from.mesh if from else n.mesh
			d.multimesh.instance_count = 1
			d.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
		elif n is Label3D:
			d = Label3D.new()
			for k in ["font", "font_size", "outline_size", "billboard", "shaded", "no_depth_test", "double_sided", "alpha_cut", "texture_filter"]: d.set(k, n.get(k))
			d.text = LETTERS
		else:
			d = MeshInstance3D.new()
			d.mesh = n.mesh if n.mesh and n.mesh.get_surface_count() else QuadMesh.new()
			for s in n.get_surface_override_material_count(): d.set_surface_override_material(s, n.get_surface_override_material(s))
		d.material_override = n.material_override
		d.material_overlay = n.material_overlay
		d.cast_shadow = n.cast_shadow
		d.layers = n.layers
		if not n.is_inside_tree(): n.queue_free()
		main.add_child(d)
		# So small that nobody sees it, and in the middle of the picture, or it would not be drawn at all.
		d.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
		d.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 1e-5), main.cam.global_position - main.cam.global_basis.z * 6.0)
		_dots.append(d)


## Every picture.
func work(dt: float) -> void:
	# Another light or another game brings other things along, and those are looked up the moment you press start.
	var now := [main.world.now, main.started, main.game, main.mode]
	if now != _at:
		_at = now
		if main.started: look()
	if _dots:
		if _sip < 0.0 and dt > 0.15:
			_later.clear()
			if main.started: _drop()
		paint(0)
	elif main.started and not _wet.is_empty():
		# On the way one at a time with a breath in between, and not at all where a single one can be felt.
		if _sip > 0.25:
			paint(1)
			_sip = -1.0
		else: _sip = maxf(_sip, 0.0) + dt
	elif not _wet.is_empty(): paint(1)
	elif not main.started and not _later.is_empty():
		if _sip > 0.3:
			_wet.append(_later.pop_front())
			paint(1)
			_sip = -1.0
		else: _sip = maxf(_sip, 0.0) + dt
	if _speck:
		_seen += 1
		if _seen < 3: return
		_speck.visible = false
		_speck.transform = Transform3D()
		_speck = null
	if _jobs.is_empty() or main.pursuit.on: return
	if _busy() or main.started and main.boat.speed > 2.5: return
	_rest -= dt
	if _rest > 0.0: return
	_rest = PAUSE
	_jobs.pop_front().call()


## Out of the boat, in the air or swinging: the boat lies still, but the picture moves and every hitch shows.
func _busy() -> bool:
	for g in [main.mand, main.bom, main.keil, main.slinger, main.fierljep, main.helling, main.bak, main.koor, main.steek, main.vlot, main.scene, main.again]:
		if g.on: return true
	return false


## Two of the five on a water scooter, as in the chase itself.
func _police(k: int) -> void:
	var u: Node3D = main.pursuit.spare(k % 2 == 1)
	if not u: return
	_speck = u
	_seen = 0
	u.visible = true
	u.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.004), main.cam.global_position - main.cam.global_basis.z * 12.0)
