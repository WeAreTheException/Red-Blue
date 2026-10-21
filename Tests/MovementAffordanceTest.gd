extends Node

const DT: float = 1.0 / 60.0
var fixture: Node2D
var player: PlayerRoot
var failures: int = 0
var checks: int = 0
var jumps: int = 0
var dashes: int = 0
var wall_jumps: int = 0


func _ready() -> void:
	PlayerEvents.jumped.connect(
		func(who):
			if who == player:
				jumps += 1
	)
	PlayerEvents.dashed.connect(
		func(who):
			if who == player:
				dashes += 1
	)
	PlayerEvents.wall_jumped.connect(
		func(who):
			if who == player:
				wall_jumps += 1
	)
	get_tree().create_timer(30.0, true, false, true).timeout.connect(
		func():
			push_error("Affordance tests timed out")
			get_tree().quit(1)
	)
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("AFFORDANCE: " + message)


func body(center: Vector2, size: Vector2, moving: bool = false) -> StaticBody2D:
	var result := AnimatableBody2D.new() if moving else StaticBody2D.new()
	if result is AnimatableBody2D:
		result.sync_to_physics = false
	result.collision_layer = 2
	result.collision_mask = 0
	result.position = center
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	shape.shape = rectangle
	result.add_child(shape)
	fixture.add_child(result)
	return result


func fresh(with_floor: bool = true) -> void:
	for action in ["LEFT", "RIGHT", "UP", "DOWN", "JUMP", "DASH", "GRAB"]:
		Input.action_release(action)
	if is_instance_valid(fixture):
		fixture.queue_free()
		await get_tree().process_frame
	fixture = Node2D.new()
	add_child(fixture)
	if with_floor:
		body(Vector2(0, 8), Vector2(1000, 16))
	player = load("res://Player/Player.tscn").instantiate() as PlayerRoot
	fixture.add_child(player)
	player.set_physics_process(false)
	player.get_node("SFX/Dash").stream = null
	jumps = 0
	dashes = 0
	wall_jumps = 0
	await get_tree().physics_frame
	await get_tree().physics_frame
	tick()


func tick(count: int = 1) -> void:
	for i in range(count):
		player.movement.update(DT)


