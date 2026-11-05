extends Node
class_name ColorEjectionResolver

@export_group("Search")

@export var max_eject_distance: int = 96

@export_group("Side Correction")

# How many pixels of horizontal correction
# are considered a shallow overlap.
#
# 4 means:
#
# needs 1-4 px to get outside
# -> push OUT
#
# needs 5+ px to get outside
# -> real ejection
@export var side_correction_margin: int = 4

@export_group("Nudge Up")

# Maximum distance the resolver may move the player
# sideways INSIDE the activating color block before
# beginning the upward ejection.
@export var max_nudge_distance: int = 16


func get_overlapping_reactives(
	bridge: PlayerColorEjectionBridge, reactives: Array[Node]
) -> Array[Node]:
	var overlapping: Array[Node] = []

	if bridge == null:
		return overlapping

	for reactive in reactives:
		if reactive == null:
			continue

		if not is_instance_valid(reactive):
			continue

		if _player_overlaps_reactive(bridge, reactive, Vector2.ZERO):
			overlapping.append(reactive)

	return overlapping


func resolve_escape(
	bridge: PlayerColorEjectionBridge, pending_reactives: Array[Node]
) -> Dictionary:
	var failed_result := _failed_result()

	if bridge == null:
		return failed_result

	if not _overlaps_any_pending(bridge, pending_reactives, Vector2.ZERO):
		return failed_result

	# Shallow overlap:
	# push the player back OUT.
	var side_result := _find_side_correction(bridge, pending_reactives)

	if bool(side_result.get("success", false)):
		return side_result

	# Deep overlap:
	# fit fully inside, then eject UP.
	return _find_fitted_up_route(bridge, pending_reactives)


func _find_side_correction(
	bridge: PlayerColorEjectionBridge, pending_reactives: Array[Node]
) -> Dictionary:
	var failed_result := _failed_result()

	if side_correction_margin <= 0:
		return failed_result

	for reactive in pending_reactives:
		if reactive == null:
			continue

		if not is_instance_valid(reactive):
			continue

		if not _player_overlaps_reactive(bridge, reactive, Vector2.ZERO):
			continue

		var outward_direction := _get_side_direction(bridge, reactive)

		if outward_direction == Vector2.ZERO:
			continue

		var outward_result := _find_outward_escape(bridge, pending_reactives, outward_direction)

		if not bool(outward_result.get("success", false)):
			continue

		var required_distance := int(outward_result.get("distance", 0))

		if required_distance <= side_correction_margin:
			return outward_result

	return failed_result


func _find_outward_escape(
	bridge: PlayerColorEjectionBridge, pending_reactives: Array[Node], direction: Vector2
) -> Dictionary:
	var failed_result := _failed_result()

	if direction == Vector2.ZERO:
		return failed_result

	for distance in range(1, max_eject_distance + 1):
		var offset := direction * float(distance)

		if _overlaps_any_pending(bridge, pending_reactives, offset):
			continue

		if bridge.route_blocked_by_active_world(offset):
			continue

		return {
			"success": true,
			"route": &"SIDE_CORRECTION",
			"direction": direction,
			"distance": distance,
			"offset": offset,
		}

	return failed_result


