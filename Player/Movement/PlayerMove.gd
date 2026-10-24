extends RefCounted
class_name PlayerMove

var player: PlayerRoot
var state: PlayerMovementState
var collision: PlayerCollision


func setup(
	source_player: PlayerRoot, source_state: PlayerMovementState, source_collision: PlayerCollision
) -> void:
	player = source_player
	state = source_state
	collision = source_collision


func update(delta: float) -> void:
	var mult: float = 1.0 if state.onGround else player.AirMult

	if state.onGround and player.InCold:
		mult *= 0.3

	var max_run: float = player.MaxRun

	if player.InSpace:
		max_run *= player.SpacePhysicsMult

	var ultra_grace := (
		player.UltraAssist
		and state.onGround
		and state.ultraGroundGraceTimer > 0.0
		and state.moveX != 0
		and signf(state.Speed.x) == state.moveX
	)
	if ultra_grace:
		pass
	elif state.Ducking and state.onGround:
		state.Speed.x = move_toward(state.Speed.x, 0.0, player.DuckFriction * delta)
	elif abs(state.Speed.x) > max_run and sign(state.Speed.x) == state.moveX:
		state.Speed.x = move_toward(
			state.Speed.x, max_run * state.moveX, player.RunReduce * mult * delta
		)

	else:
		state.Speed.x = move_toward(
			state.Speed.x, max_run * state.moveX, player.RunAccel * mult * delta
		)

	var mf: float = player.MaxFall
	var fmf: float = player.FastMaxFall

	if player.InSpace:
		mf *= player.SpacePhysicsMult
		fmf *= player.SpacePhysicsMult

	if state.moveY == 1 and state.Speed.y >= mf:
		state.maxFall = move_toward(state.maxFall, fmf, player.FastMaxAccel * delta)

	else:
		state.maxFall = move_toward(state.maxFall, mf, player.FastMaxAccel * delta)

	if not state.onGround:
		var current_max: float = state.maxFall

		state.wallSlideDir = 0

		if (
			(state.moveX == state.Facing or (state.moveX == 0 and state.grab_check))
			and state.moveY != 1
			and state.Speed.y >= 0.0
			and state.wallSlideTimer > 0.0
			and collision.wall_contact(state.Facing, player.WallSlideCheckDist)
			and player.movement.player_posture.can_stand()
		):
			state.wallSlideDir = state.Facing

		if state.wallSlideDir != 0:
			current_max = lerp(
				player.MaxFall,
				player.WallSlideStartMax,
				state.wallSlideTimer / player.WallSlideTime
			)

			state.wallSlideTimer = maxf(state.wallSlideTimer - delta, 0.0)

		var gravity_mult: float = 1.0

		if abs(state.Speed.y) < player.HalfGravThreshold and (state.jump_check or state.AutoJump):
			gravity_mult = 0.5

		if player.InSpace:
			gravity_mult *= (player.SpacePhysicsMult)

		state.Speed.y = move_toward(
			state.Speed.y, current_max, player.Gravity * gravity_mult * delta
		)
