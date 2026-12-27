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


## Every picture.
func work(dt: float) -> void:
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
