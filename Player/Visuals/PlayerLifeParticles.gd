extends Node2D
class_name PlayerLifeParticles

var progress: float = 0.0:
	set(value):
		progress = value
		queue_redraw()
var gathering: bool = false
var tint: Color = Color.WHITE


func _ready() -> void:
	top_level = true
	z_index = 20


func begin(origin: Vector2, color: Color, respawning: bool) -> void:
	global_position = origin
	tint = color
	gathering = respawning
	progress = 0.0
	visible = true


func _draw() -> void:
	if not visible:
		return
	var travel := 1.0 - progress if gathering else progress
	var radius := 24.0 * sin(travel * PI * 0.5)
	var size := lerpf(2.5, 0.0, pow(travel, 3.0))
	for i in range(8):
		var direction := Vector2.from_angle(TAU * float(i) / 8.0)
		var center := direction * radius
		var color := Color.WHITE if progress < 0.15 else tint
		color.a = 1.0 if gathering else 1.0 - pow(progress, 4.0)
		draw_circle(center, maxf(size, 0.3), color, true, -1, false)
