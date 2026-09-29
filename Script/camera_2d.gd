extends Camera2D

@export var target: NodePath

func _physics_process(_delta: float) -> void:
	var t := get_node(target) as Node2D
	global_position = t.global_position.round()
