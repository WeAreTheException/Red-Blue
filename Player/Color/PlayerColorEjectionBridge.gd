extends Node
class_name PlayerColorEjectionBridge

const ACTION_LEFT: StringName = &"LEFT"
const ACTION_RIGHT: StringName = &"RIGHT"
const ACTION_JUMP: StringName = &"JUMP"
const ACTION_DOWN: StringName = &"DOWN"

enum EntryTier { NORMAL, FULL, FAST }
enum ExitPhase { NONE, HOP, NO_HOP, NORMAL_JUMP, SUPER_JUMP, FAST_SUPER_JUMP }
var entry_tier: EntryTier = EntryTier.NORMAL
var exit_phase: ExitPhase = ExitPhase.NONE
var _entry_velocity := Vector2.ZERO
var _entry_up_speed := 0.0
var _horizontal_speed := 0.0
var _exit_window_left := 0.0

signal ejection_debug_changed(
	is_ejecting: bool,
	direction_name: StringName,
	route_name: StringName,
	distance: int,
	color_boost_applied: bool
)

@export_group("Player")

@export var player_collision_shape: CollisionShape2D
@export var player_death: PlayerDeath

@export_group("Up Ejection")

@export var travel_acceleration: float = 750.0
@export var max_travel_speed: float = 160.0
@export var exit_speed: float = 70.0

@export_range(0.0, 5.0, 0.01) var pre_ejection_pause_time: float = 0.5

@export_group("Inside Block Control")

@export var horizontal_travel_speed: float = 60.0

@export_group("Exit Hop And Jump")

@export var normal_jump_up_speed: float = 110.0
@export var super_jump_up_speed: float = 160.0
@export var super_jump_horizontal_speed: float = 260.0

@export_range(0.0, 0.5, 0.01) var ejection_jump_window: float = 0.10

@export_group("Ejection Hazard Protection")

@export var ejection_hazard_grace_time: float = 0.08

var player: PlayerRoot = null

var is_color_transaction_active: bool = false

var _player_physics_was_enabled: bool = true

var _pre_speed: Vector2 = Vector2.ZERO
var _pre_state_machine_state: int = 0
var _pre_lift_boost: Vector2 = Vector2.ZERO

var _last_ejection_result: Dictionary = {}
var _last_travel_speed: float = 0.0

var _ejection_jump_buffer_timer: float = 0.0

var _ejection_hazard_protected: bool = false
var _ejection_hazard_grace_timer: float = 0.0


func _ready() -> void:
	var parent_node := get_parent()

	player = (parent_node as PlayerRoot)

	if player == null and parent_node != null:
		player = (parent_node.get_parent() as PlayerRoot)

	if player == null:
		push_error("PlayerColorEjectionBridge could not find PlayerRoot.")


func _input(event: InputEvent) -> void:
	if not is_color_transaction_active:
		return

	if not event.is_action_pressed(ACTION_JUMP):
		return

	_ejection_jump_buffer_timer = (ejection_jump_window)


func _process(delta: float) -> void:
	if _ejection_jump_buffer_timer > 0.0:
		_ejection_jump_buffer_timer = maxf(0.0, _ejection_jump_buffer_timer - delta)

	if _ejection_hazard_grace_timer > 0.0:
		_ejection_hazard_grace_timer -= delta

		if _ejection_hazard_grace_timer <= 0.0:
			_ejection_hazard_protected = false
			_ejection_hazard_grace_timer = 0.0


