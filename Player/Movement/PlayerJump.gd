extends RefCounted
class_name PlayerJump

var player: PlayerRoot
var movement: PlayerMovement
var state: PlayerMovementState
var launch: PlayerLaunch


func setup(
	source_player: PlayerRoot,
	source_movement: PlayerMovement,
	source_state: PlayerMovementState,
	source_launch: PlayerLaunch
) -> void:
	player = source_player
	movement = source_movement
	state = source_state
	launch = source_launch


func update(_delta: float) -> bool:
	if state.varJumpTimer > 0.0:
		if state.AutoJump or state.jump_check:
			state.Speed.y = min(state.Speed.y, state.varJumpSpeed)
		else:
			state.varJumpTimer = 0.0

	if state.Ducking and not movement.player_posture.can_stand():
		return false

	if not state.jump_pressed:
		return false

	if state.jumpGraceTimer > 0.0:
		Jump()
		return true

	return false


func Jump() -> void:
	if not movement.player_posture.set_ducking(false):
		return
	state.wavedashJumpTimer = 0.0
	launch.prepare_jump(player.VarJumpTime)
	var velocity := state.Speed
	velocity.x += player.JumpHBoost * state.moveX
	velocity.y = player.JumpSpeed
	launch.commit(velocity)

	movement.emit_movement_state(&"JUMP")
