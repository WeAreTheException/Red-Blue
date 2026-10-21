extends Node
const DT := 1.0 / 60.0
var fixture: Node2D
var player: PlayerRoot
var checks: int = 0
var failures: int = 0
var launches: int = 0
var launch_speed: Vector2


func _ready() -> void:
	PlayerEvents.hyper_wall_jumped.connect(
		func(who):
			if who == player:
				launches += 1
				launch_speed = player.movement.movement_state.Speed
	)
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("HYPER WALL: " + message)


func fresh(direction: int, tiled: bool, grounded: bool = false, wall: bool = true) -> void:
	for action in ["LEFT", "RIGHT", "UP", "DOWN", "JUMP", "DASH", "GRAB"]:
		Input.action_release(action)
	if is_instance_valid(fixture):
		fixture.queue_free()
		await get_tree().process_frame
	fixture = Node2D.new()
	add_child(fixture)
	if wall:
		if tiled:
			var terrain := TileMapLayer.new()
			terrain.position = Vector2(4 if direction == 1 else -20, -256)
			terrain.tile_set = load("res://Environment/Tiles/SolidTerrain.tres")
			fixture.add_child(terrain)
			for x in range(2):
				for y in range(64):
					terrain.set_cell(Vector2i(x, y), 0, Vector2i.ZERO)
			terrain.update_internals()
		else:
			body(Vector2(direction * 12, -100), Vector2(16, 400))
	if grounded:
		body(Vector2(0, 8), Vector2(2000, 16))
	player = load("res://Player/Player.tscn").instantiate()
	player.position = Vector2(0, 0 if grounded else -32)
	fixture.add_child(player)
	player.set_physics_process(false)
	player.DashHitstopTime = 0.0
	player.movement.movement_state.Facing = direction
	launches = 0
	await get_tree().physics_frame
	await get_tree().physics_frame


func body(at: Vector2, size: Vector2) -> void:
	var solid := StaticBody2D.new()
	solid.collision_layer = 2
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collider.shape = shape
	solid.position = at
	solid.add_child(collider)
	fixture.add_child(solid)


func run() -> void:
	for direction in [1, -1]:
		for tiled in [false, true]:
			for delay in [0, 2, 5]:
				await fresh(direction, tiled)
				Input.action_press("UP")
				Input.action_press("RIGHT" if direction == 1 else "LEFT")
				Input.action_press("DASH")
				for i in range(12):
					if i == delay:
						Input.action_press("JUMP")
					player.movement.update(DT)
					if launches > 0:
						break
				var label := "direction=%s tiles=%s delay=%s" % [direction, tiled, delay]
				check(launches == 1, "launches once: " + label)
				check(
					launch_speed.is_equal_approx(
						Vector2(-direction * player.HyperWallJumpH, player.HyperWallJumpSpeed)
					),
					"high narrow launch: " + label
				)
				check(player.movement.movement_state.Dashes == 0, "uses dash charge: " + label)
				check(
					not player.movement.movement_state.jump_pressed,
					"consumes jump buffer: " + label
				)
		await fresh(direction, true, true)
		Input.action_press("UP")
		Input.action_press("RIGHT" if direction == 1 else "LEFT")
		Input.action_press("DASH")
		Input.action_press("JUMP")
		for i in range(6):
			player.movement.update(DT)
			if launches > 0:
				break
		check(launches == 1, "grounded diagonal dash+jump at wall selects wall hyper")
		check(launch_speed.x * direction < 0, "grounded launch goes away from wall")
		await fresh(direction, true)
		Input.action_press("GRAB")
		Input.action_press("UP")
		Input.action_press("RIGHT" if direction == 1 else "LEFT")
		Input.action_press("DASH")
		Input.action_press("JUMP")
		for i in range(8):
			player.movement.update(DT)
			if launches > 0:
				break
		check(launches == 1, "dash+jump works while holding grab on wall")
		for grounded in [false, true]:
			await fresh(direction, false, grounded)
			var state := player.movement.movement_state
			state.StateMachineState = player.StDash
			state.jump_pressed = true
			state.DashDir = Vector2(direction, -1).normalized()
			check(
				player.movement.player_wall_jump.TryDashWallJump(), "direct dash wall jump accepted"
			)
			check(launches == 1, "diagonal toward wall selects hyper")
		await fresh(direction, false)
		var state := player.movement.movement_state
		state.jump_pressed = true
		state.DashDir = Vector2.UP
		player.movement.player_wall_jump.TryDashWallJump()
		check(
			state.Speed.is_equal_approx(
				Vector2(-direction * player.SuperWallJumpH, player.SuperWallJumpSpeed)
			),
			"straight-up super wall jump unchanged"
		)
		state.jump_pressed = true
		state.DashDir = Vector2(direction, 1).normalized()
		player.movement.player_wall_jump.TryDashWallJump()
		check(
			state.Speed.is_equal_approx(
				Vector2(-direction * player.WallJumpHSpeed, player.JumpSpeed)
			),
			"down diagonal normal wall jump unchanged"
		)
		state.jump_pressed = true
		state.DashDir = Vector2(-direction, -1).normalized()
		check(
			not player.movement.player_wall_jump.TryHyperWallJump(),
			"aiming away from wall cannot hyper"
		)
		await fresh(direction, false, false, false)
		state = player.movement.movement_state
		state.jump_pressed = true
		state.DashDir = Vector2(direction, -1).normalized()
		check(not player.movement.player_wall_jump.TryHyperWallJump(), "wall required")
	# Measure the actual arc with the same neutral horizontal input and held jump.
	var normal := await arc(false)
	var hyper := await arc(true)
	check(hyper.x > normal.x, "hyper reaches higher than normal wall jump")
	check(hyper.y < normal.y, "hyper has less sideways travel at apex")
	var tapped := await arc(true, true)
	check(tapped.x < hyper.x, "releasing jump shortens hyper wall jump")
	print("HYPER WALL ARCS normal=", normal, " hyper=", hyper)
	fixture.queue_free()
	await get_tree().process_frame
	print("HYPER WALL COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)


func arc(hyper: bool, tap: bool = false) -> Vector2:
	await fresh(1, false)
	Input.action_press("JUMP")
	var state := player.movement.movement_state
	state._jump_was_down = true
	state.moveX = -1
	if hyper:
		player.movement.player_wall_jump.HyperWallJump(-1)
	else:
		player.movement.player_wall_jump.WallJump(-1)
	var start := player.position
	var apex := start.y
	var distance := 0.0
	for i in range(120):
		if tap and i == 4:
			Input.action_release("JUMP")
		player.movement.update(DT)
		if player.position.y < apex:
			apex = player.position.y
			distance = absf(player.position.x - start.x)
		if state.Speed.y >= 0.0:
			break
	return Vector2(start.y - apex, distance)