func run() -> void:
	await input_checks()
	await corner_checks()
	await posture_checks()
	await ledge_checks()
	await platform_checks()
	await extra_checks()
	await additional_posture_checks()
	await grounded_diagonal_dash_jump_checks()
	await continuous_climb_checks()
	for action in ["LEFT", "RIGHT", "UP", "DOWN", "JUMP", "DASH", "GRAB"]:
		Input.action_release(action)
	fixture.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("AFFORDANCE COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)


func input_checks() -> void:
	await fresh()
	player.position.y = -3
	player.movement.movement_state.Speed.y = 90
	Input.action_press("JUMP")
	tick()
	Input.action_release("JUMP")
	tick(5)
	check(jumps == 1 and player.movement.movement_state.Speed.y < 0, "early jump survives landing")
	await fresh()
	player.position.y = -100
	player.movement.movement_state.jumpGraceTimer = 0
	Input.action_press("JUMP")
	tick()
	Input.action_release("JUMP")
	tick(90)
	check(jumps == 0, "expired jump cannot trigger a much later landing")
	await fresh()
	Input.action_press("JUMP")
	tick(100)
	check(jumps == 1, "held jump fires once across landing")
	await fresh()
	var tap := InputEventAction.new()
	tap.action = "JUMP"
	tap.pressed = true
	player._input(tap)
	tap.pressed = false
	player._input(tap)
	tick()
	check(jumps == 1, "press and release between physics ticks is captured")
	check(
		not player.movement.movement_state.jump_check, "buffered tap does not pretend jump is held"
	)
	await fresh()
	player.position.x = 800
	Input.action_press("JUMP")
	tick()
	check(jumps == 1, "existing coyote jump remains available")
	await fresh()
	player.movement.movement_state.dashCooldownTimer = 0.05
	Input.action_press("DASH")
	tick()
	Input.action_release("DASH")
	tick(3)
	check(dashes == 1, "dash press survives the end of cooldown")
	await get_tree().create_timer(0.07, true, false, true).timeout
	tick(30)
	check(dashes == 1, "consumed dash does not repeat after refill")
	await fresh()
	Input.action_press("DOWN")
	Input.action_press("RIGHT")
	Input.action_press("DASH")
	Input.action_press("JUMP")
	tick()
	await get_tree().create_timer(0.07, true, false, true).timeout
	tick()
	var state := player.movement.movement_state
	check(state.movement_phase == &"HYPER JUMP", "same-frame dash and jump still hyper")
	check(
		is_equal_approx(state.Speed.x, 325.0) and is_equal_approx(state.Speed.y, -55.0),
		"hyper tuning is preserved"
	)
	check(not state.jump_pressed and state.jump_buffer_timer == 0, "hyper consumes jump once")
	await fresh()
	Input.action_press("JUMP")
	tick()
	player.get_node("Respawn").respawn()
	tick()
	check(jumps == 1, "respawning with held jump does not invent a new press")


func corner_checks() -> void:
	for side in [-1, 1]:
		await fresh(false)
		player.position = Vector2.ZERO
		body(Vector2(side * 13.5, -15), Vector2(21, 8))
		await get_tree().physics_frame
		var state := player.movement.movement_state
		state.Speed = Vector2(0, -110)
		state.varJumpTimer = player.VarJumpTime
		player.movement.player_collision.MoveVExact(-4)
		check(
			player.position.x * side < -0.5 and player.position.y < -2,
			"ceiling corner corrects " + str(side)
		)
		check(state.Speed.y == -110, "ceiling correction retains upward speed " + str(side))
		await fresh(false)
		player.position = Vector2.ZERO
		body(Vector2(side * 14, 9), Vector2(20, 20))
		await get_tree().physics_frame
		state = player.movement.movement_state
		state.StateMachineState = player.StDash
		state.Speed = Vector2(side * 240, 0)
		player.movement.player_collision.MoveHExact(side * 5)
		check(
			player.position.y < -0.5 and player.position.x * side > 2,
			"horizontal dash corner corrects and continues " + str(side)
		)
		check(absf(state.Speed.x) == 240, "dash correction retains speed " + str(side))
	await fresh(false)
	player.position = Vector2.ZERO
	body(Vector2(0, -15), Vector2(80, 8))
	await get_tree().physics_frame
	player.movement.movement_state.Speed.y = -110
	player.movement.player_collision.MoveVExact(-3)
	check(
		player.movement.movement_state.Speed.y == 0 and absf(player.position.x) < 0.1,
		"wide ceiling blocks correction"
	)
	await fresh(false)
	player.position = Vector2.ZERO
	body(Vector2(16, 0), Vector2(20, 100))
	await get_tree().physics_frame
	check(player.movement.player_collision.WallJumpCheck(1), "wall jump still reaches three pixels")
	check(
		not player.movement.player_collision.wall_contact(1, player.WallSlideCheckDist),
		"wall slide requires closer contact"
	)
	Input.action_press("RIGHT")
	player.movement.movement_state.Speed.y = 60
	tick()
	check(player.movement.movement_state.wallSlideDir == 0, "no wall slide across an air gap")


func posture_checks() -> void:
	await fresh()
	var other := load("res://Player/Player.tscn").instantiate() as PlayerRoot
	other.position.x = 200
	fixture.add_child(other)
	other.set_physics_process(false)
	Input.action_press("DOWN")
	tick()
	var shape := player.get_node("CollisionShape2D") as CollisionShape2D
	check(
		player.movement.movement_state.Ducking and shape.shape.size.y == 6,
		"duck changes actual collider"
	)
	check(is_equal_approx(shape.position.y + shape.shape.size.y * 0.5, 0), "duck keeps feet fixed")
	check(
		other.get_node("CollisionShape2D").shape.size.y == 11,
		"duck collider is private to each instance"
	)
	body(Vector2(0, -11), Vector2(40, 8))
	await get_tree().physics_frame
	Input.action_release("DOWN")
	tick()
	check(
		player.movement.movement_state.Ducking and shape.shape.size.y == 6,
		"low ceiling prevents standing"
	)
	Input.action_press("JUMP")
	tick()
	check(jumps == 0, "jump cannot force standing into ceiling")
	Input.action_release("JUMP")
	player.position.x = 100
	tick()
	check(
		not player.movement.movement_state.Ducking and shape.shape.size.y == 11,
		"standing restores after clearing tunnel"
	)
	player.movement.player_posture.set_ducking(true)
	player.movement.reset_movement()
	check(
		shape.shape.size.y == 11 and not player.movement.movement_state.Ducking,
		"respawn/reset restores normal collider"
	)


func ledge_checks() -> void:
	await fresh(false)
	player.position = Vector2.ZERO
	var wall := body(Vector2(14, 14), Vector2(20, 40))
	await get_tree().physics_frame
	var grab := player.movement.player_grab
	grab.climb_dir = 1
	check(grab._slip_check(), "ledge probes clear when both hands are above wall")
	wall.position.y = 12
	await get_tree().physics_frame
	check(not grab._slip_check(), "one supported hand prevents early ledge hop")
	wall.position.y = 13
	await get_tree().physics_frame
	player.movement.movement_state.Facing = 1
	grab._climb_hop()
	check(player.movement.movement_state.Speed.x == 0, "ledge hop waits for body clearance")
	grab.update_hop()
	check(player.movement.movement_state.Speed.x == 0, "ledge hop does not push into wall")
	player.position.y = -14
	grab.update_hop()
	check(
		player.movement.movement_state.Speed.x == 100,
		"ledge hop releases horizontal speed above wall"
	)


func platform_checks() -> void:
	await fresh(false)
	player.position = Vector2.ZERO
	var platform := body(Vector2(0, 8), Vector2(120, 16), true)
	await get_tree().physics_frame
	tick()
	var before := player.position
	platform.position.x += 2
	await get_tree().physics_frame
	tick()
	check(
		absf(player.position.x - before.x - 2) < 0.2, "moving platform carries player horizontally"
	)
	check(
		is_equal_approx(player.movement.player_platform.lift_boost.x, 120),
		"platform movement records velocity"
	)
	before = player.position
	platform.position.y -= 2
	await get_tree().physics_frame
	tick()
	check(absf(player.position.y - before.y + 2) < 0.2, "rising platform carries exactly once")
	check(
		is_equal_approx(player.movement.player_platform.lift_boost.y, -120),
		"rising platform supplies upward lift"
	)
	Input.action_press("JUMP")
	tick()
	check(
		is_equal_approx(player.movement.movement_state.Speed.y, -230),
		"jump inherits upward platform velocity"
	)
	Input.action_release("JUMP")
	tick(10)
	check(player.movement.player_platform.lift_boost == Vector2.ZERO, "platform lift grace expires")
	await fresh(false)
	player.position = Vector2.ZERO
	platform = body(Vector2(0, 8), Vector2(120, 16), true)
	await get_tree().physics_frame
	tick()
	platform.position += Vector2(10, -10)
	await get_tree().physics_frame
	tick()
	check(
		player.movement.player_platform.lift_boost == Vector2(250, -130),
		"platform lift caps extreme speeds"
	)
	player.movement.player_jump.Jump()
	check(
		player.movement.movement_state.Speed == Vector2(250, -240),
		"capped platform boost adds to jump"
	)
	await fresh(false)
	player.position = Vector2.ZERO
	platform = body(Vector2(0, 8), Vector2(120, 16), true)
	await get_tree().physics_frame
	tick()
	before = player.position
	platform.position.y += 2
	await get_tree().physics_frame
	tick()
	check(
		absf(player.position.y - before.y - 2) < 0.2, "descending platform carries player downward"
	)
	player.movement.player_jump.Jump()
	check(
		player.movement.movement_state.Speed.y == -110, "descending platform does not weaken jump"
	)
	await fresh()
	player.movement.movement_state.LiftBoost = Vector2(0, -30)
	player.movement.player_platform.remember_velocity(Vector2(20, -50))
	player.movement.player_jump.Jump()
	check(
		player.movement.movement_state.Speed == Vector2(20, -190),
		"platform boost coexists with color ejection boost"
	)
	player.movement.player_platform.reset()
	check(
		player.movement.movement_state.LiftBoost == Vector2(0, -30),
		"platform reset preserves separately owned color boost"
	)


func extra_checks() -> void:
	# A wall jump, spring bounce, and color-ejection path all consume the same buffer.
	for side in [-1, 1]:
		await fresh(false)
		player.position = Vector2.ZERO
		body(Vector2(side * 14, 0), Vector2(20, 100))
		await get_tree().physics_frame
		Input.action_press("JUMP")
		tick()
		check(
			wall_jumps == 1 and signf(player.movement.movement_state.Speed.x) == -side,
			"wall jump fires toward free space " + str(side)
		)
		tick(3)
		check(wall_jumps == 1, "wall jump consumes held press " + str(side))
	await fresh()
	player.movement.movement_state.jump_buffer_timer = 0.1
	player.movement.movement_state.jump_pressed = true
	player.movement.player_bounce.Bounce()
	check(
		(
			player.movement.movement_state.jump_buffer_timer == 0
			and not player.movement.movement_state.jump_pressed
		),
		"spring consumes buffered jump"
	)
	player.movement.movement_state.jump_buffer_timer = 0.1
	player.get_ejection_bridge()._refresh_jump_input_memory()
	check(
		player.movement.movement_state.jump_buffer_timer == 0,
		"color ejection clears consumed shared input"
	)
	await fresh()
	player.position.y = -3
	player.movement.movement_state.Dashes = 0
	player.movement.movement_state.Speed.y = 90
	Input.action_press("DASH")
	tick()
	Input.action_release("DASH")
	tick(3)
	check(dashes == 1, "dash buffer survives landing and refill")
	await get_tree().create_timer(0.07, true, false, true).timeout
	await fresh(false)
	player.position = Vector2.ZERO
	var platform := body(Vector2(0, 8), Vector2(120, 16), true)
	await get_tree().physics_frame
	tick()
	platform.position.y -= 2
	await get_tree().physics_frame
	tick()
	player.position.x = 200
	tick()
	check(
		player.movement.movement_state.Speed.y < 0,
		"walking off a rising platform retains upward motion"
	)
	check(
		is_equal_approx(player.movement.player_platform.lift_boost.y, -120),
		"lift remains briefly after leaving platform"
	)
	tick(8)
	check(
		player.movement.player_platform.lift_boost == Vector2.ZERO,
		"old lift cannot affect later jumps"
	)
	await fresh(false)
	player.position = Vector2.ZERO
	var conveyor := body(Vector2(0, 8), Vector2(120, 16))
	conveyor.constant_linear_velocity = Vector2(60, 0)
	await get_tree().physics_frame
	tick()
	var start_x := player.position.x
	tick()
	check(
		absf(player.position.x - start_x - 1) < 0.1,
		"conveyor surface carries without transform movement"
	)
	player.movement.player_jump.Jump()
	check(player.movement.movement_state.Speed.x == 60, "conveyor momentum transfers into jump")
	await fresh(false)
	player.position = Vector2.ZERO
	platform = body(Vector2(0, 8), Vector2(120, 16), true)
	body(Vector2(18, -20), Vector2(20, 40))
	await get_tree().physics_frame
	tick()
	platform.position.x += 10
	await get_tree().physics_frame
	tick()
	check(player.position.x < 4.1, "platform carry cannot move player through another wall")
	platform.queue_free()
	await get_tree().process_frame
	tick()
	check(
		not is_instance_valid(player.movement.player_platform.support),
		"deleted support is released safely"
	)
	await fresh(false)
	player.position = Vector2.ZERO
	var one_way := body(Vector2(0, 8), Vector2(120, 16))
	one_way.get_child(0).one_way_collision = true
	await get_tree().physics_frame
	tick()
	check(
		player.movement.movement_state.onGround, "one-way platform still supports player from above"
	)
	check(
		not player.movement.player_collision.solid_at(Vector2(0, 2)),
		"solid overlap probes distinguish one-way surfaces"
	)


func additional_posture_checks() -> void:
	await fresh()
	Input.action_press("DOWN")
	Input.action_press("JUMP")
	tick()
	check(
		jumps == 1 and not player.movement.movement_state.Ducking,
		"normal jump stands immediately when headroom permits"
	)
	check(
		player.get_node("CollisionShape2D").shape.size.y == 11,
		"normal jump immediately uses standing collider"
	)
	await fresh(false)
	player.position = Vector2.ZERO
	var wall := body(Vector2(14, 13), Vector2(20, 40), true)
	await get_tree().physics_frame
	var grab := player.movement.player_grab
	grab.climb_dir = 1
	player.movement.movement_state.Facing = 1
	grab._climb_hop()
	var before := player.position
	wall.position.x -= 2
	await get_tree().physics_frame
	grab.update_hop()
	check(
		absf(player.position.x - before.x + 2) < 0.2,
		"pending ledge hop follows moving wall without double recovery"
	)
	player.movement.player_bounce.Bounce()
	check(grab._hop_wait_direction == 0, "spring cancels a pending ledge hop")


func grounded_diagonal_dash_jump_checks() -> void:
	for horizontal in ["LEFT", "RIGHT"]:
		var side := -1.0 if horizontal == "LEFT" else 1.0
		await fresh()
		Input.action_press(horizontal)
		Input.action_press("UP")
		Input.action_press("DASH")
		Input.action_press("JUMP")
		tick()
		await get_tree().create_timer(0.07, true, false, true).timeout
		tick()
		var state := player.movement.movement_state
		check(
			state.movement_phase == &"SUPER JUMP",
			"grounded up-diagonal dash+jump super jumps " + horizontal
		)
		check(
			(
				is_equal_approx(state.Speed.x, side * player.SuperJumpH)
				and is_equal_approx(state.Speed.y, player.JumpSpeed)
			),
			"diagonal super jump keeps normal super jump speed " + horizontal
		)
		check(
			not state.jump_pressed and state.jump_buffer_timer == 0,
			"diagonal super jump consumes jump " + horizontal
		)
		await fresh()
		Input.action_press(horizontal)
		Input.action_press("UP")
		Input.action_press("DASH")
		tick()
		await get_tree().create_timer(0.07, true, false, true).timeout
		tick()
		check(
			player.movement.movement_state.DashDir.y < 0,
			"grounded diagonal dash without jump keeps its aim " + horizontal
		)
		await fresh(false)
		player.position.y = -50
		player.movement.movement_state.jumpGraceTimer = 0
		Input.action_press(horizontal)
		Input.action_press("UP")
		Input.action_press("DASH")
		Input.action_press("JUMP")
		tick()
		await get_tree().create_timer(0.07, true, false, true).timeout
		tick()
		check(
			(
				player.movement.movement_state.DashDir.y < 0
				and player.movement.movement_state.StateMachineState == player.StDash
			),
			"airborne diagonal dash+jump keeps its aim " + horizontal
		)
	await fresh()
	Input.action_press("UP")
	Input.action_press("DASH")
	Input.action_press("JUMP")
	tick()
	await get_tree().create_timer(0.07, true, false, true).timeout
	tick()
	check(
		player.movement.movement_state.DashDir == Vector2.UP,
		"pure vertical dash+jump remains vertical"
	)


func continuous_climb_checks() -> void:
	for horizontal in ["LEFT", "RIGHT"]:
		var side := -1 if horizontal == "LEFT" else 1
		await fresh(false)
		player.position = Vector2(-side * 0.08, 0)
		body(Vector2(side * 14, -100), Vector2(20, 400))
		await get_tree().physics_frame
		Input.action_press(horizontal)
		Input.action_press("GRAB")
		Input.action_press("UP")
		tick(10)
		var start_y := player.position.y
		var exits := 0
		var stalls := 0
		for frame in range(60):
			var before := player.position.y
			tick()
			if player.movement.movement_state.StateMachineState != player.StClimb:
				exits += 1
			if player.position.y >= before - 0.001:
				stalls += 1
		check(exits == 0, "continuous wall climb does not repeatedly hop/regrab " + horizontal)
		check(
			stalls <= 16 and absf(start_y - player.position.y - 45) < 2,
			"continuous climb keeps configured speed " + horizontal
		)
