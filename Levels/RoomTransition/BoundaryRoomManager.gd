extends RoomManager
## Enter another room to transition. Brief gaps keep the old camera active.
@export var entrance_inset: float = 24.0
## Seconds allowed outside a side edge before dying, unless another room is entered.
@export_range(0.0, 2.0, 0.05) var outside_room_grace_time: float = 0.25
var _previous_position := Vector2.ZERO
var _observed_room: Node
var _outside_time := 0.0


func _ready() -> void:
	super._ready()
	process_physics_priority = 90


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or _current_room == null:
		return
	var position_now := player.global_position
	if _transitioning or get_tree().paused or player.get_death().is_dead:
		_previous_position = position_now
		_outside_time = 0.0
		return
	if _observed_room != _current_room:
		_observed_room = _current_room
		_previous_position = position_now
		_outside_time = 0.0
		return
	var bounds := _find_camera_bounds(_current_room).get_global_rect()
	if bounds.has_point(position_now):
		_previous_position = position_now
		_outside_time = 0.0
		return
	var entry := _entered_room(_previous_position, position_now)
	_previous_position = position_now
	if not entry.is_empty():
		var destination: Node2D = entry.room
		var checkpoint := _find_spawn(destination, &"default")
		if checkpoint == null:
			checkpoint = _find_spawn(destination, &"")
		if checkpoint == null:
			push_error("BoundaryRoomManager: Place a Spawn in " + String(destination.name))
			return
		var direction: Vector2 = entry.direction
		if direction == Vector2.ZERO:
			direction = Vector2.RIGHT if position_now.x >= bounds.end.x else Vector2.LEFT
			if position_now.x >= bounds.position.x and position_now.x < bounds.end.x:
				direction = Vector2.DOWN if position_now.y >= bounds.end.y else Vector2.UP
		_outside_time = 0.0
		transition_to_room_node(
			destination,
			checkpoint.spawn_id,
			false,
			0,
			checkpoint,
			entry.point + direction * entrance_inset
		)
		return
	# Keep above-room leeway and designer-authored spikes below the camera.
	if position_now.x < bounds.position.x or position_now.x >= bounds.end.x:
		_outside_time += delta
		if _outside_time >= outside_room_grace_time:
			player.get_death().die()
	else:
		_outside_time = 0.0


func _entered_room(before: Vector2, after: Vector2) -> Dictionary:
	var first := {}
	for room in get_children():
		if room == _current_room or not room is Node2D:
			continue
		var camera_bounds := _find_camera_bounds(room)
		if camera_bounds == null:
			continue
		var hit := _segment_entry(camera_bounds.get_global_rect(), before, after)
		if not hit.is_empty() and (first.is_empty() or hit.time < first.time):
			first = hit
			first.room = room
	return first


func _segment_entry(rect: Rect2, before: Vector2, after: Vector2) -> Dictionary:
	var motion := after - before
	var enter := 0.0
	var leave := 1.0
	var direction := Vector2.ZERO
	for axis in 2:
		if is_zero_approx(motion[axis]):
			if before[axis] < rect.position[axis] or before[axis] >= rect.end[axis]:
				return {}
			continue
		var near: float = (rect.position[axis] - before[axis]) / motion[axis]
		var far: float = (rect.end[axis] - before[axis]) / motion[axis]
		if near > far:
			var swap := near
			near = far
			far = swap
		if near >= enter:
			enter = near
			direction = Vector2.ZERO
			direction[axis] = signf(motion[axis])
		leave = minf(leave, far)
		if enter > leave:
			return {}
	if enter < 0.0 or enter > 1.0 or leave < 0.0:
		return {}
	return {"time": enter, "point": before.lerp(after, enter), "direction": direction}
