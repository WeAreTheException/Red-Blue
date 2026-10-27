extends Node
var checks := 0
var failures := 0
var player: PlayerRoot
var bridge: PlayerColorEjectionBridge


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("BLOCK EXIT: " + message)


func _ready() -> void:
	call_deferred("run")


func begin(
	speed: Vector2, dash := false, direction := Vector2.ZERO, hold_horizontal := true
) -> void:
	Input.action_release("LEFT")
	Input.action_release("RIGHT")
	if hold_horizontal and speed.x != 0.0:
		Input.action_press("RIGHT" if speed.x > 0.0 else "LEFT")
	bridge.cancel_exit_window()
	player.position = Vector2(0, -200)
	var state := player.movement.movement_state
	state.Speed = speed
	state.StateMachineState = player.StDash if dash else player.StNormal
	state.DashDir = direction
	state.dashPending = false
	state.jump_pressed = false
	state.jump_buffer_timer = 0
	state.moveX = 0
	state.Ducking = false
	bridge.begin_color_transaction()


func travel(distance := 40) -> void:
	await bridge.apply_position_correction(
		{
			"success": true,
			"route": &"UP",
			"distance": distance,
			"horizontal_min_x": -500.0,
			"horizontal_max_x": 500.0
		}
	)


func run() -> void:
	player = load("res://Player/Player.tscn").instantiate()
	add_child(player)
	player.set_physics_process(false)
	bridge = player.get_ejection_bridge()
	bridge.ejection_hitstop_time = 0
	bridge.ejection_exit_hitstop_time = 0
	for data in [[80.0, 110.0], [160.0, 110.0], [190.0, 110.0]]:
		begin(Vector2(100, -data[0]))
		await travel(96)
		check(bridge._last_travel_speed <= 160.001, "travel never exceeds X")
		bridge.finish_color_transaction(true)
		var state := player.movement.movement_state
		check(is_equal_approx(state.Speed.y, -70), "exit always uses small authored hop")
		check(bridge.exit_phase == bridge.ExitPhase.HOP, "explicit hop state")
		bridge.advance_exit_window(0.04)
		state.jump_pressed = true
		player.movement._normal_update(0.0)
		check(is_equal_approx(-state.Speed.y, data[1]), "all entry speeds use ordinary jump")
		check(bridge.exit_phase == bridge.ExitPhase.BLOCK_JUMP, "single block jump state")
		check(not bridge.try_exit_jump(), "window can be consumed only once")
	begin(Vector2(325, -55))
	await travel()
	bridge.finish_color_transaction(true)
	check(
		(
			player.movement.movement_state.Speed.x < 325
			and player.movement.movement_state.Speed.x >= 60
		),
		"hyper entry decelerates toward run speed"
	)
	begin(Vector2(20, -80))
	await travel()
	bridge.finish_color_transaction(true)
	check(
		is_equal_approx(player.movement.movement_state.Speed.x, 60),
		"low horizontal speed accelerates toward block run speed"
	)
	begin(Vector2(-325, -160))
	await travel()
	bridge.finish_color_transaction(true)
	var left_exit_speed := player.movement.movement_state.Speed.x
	player.movement.movement_state.jump_pressed = true
	bridge.try_exit_jump()
	check(
		is_equal_approx(
			player.movement.movement_state.Speed.x, left_exit_speed - player.JumpHBoost
		),
		"left exit gets only ordinary jump horizontal boost"
	)
	Input.action_press("DOWN")
	begin(Vector2(100, -160))
	await travel()
	bridge.finish_color_transaction(true)
	check(
		(
			bridge.exit_phase == bridge.ExitPhase.NO_HOP
			and player.movement.movement_state.Speed.y == 0
		),
		"down suppresses hop"
	)
	bridge.advance_exit_window(0.03)
	player.movement.movement_state.jump_pressed = true
	check(
		bridge.try_exit_jump() and player.movement.movement_state.Speed.y == player.JumpSpeed,
		"no-hop retains same jump opportunity"
	)
	Input.action_release("DOWN")
	begin(Vector2(100, -80))
	await travel()
	bridge.finish_color_transaction(true)
	bridge.advance_exit_window(0.11)
	player.movement.movement_state.jump_pressed = true
	check(not bridge.try_exit_jump(), "exit jump expires after window")
	begin(Vector2(100, -80))
	await travel()
	bridge._ejection_jump_buffer_timer = 0.1
	bridge.finish_color_transaction(true)
	check(
		player.movement.movement_state.Speed.y == -110, "jump buffered just before exit is accepted"
	)
	for data in [
		[Vector2(0, -240), Vector2.UP, 120.0],
		[Vector2(170, -170), Vector2(1, -1).normalized(), 84.8528]
	]:
		begin(data[0], true, data[1])
		check(
			is_equal_approx(bridge._entry_up_speed, data[2]), "dash end applied before block travel"
		)
		bridge.cancel_color_transaction()
		check(
			player.movement.movement_state.Speed == data[0],
			"failed transaction restores exact original dash speed"
		)
	var state := player.movement.movement_state
	state.Speed = Vector2.ZERO
	state.StateMachineState = player.StDash
	state.dashPending = true
	state.lastAim = Vector2.UP
	state.beforeDashSpeed = Vector2.ZERO
	bridge.begin_color_transaction()
	check(bridge._entry_up_speed == 120, "pending up dash also resolves through dash end")
	bridge.cancel_color_transaction()
	state.dashPending = false
	begin(Vector2(100, -170))
	await travel()
	bridge.finish_color_transaction(true)
	state.jump_pressed = true
	bridge.try_exit_jump()
	check(state.Speed.y == player.JumpSpeed, "fast entry cannot create a stronger jump tier")
	begin(Vector2(170, -170), true, Vector2(1, -1).normalized())
	await bridge.apply_position_correction(
		{"success": true, "route": &"SIDE_CORRECTION", "offset": Vector2(4, 0), "distance": 4}
	)
	bridge.finish_color_transaction(true)
	check(
		bridge.exit_phase == bridge.ExitPhase.NONE and state.Speed == Vector2(170, -170),
		"shallow correction has no hop or speed rewrite"
	)
	await horizontal_drag_checks()
	await hitstop_checks()
	await jump_buffer_checks()
	await neutral_control_checks()
	Input.action_release("LEFT")
	Input.action_release("RIGHT")
	print("BLOCK EXIT COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)


func neutral_control_checks() -> void:
	for direction in [-1.0, 1.0]:
		for up_speed in [80.0, 160.0, 190.0]:
			begin(Vector2(325 * direction, -up_speed), false, Vector2.ZERO, false)
			await travel()
			check(player.position.x == 0, "neutral entry cannot drift inside block")
			bridge.finish_color_transaction(true)
			var state := player.movement.movement_state
			check(state.Speed.x == 0, "neutral hop has no sideways launch")
			state.jump_pressed = true
			bridge.try_exit_jump()
			check(state.Speed.x == 0, "all entry speeds jump vertically with neutral input")
			check(state.Speed.y == player.JumpSpeed, "neutral uses ordinary jump vertical speed")
		begin(Vector2(325 * direction, -160))
		var route := {
			"success": true,
			"route": &"UP",
			"distance": 96,
			"horizontal_min_x": -500.0,
			"horizontal_max_x": 500.0
		}
		# Release during real asynchronous travel, rather than just before entry.
		bridge.apply_position_correction(route)
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("RIGHT" if direction > 0 else "LEFT")
		await get_tree().physics_frame
		await get_tree().physics_frame
		var stopped_x := player.position.x
		for frame in range(120):
			if is_equal_approx(player.position.y, -296.0):
				break
			await get_tree().physics_frame
		check(
			is_equal_approx(player.position.y, -296.0),
			"asynchronous travel completes, y=" + str(player.position.y)
		)
		check(
			is_equal_approx(player.position.x, stopped_x),
			"release stops in-block travel immediately"
		)
		bridge.finish_color_transaction(true)
		check(
			player.movement.movement_state.Speed.x == 0,
			"release during travel clears exit momentum"
		)
		begin(Vector2(325 * direction, -160))
		await travel()
		# Release at the exit boundary, after the final travel step.
		Input.action_release("RIGHT" if direction > 0 else "LEFT")
		bridge.finish_color_transaction(true)
		check(player.movement.movement_state.Speed.x == 0, "exit samples latest input")
		begin(Vector2(325 * direction, -160))
		await travel()
		bridge.finish_color_transaction(true)
		var state := player.movement.movement_state
		check(
			absf(state.Speed.x) < 325 and absf(state.Speed.x) >= 60,
			"held direction still loses excess speed"
		)
		Input.action_release("RIGHT" if direction > 0 else "LEFT")
		bridge.advance_exit_window(0.01)
		check(state.Speed.x == 0, "release during hop stops sideways movement")
		state.jump_pressed = true
		bridge.try_exit_jump()
		check(state.Speed.x == 0, "neutral block jump never falls back to facing direction")
		begin(Vector2(325 * direction, -160))
		await travel()
		bridge.finish_color_transaction(true)
		var before_jump := state.Speed.x
		state.jump_pressed = true
		bridge.try_exit_jump()
		check(
			is_equal_approx(state.Speed.x, before_jump + player.JumpHBoost * direction),
			"block jump gets only the regular jump boost"
		)
		Input.action_release("RIGHT" if direction > 0 else "LEFT")
		bridge.advance_exit_window(0.01)
		check(state.Speed.x == 0, "release during block jump stops sideways movement")


func horizontal_drag_checks() -> void:
	var state := player.movement.movement_state
	for direction in [-1.0, 1.0]:
		begin(Vector2(325 * direction, -160))
		check(absf(bridge._horizontal_speed) == 325, "entry alone does not add speed")
		await travel(32)
		bridge.finish_color_transaction(true)
		check(
			absf(state.Speed.x) < 325 and absf(state.Speed.x) > 60,
			"air drag spends earned entry speed"
		)
		var short_exit := absf(state.Speed.x)
		begin(Vector2(325 * direction, -160))
		await travel(96)
		bridge.finish_color_transaction(true)
		check(absf(state.Speed.x) < short_exit, "longer block travel costs more speed")
		begin(Vector2(20 * direction, -160))
		check(absf(bridge._horizontal_speed) == 20, "no instantaneous minimum-speed injection")
		await travel(32)
		bridge.finish_color_transaction(true)
		check(
			is_equal_approx(absf(state.Speed.x), 60),
			"ordinary steering reaches run speed without exceeding it"
		)
		begin(Vector2(325 * direction, -160))
		await bridge.apply_position_correction(
			{
				"success": true,
				"route": &"UP",
				"distance": 32,
				"horizontal_min_x": 0.0,
				"horizontal_max_x": 0.0
			}
		)
		bridge.finish_color_transaction(true)
		check(state.Speed.x == 0, "blocked horizontal travel cannot store a later launch")
	var chain_speed := 325.0
	for chain in range(3):
		begin(Vector2(chain_speed, -160))
		await travel(40)
		bridge.finish_color_transaction(true)
		state.jump_pressed = true
		bridge.try_exit_jump()
		check(
			state.Speed.x <= chain_speed, "ordinary block chains cannot compound horizontal speed"
		)
		chain_speed = state.Speed.x
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 2
	floor_body.position = Vector2(0, -192)
	var collider := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(1000, 16)
	collider.shape = rectangle
	floor_body.add_child(collider)
	add_child(floor_body)
	await get_tree().physics_frame
	await get_tree().physics_frame
	begin(Vector2(325, -160))
	check(player.movement.player_collision.OnGround(), "ground-friction fixture is supported")
	var dt := 1.0 / 60.0
	state.Speed.x = 325
	state.moveX = 1
	state.onGround = true
	state.Ducking = false
	state.ultraGroundGraceTimer = 0
	player.movement.player_move.update(dt)
	check(
		is_equal_approx(bridge._controlled_horizontal_speed(325, dt), state.Speed.x),
		"supported block control uses ordinary ground braking"
	)
	bridge.cancel_color_transaction()
	floor_body.queue_free()
	await get_tree().physics_frame
	bridge.ejection_hitstop_time = 0
	bridge.ejection_exit_hitstop_time = 0
	begin(Vector2(325, -160))
	state.Speed.x = 325
	state.onGround = false
	state.moveX = 1
	player.movement.player_move.update(dt)
	check(
		is_equal_approx(bridge._controlled_horizontal_speed(325, dt), state.Speed.x),
		"airborne block control uses ordinary air braking"
	)
	bridge.cancel_color_transaction()


func hitstop_checks() -> void:
	var controller := ColorSystemRoot.instance.get_node("HitstopController") as HitstopController
	var observed := {"starts": 0, "finishes": 0, "frozen_position": Vector2.ZERO}
	var on_start := func(_duration: float):
		observed.starts += 1
		observed.frozen_position = player.position
		check(Engine.time_scale == 0.0, "hitstop freezes world")
		if observed.starts % 2 == 1:
			check(player.position == Vector2(0, -200), "start freeze precedes ejection movement")
		else:
			check(
				is_equal_approx(player.position.y, -208.0), "exit freeze follows completed travel"
			)
			check(bridge._exit_window_left == 0.0, "jump window has not started during exit freeze")
			var event := InputEventAction.new()
			event.action = &"JUMP"
			event.pressed = true
			bridge._input(event)
	var on_finish := func():
		observed.finishes += 1
		check(player.position == observed.frozen_position, "player never travels during hitstop")
	controller.hitstop_started.connect(on_start)
	controller.hitstop_finished.connect(on_finish)
	begin(Vector2(100, -80))
	bridge.ejection_hitstop_time = 0.04
	bridge.ejection_exit_hitstop_time = 0.03
	var started := Time.get_ticks_msec()
	await travel(8)
	check(observed.starts == 2 and observed.finishes == 2, "one freeze at each end of ejection")
	check(Time.get_ticks_msec() - started >= 60, "hitstop lasts real time")
	check(Engine.time_scale == 1.0, "hitstop restores normal world time")
	bridge.finish_color_transaction(true)
	check(observed.starts == 2, "finishing transaction adds no third freeze")
	check(
		player.movement.movement_state.Speed.y == player.JumpSpeed,
		"jump pressed during exit freeze is buffered"
	)
	check(
		bridge.exit_phase == bridge.ExitPhase.BLOCK_JUMP, "exit freeze preserves jump opportunity"
	)
	begin(Vector2(100, -80))
	bridge.finish_color_transaction(false)
	check(observed.starts == 2, "swap without overlap adds no freeze")
	begin(Vector2(100, -80))
	await bridge.apply_position_correction(
		{"success": true, "route": &"SIDE_CORRECTION", "offset": Vector2(4, 0), "distance": 4}
	)
	bridge.finish_color_transaction(true)
	check(observed.starts == 2, "shallow side correction adds no freeze")
	begin(Vector2(100, -80))
	Engine.time_scale = 0.7
	await travel(8)
	check(is_equal_approx(Engine.time_scale, 0.7), "hitstop restores authored slow time")
	bridge.finish_color_transaction(true)
	Engine.time_scale = 1.0
	controller.hitstop_started.disconnect(on_start)
	controller.hitstop_finished.disconnect(on_finish)
	begin(Vector2(100, -80))
	Engine.time_scale = 0.2
	await travel(1)
	check(is_equal_approx(Engine.time_scale, 0.2), "very slow time does not deadlock start hitstop")
	bridge.finish_color_transaction(true)
	Engine.time_scale = 1.0
	begin(Vector2(100, -80))
	player.movement.player_dash._run_dash_hitstop(0.02)
	await travel(1)
	check(Engine.time_scale == 1.0, "dash and color-hitstop overlap restores world time")
	bridge.finish_color_transaction(true)
	# Cancellation while time is frozen must neither move nor stick the world.
	begin(Vector2(100, -80))
	controller.hitstop_started.connect(
		func(_duration): bridge.cancel_color_transaction(), CONNECT_ONE_SHOT
	)
	await travel(8)
	check(
		Engine.time_scale == 1.0 and not bridge.is_color_transaction_active,
		"cancelled ejection safely releases freeze"
	)
	check(player.position == Vector2(0, -200), "cancelled hitstop cannot continue into travel")
	bridge.ejection_hitstop_time = 0.0
	bridge.ejection_exit_hitstop_time = 0.0


func jump_buffer_checks() -> void:
	var state := player.movement.movement_state
	begin(Vector2(100, -80))
	await travel(8)
	var event := InputEventAction.new()
	event.action = &"JUMP"
	event.pressed = true
	bridge._input(event)
	bridge.finish_color_transaction(true)
	check(
		state.Speed.y == player.JumpSpeed and bridge.exit_phase == bridge.ExitPhase.BLOCK_JUMP,
		"jump pressed just before exit is granted automatically"
	)
	check(not bridge.try_exit_jump(), "exit jump cannot fire twice")
	begin(Vector2(100, -80))
	bridge._input(event)
	# This is what PlayerRoot also receives from the same input event.
	player.movement.player_input.capture_event(event)
	bridge._process(0.2)
	await travel(8)
	bridge.finish_color_transaction(true)
	check(state.Speed.y == -bridge.exit_speed, "old in-block jump does not remain buffered forever")
	begin(Vector2(100, -80))
	await travel(8)
	bridge.finish_color_transaction(true)
	bridge.advance_exit_window(0.05)
	state.jump_pressed = true
	check(bridge.try_exit_jump(), "jump just after exit is granted")
	bridge.advance_exit_window(0.01)
	check(not bridge.try_exit_jump(), "holding jump never repeats exit jump")
