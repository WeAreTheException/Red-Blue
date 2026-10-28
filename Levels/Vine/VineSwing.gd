@tool
extends Node2D
class_name VineSwing

@export_group("Shape")
@export_range(16.0, 160.0, 1.0) var length: float = 48.0:
	set(value):
		length = value
		queue_redraw()
@export_range(3.0, 16.0, 1.0) var grab_radius: float = 8.0
@export var rope_color: Color = Color("77ad73")
@export var leaf_color: Color = Color("b1cf87")

@export_group("Swing")
## World-space acceleration; the rope's length determines the swing period.
@export var gravity: float = 420.0
## Left/right acceleration while holding the vine.
@export var pump_acceleration: float = 190.0
## Damping while the player is attached.
@export var damping: float = 0.22
## How strongly a catch adopts the player's incoming motion (including opposing motion).
@export_range(0.0, 1.0, 0.05) var grab_influence: float = 0.75
## Empty vine spring response. Higher values return it upright sooner.
@export_range(1.0, 30.0, 0.5) var empty_return_speed: float = 12.0
@export var max_tangent_speed: float = 210.0
@export_range(20.0, 85.0, 1.0) var max_angle: float = 78.0
@export var climb_speed: float = 28.0

@export_group("Forgiveness")
@export_range(0.0, 0.25, 0.01) var apex_grace_time: float = 0.12
@export var apex_release_speed: float = 85.0

# Radians per second. Rotation is around the fixed ceiling anchor.
var angular_speed: float = 0.0
var end_point: Marker2D
var _rider: WeakRef
var _control: float = 0.0
var _grip_distance: float = 48.0
var _apex_direction: int = 0
var _apex_time: float = 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	process_physics_priority = -10
	add_to_group("swing_vines")
	end_point = get_node("Tip") as Marker2D
	end_point.position = Vector2(0, length)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var rider = _rider.get_ref() if _rider != null else null
	if (
		rider == null
		or rider.get_death().is_dead
		or rider.movement.player_vine.active_vine != self
		or rider.movement.movement_state.StateMachineState != rider.StVine
	):
		_rider = null
		_control = 0.0
		_return_empty(delta)
		end_point.position = Vector2(0, length)
		queue_redraw()
		return
	_apex_time = maxf(0.0, _apex_time - delta)
	var old_direction := get_motion_direction()
	var swing_length := maxf(16.0, _grip_distance)
	angular_speed += (
		(-gravity / swing_length * sin(rotation) - _control * pump_acceleration / swing_length)
		* delta
	)
	angular_speed *= exp(-damping * delta)
	angular_speed = clampf(
		angular_speed, -max_tangent_speed / swing_length, max_tangent_speed / swing_length
	)
	rotation += angular_speed * delta
	var limit := deg_to_rad(max_angle)
	if absf(rotation) > limit:
		rotation = clampf(rotation, -limit, limit)
		angular_speed = 0.0
	var direction := get_motion_direction()
	if old_direction != 0 and (direction != old_direction or is_zero_approx(angular_speed)):
		_apex_direction = old_direction
		_apex_time = apex_grace_time
	end_point.position = Vector2(0, length)
	queue_redraw()


func _draw() -> void:
	# One procedural stem, knots and leaves; no texture/import setup required.
	draw_line(Vector2.ZERO, Vector2(0, length), Color("011424"), 4.0)
	draw_line(Vector2.ZERO, Vector2(0, length), rope_color, 2.0)
	for y in range(8, int(length) - 3, 8):
		var side := 1.0 if (y / 8) % 2 == 0 else -1.0
		draw_colored_polygon(
			PackedVector2Array([Vector2(0, y), Vector2(4 * side, y - 3), Vector2(3 * side, y + 1)]),
			leaf_color
		)
	draw_circle(Vector2.ZERO, 3.0, Color("011424"))
	draw_circle(Vector2(0, length), 2.0, leaf_color)


func closest_distance(world_point: Vector2) -> float:
	return clampf(to_local(world_point).y, 12.0, length)


func grab_point(distance: float) -> Vector2:
	return to_global(Vector2(0, clampf(distance, 12.0, length)))


func tangent_velocity(distance: float) -> Vector2:
	return global_transform.basis_xform(Vector2(-distance * angular_speed, 0.0))


func attach(body: Node2D, entry_velocity: Vector2, distance: float) -> void:
	_rider = weakref(body)
	_control = 0.0
	_grip_distance = clampf(distance, 12.0, length)
	# Catching couples both bodies. A stationary or opposing player slows/reverses
	# the vine too; the old stronger-speed-only test ignored most catches.
	var local_velocity := global_transform.basis_xform_inv(entry_velocity)
	var incoming := -local_velocity.x / maxf(_grip_distance, 16.0)
	var swing_length := maxf(_grip_distance, 16.0)
	angular_speed = clampf(
		lerpf(angular_speed, incoming, grab_influence),
		-max_tangent_speed / swing_length,
		max_tangent_speed / swing_length
	)
	# Do not inherit an old empty-vine apex assist after catching it.
	_apex_time = 0.0
	_apex_direction = 0
	queue_redraw()


func _return_empty(delta: float) -> void:
	# Exact critically damped spring: settles quickly without repeated empty swings.
	var rate := maxf(1.0, empty_return_speed)
	var offset := rotation
	var change := angular_speed + rate * offset
	var decay := exp(-rate * delta)
	rotation = (offset + change * delta) * decay
	angular_speed = (angular_speed - rate * change * delta) * decay
	if absf(rotation) < 0.001 and absf(angular_speed) < 0.01:
		rotation = 0.0
		angular_speed = 0.0
	_apex_time = 0.0
	_apex_direction = 0


func set_grip_distance(distance: float) -> void:
	var previous := maxf(16.0, _grip_distance)
	_grip_distance = clampf(distance, 12.0, length)
	var current := maxf(16.0, _grip_distance)
	# Moving weight closer to the anchor tightens the swing; climbing down slows it.
	angular_speed *= (previous * previous) / (current * current)
	angular_speed = clampf(angular_speed, -max_tangent_speed / current, max_tangent_speed / current)


func release(body: Node2D) -> void:
	if _rider != null and _rider.get_ref() == body:
		_rider = null
		_control = 0.0


func set_control(direction: int) -> void:
	_control = float(direction)


func get_motion_direction() -> int:
	return -int(signf(angular_speed))


func release_velocity(distance: float, desired_direction: int) -> Vector2:
	var velocity := tangent_velocity(distance)
	# A few frames around reversal still count as jumping from the outward arc.
	if _apex_time > 0.0 and (desired_direction == 0 or desired_direction == _apex_direction):
		velocity.x = _apex_direction * maxf(absf(velocity.x), apex_release_speed)
	return velocity.limit_length(max_tangent_speed)
