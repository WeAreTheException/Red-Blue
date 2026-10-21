extends Node2D


func _physics_process(delta: float) -> void:
	rotation += delta * 1.5
