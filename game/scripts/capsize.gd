extends Node3D
## A canoe that goes over in your wave, or somebody who falls off a board: into the water, a word or two, and back again.

const Map = preload("res://scripts/map.gd")
const Doll = preload("res://scripts/doll.gd")
const OVER := {"kano": 0.42, "sup": 0.34}      # how high a wave has to be
const LASTS := 6.0
const WORDS := ["Hé! Mijn broodtrommel!", "Ik had net droge sokken aan!", "Dit is stiltegebied!", "Mijn telefoon!", "Dat stond niet in de folder!", "Koud! Koud! Koud!"]

signal splash(at: Vector3, hard: float)
var out: Array = []


## from: where the wave came from.
func tip(b: Dictionary, from: Vector2) -> bool:
	if b.has("over") or not b.node or out.size() > 1: return false
	var way: Vector2 = (b.pos - from).normalized()
	b.over = 0.0
	b.hold = b.pos
	b.side = -1.0 if way.dot(Vector2(cos(b.yaw), -sin(b.yaw))) > 0.0 else 1.0
	var dolls := []
	for c in b.crew:
		var d := Doll.new()
		add_child(d)
		d.wet.connect(func(at, hard): splash.emit(at, hard))
		d.throw(c.who, Vector3(way.x * 3.2, 4.4, way.y * 3.2), Vector3(randf_range(-3, 3), randf_range(-3, 3), b.side * 6.0), LASTS - Doll.BACK - randf_range(0.0, 0.7))
		c.who.visible = false
		dolls.append(d)
	out.append({"b": b, "dolls": dolls})
	return true


func update(dt: float, clock: float) -> void:
	for o in out.duplicate():
		var b: Dictionary = o.b
		b.over += dt
		var gone: bool = b.over > LASTS + 0.4 or not b.node
		for i in o.dolls.size():
			var d: Doll = o.dolls[i]
			if not d.on: continue
			var who = b.crew[i].who if b.node else null
			if not who or not d.update(dt, clock, who.global_transform * (who.now.hip as Vector3)):
				d.stop()
				if who: who.visible = true
		if gone:
			for d in o.dolls: d.queue_free()
			if b.node:
				for c in b.crew: c.who.visible = true
			for k in ["over", "hold", "side"]: b.erase(k)
			out.erase(o)


## How far the boat has rolled: over quickly, back slowly when they climb in again.
static func roll(b: Dictionary) -> float:
	if not b.has("over"): return 0.0
	return PI * b.side * smoothstep(0.0, 0.7, b.over) * (1.0 - smoothstep(LASTS - 1.6, LASTS - 0.6, b.over))