func _find_fitted_up_route(
	bridge: PlayerColorEjectionBridge, pending_reactives: Array[Node]
) -> Dictionary:
	var best_result := {
		"success": false,
		"route": &"NONE",
		"direction": Vector2.ZERO,
		"distance": 0,
		"offset": Vector2.ZERO,
		"nudge_offset": Vector2.ZERO,
	}

	for nudge_distance in range(0, max_nudge_distance + 1):
		var offsets: Array[Vector2] = []

		if nudge_distance == 0:
			offsets.append(Vector2.ZERO)

		else:
			offsets.append(Vector2.LEFT * float(nudge_distance))

			offsets.append(Vector2.RIGHT * float(nudge_distance))

		for nudge_offset in offsets:
			if nudge_offset != Vector2.ZERO and bridge.route_blocked_by_active_world(nudge_offset):
				continue

			var fit_result := _get_horizontal_fit_range(bridge, pending_reactives, nudge_offset)

			if not bool(fit_result.get("success", false)):
				continue

			for up_distance in range(1, _up_search_distance(bridge, pending_reactives) + 1):
				var up_offset := Vector2.UP * float(up_distance)

				var final_offset := nudge_offset + up_offset

				if _overlaps_any_pending(bridge, pending_reactives, final_offset):
					continue

				# Solids and spikes do not veto ejection. Travel resolves lethal contact.
				# Do not return the first exit: an L-shaped painted region can have a
				# short leg beside a taller connected leg. Pick the route that keeps
				# the player in the region the longest, using a nudge only when it
				# actually improves that route.
				var candidate: Dictionary
				if nudge_offset == Vector2.ZERO:
					candidate = {
						"success": true,
						"route": &"UP",
						"direction": Vector2.UP,
						"distance": up_distance,
						"offset": up_offset,
						"horizontal_min_x":
						fit_result.get("horizontal_min_x", bridge.player.global_position.x),
						"horizontal_max_x":
						fit_result.get("horizontal_max_x", bridge.player.global_position.x),
					}
				else:
					candidate = {
						"success": true,
						"route": &"NUDGE_UP",
						"direction": Vector2.UP,
						"distance": up_distance,
						"offset": final_offset,
						"nudge_offset": nudge_offset,
						"horizontal_min_x":
						fit_result.get(
							"horizontal_min_x", bridge.player.global_position.x + nudge_offset.x
						),
						"horizontal_max_x":
						fit_result.get(
							"horizontal_max_x", bridge.player.global_position.x + nudge_offset.x
						),
					}

				var best_distance := int(best_result.get("distance", -1))
				var candidate_is_better := int(candidate.get("distance", 0)) > best_distance
				# Keep the non-nudged route when two exits are equally tall.
				if candidate_is_better:
					best_result = candidate
				break

	return best_result


func _get_horizontal_fit_range(
	bridge: PlayerColorEjectionBridge, reactives: Array[Node], offset: Vector2
) -> Dictionary:
	for reactive in reactives:
		if reactive == null:
			continue

		if not is_instance_valid(reactive):
			continue

		var result := _get_horizontal_fit_range_for_reactive(bridge, reactive, offset)

		if bool(result.get("success", false)):
			return result

	return {
		"success": false,
	}


## Returns the horizontal lane that contains the player at their *current*
## height.  This is intentionally public for the ejection bridge: painted
## regions can be L-, T-, or stair-shaped, so a lane found at entry must not
## remain locked after the player rises into a wider connected section.
func get_travel_horizontal_fit(
	bridge: PlayerColorEjectionBridge, reactives: Array[Node]
) -> Dictionary:
	return _get_horizontal_fit_range(bridge, reactives, Vector2.ZERO)


func _get_horizontal_fit_range_for_reactive(
	bridge: PlayerColorEjectionBridge, reactive: Node, offset: Vector2
) -> Dictionary:
	var player_shape := bridge.get_player_collision_shape()

	if player_shape == null:
		return {
			"success": false,
		}

	if player_shape.shape == null:
		return {
			"success": false,
		}

	if bridge.player == null:
		return {
			"success": false,
		}

	var player_transform := player_shape.global_transform

	player_transform.origin += (offset)

	var player_bounds := _get_shape_world_bounds(player_shape.shape, player_transform)

	var candidate_player_x := bridge.player.global_position.x + offset.x

	var player_left_offset := player_bounds.position.x - candidate_player_x

	var player_right_offset := player_bounds.end.x - candidate_player_x

	if reactive.has_method("get_collision_polygons"):
		var polygon_result: Variant = reactive.call("get_collision_polygons")

		if polygon_result is Array:
			for value in polygon_result:
				var collision_polygon := value as CollisionPolygon2D

				if collision_polygon == null:
					continue

				if collision_polygon.polygon.size() < 3:
					continue

				var bounds := _get_polygon_world_bounds(collision_polygon)

				if not _bounds_fit_horizontally(player_bounds, bounds):
					continue

				return {
					"success": true,
					"horizontal_min_x": bounds.position.x - player_left_offset,
					"horizontal_max_x": bounds.end.x - player_right_offset,
				}

	if reactive.has_method("get_collision_shapes"):
		var shape_result: Variant = reactive.call("get_collision_shapes")

		if shape_result is Array:
			for value in shape_result:
				var collision_shape := value as CollisionShape2D

				if collision_shape == null:
					continue

				if collision_shape.shape == null:
					continue

				var bounds := _get_shape_world_bounds(
					collision_shape.shape, collision_shape.global_transform
				)

				if not _bounds_fit_horizontally(player_bounds, bounds):
					continue

				return {
					"success": true,
					"horizontal_min_x": bounds.position.x - player_left_offset,
					"horizontal_max_x": bounds.end.x - player_right_offset,
				}

	return {
		"success": false,
	}


