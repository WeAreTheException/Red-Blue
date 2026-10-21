extends Node

const DT: float = 1.0 / 60.0
var player: PlayerRoot
var metrics: Dictionary = {}


func _ready() -> void:
	call_deferred("run")


func reset_player() -> void:
	for action in ["LEFT", "RIGHT", "UP", "DOWN", "JUMP", "DASH", "GRAB"]:
		Input.action_release(action)
	player.global_position = Vector2.ZERO
	player.movement.reset_movement()
	player.movement.update(DT)


func tick() -> void:
	player.movement.update(DT)


func jump_probe(hold_frames: int) -> Dictionary:
	reset_player()
	Input.action_press("JUMP")
	var apex: float = 0.0
	var frames: int = 0
	for i in range(120):
		if i == hold_frames:
			Input.action_release("JUMP")
		tick()
		apex = minf(apex, player.position.y)
		frames = i + 1
		if i > 1 and player.movement.movement_state.onGround:
			break
	return {"height": snappedf(-apex, 0.001), "air_frames": frames}


func run() -> void:
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 2
	var floor_shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(4000, 16)
	floor_shape.shape = rectangle
	floor_shape.position.y = 8
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	player = load("res://Player/Player.tscn").instantiate() as PlayerRoot
	# Keep the historical golden comparison independent of scene tuning.
	player.MaxRun = 90.0
	player.AirMult = 0.65
	add_child(player)
	player.set_physics_process(false)
	player.get_node("SFX/Dash").stream = null
	await get_tree().physics_frame
	await get_tree().physics_frame
	metrics["held_jump"] = jump_probe(120)
	metrics["short_jump"] = jump_probe(6)
	reset_player()
	Input.action_press("RIGHT")
	for i in range(30):
		tick()
	metrics["run_distance_30_frames"] = snappedf(player.position.x, 0.001)
	metrics["run_speed"] = player.movement.movement_state.Speed.x
	var start_x := player.position.x
	Input.action_release("RIGHT")
	for i in range(30):
		tick()
	metrics["stop_distance"] = snappedf(player.position.x - start_x, 0.001)
	reset_player()
	player.global_position.y = -100
	Input.action_press("DASH")
	tick()
	await get_tree().create_timer(0.06, true, false, true).timeout
	for i in range(8):
		tick()
	metrics["dash_distance_8_frames"] = snappedf(player.position.x, 0.001)
	metrics["dash_end_speed"] = player.movement.movement_state.Speed.x
	print("MOVEMENT_METRICS ", JSON.stringify(metrics))
	var baseline = JSON.parse_string(
		FileAccess.get_file_as_string("res://Tests/MovementBaseline.json")
	)
	var matches: bool = same_metrics(metrics, baseline)
	if not matches:
		push_error("Movement feel changed: " + JSON.stringify(metrics))
	else:
		print("MOVEMENT BASELINE PASS")
	reset_player()
	player.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(0 if matches else 1)


func same_metrics(actual: Dictionary, expected: Dictionary) -> bool:
	if actual.size() != expected.size():
		return false
	for key in expected:
		if not actual.has(key):
			return false
		if expected[key] is Dictionary:
			if not same_metrics(actual[key], expected[key]):
				return false
		elif absf(float(actual[key]) - float(expected[key])) > 0.001:
			return false
	return true
