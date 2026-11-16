extends RefCounted
class_name PlayerWallJump

var player: PlayerRoot
var movement: PlayerMovement
var state: PlayerMovementState
var collision: PlayerCollision
var launch: PlayerLaunch


func setup(
	source_player: PlayerRoot,
	source_movement: PlayerMovement,
	source_state: PlayerMovementState,
	source_collision: PlayerCollision,
	source_launch: PlayerLaunch
) -> void:
	player = source_player
	movement = source_movement
	state = source_state
	collision = source_collision
	launch = source_launch


func TryWallJump() -> bool:
	if state.Ducking and not movement.player_posture.can_stand():
		return false

	if not state.jump_pressed:
		return false

	# While Grab is held, only an input away from the contacted wall may
	# produce a wall jump. This keeps neutral/toward input deterministic.
	if collision.WallJumpCheck(1) and _allows_held_grab_wall_jump(-1):
		WallJump(-1)
		return true

	if collision.WallJumpCheck(-1) and _allows_held_grab_wall_jump(1):
		WallJump(1)
		return true

	return false


func _allows_held_grab_wall_jump(away_direction: int) -> bool:
	return not state.grab_check or state.moveX == away_direction


func TryDashWallJump() -> bool:
	if TryHyperWallJump():
		return true
	if state.Ducking and not movement.player_posture.can_stand():
		return false

	if not state.jump_pressed:
		return false

	if is_zero_approx(state.DashDir.x) and state.DashDir.y < 0.0:
		if collision.WallJumpCheck(1):
			SuperWallJump(-1)
			return true

		if collision.WallJumpCheck(-1):
			SuperWallJump(1)
			return true

	else:
		if collision.WallJumpCheck(1):
			WallJump(-1)
			return true

		if collision.WallJumpCheck(-1):
			WallJump(1)
			return true

	return false


func WallJump(dir: int) -> void:
	if not movement.player_posture.set_ducking(false):
		return
	launch.prepare_jump(player.VarJumpTime)

	if state.moveX != 0:
		state.forceMoveX = dir
		state.forceMoveXTimer = (player.WallJumpForceTime)

	launch.commit(Vector2(player.WallJumpHSpeed * dir, player.JumpSpeed))

	movement.emit_movement_state(&"WALL JUMP")
func SuperWallJump(dir: int) -> void:
	if not movement.player_posture.set_ducking(false):
		return
	launch.prepare_jump(player.SuperWallJumpVarTime)
	launch.commit(Vector2(player.SuperWallJumpH * dir, player.SuperWallJumpSpeed))
	state.launched = true

	state.movement_phase = &"AIR_UP"

	movement.emit_movement_state(&"SUPER WALL JUMP")


func TryHyperWallJump() -> bool:
	if not state.jump_pressed or state.DashDir.y >= 0.0 or is_zero_approx(state.DashDir.x):
		return false
	if state.Ducking and not movement.player_posture.can_stand():
		return false
	var wall_direction := int(signf(state.DashDir.x))
	if not collision.WallJumpCheck(wall_direction):
		return false
	HyperWallJump(-wall_direction)
	return true


func HyperWallJump(direction: int) -> void:
	if not movement.player_posture.set_ducking(false):
		return
	launch.prepare_jump(player.HyperWallJumpVarTime)
	state.wallSpeedRetentionTimer = 0.0
	state.forceMoveX = direction
	state.forceMoveXTimer = player.HyperWallJumpForceTime
	launch.commit(Vector2(player.HyperWallJumpH * direction, player.HyperWallJumpSpeed))
	state.launched = true
	movement.emit_movement_state(&"HYPER WALL JUMP")