func begin_color_transaction() -> void:
	if player == null:
		return

	if is_color_transaction_active:
		return

	is_color_transaction_active = true

	_last_ejection_result.clear()
	_last_travel_speed = 0.0
	cancel_exit_window()

	_ejection_jump_buffer_timer = 0.0

	var state := player.movement.movement_state

	_pre_speed = (state.Speed)
	_entry_velocity = _velocity_after_dash(state)
	_entry_up_speed = maxf(0.0, -_entry_velocity.y)
	entry_tier = EntryTier.NORMAL
	if _entry_up_speed > max_travel_speed + 0.001:
		entry_tier = EntryTier.FAST
	elif is_equal_approx(_entry_up_speed, max_travel_speed):
		entry_tier = EntryTier.FULL
	_horizontal_speed = _entry_velocity.x
	if not is_zero_approx(_horizontal_speed):
		_horizontal_speed = (
			signf(_horizontal_speed) * maxf(absf(_horizontal_speed), horizontal_travel_speed)
		)

	_pre_state_machine_state = (state.StateMachineState)

	_pre_lift_boost = (state.LiftBoost)

	state.Speed = (Vector2.ZERO)

	_player_physics_was_enabled = (player.is_physics_processing())

	player.set_physics_process(false)


func cancel_color_transaction() -> void:
	if not is_color_transaction_active:
		return

	if player != null:
		var state := player.movement.movement_state

		state.Speed = (_pre_speed)

		state.StateMachineState = (_pre_state_machine_state)

		state.LiftBoost = (_pre_lift_boost)

		_refresh_jump_input_memory()

	_ejection_jump_buffer_timer = 0.0

	_clear_ejection_hazard_protection()

	_restore_player_physics()

	is_color_transaction_active = false

	_last_ejection_result.clear()

	ejection_debug_changed.emit(false, &"NONE", &"NONE", 0, false)


func apply_position_correction(result: Dictionary) -> void:
	if player == null:
		return

	if not bool(result.get("success", false)):
		return

	_last_ejection_result = (result.duplicate(true))

	var route: StringName = result.get("route", &"NONE")

	# Shallow side correction.
	if route == &"SIDE_CORRECTION":
		var offset: Vector2 = result.get("offset", Vector2.ZERO)

		player.global_position += (offset)

		ejection_debug_changed.emit(
			false,
			_direction_name(result.get("direction", Vector2.ZERO)),
			&"SIDE_CORRECTION",
			int(result.get("distance", 0)),
			false
		)

		await get_tree().process_frame

		return

	# Fit fully inside before travelling upward.
	if route == &"NUDGE_UP":
		var nudge_offset: Vector2 = result.get("nudge_offset", Vector2.ZERO)

		player.global_position += (nudge_offset)

	if route != &"UP" and route != &"NUDGE_UP":
		return

	var distance := float(result.get("distance", 0))

	if distance <= 0.0:
		await get_tree().process_frame
		return

	# Anticipation pause.
	if pre_ejection_pause_time > 0.0:
		await get_tree().create_timer(pre_ejection_pause_time).timeout

		if player == null:
			return

	_ejection_hazard_protected = true
	_ejection_hazard_grace_timer = 0.0

	ejection_debug_changed.emit(true, &"UP", route, int(distance), false)

	var remaining := distance

	var travel_speed := minf(_entry_up_speed, max_travel_speed)

	var horizontal_min_x := float(result.get("horizontal_min_x", player.global_position.x))

	var horizontal_max_x := float(result.get("horizontal_max_x", player.global_position.x))

	while remaining > 0.0:
		await get_tree().physics_frame

		if player == null:
			return

		var delta := get_physics_process_delta_time()

		travel_speed = minf(travel_speed + (travel_acceleration * delta), max_travel_speed)

		var movement_amount := minf(travel_speed * delta, remaining)

		var horizontal_input := Input.get_axis(ACTION_LEFT, ACTION_RIGHT)

		if not is_zero_approx(horizontal_input):
			# Reversing gives up earned momentum; steering never creates extra speed.
			if (
				not is_zero_approx(_horizontal_speed)
				and signf(horizontal_input) != signf(_horizontal_speed)
			):
				_horizontal_speed = horizontal_input * horizontal_travel_speed
			else:
				_horizontal_speed = (
					signf(horizontal_input) * maxf(absf(_horizontal_speed), horizontal_travel_speed)
				)
		var desired_x := player.global_position.x + _horizontal_speed * delta

		desired_x = clampf(desired_x, horizontal_min_x, horizontal_max_x)

		var horizontal_delta := desired_x - player.global_position.x

		# Do not steer through normal active world.
		if not is_zero_approx(horizontal_delta):
			var horizontal_offset := Vector2(horizontal_delta, 0.0)

			if bridge_horizontal_move_blocked(horizontal_offset, remaining):
				desired_x = (player.global_position.x)

		player.global_position = Vector2(desired_x, player.global_position.y - movement_amount)

		remaining -= (movement_amount)

	_last_travel_speed = (travel_speed)


