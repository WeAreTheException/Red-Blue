extends RefCounted
class_name PlayerPlatformMotion

var player: PlayerRoot
var state: PlayerMovementState
var collision: PlayerCollision
var lift_boost: Vector2 = Vector2.ZERO
var support: PhysicsBody2D
var support_transform: Transform2D
var _support_velocity: Vector2 = Vector2.ZERO
var _grace_timer: float = 0.0


func setup(
	source_player: PlayerRoot, source_state: PlayerMovementState, source_collision: PlayerCollision
) -> void:
	player = source_player
	state = source_state
	collision = source_collision


func before_move(delta: float) -> void:
	_grace_timer = maxf(0.0, _grace_timer - delta)
	if _grace_timer <= 0.0:
		lift_boost = Vector2.ZERO
	if not is_instance_valid(support) or (support.collision_layer & player.collision_mask) == 0:
		support = null
		return
	if (state.onGround and state.Speed.y >= 0.0) or state.StateMachineState == player.StClimb:
		var local_anchor := support_transform.affine_inverse() * player.global_position
		var displacement := support.global_transform * local_anchor - player.global_position
		_support_velocity = displacement / maxf(delta, 0.00001)
		# Static conveyors have velocity without a changing transform.
		if support is StaticBody2D:
			_support_velocity += support.constant_linear_velocity
			displacement += support.constant_linear_velocity * delta
		# Ignore only the moving support to avoid counting its overlap recovery twice.
		collision.carry_motion(displacement, support)
		remember_velocity(_support_velocity)
	support_transform = support.global_transform


func after_move() -> void:
	var next_support: PhysicsBody2D = null
	var hit: KinematicCollision2D = null
	if state.StateMachineState == player.StClimb:
		next_support = collision.wall_body(state.Facing)
	elif state.Speed.y >= 0.0 and state.onGround:
		hit = collision.ground_collision()
		next_support = hit.get_collider() as PhysicsBody2D if hit != null else null
	if next_support != support:
		support = next_support
		if is_instance_valid(support):
			support_transform = support.global_transform
			_support_velocity = hit.get_collider_velocity() if hit != null else Vector2.ZERO
			remember_velocity(_support_velocity)


func remember_velocity(speed: Vector2) -> void:
	if speed.length_squared() < 0.01:
		return
	lift_boost = Vector2(
		clampf(speed.x, -absf(player.LiftXCap), absf(player.LiftXCap)),
		clampf(speed.y, minf(0.0, player.LiftYCap), 0.0)
	)
	_grace_timer = player.LiftSpeedGraceTime


func reset() -> void:
	support = null
	lift_boost = Vector2.ZERO
	_grace_timer = 0.0
