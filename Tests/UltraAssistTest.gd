extends Node
var checks := 0
var failures := 0
var player: PlayerRoot


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("ULTRA ASSIST: " + message)


func _ready() -> void:
	call_deferred("run")


func begin(speed: float, assisted := true) -> void:
	player.movement.reset_movement()
	player.UltraAssist = assisted
	player.position = Vector2(0, -40)
	var state := player.movement.movement_state
	state.Speed = Vector2(speed, 0)
	state.lastAim = Vector2(signf(speed), 1).normalized()
	state.onGround = false
	state.jump_pressed = false
	state.StateMachineState = player.StDash
	player.movement.player_dash.DashBegin()
	player.movement.player_dash.DashUpdate(1.0 / 60.0)


func run() -> void:
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 2
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(2000, 32)
	collider.shape = shape
	collider.position.y = 16
	floor_body.add_child(collider)
	add_child(floor_body)
	player = load("res://Player/Player.tscn").instantiate()
	add_child(player)
	player.set_physics_process(false)
	player.DashHitstopTime = 0.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	for direction in [-1.0, 1.0]:
		begin(325 * direction)
		var state := player.movement.movement_state
		check(state.ultraDashEligible, "high-speed airborne diagonal qualifies")
		player.position.y = 0
		player.movement.player_collision.OnCollideV()
		check(is_equal_approx(state.Speed.x, 390 * direction), "early landing grants 1.2x")
		check(state.StateMachineState == player.StNormal, "early landing safely ends dash")
		player.movement.player_collision.OnCollideV()
		check(is_equal_approx(state.Speed.x, 390 * direction), "landing boost cannot repeat")
		state.moveX = int(direction)
		player.movement.player_move.update(1.0 / 60.0)
		check(
			is_equal_approx(state.Speed.x, 390 * direction),
			"short ground grace preserves chain speed"
		)
		state.ultraGroundGraceTimer = 0
		player.movement.player_move.update(1.0 / 60.0)
		check(absf(state.Speed.x) < 390, "ordinary drag resumes after grace")
		begin(325 * direction)
		state = player.movement.movement_state
		player.movement.player_dash.DashEnd()
		state.StateMachineState = player.StNormal
		state.jump_pressed = true
		state.moveX = int(direction)
		state.onGround = true
		player.position.y = 0
		player.movement._normal_update(1.0 / 60.0)
		check(
			absf(state.Speed.x) >= 390,
			"buffered jump keeps boost instead of resetting to hyper speed"
		)
		check(
			state.Speed.y < 0 and not state.jump_pressed,
			"buffered jump launches and consumes buffer"
		)
		begin(390 * direction)
		state = player.movement.movement_state
		player.position.y = 0
		player.movement.player_collision.OnCollideV()
		check(is_equal_approx(state.Speed.x, 468 * direction), "next chain landing compounds")
	begin(325, false)
	var state := player.movement.movement_state
	player.position.y = 0
	player.movement.player_collision.OnCollideV()
	check(state.StateMachineState == player.StDash, "toggle restores original early landing state")
	player.movement.player_dash.DashEnd()
	check(
		is_equal_approx(state.Speed.x, player.EndDashSpeed),
		"toggle restores original dash-end speed loss"
	)
	begin(90)
	state = player.movement.movement_state
	check(not state.ultraDashEligible, "ordinary wavedash does not become assisted ultra")
	state.Ducking = true
	state.Facing = 1
	player.movement.player_super_jump.SuperJump()
	check(is_equal_approx(state.Speed.x, 325), "ordinary hyper remains 325")
	begin(325)
	state = player.movement.movement_state
	state.DashDir = Vector2.RIGHT
	player.movement.player_dash.DashEnd()
	check(
		is_equal_approx(state.Speed.x, player.EndDashSpeed), "horizontal dash still ends normally"
	)
	Input.action_press("RIGHT")
	Input.action_press("DOWN")
	for height in [8.0, 32.0]:
		begin(325)
		player.position.y = -height
		state = player.movement.movement_state
		var jumped := false
		for frame in range(60):
			if player.position.y > -8.0 and state.Speed.y > 0:
				state.jump_buffer_timer = 0.1
			player.movement.update(1.0 / 60.0)
			if state.Speed.y < 0 and not state.ultraDashEligible:
				jumped = true
				break
		check(
			jumped and state.Speed.x > 325,
			"real movement loop accepts buffered ultra from height " + str(height)
		)
	Input.action_release("RIGHT")
	Input.action_release("DOWN")
	player.queue_free()
	await get_tree().process_frame
	print("ULTRA ASSIST COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