func bridge_horizontal_move_blocked(
	horizontal_offset: Vector2, remaining_up_distance: float
) -> bool:
	if player == null:
		return true

	if route_blocked_by_active_world(horizontal_offset):
		return true

	# Only allow steering to an X position
	# where the rest of the upward route
	# is still clear.
	if route_blocked_by_active_world_from(horizontal_offset, Vector2.UP * remaining_up_distance):
		return true

	return false


func finish_color_transaction(had_overlap: bool) -> void:
	if player == null:
		return

	if not is_color_transaction_active:
		return

	if player_death != null and player_death.is_dead:
		_ejection_jump_buffer_timer = 0.0

		_clear_ejection_hazard_protection()

		_restore_player_physics()

		is_color_transaction_active = false

		_last_ejection_result.clear()

		return

	var state := player.movement.movement_state

	var route: StringName = &"NONE"

	if had_overlap and not _last_ejection_result.is_empty():
		route = (_last_ejection_result.get("route", &"NONE"))

	if route == &"UP" or route == &"NUDGE_UP":
		state.StateMachineState = (player.StNormal)

		state.Dashes = (player.MaxDashes)

		state.Speed = Vector2(_horizontal_speed, 0.0)
		state.DashDir = Vector2.ZERO
		state.dashPending = false
		state.dashTimer = 0.0
		state.StartedDashing = false
		state.dashAttackTimer = 0.0
		state.ultraDashEligible = false
		state.AutoJump = false
		state.varJumpTimer = 0.0
		state.Ducking = false
		state.jumpGraceTimer = 0.0
		_exit_window_left = ejection_jump_window
		if Input.is_action_pressed(ACTION_DOWN):
			exit_phase = ExitPhase.NO_HOP
		else:
			exit_phase = ExitPhase.HOP
			state.Speed.y = -maxf(0.0, exit_speed)
			state.onGround = false
		var buffered_jump := _ejection_jump_buffer_timer > 0.0 or state.jump_buffer_timer > 0.0
		_refresh_jump_input_memory()
		if buffered_jump:
			state.jump_pressed = true
			state.jump_buffer_timer = _exit_window_left
			try_exit_jump()
		player.velocity = state.Speed

		_start_ejection_hazard_grace()

	else:
		state.Speed = (_pre_speed)

		state.StateMachineState = (_pre_state_machine_state)

		state.LiftBoost = (_pre_lift_boost)

		_clear_ejection_hazard_protection()

	if route != &"UP" and route != &"NUDGE_UP":
		_refresh_jump_input_memory()

	_ejection_jump_buffer_timer = 0.0

	_restore_player_physics()

	is_color_transaction_active = false

	ejection_debug_changed.emit(
		false,
		&"UP" if (route == &"UP" or route == &"NUDGE_UP") else &"NONE",
		route,
		int(_last_ejection_result.get("distance", 0)),
		false
	)

	_last_ejection_result.clear()


func get_player_collision_shape() -> CollisionShape2D:
	return player_collision_shape


func route_blocked_by_active_world(offset: Vector2) -> bool:
	if player == null:
		return true

	return player.test_move(player.global_transform, offset)


func route_blocked_by_active_world_from(start_offset: Vector2, movement_offset: Vector2) -> bool:
	if player == null:
		return true

	var test_transform: Transform2D = player.global_transform

	test_transform.origin += (start_offset)

	return player.test_move(test_transform, movement_offset)


func is_hazard_protected() -> bool:
	return _ejection_hazard_protected


func _start_ejection_hazard_grace() -> void:
	if ejection_hazard_grace_time <= 0.0:
		_clear_ejection_hazard_protection()
		return

	_ejection_hazard_protected = true

	_ejection_hazard_grace_timer = (ejection_hazard_grace_time)


