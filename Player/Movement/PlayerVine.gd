extends RefCounted
class_name PlayerVine

var player: PlayerRoot
var movement: PlayerMovement
var state: PlayerMovementState
var dash: PlayerDash
var candidate_vine: VineSwing
var active_vine: VineSwing
var _grab_distance: float = 0.0
var _grab_grace_timer: float = 0.0
var _grab_buffer_timer: float = 0.0
var _regrab_lock_timer: float = 0.0
var _release_jump_timer: float = 0.0
var _attach_left: float = 0.0
var _grab_was_down: bool = false
var _locked_vine: WeakRef


func setup(
	source_player: PlayerRoot,
	source_movement: PlayerMovement,
	source_state: PlayerMovementState,
	source_dash: PlayerDash
) -> void:
	player = source_player
	movement = source_movement
	state = source_state
	dash = source_dash


func _hand_offset() -> Vector2:
	# Follow the authored collider and player scale, not an assumed sprite size.
	var posture := movement.player_posture
	var local_hand := (
		posture.normal_position
		+ posture.collider.transform.basis_xform(Vector2(0, -posture.normal_shape.size.y * 0.3))
	)
	return player.global_transform.basis_xform(local_hand)


func update_grace(delta: float) -> void:
	_regrab_lock_timer = maxf(0.0, _regrab_lock_timer - delta)
	_release_jump_timer = maxf(0.0, _release_jump_timer - delta)
	_grab_grace_timer = maxf(0.0, _grab_grace_timer - delta)
	_grab_buffer_timer = maxf(0.0, _grab_buffer_timer - delta)
	if state.grab_check and not _grab_was_down:
		_grab_buffer_timer = player.VineGrabGraceTime
	_grab_was_down = state.grab_check
	if is_instance_valid(active_vine):
		if state.StateMachineState == player.StVine:
			return
		active_vine.release(player)
	active_vine = null
	var hand := player.global_position + _hand_offset()
	var nearest: VineSwing = null
	var nearest_gap := INF
	for node in player.get_tree().get_nodes_in_group("swing_vines"):
		var vine := node as VineSwing
		var distance := vine.closest_distance(hand)
		var gap := hand.distance_to(vine.grab_point(distance))
		if gap <= vine.grab_radius and gap < nearest_gap:
			nearest = vine
			nearest_gap = gap
	if nearest != null:
		candidate_vine = nearest
		_grab_grace_timer = player.VineGrabGraceTime
	elif _grab_grace_timer <= 0.0:
		candidate_vine = null


func CanGrab() -> bool:
	if is_instance_valid(active_vine):
		return false
	if not is_instance_valid(candidate_vine) or _grab_grace_timer <= 0.0:
		return false
	if (
		_regrab_lock_timer > 0.0
		and _locked_vine != null
		and _locked_vine.get_ref() == candidate_vine
	):
		return false
	if not state.grab_check and _grab_buffer_timer <= 0.0:
		return false
	if state.StateMachineState == player.StDash and state.dashPending:
		return false
	var hand := player.global_position + _hand_offset()
	var point := candidate_vine.grab_point(candidate_vine.closest_distance(hand))
	# Time grace cannot teleport a fast player back across the room.
	if hand.distance_to(point) > candidate_vine.grab_radius + 8.0:
		return false
	return (
		movement.player_posture.can_stand()
		and not player.test_move(player.global_transform, point - hand)
	)