func _bounds_fit_horizontally(player_bounds: Rect2, block_bounds: Rect2) -> bool:
	const EPSILON: float = 0.01

	return (
		player_bounds.position.x >= block_bounds.position.x - EPSILON
		and player_bounds.end.x <= block_bounds.end.x + EPSILON
	)


func _get_side_direction(bridge: PlayerColorEjectionBridge, reactive: Node) -> Vector2:
	var player_shape := bridge.get_player_collision_shape()

	if player_shape == null:
		return Vector2.ZERO

	if player_shape.shape == null:
		return Vector2.ZERO

	var player_transform := player_shape.global_transform

	var player_x := player_transform.origin.x

	if reactive.has_method("get_collision_polygons"):
		var polygon_result: Variant = reactive.call("get_collision_polygons")

		if polygon_result is Array:
			for value in polygon_result:
				var collision_polygon := value as CollisionPolygon2D

				if collision_polygon == null:
					continue

				if not _player_overlaps_polygon(player_shape, player_transform, collision_polygon):
					continue

				var bounds := _get_polygon_world_bounds(collision_polygon)

				var center_x := bounds.position.x + bounds.size.x * 0.5

				if player_x < center_x:
					return Vector2.LEFT

				return Vector2.RIGHT

	if reactive.has_method("get_collision_shapes"):
		var shape_result: Variant = reactive.call("get_collision_shapes")

		if shape_result is Array:
			for value in shape_result:
				var collision_shape := value as CollisionShape2D

				if collision_shape == null:
					continue

				if collision_shape.shape == null:
					continue

				if not collision_shape.shape.collide(
					collision_shape.global_transform, player_shape.shape, player_transform
				):
					continue

				var bounds := _get_shape_world_bounds(
					collision_shape.shape, collision_shape.global_transform
				)

				var center_x := bounds.position.x + bounds.size.x * 0.5

				if player_x < center_x:
					return Vector2.LEFT

				return Vector2.RIGHT

	return Vector2.ZERO


func _overlaps_any_pending(
	bridge: PlayerColorEjectionBridge, reactives: Array[Node], offset: Vector2
) -> bool:
	for reactive in reactives:
		if reactive == null:
			continue

		if not is_instance_valid(reactive):
			continue

		if _player_overlaps_reactive(bridge, reactive, offset):
			return true

	return false


func _player_overlaps_reactive(
	bridge: PlayerColorEjectionBridge, reactive: Node, offset: Vector2
) -> bool:
	var player_shape := bridge.get_player_collision_shape()

	if player_shape == null:
		return false

	if player_shape.shape == null:
		return false

	var player_transform := player_shape.global_transform

	player_transform.origin += (offset)

	if reactive.has_method("get_collision_polygons"):
		var polygon_result: Variant = reactive.call("get_collision_polygons")

		if polygon_result is Array:
			for value in polygon_result:
				var collision_polygon := value as CollisionPolygon2D

				if collision_polygon == null:
					continue

				if _player_overlaps_polygon(player_shape, player_transform, collision_polygon):
					return true

	if reactive.has_method("get_collision_shapes"):
		var shape_result: Variant = reactive.call("get_collision_shapes")

		if shape_result is Array:
			for value in shape_result:
				var collision_shape := value as CollisionShape2D

				if collision_shape == null:
					continue

				if collision_shape.shape == null:
					continue

				if collision_shape.shape.collide(
					collision_shape.global_transform, player_shape.shape, player_transform
				):
					return true

	return false


