extends Area2D
class_name RoomExit

const ROOM_MANAGER_GROUP: StringName = &"room_manager"

enum ExitDirection { ANY, LEFT, RIGHT, UP, DOWN }

@export_group("Destination")

@export var destination_room: PackedScene

# Direct references avoid circular PackedScene dependencies for return doors.
@export var destination_room_node: Node2D

@export var destination_spawn_id: StringName = &"default"

@export_group("Entry")

@export var required_direction: ExitDirection = ExitDirection.ANY

@export var minimum_entry_speed: float = 1.0

# Side doors keep the crossing height instead of pulling the player to spawn height.
@export var preserve_crossing_height: bool = true

@export_group("Debug")

@export var print_debug: bool = true

var _triggered: bool = false


func _ready() -> void:
	process_physics_priority = 90
	body_entered.connect(_on_body_entered)

	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	var player: PlayerRoot = body as PlayerRoot

	if player == null:
		return

	if _triggered:
		return

	if not _is_correct_direction(player):
		if print_debug:
			print("ROOM EXIT -> WRONG ENTRY DIRECTION")

		return

	var room_manager: RoomManager = (
		get_tree().get_first_node_in_group(ROOM_MANAGER_GROUP) as RoomManager
	)

	# Unconnected exits are inert when running a room by itself.
	if room_manager == null or (destination_room_node == null and destination_room == null):
		return

	_triggered = true

	if print_debug:
		print(
			"ROOM EXIT -> ",
			destination_room_node.name if destination_room_node != null else str(destination_room),
			" | SPAWN: ",
			destination_spawn_id
		)

	if destination_room_node != null:
		room_manager.transition_to_room_node(
			destination_room_node,
			destination_spawn_id,
			(
				preserve_crossing_height
				and required_direction in [ExitDirection.LEFT, ExitDirection.RIGHT]
			)
		)
	else:
		room_manager.transition_to_room(
			destination_room,
			destination_spawn_id,
			(
				preserve_crossing_height
				and required_direction in [ExitDirection.LEFT, ExitDirection.RIGHT]
			)
		)


func _on_body_exited(body: Node2D) -> void:
	var player: PlayerRoot = body as PlayerRoot

	if player == null:
		return

	_triggered = false


func _is_correct_direction(player: PlayerRoot) -> bool:
	match required_direction:
		ExitDirection.LEFT:
			return player.movement.movement_state.Speed.x < -minimum_entry_speed

		ExitDirection.RIGHT:
			return player.movement.movement_state.Speed.x > minimum_entry_speed

		ExitDirection.UP:
			return player.movement.movement_state.Speed.y < -minimum_entry_speed

		ExitDirection.DOWN:
			return player.movement.movement_state.Speed.y > minimum_entry_speed

		_:
			return true


func _physics_process(_delta: float) -> void:
	# Recheck players who entered slowly and then started moving through the door.
	if _triggered:
		return
	for body in get_overlapping_bodies():
		if body is PlayerRoot:
			_on_body_entered(body)
