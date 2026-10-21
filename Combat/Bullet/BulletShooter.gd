extends Node2D
class_name BulletShooter

@export_group("Bullet")

@export var bullet_scene: PackedScene

@export_enum("RED", "BLUE", "NEUTRAL") var affiliation: int = ColorState.Affiliation.NEUTRAL

@export var direction: Vector2 = Vector2.LEFT

@export var bullet_speed: float = 100.0

@export_group("Targeting")

@export var follow_player: bool = false

@export_group("Cadence")

@export_range(1, 20, 1) var shots_per_burst: int = 1

@export_range(0.0, 5.0, 0.01) var shot_interval: float = 0.1

@export_range(0.0, 10.0, 0.01) var burst_interval: float = 1.0

@export var fire_on_ready: bool = false

var time_until_next_shot: float = 0.0
var is_counting_down: bool = false

var _is_firing: bool = false
var _shots_in_burst: int = 0


func _ready() -> void:
	if fire_on_ready:
		call_deferred("start_firing")


func _process(delta: float) -> void:
	if not _is_firing:
		return
	time_until_next_shot = maxf(0.0, time_until_next_shot - delta)
	if time_until_next_shot <= 0.0:
		_fire_next_in_burst()


func start_firing() -> void:
	if _is_firing:
		return
	_is_firing = true
	_shots_in_burst = 0
	_fire_next_in_burst()


func stop_firing() -> void:
	_is_firing = false
	is_counting_down = false
	time_until_next_shot = 0.0
	_shots_in_burst = 0


func fire_once() -> void:
	_spawn_bullet()


func _fire_next_in_burst() -> void:
	_spawn_bullet()
	_shots_in_burst += 1
	if _shots_in_burst >= maxi(1, shots_per_burst):
		_shots_in_burst = 0
		time_until_next_shot = maxf(0.0, burst_interval)
	else:
		time_until_next_shot = maxf(0.0, shot_interval)
	is_counting_down = true


func _spawn_bullet() -> void:
	if bullet_scene == null:
		return

	var bullet := bullet_scene.instantiate() as Bullet

	if bullet == null:
		return

	var spawn_direction: Vector2 = direction

	if follow_player:
		var player_node := PlayerLocator.get_player()

		if player_node != null:
			spawn_direction = (player_node.global_position - global_position).normalized()

	if spawn_direction == Vector2.ZERO:
		spawn_direction = Vector2.LEFT

	bullet.setup(spawn_direction, bullet_speed, affiliation)

	var spawn_parent: Node = get_tree().current_scene

	if spawn_parent == null:
		spawn_parent = get_tree().root

	spawn_parent.add_child(bullet)

	bullet.global_position = (global_position)
