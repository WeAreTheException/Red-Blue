extends RefCounted
class_name PlayerLaunch
## Shared launch primitive used by jumps that leave the player in Normal.
##
## This deliberately does not decide *whether* a move is valid or which
## velocity it should use. Individual action modules own those decisions.

var player: PlayerRoot
var movement: PlayerMovement
var state: PlayerMovementState


func setup(
	source_player: PlayerRoot, source_movement: PlayerMovement, source_state: PlayerMovementState
) -> void:
	player = source_player
	movement = source_movement
	state = source_state


func prepare_jump(variable_jump_time: float) -> void:
	movement.player_input.consume_jump()
	movement.player_grab.cancel_hop()
	state.jumpGraceTimer = 0.0
	state.varJumpTimer = variable_jump_time
	state.AutoJump = false
	state.dashAttackTimer = 0.0
	state.wallSlideTimer = player.WallSlideTime
	state.wallBoostTimer = 0.0
	state.wallBoostDir = 0


func commit(velocity: Vector2, apply_lift_boost: bool = true) -> void:
	state.Speed = velocity
	if apply_lift_boost:
		state.Speed += movement.get_lift_boost()
	state.varJumpSpeed = state.Speed.y
	state.launched = (
		movement.get_lift_boost().length_squared() >= player.LaunchedBoostCheckSpeedSq
		and state.Speed.length_squared() >= player.LaunchedJumpCheckSpeedSq
	)
	state.movement_phase = &"AIR_UP"
