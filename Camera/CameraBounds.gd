@tool
extends Area2D
class_name CameraBounds

const CAMERA_BOUNDS_GROUP: StringName = &"camera_bounds"

enum HorizontalMode { LOCKED, STEP, FOLLOW }

enum VerticalMode { LOCKED, DEAD_ZONE, FOLLOW }

@export_group("Size Presets")

@export_tool_button("Standard · 320 × 180") var standard_preset: Callable = _preset_standard
@export_tool_button("Tall · 320 × 360") var tall_preset: Callable = _preset_tall
@export_tool_button("Wide · 480 × 180") var wide_preset: Callable = _preset_wide
@export_tool_button("Wide and Tall · 480 × 360") var wide_tall_preset: Callable = _preset_wide_tall

## Store dimensions on the scene root so inherited child edits are not required.
@export var use_preset_layout: bool = false:
	set(value):
		use_preset_layout = value
		_queue_preset_layout()
@export var room_size := Vector2(320, 180):
	set(value):
		room_size = value.max(Vector2.ONE)
		_queue_preset_layout()
@export var room_origin := Vector2.ZERO:
	set(value):
		room_origin = value
		_queue_preset_layout()

@export_group("References")

@export var bounds_shape: CollisionShape2D

# Legacy scene values are retained for loading old levels, but no longer control follow.

@export_storage var horizontal_mode: HorizontalMode = HorizontalMode.STEP

@export_storage var vertical_mode: VerticalMode = VerticalMode.DEAD_ZONE


# How far the player can move from the current
# camera center before the next chunk begins.
@export_storage var horizontal_trigger_distance_px: float = 100.0

# How far the camera moves per chunk.
@export_storage var horizontal_step_distance_px: float = 160.0

# Normal cinematic duration of a camera chunk.
@export_storage var horizontal_step_time: float = 1.5


# Look-ahead affects when the next chunk triggers
# in STEP mode.
#
# In FOLLOW mode, it offsets the follow target
# after the player leaves the follow dead zone.
@export_storage var horizontal_look_ahead_px: float = 8.0

# Tiny horizontal velocities are ignored.
@export_storage var look_ahead_velocity_threshold: float = 15.0

# How quickly look-ahead builds while moving.
@export_storage var look_ahead_response_speed: float = 24.0

# How quickly look-ahead returns to zero
# when horizontal movement stops.
@export_storage var look_ahead_release_speed: float = 16.0


# How far the player can move left/right
# before FOLLOW begins moving the camera.
@export_storage var horizontal_follow_dead_zone_px: float = 12.0

@export_storage var horizontal_follow_speed: float = 4.60517

# Keep fast traversal framed without making ordinary walking equally reactive.
@export_storage var fast_horizontal_follow_speed: float = 8.0


# Once the player gets this far from the
# actual camera center, speed up the chunk.
@export_storage var catch_up_distance_px: float = 115.0

@export_storage var catch_up_multiplier: float = 2.25

# Emergency distance before the player gets
# dangerously close to leaving the screen.
@export_storage var emergency_catch_up_distance_px: float = 140.0

@export_storage var emergency_catch_up_multiplier: float = 5.0

# Damps the transition into and out of catch-up.
@export_storage var catch_up_response_speed: float = 12.0

# Emergency catch-up reacts more quickly.
@export_storage var emergency_catch_up_response_speed: float = 28.0

@export_group("Debug")

@warning_ignore("shadowed_global_identifier") @export var print_debug: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0

	monitoring = false
	monitorable = false

	if not Engine.is_editor_hint():
		add_to_group(CAMERA_BOUNDS_GROUP)

	if bounds_shape == null:
		bounds_shape = _find_bounds_shape()
	_refresh_preset_layout()

	if bounds_shape == null:
		push_error("CameraBounds: CollisionShape2D missing.")
		return

	if not bounds_shape.shape is RectangleShape2D:
		push_error("CameraBounds: Shape must be RectangleShape2D.")
		return

	bounds_shape.disabled = true
	if Engine.is_editor_hint():
		return

	if print_debug:
		print("CAMERA BOUNDS READY: ", get_global_rect())


func _preset_standard() -> void:
	_apply_size_preset(Vector2(320, 180))


func _preset_tall() -> void:
	_apply_size_preset(Vector2(320, 360))


func _preset_wide() -> void:
	_apply_size_preset(Vector2(480, 180))


func _preset_wide_tall() -> void:
	_apply_size_preset(Vector2(480, 360))


func _apply_size_preset(size: Vector2) -> void:
	if bounds_shape == null:
		bounds_shape = _find_bounds_shape()
	if bounds_shape == null or not bounds_shape.shape is RectangleShape2D:
		return
	var rectangle := bounds_shape.shape as RectangleShape2D
	var top_left := bounds_shape.position - rectangle.size * bounds_shape.scale * 0.5
	room_origin = top_left
	room_size = size
	use_preset_layout = true
	_refresh_preset_layout()
	horizontal_mode = HorizontalMode.FOLLOW if size.x > 320 else HorizontalMode.LOCKED
	vertical_mode = VerticalMode.FOLLOW if size.y > 180 else VerticalMode.LOCKED
	notify_property_list_changed()


func _queue_preset_layout() -> void:
	if is_inside_tree():
		call_deferred("_refresh_preset_layout")


func _refresh_preset_layout() -> void:
	if not use_preset_layout:
		return
	if bounds_shape == null:
		bounds_shape = _find_bounds_shape()
	if bounds_shape == null or not bounds_shape.shape is RectangleShape2D:
		return
	var rectangle := bounds_shape.shape as RectangleShape2D
	if rectangle.size == room_size and bounds_shape.position == room_origin + room_size * bounds_shape.scale * 0.5:
		return
	# Each instance owns its shape; a preset must not resize other rooms.
	var resized := rectangle.duplicate() as RectangleShape2D
	resized.resource_local_to_scene = true
	resized.size = room_size
	bounds_shape.shape = resized
	bounds_shape.position = room_origin + room_size * bounds_shape.scale * 0.5


func contains_global_point(point: Vector2) -> bool:
	return get_global_rect().has_point(point)


func get_global_rect() -> Rect2:
	if bounds_shape == null:
		return Rect2(global_position, Vector2.ZERO)

	var rectangle: RectangleShape2D = bounds_shape.shape as RectangleShape2D

	if rectangle == null:
		return Rect2(global_position, Vector2.ZERO)

	var shape_scale: Vector2 = bounds_shape.global_scale

	var scale_abs: Vector2 = Vector2(absf(shape_scale.x), absf(shape_scale.y))

	var size: Vector2 = rectangle.size * scale_abs

	var center: Vector2 = bounds_shape.global_position

	return Rect2(center - size * 0.5, size)


func _find_bounds_shape() -> CollisionShape2D:
	for child: Node in get_children():
		if child is CollisionShape2D:
			return child as CollisionShape2D

	return null
