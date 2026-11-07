extends RefCounted
class_name PlayerInput

const ACTION_LEFT: StringName = &"LEFT"
const ACTION_RIGHT: StringName = &"RIGHT"
const ACTION_UP: StringName = &"UP"
const ACTION_DOWN: StringName = &"DOWN"
const ACTION_JUMP: StringName = &"JUMP"
const ACTION_DASH: StringName = &"DASH"
const ACTION_GRAB: StringName = &"GRAB"

var player: PlayerRoot
var state: PlayerMovementState


func setup(source_player: PlayerRoot, source_state: PlayerMovementState) -> void:
	player = source_player
	state = source_state
	state._jump_was_down = Input.is_action_pressed(ACTION_JUMP)
	state._dash_was_down = Input.is_action_pressed(ACTION_DASH)
	state.jump_check = state._jump_was_down


func capture_event(event: InputEvent) -> void:
	if event.is_action_pressed(ACTION_JUMP):
		state.jump_buffer_timer = player.JumpBufferTime
		state.jump_pressed = true
	if event.is_action_pressed(ACTION_DASH):
		state.dash_buffer_timer = player.DashBufferTime
		state.dash_pressed = true


func consume_jump() -> void:
	state.jump_buffer_timer = 0.0
	state.jump_pressed = false
	state._jump_was_down = Input.is_action_pressed(ACTION_JUMP)


func consume_dash() -> void:
	state.dash_buffer_timer = 0.0
	state.dash_pressed = false
	state._dash_was_down = Input.is_action_pressed(ACTION_DASH)


func update(delta: float = 0.0) -> void:
	state.jump_buffer_timer = maxf(0.0, state.jump_buffer_timer - delta)
	state.dash_buffer_timer = maxf(0.0, state.dash_buffer_timer - delta)
	var horizontal_strength: float = Input.get_axis(ACTION_LEFT, ACTION_RIGHT)
	horizontal_strength = _shape_run_strength(horizontal_strength)
	state.moveStrengthX = horizontal_strength

	var vertical_strength: float = Input.get_axis(ACTION_UP, ACTION_DOWN)

	var input_move_x: int = 0
	var input_move_y: int = 0

	if horizontal_strength < 0.0:
		input_move_x = -1

	elif horizontal_strength > 0.0:
		input_move_x = 1

	if vertical_strength < 0.0:
		input_move_y = -1

	elif vertical_strength > 0.0:
		input_move_y = 1

	if state.forceMoveXTimer <= 0.0:
		state.moveX = input_move_x

	state.moveY = input_move_y

	var aim: Vector2 = Vector2(input_move_x, input_move_y)

	if aim != Vector2.ZERO:
		state.lastAim = aim.normalized()

	else:
		state.lastAim = (Vector2.RIGHT * state.Facing)

	var jump_down: bool = Input.is_action_pressed(ACTION_JUMP)

	var jump_edge := jump_down and not state._jump_was_down
	if jump_edge:
		state.jump_buffer_timer = player.JumpBufferTime
	state.jump_pressed = jump_edge or state.jump_buffer_timer > 0.0

	state.jump_check = jump_down
	state._jump_was_down = jump_down

	var dash_down: bool = Input.is_action_pressed(ACTION_DASH)

	var dash_edge := dash_down and not state._dash_was_down
	if dash_edge:
		state.dash_buffer_timer = player.DashBufferTime
	state.dash_pressed = dash_edge or state.dash_buffer_timer > 0.0

	state._dash_was_down = dash_down

	state.grab_check = (Input.is_action_pressed(ACTION_GRAB))

	if state.moveX != 0 and state.StateMachineState == player.StNormal:
		state.Facing = state.moveX


func _shape_run_strength(raw_strength: float) -> float:
	var magnitude := absf(raw_strength)
	if magnitude <= player.JoystickRunDeadzone:
		return 0.0

	# This preserves keyboard's 1.0 input while remapping a controller's
	# post-deadzone travel smoothly from the configured minimum to full run.
	var remapped := inverse_lerp(player.JoystickRunDeadzone, 1.0, magnitude)
	remapped = lerpf(player.JoystickMinimumRun, 1.0, remapped)
	return signf(raw_strength) * remapped
