extends "res://tests/dag.gd"
## A day that ends the next morning: the tent, the fire, the night, and home through the mist. "los": hits badly, and it comes down.

func _init() -> void:
	sort = "tent"
	slow = "los" in OS.get_cmdline_user_args()
	super()