func StartGrab() -> int:
	if not is_instance_valid(candidate_vine):
		return player.StNormal
	active_vine = candidate_vine
	_grab_distance = active_vine.closest_distance(player.global_position + _hand_offset())
	active_vine.attach(player, state.Speed, _grab_distance)
	active_vine.set_control(state.moveX)
	movement.player_posture.set_ducking(false)
	movement.player_grab.cancel_hop()
	var bridge := player.get_ejection_bridge()
	if bridge != null:
		bridge.cancel_exit_window()
	state.StateMachineState = player.StVine
	state.Speed = Vector2.ZERO
	state.AutoJump = false
	state.varJumpTimer = 0.0
	state.jumpGraceTimer = 0.0
	state.dashAttackTimer = 0.0
	state.dashPending = false
	state.wavedashJumpTimer = 0.0
	state.ultraDashEligible = false
	state.ultraGroundGraceTimer = 0.0
	state.forceMoveXTimer = 0.0
	state.onGround = false
	movement.player_collision.xRemainder = 0.0
	movement.player_collision.yRemainder = 0.0
	_attach_left = player.VineAttachTime
	_release_jump_timer = 0.0
	_grab_buffer_timer = 0.0
	state.movement_phase = &"VINE"
	movement.emit_movement_state(&"VINE")
	return player.StVine


func VineUpdate(delta: float) -> int:
	if not is_instance_valid(active_vine):
		active_vine = null
		return ForceDetach(false)
	if state.jump_pressed:
		return _detach_with_exit(true)
	if not state.grab_check:
		return _detach_with_exit(false)
	if dash.CanDash():
		# Dash leaves the vine and uses the ordinary dash; it never pins you to it.
		ForceDetach(false)
		return dash.StartDash()
	active_vine.set_control(state.moveX)
	_grab_distance = clampf(
		_grab_distance + state.moveY * active_vine.climb_speed * delta, 12.0, active_vine.length
	)
	active_vine.set_grip_distance(_grab_distance)
	var target := active_vine.grab_point(_grab_distance) - _hand_offset()
	var motion := target - player.global_position
	if _attach_left > 0.0:
		motion *= minf(1.0, delta / maxf(delta, _attach_left))
		_attach_left = maxf(0.0, _attach_left - delta)
	# Swept movement, including during attach: vines cannot pull bodies through walls.
	var steps := maxi(1, ceili(motion.length()))
	for step in steps:
		if player.move_and_collide(motion / steps) != null:
			return _detach_with_exit(false)
		CelesteSpike.check_player(player)
		if player.get_death().is_dead:
			return ForceDetach(false)
	state.Speed = Vector2.ZERO
	state.onGround = false
	return player.StVine


func ForceDetach(use_exit_velocity: bool) -> int:
	if use_exit_velocity and is_instance_valid(active_vine):
		state.Speed = active_vine.release_velocity(_grab_distance, state.moveX)
	else:
		state.Speed = Vector2.ZERO
	if is_instance_valid(active_vine):
		active_vine.release(player)
		_locked_vine = weakref(active_vine)
	active_vine = null
	_regrab_lock_timer = player.VineJumpRegrabLockTime
	state.StateMachineState = player.StNormal
	return player.StNormal


func _detach_with_exit(from_jump: bool) -> int:
	ForceDetach(true)
	state.Speed.x = clampf(state.Speed.x, -player.VineExitHSpeed, player.VineExitHSpeed)
	_release_jump_timer = player.VineGrabGraceTime
	if from_jump:
		_apply_release_jump()
	else:
		state.movement_phase = &"AIR_UP" if state.Speed.y < 0.0 else &"AIR_DOWN"
	return player.StNormal


func try_release_jump() -> bool:
	if _release_jump_timer <= 0.0 or not state.jump_pressed:
		return false
	_apply_release_jump()
	return true


func _apply_release_jump() -> void:
	movement.player_input.consume_jump()
	_release_jump_timer = 0.0
	# A useful jump even from rest. Rising swing speed can improve it up to a cap.
	state.Speed.y = maxf(-180.0, minf(state.Speed.y, player.JumpSpeed) + player.VineJumpBoostY)
	state.varJumpSpeed = state.Speed.y
	state.varJumpTimer = player.VarJumpTime
	state.AutoJump = false
	state.jumpGraceTimer = 0.0
	state.movement_phase = &"JUMP"
	movement.emit_movement_state(&"JUMP")