func _clear_ejection_hazard_protection() -> void:
	_ejection_hazard_protected = false
	_ejection_hazard_grace_timer = 0.0


func _refresh_jump_input_memory() -> void:
	if player == null:
		return

	var state := player.movement.movement_state

	var jump_down := Input.is_action_pressed(ACTION_JUMP)

	player.movement.player_input.consume_jump()
	state.jump_check = jump_down
	state._jump_was_down = jump_down


func _direction_name(direction: Vector2) -> StringName:
	if direction == Vector2.LEFT:
		return &"LEFT"

	if direction == Vector2.RIGHT:
		return &"RIGHT"

	if direction == Vector2.UP:
		return &"UP"

	return &"NONE"


func _restore_player_physics() -> void:
	if player == null:
		return

	player.set_physics_process(_player_physics_was_enabled)


func _velocity_after_dash(state: PlayerMovementState) -> Vector2:
	if state.StateMachineState != player.StDash:
		return state.Speed
	var direction := state.DashDir
	var velocity := state.Speed
	if state.dashPending:
		direction = state.lastAim if state.lastAim != Vector2.ZERO else Vector2(state.Facing, 0)
		velocity = direction * player.DashSpeed
		if (
			signf(state.beforeDashSpeed.x) == signf(velocity.x)
			and absf(state.beforeDashSpeed.x) > absf(velocity.x)
		):
			velocity.x = state.beforeDashSpeed.x
		if player.InWater:
			velocity *= player.SwimDashSpeedMult
	return player.movement.player_dash.end_velocity(velocity, direction)


func advance_exit_window(delta: float) -> void:
	if exit_phase == ExitPhase.NONE:
		return
	if player.movement.movement_state.StateMachineState != player.StNormal:
		cancel_exit_window()
		return
	if exit_phase in [ExitPhase.HOP, ExitPhase.NO_HOP]:
		_exit_window_left = maxf(0.0, _exit_window_left - delta)
		if _exit_window_left <= 0.0:
			cancel_exit_window()
	elif player.movement.movement_state.onGround:
		cancel_exit_window()


func cancel_exit_window() -> void:
	exit_phase = ExitPhase.NONE
	_exit_window_left = 0.0


func try_exit_jump() -> bool:
	if _exit_window_left <= 0.0 or not exit_phase in [ExitPhase.HOP, ExitPhase.NO_HOP]:
		return false
	var state := player.movement.movement_state
	if not state.jump_pressed or not player.movement.player_posture.set_ducking(false):
		return false
	player.movement.player_input.consume_jump()
	player.movement.player_grab.cancel_hop()
	state.jumpGraceTimer = 0.0
	state.varJumpTimer = player.VarJumpTime
	state.AutoJump = false
	state.dashAttackTimer = 0.0
	state.wallBoostTimer = 0.0
	state.wallSlideTimer = player.WallSlideTime
	var up_speed := normal_jump_up_speed
	if entry_tier == EntryTier.NORMAL:
		exit_phase = ExitPhase.NORMAL_JUMP
		state.Speed.x += player.JumpHBoost * state.moveX
	else:
		exit_phase = (
			ExitPhase.SUPER_JUMP if entry_tier == EntryTier.FULL else ExitPhase.FAST_SUPER_JUMP
		)
		up_speed = maxf(
			super_jump_up_speed, _entry_up_speed if entry_tier == EntryTier.FAST else 0.0
		)
		var direction := (
			signf(state.Speed.x) if not is_zero_approx(state.Speed.x) else float(state.Facing)
		)
		state.Speed.x = direction * maxf(absf(state.Speed.x), super_jump_horizontal_speed)
	state.Speed.y = -maxf(0.0, up_speed)
	state.onGround = false
	state.varJumpSpeed = state.Speed.y
	_exit_window_left = 0.0
	player.velocity = state.Speed
	player.movement.emit_movement_state(
		[&"BLOCK JUMP", &"BLOCK SUPER JUMP", &"BLOCK FAST SUPER JUMP"][int(entry_tier)]
	)
	return true
