@tool
extends Area2D
class_name RoomExit

const ROOM_MANAGER_GROUP: StringName = &"room_manager"

enum ExitDirection { ANY, LEFT, RIGHT, UP, DOWN }

@export_group("Layout Tools")
@export_tool_button("Fit doorway to entry (8 × 48)") var fit_doorway: Callable = _fit_doorway
@export_tool_button("Snap to room edge (keep size)") var snap_doorway: Callable = _snap_to_edge

func _find_layout_nodes(node: Node, result: Array[Node]) -> void:
	result.append(node)
	for child in node.get_children(): _find_layout_nodes(child, result)

func _snap_to_edge() -> void:
	_fit_layout(false)

func _fit_doorway() -> void:
	_fit_layout(true)

func _fit_layout(resize: bool) -> void:
	if owner == null: return
	var nodes: Array[Node] = []
	_find_layout_nodes(owner, nodes)
	var bounds: CameraBounds
	var entry: RespawnMarker
	var id := &"from_left" if required_direction == ExitDirection.LEFT else &"from_right"
	for node in nodes:
		if node is CameraBounds: bounds = node
		if node is RespawnMarker and node.spawn_id == id: entry = node
	if bounds == null: return
	var rect := bounds.get_global_rect()
	var collider := get_node("CollisionShape2D") as CollisionShape2D
	if resize:
		var shape := RectangleShape2D.new()
		shape.resource_local_to_scene = true
		shape.size = Vector2(8, 48)
		collider.shape = shape
		collider.position = Vector2.ZERO
	var point := global_position
	if resize and entry != null: point.y = entry.global_position.y - 16.0
	match required_direction:
		ExitDirection.LEFT: point.x = rect.position.x + 4.0
		ExitDirection.RIGHT: point.x = rect.end.x - 4.0
		ExitDirection.UP: point.y = rect.position.y + 4.0
		ExitDirection.DOWN: point.y = rect.end.y - 4.0
	global_position = point

@export_group("Destination")

@export var complete_when_unconnected: bool = false

@export var destination_room: PackedScene

# Direct references avoid circular PackedScene dependencies for return doors.
@export var destination_room_node: Node2D

# Set in the individual level scene; resolved against Rooms at runtime.
@export var destination_room_name: StringName = &""

@export var destination_spawn_id: StringName = &"default"

# Automatic follows Rooms child order; override special exits as needed.
@export_enum("Automatic (Forward Only)", "Complete Level", "Do Not Complete")
var strawberry_completion: int = 0

@export_group("Entry")

@export var required_direction: ExitDirection = ExitDirection.ANY

@export var minimum_entry_speed: float = 1.0

# Side doors keep the crossing height instead of pulling the player to spawn height.
@export var preserve_crossing_height: bool = true

@export_group("Debug")

@export var print_debug: bool = false

var _triggered: bool = false


func _ready() -> void:
	if Engine.is_editor_hint(): return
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

	# Level-owned names keep the chapter free of editable-child overrides.
	if room_manager == null:
		return
	if room_manager._transitioning or get_tree().paused or player.get_death().is_dead:
		return
	if room_manager._current_room == null or not room_manager._current_room.is_ancestor_of(self):
		return
	var destination := destination_room_node
	if destination == null and not destination_room_name.is_empty():
		destination = (
			room_manager.get_node_or_null(NodePath(String(destination_room_name))) as Node2D
		)
	# Unconnected exits are inert when a level is run by itself.
	if destination == null and destination_room == null:
		if complete_when_unconnected and destination_room_name.is_empty():
			var finish := get_tree().get_first_node_in_group("chapter_finish")
			if finish != null:
				_triggered = true
				finish.call_deferred("finish_run")
		return

	_triggered = true

	if print_debug:
		print(
			"ROOM EXIT -> ",
			destination.name if destination != null else str(destination_room),
			" | SPAWN: ",
			destination_spawn_id
		)

	if destination != null:
		room_manager.transition_to_room_node(
			destination,
			destination_spawn_id,
			(
				preserve_crossing_height
				and required_direction in [ExitDirection.LEFT, ExitDirection.RIGHT]
			),
			strawberry_completion
		)
	else:
		room_manager.transition_to_room(
			destination_room,
			destination_spawn_id,
			(
				preserve_crossing_height
				and required_direction in [ExitDirection.LEFT, ExitDirection.RIGHT]
			),
			strawberry_completion
		)


func _on_body_exited(body: Node2D) -> void:
	var player: PlayerRoot = body as PlayerRoot

	if player == null:
		return

	_triggered = false


func _is_correct_direction(player: PlayerRoot) -> bool:
	match required_direction:
		ExitDirection.LEFT:
			return player.movement.movement_state.Speed.x < -minimum_entry_speed or player.movement.movement_state.moveX < 0

		ExitDirection.RIGHT:
			return player.movement.movement_state.Speed.x > minimum_entry_speed or player.movement.movement_state.moveX > 0

		ExitDirection.UP:
			return player.movement.movement_state.Speed.y < -minimum_entry_speed

		ExitDirection.DOWN:
			return player.movement.movement_state.Speed.y > minimum_entry_speed

		_:
			return true


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or not monitoring: return
	# Recheck players who entered slowly and then started moving through the door.
	if _triggered:
		return
	for body in get_overlapping_bodies():
		if body is PlayerRoot:
			_on_body_entered(body)
