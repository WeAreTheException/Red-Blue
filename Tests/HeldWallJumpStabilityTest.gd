extends Node
var cases: int = 0
var checks: int = 0
var failures: int = 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("HELD WALL STABILITY: " + message)


func _ready() -> void:
	call_deferred("run")


func run() -> void:
	var room: Node2D = load("res://Levels/BirthPlace.tscn").instantiate()
	add_child(room)
	var player := room.get_node("Player3") as PlayerRoot
	player.set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var starts: Array[Vector3] = []
	for x in [-148.0, 312.0, -59.0, -29.0, -123.0, -93.0, -147.0, -117.0]:
		for y in [-58.0, -40.0, -10.0, 5.0, 20.0, 30.0, 40.0, 60.0]:
			for direction in [-1, 1]:
				starts.append(Vector3(x, y, direction))
	var reported := 0
	for start in starts:
		for a in ["LEFT", "RIGHT", "UP", "DOWN", "GRAB", "JUMP", "DASH"]:
			Input.action_release(a)
		player.global_position = Vector2(start.x, start.y)
		player.movement.reset_movement()
		var state := player.movement.movement_state
		state.Facing = int(start.z)
		if player.movement.player_collision.solid_at(Vector2.ZERO):
			continue
		if not player.movement.player_collision.WallJumpCheck(int(start.z)):
			continue
		cases += 1
		Input.action_press("UP")
		Input.action_press("JUMP")
		var trace: Array = []
		var reversals := 0
		var last_dx := 0.0
		var last_dy := 0.0
		var vertical_reversals := 0
		var previous: Vector2 = player.position
		for i in range(55):
			player.movement.update(1.0 / 60.0)
			var delta: Vector2 = player.position - previous
			if absf(delta.x) > 0.001 and absf(last_dx) > 0.001 and delta.x * last_dx < 0.0:
				reversals += 1
			if absf(delta.y) > 0.001 and absf(last_dy) > 0.001 and delta.y * last_dy < 0.0:
				vertical_reversals += 1
			if absf(delta.x) > 0.001:
				last_dx = delta.x
			if absf(delta.y) > 0.001:
				last_dy = delta.y
			trace.append(
				[
					i,
					player.position.x,
					player.position.y,
					state.Speed.x,
					state.Speed.y,
					state.varJumpTimer,
					state.StateMachineState,
					player.movement.player_collision.xRemainder,
					player.movement.player_collision.yRemainder
				]
			)
			previous = player.position
		check(reversals == 0, "no sideways oscillation with jump + up held at " + str(start))
		check(vertical_reversals <= 1, "one smooth rise and fall at " + str(start))
		if reversals > 0 or vertical_reversals > 1:
			print(
				"HELD WALL start=",
				start,
				" reversals=",
				reversals,
				" vertical_reversals=",
				vertical_reversals,
				" trace=",
				JSON.stringify(trace)
			)
			reported += 1
	# Half-pixel remainders are valid state and must survive zero-motion ticks.
	for sign_value in [1, -1]:
		player.position = Vector2(0, -40)
		player.movement.reset_movement()
		var collision := player.movement.player_collision
		collision.xRemainder = 0.5 * sign_value
		collision.yRemainder = 0.5 * sign_value
		var start := player.position
		for i in range(60):
			collision.MoveH(0.0)
			collision.MoveV(0.0)
		check(player.position == start, "zero movement never consumes half-pixel remainders")
		check(
			collision.xRemainder == 0.5 * sign_value and collision.yRemainder == 0.5 * sign_value,
			"fractional motion retained for next actual move"
		)
		collision.MoveH(0.25 * sign_value)
		collision.MoveV(0.25 * sign_value)
		check(
			player.position.is_equal_approx(start + Vector2.ONE * sign_value),
			"next movement still uses retained fractions"
		)
	print("HELD WALL STABILITY COMPLETE cases=", cases, " checks=", checks, " failures=", failures)
	for a in ["LEFT", "RIGHT", "UP", "DOWN", "GRAB", "JUMP", "DASH"]:
		Input.action_release(a)
	room.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if failures else 0)