func _player_overlaps_polygon(
	player_shape: CollisionShape2D,
	player_transform: Transform2D,
	collision_polygon: CollisionPolygon2D
) -> bool:
	if collision_polygon == null:
		return false

	if collision_polygon.polygon.size() < 3:
		return false

	var convex_parts: Array = Geometry2D.decompose_polygon_in_convex(collision_polygon.polygon)

	for convex_part in convex_parts:
		var convex_points: PackedVector2Array = convex_part

		if convex_points.size() < 3:
			continue

		var polygon_shape := ConvexPolygonShape2D.new()

		polygon_shape.points = (convex_points)

		if polygon_shape.collide(
			collision_polygon.global_transform, player_shape.shape, player_transform
		):
			return true

	return false


func _get_polygon_world_bounds(collision_polygon: CollisionPolygon2D) -> Rect2:
	var points := collision_polygon.polygon

	var first_point := collision_polygon.global_transform * points[0]

	var min_x := first_point.x
	var max_x := first_point.x
	var min_y := first_point.y
	var max_y := first_point.y

	for i in range(1, points.size()):
		var point := collision_polygon.global_transform * points[i]

		min_x = minf(min_x, point.x)

		max_x = maxf(max_x, point.x)

		min_y = minf(min_y, point.y)

		max_y = maxf(max_y, point.y)

	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x, max_y - min_y))


func _get_shape_world_bounds(shape: Shape2D, transform: Transform2D) -> Rect2:
	var local_rect := shape.get_rect()

	var corners: Array[Vector2] = [
		local_rect.position,
		Vector2(local_rect.end.x, local_rect.position.y),
		local_rect.end,
		Vector2(local_rect.position.x, local_rect.end.y),
	]

	var first_point := transform * corners[0]

	var min_x := first_point.x
	var max_x := first_point.x
	var min_y := first_point.y
	var max_y := first_point.y

	for i in range(1, corners.size()):
		var point := transform * corners[i]

		min_x = minf(min_x, point.x)

		max_x = maxf(max_x, point.x)

		min_y = minf(min_y, point.y)

		max_y = maxf(max_y, point.y)

	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x, max_y - min_y))


func _failed_result() -> Dictionary:
	return {
		"success": false,
		"route": &"NONE",
		"direction": Vector2.ZERO,
		"distance": 0,
		"offset": Vector2.ZERO,
	}


func _up_search_distance(bridge: PlayerColorEjectionBridge, pending: Array[Node]) -> int:
	var collider := bridge.get_player_collision_shape()
	if collider == null or collider.shape == null:
		return max_eject_distance
	var player_bounds := _get_shape_world_bounds(collider.shape, collider.global_transform)
	var top := player_bounds.position.y
	for reactive in pending:
		if not is_instance_valid(reactive):
			continue
		var bounds_list: Array[Rect2] = []
		if reactive.has_method("get_collision_shapes"):
			for value in reactive.call("get_collision_shapes"):
				var shape := value as CollisionShape2D
				if shape != null and shape.shape != null:
					bounds_list.append(_get_shape_world_bounds(shape.shape, shape.global_transform))
		if reactive.has_method("get_collision_polygons"):
			for value in reactive.call("get_collision_polygons"):
				var polygon := value as CollisionPolygon2D
				if polygon != null and polygon.polygon.size() >= 3:
					bounds_list.append(_get_polygon_world_bounds(polygon))
		for bounds in bounds_list:
			if (
				bounds.end.x >= player_bounds.position.x - max_nudge_distance
				and bounds.position.x <= player_bounds.end.x + max_nudge_distance
			):
				top = minf(top, bounds.position.y)
	# Keep the legacy minimum, but never reject a tall block solely for its height.
	return maxi(max_eject_distance, ceili(player_bounds.end.y - top) + 2)
