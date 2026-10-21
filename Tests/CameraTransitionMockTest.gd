extends Node

var failures: int = 0
var checks: int = 0
var mock: Node2D
const DT := 1.0 / 60.0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("CAMERA MOCK: " + message)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("run")


func run() -> void:
	mock = load("res://Levels/Sandbox/CameraTransitionMock/CameraTransitionMock.tscn").instantiate()
	add_child(mock)
	mock.set_physics_process(false)
	mock.player.set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(mock.rooms.size() == 3, "three separately authored room scenes")
	check(mock.camera_position.is_equal_approx(Vector2(160, 90)), "first room fixed")
	check(
		mock.camera_target(1, Vector2(700, 152)).is_equal_approx(Vector2(700, 90)),
		"wide room follows horizontally"
	)
	check(
		mock.camera_target(2, Vector2(1100, -80)).is_equal_approx(Vector2(1120, -80)),
		"tall room follows vertically"
	)
	check(
		mock.camera_target(2, Vector2(1100, -300)).is_equal_approx(Vector2(1120, -90)),
		"tall camera stays within bounds"
	)
	var player_id: int = mock.player.get_instance_id()
	for next_room in [1, 2, 1, 0]:
		var direction: int = 1 if next_room > mock.active_room else -1
		var bounds: Rect2 = mock.room_rect(mock.active_room)
		mock.player.global_position = Vector2(
			(
				bounds.end.x - mock.exit_inset
				if direction > 0
				else bounds.position.x + mock.exit_inset
			),
			152
		)
		mock.camera_position = mock.camera_target(mock.active_room, mock.player.global_position)
		mock.apply_camera()
		mock.player.movement.movement_state.Speed = Vector2(90 * direction, 0)
		mock.player.movement.movement_state.Dashes = 0
		var start: Vector2 = mock.player.global_position
		mock._physics_process(DT)
		check(mock.phase == 1 and get_tree().paused, "exit starts gameplay freeze")
		check(mock.player.global_position == start, "no teleport at exit")
		var clock: Node2D = mock.rooms[0].get_node("MotionClock")
		var angle := clock.rotation
		for i in range(3):
			await get_tree().physics_frame
		check(is_equal_approx(clock.rotation, angle), "room animation frozen during transition")
		var previous_camera: Vector2 = mock.camera.global_position
		var previous_player: Vector2 = mock.player.global_position
		var monotonic := true
		var visible := true
		var max_camera_step := 0.0
		for frame in range(90):
			mock._physics_process(DT)
			var at: Vector2 = mock.camera.global_position
			var player_at: Vector2 = mock.player.global_position
			monotonic = monotonic and (at.x - previous_camera.x) * direction >= -0.001
			monotonic = monotonic and (player_at.x - previous_player.x) * direction >= -0.001
			var screen_offset := player_at + Vector2(0, -5.5) - at
			visible = visible and absf(screen_offset.x) <= 156.0 and absf(screen_offset.y) <= 84.5
			max_camera_step = maxf(max_camera_step, absf(at.x - previous_camera.x))
			previous_camera = at
			previous_player = player_at
			if mock.phase == 0:
				break
		check(mock.phase == 0 and not get_tree().paused, "transition releases freeze")
		check(mock.active_room == next_room, "correct destination")
		check(
			mock.player.movement.movement_state.Dashes == mock.player.MaxDashes,
			"crossing restores dash in both directions"
		)
		check(monotonic, "camera and player move continuously through doorway")
		check(visible, "player remains visible throughout pan")
		check(max_camera_step < 20.0, "no camera snap during pan")
		check(mock.player.get_instance_id() == player_id, "same persistent player")
		check(
			mock.player.movement.movement_state.Speed == Vector2(90 * direction, 0),
			"momentum preserved"
		)
		check(
			mock.player.respawn_point == mock.rooms[next_room].get_node("Spawn"),
			"checkpoint updated"
		)
		mock._physics_process(DT)
		check(mock.phase == 0, "no immediate reverse transition")
		Input.action_press("RIGHT" if direction > 0 else "LEFT")
		mock.player.movement.update(DT)
		check(
			(mock.player.global_position.x - previous_player.x) * direction > 0,
			"movement resumes immediately"
		)
		Input.action_release("RIGHT")
		Input.action_release("LEFT")
	check(mock.transitions == 4, "all four crossings completed")
	mock.reset_demo()
	mock.player.global_position = Vector2(304, 120)
	var dash_state: PlayerMovementState = mock.player.movement.movement_state
	dash_state.StateMachineState = mock.player.StDash
	dash_state.Speed = Vector2(240, 0)
	dash_state.DashDir = Vector2.RIGHT
	dash_state.dashTimer = 0.05
	dash_state.dashPending = false
	dash_state.Dashes = 0
	dash_state.dashCooldownTimer = 0.1
	mock.begin_transition(1)
	for i in range(90):
		mock.advance_transition(DT)
		if mock.phase == 0:
			break
	check(
		dash_state.Dashes == mock.player.MaxDashes, "airborne dash crossing refills without landing"
	)
	check(
		(
			dash_state.StateMachineState == mock.player.StDash
			and is_equal_approx(dash_state.dashTimer, 0.05)
		),
		"refill preserves active dash and its remaining time"
	)
	check(dash_state.Speed == Vector2(240, 0), "active dash speed preserved")
	dash_state.dash_pressed = true
	check(mock.player.movement.player_dash.CanDash(), "refilled dash is available after pan")
	dash_state.dash_pressed = false
	mock.reset_demo()
	mock.begin_transition(1)
	mock.advance_transition(0.1)
	mock.advance_transition(0.1)
	mock.reset_demo()
	check(mock.phase == 0 and not get_tree().paused, "restart safely cancels transition")
	check(mock.player.respawn_point == mock.rooms[0].get_node("Spawn"), "restart checkpoint")
	mock.begin_transition(1)
	for i in range(90):
		mock.advance_transition(DT)
		if mock.phase == 0:
			break
	mock.player.get_death().die()
	await mock.player.get_death().respawn_finished
	check(
		mock.player.global_position.is_equal_approx(mock.player.respawn_point.global_position),
		"death respawns in destination room"
	)
	check(
		mock.camera_position.is_equal_approx(mock.camera_target(1, mock.player.global_position)),
		"respawn restores room camera"
	)
	mock.reset_demo()
	mock.player.set_physics_process(true)
	mock.set_physics_process(true)
	Input.action_press("RIGHT")
	for i in range(1200):
		await get_tree().physics_frame
		if mock.transitions >= 2 and mock.phase == 0:
			break
	check(
		mock.transitions == 2 and mock.active_room == 2,
		"held movement crosses both exits with real physics"
	)
	Input.action_release("RIGHT")
	Input.action_press("LEFT")
	for i in range(1200):
		await get_tree().physics_frame
		if mock.transitions >= 4 and mock.phase == 0:
			break
	Input.action_release("LEFT")
	check(
		mock.transitions == 4 and mock.active_room == 0, "held movement returns through both exits"
	)
	mock.queue_free()
	await get_tree().process_frame
	check(not get_tree().paused, "leaving mock restores pause state")
	print("CAMERA MOCK COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
