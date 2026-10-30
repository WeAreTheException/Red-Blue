extends RoomManager
## Boundary-crossing experiment: room placement defines connections, not triggers.
@export var entrance_inset: float = 24.0
var _previous_position := Vector2.ZERO
var _observed_room: Node


func _ready() -> void:
	super._ready()
	process_physics_priority = 90


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(player) or _current_room == null:
		return
	if _transitioning or get_tree().paused or player.get_death().is_dead:
		_previous_position = player.global_position
		return
	if _observed_room != _current_room:
		_observed_room = _current_room
		_previous_position = player.global_position
		return
	var position_now := player.global_position
	var bounds := _find_camera_bounds(_current_room).get_global_rect()
	if bounds.has_point(position_now):
		_previous_position = position_now
		return
	var crossing := _first_crossing(bounds, _previous_position, position_now)
	_previous_position = position_now
	if crossing.is_empty():
		# Retry an uncovered side exit if temporary launch protection delayed death.
		if position_now.x < bounds.position.x or position_now.x >= bounds.end.x:
			player.get_death().die()
		return
	var point: Vector2 = crossing.point
	var direction: Vector2 = crossing.direction
	var destination := _neighbour_at(bounds, point, direction)
	if destination != null:
		var checkpoint := _find_spawn(destination, &"from_left")
		if checkpoint == null:
			checkpoint = _find_spawn(destination, &"default")
		if checkpoint == null:
			checkpoint = _find_spawn(destination, &"")
		if checkpoint == null:
			push_error("BoundaryRoomManager: Place a spawn in " + String(destination.name))
			return
		# Room entry and death checkpoint are deliberately independent.
		transition_to_room_node(
			destination,
			checkpoint.spawn_id,
			false,
			0,
			checkpoint,
			point + direction * entrance_inset
		)
	elif direction.x != 0.0:
		player.get_death().die()


# Open space above is allowed; existing below-room spikes handle falling deaths.


func _first_crossing(bounds: Rect2, before: Vector2, after: Vector2) -> Dictionary:
	var delta := after - before
	var best_time := INF
	var result := {}
	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var axis: int = 0 if direction.x != 0.0 else 1
		var edge: float = bounds.position[axis] if direction[axis] < 0 else bounds.end[axis]
		if (after[axis] - edge) * direction[axis] < 0.0:
			continue
		if delta[axis] * direction[axis] <= 0.0:
			continue
		var time := (edge - before[axis]) / delta[axis]
		if time < 0.0 or time > 1.0 or time >= best_time:
			continue
		best_time = time
		result = {"point": before.lerp(after, time), "direction": direction}
	return result


func _neighbour_at(source: Rect2, point: Vector2, direction: Vector2) -> Node2D:
	var probe := point + direction * 0.01
	for room in get_children():
		if room == _current_room or not room is Node2D:
			continue
		var camera_bounds := _find_camera_bounds(room)
		if camera_bounds == null:
			continue
		var candidate := camera_bounds.get_global_rect()
		var touching := false
		if direction == Vector2.RIGHT:
			touching = absf(source.end.x - candidate.position.x) < 0.01
		elif direction == Vector2.LEFT:
			touching = absf(source.position.x - candidate.end.x) < 0.01
		elif direction == Vector2.DOWN:
			touching = absf(source.end.y - candidate.position.y) < 0.01
		else:
			touching = absf(source.position.y - candidate.end.y) < 0.01
		if touching and candidate.has_point(probe):
			return room as Node2D
	return null
