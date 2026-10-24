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


func begin(speed: Vector2, dash := false, direction := Vector2.ZERO) -> void:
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
	bridge.pre_ejection_pause_time = 0
	for data in [[80.0, 110.0, 0], [160.0, 160.0, 1], [190.0, 190.0, 2]]:
		begin(Vector2(100, -data[0]))
		await travel(96)
		check(bridge.entry_tier == data[2], "tier remembers entry speed")
		check(bridge._last_travel_speed <= 160.001, "travel never exceeds X")
		bridge.finish_color_transaction(true)
		var state := player.movement.movement_state
		check(state.Speed == Vector2(100, -70), "exit always uses small authored hop")
		check(bridge.exit_phase == bridge.ExitPhase.HOP, "explicit hop state")
		bridge.advance_exit_window(0.04)
		state.jump_pressed = true
		player.movement._normal_update(0.0)
		check(
			is_equal_approx(-state.Speed.y, data[1]),
			"jump uses entry tier rather than charged speed"
		)
		check(bridge.exit_phase == int(data[2]) + 3, "explicit tailored jump state")
		check(not bridge.try_exit_jump(), "window can be consumed only once")
	begin(Vector2(325, -55))
	await travel()
	bridge.finish_color_transaction(true)
	check(
		is_equal_approx(player.movement.movement_state.Speed.x, 325),
		"hyper horizontal momentum is retained"
	)
	begin(Vector2(20, -80))
	await travel()
	bridge.finish_color_transaction(true)
	check(
		is_equal_approx(player.movement.movement_state.Speed.x, 60),
		"low horizontal speed gets Y floor"
	)
	begin(Vector2(-325, -160))
	await travel()
	bridge.finish_color_transaction(true)
	player.movement.movement_state.jump_pressed = true
	bridge.try_exit_jump()
	check(
		player.movement.movement_state.Speed.x <= -325,
		"super exit jump does not reduce faster leftward momentum"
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
		bridge.try_exit_jump() and player.movement.movement_state.Speed.y == -160,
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
			is_equal_approx(bridge._entry_up_speed, data[2]),
			"dash end applied before entry classification"
		)
		check(bridge.entry_tier == bridge.EntryTier.NORMAL, "normal dash never gets super tier")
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
	bridge.super_jump_up_speed = 200
	await travel()
	bridge.finish_color_transaction(true)
	state.jump_pressed = true
	bridge.try_exit_jump()
	check(state.Speed.y == -200, "fast entry never weakens stronger authored super jump")
	bridge.super_jump_up_speed = 160
	begin(Vector2(170, -170), true, Vector2(1, -1).normalized())
	await bridge.apply_position_correction(
		{"success": true, "route": &"SIDE_CORRECTION", "offset": Vector2(4, 0), "distance": 4}
	)
	bridge.finish_color_transaction(true)
	check(
		bridge.exit_phase == bridge.ExitPhase.NONE and state.Speed == Vector2(170, -170),
		"shallow correction has no hop or speed rewrite"
	)
	print("BLOCK EXIT COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
