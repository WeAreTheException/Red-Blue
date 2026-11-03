@tool
extends Node2D
## Place above a route. Positions are platform centers, sizes use an 8-pixel grid.

const PLATFORM := preload("res://Environment/MovingPlatforms/FallingPlatform.tscn")
const SIZES := [Vector2(24, 24), Vector2(24, 48), Vector2(48, 24)]
@export var enabled: bool = true
## Choose independently between all three sizes on every drop.
@export var randomize_sizes: bool = true
## Sample the player's world X when spawning; keep the spawner's height.
@export var drop_above_player: bool = false
@export_range(0.1, 30.0, 0.1, "or_greater", "suffix:s") var drop_interval: float = 2.5
@export_range(0.0, 10.0, 0.1, "or_greater", "suffix:s") var initial_delay: float = 1.0
@export_range(0.0, 500.0, 1.0, "or_greater", "suffix:px/s") var fall_speed: float = 48.0
@export_enum("3 x 3 tiles", "3 x 6 tiles", "6 x 3 tiles") var size_preset: int = 0:
	set(value):
		size_preset = clampi(value, 0, 2)
		queue_redraw()
@export_range(8.0, 2000.0, 8.0, "or_greater", "suffix:px") var fall_distance: float = 440.0
var _countdown := 0.0

func _ready() -> void:
	_countdown = initial_delay
	set_physics_process(not Engine.is_editor_hint())
	queue_redraw()

func _physics_process(delta: float) -> void:
	if not enabled:
		return
	_countdown -= delta
	if _countdown <= 0.0:
		spawn_platform()
		_countdown += maxf(0.1, drop_interval)

func spawn_platform() -> void:
	var spawn_position := global_position
	if drop_above_player:
		var player := get_tree().get_first_node_in_group(&"players") as Node2D
		if player == null:
			return
		spawn_position.x = roundf(player.global_position.x)
	var platform := PLATFORM.instantiate()
	var chosen_size := randi_range(0, SIZES.size() - 1) if randomize_sizes else size_preset
	platform.platform_size = SIZES[chosen_size]
	platform.fall_speed = fall_speed
	platform.fall_distance = fall_distance
	add_child(platform)
	platform.global_position = spawn_position

func _draw() -> void:
	if Engine.is_editor_hint():
		var size: Vector2 = SIZES[size_preset]
		draw_rect(Rect2(-size * 0.5, size), Color(0.52, 0.7, 0.8, 0.3))
		draw_rect(Rect2(-size * 0.5, size), Color("c6d9dd"), false)
		draw_line(Vector2.ZERO, Vector2(0, 40), Color("c6d9dd"))
		draw_line(Vector2(-4, 34), Vector2(0, 40), Color("c6d9dd"))
		draw_line(Vector2(4, 34), Vector2(0, 40), Color("c6d9dd"))
