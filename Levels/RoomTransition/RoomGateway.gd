@tool
extends Node2D
class_name RoomGateway
## One doorway serves departures and arrivals. All children belong to the level.
@export var enabled: bool = true
@export var destination_room_name: StringName = &""
@export var destination_doorway: StringName = &"Entrance"
## Direction pointing out of this room. Zero accepts crossing in any direction.
@export var outward_direction: Vector2 = Vector2.RIGHT
@export var preserve_crossing_height: bool = false
@export_enum("Automatic (Forward Only)", "Complete Level", "Do Not Complete")
var strawberry_completion: int = 0
var _destination: RoomGateway
var _manager: RoomManager
var _arrival_player: WeakRef
var _triggered := false
var _arrival_settle_frames := 0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	process_physics_priority = 90
	var trigger := get_node_or_null("Trigger") as RespawnMarker
	if trigger == null:
		# Legacy doorway shells are inert when their trigger has been removed.
		set_physics_process(false)
		return
	trigger.spawn_point = get_node_or_null("Spawn") as Node2D
	call_deferred("_connect_doorway")


func _connect_doorway() -> void:
	_manager = get_tree().get_first_node_in_group("room_manager") as RoomManager
	if _manager == null or destination_room_name.is_empty():
		return
	var room := _manager.get_node_or_null(NodePath(String(destination_room_name)))
	if room != null:
		_destination = room.find_child(String(destination_doorway), true, false) as RoomGateway
	if _destination == null:
		push_warning(
			(
				"RoomGateway: Missing destination "
				+ String(destination_room_name)
				+ "/"
				+ String(destination_doorway)
			)
		)
		return
	# A single authored connection is enough to establish the return route.
	if _destination.destination_room_name.is_empty():
		_destination._destination = self
	elif not _destination._destination == null and _destination._destination != self:
		push_warning(
			(
				"RoomGateway: Destination doorway already connects elsewhere: "
				+ str(_destination.get_path())
			)
		)


func suppress_arrival(player: PlayerRoot) -> void:
	_arrival_player = weakref(player)
	_arrival_settle_frames = 2
	_triggered = false


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _manager == null or _manager._transitioning or get_tree().paused:
		return
	var trigger := get_node_or_null("Trigger") as RespawnMarker
	if trigger == null or not trigger.monitoring:
		return
	var bodies := trigger.get_overlapping_bodies()
	if _arrival_player != null:
		if _arrival_settle_frames > 0:
			_arrival_settle_frames -= 1
			return
		var arriving = _arrival_player.get_ref()
		if arriving != null and bodies.has(arriving):
			return
		_arrival_player = null
	if _triggered:
		if not bodies.has(_manager.player):
			_triggered = false
		return
	for body in bodies:
		if body is PlayerRoot:
			_try_cross(body)


func _try_cross(player: PlayerRoot) -> void:
	if not enabled or _triggered or _arrival_player != null:
		return
	if _manager == null or _manager._transitioning or get_tree().paused:
		return
	if player != _manager.player or player.get_death().is_dead:
		return
	if _manager._current_room == null or not _manager._current_room.is_ancestor_of(self):
		return
	var state := player.movement.movement_state
	var outward := outward_direction.normalized()
	if outward != Vector2.ZERO:
		var moving_out := state.Speed.dot(outward) > 1.0
		if absf(outward.x) > 0.5:
			moving_out = moving_out or state.moveX * outward.x > 0.0
		if not moving_out:
			return
	if _destination != null:
		var room: Node = _destination
		while room.get_parent() != _manager:
			room = room.get_parent()
			if room == null:
				return
		var marker := _destination.get_node_or_null("Trigger") as RespawnMarker
		if marker == null:
			return
		_triggered = true
		_manager.transition_to_room_node(
			room, marker.spawn_id, preserve_crossing_height, strawberry_completion, marker
		)
	elif destination_room_name.is_empty():
		var finish := get_tree().get_first_node_in_group("chapter_finish")
		if finish != null:
			_triggered = true
			finish.call_deferred("finish_run")
