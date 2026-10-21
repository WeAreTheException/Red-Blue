extends Node
const DT := 1.0 / 60.0
var player: PlayerRoot
var fixture: Node2D
var results: Dictionary = {}


func _ready() -> void:
	get_tree().create_timer(30.0, true, false, true).timeout.connect(
		func():
			push_error("Dash tech probe timed out")
			get_tree().quit(1)
	)
	call_deferred("run")


func run() -> void:
	for height in [0, 8, 12, 16, 20, 24]:
		for jump_frame in range(10):
			for action in ["RIGHT", "DOWN", "JUMP", "DASH"]:
				Input.action_release(action)
			if is_instance_valid(fixture):
				fixture.queue_free()
				await get_tree().process_frame
			fixture = Node2D.new()
			add_child(fixture)
			var floor_body := StaticBody2D.new()
			floor_body.collision_layer = 2
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(2000, 16)
			shape.shape = rect
			shape.position.y = 8
			floor_body.add_child(shape)
			fixture.add_child(floor_body)
			player = load("res://Player/Player.tscn").instantiate() as PlayerRoot
			player.position.y = -height
			fixture.add_child(player)
			player.set_physics_process(false)
			player.get_node("SFX/Dash").stream = null
			await get_tree().physics_frame
			Input.action_press("RIGHT")
			Input.action_press("DOWN")
			Input.action_press("DASH")
			if jump_frame == 0:
				Input.action_press("JUMP")
			player.movement.update(DT)
			await get_tree().create_timer(0.06, true, false, true).timeout
			for frame in range(1, 15):
				if frame == jump_frame:
					Input.action_press("JUMP")
				player.movement.update(DT)
				var state := player.movement.movement_state
				if state.movement_phase in [&"HYPER JUMP", &"SUPER JUMP", &"WAVEDASH"]:
					results[str(height) + ":" + str(jump_frame)] = {
						"phase": String(state.movement_phase),
						"x": state.Speed.x,
						"y": state.Speed.y,
						"dashes": state.Dashes
					}
					break
	print("DASH_TECH_RESULTS ", JSON.stringify(results))
	var baseline = JSON.parse_string(
		FileAccess.get_file_as_string("res://Tests/MovementDashTechBaseline.json")
	)
	var failures := 0
	for pattern in baseline:
		if not results.has(pattern):
			failures += 1
			push_error("Lost dash technique: " + pattern)
			continue
		var actual: Dictionary = results[pattern]
		var expected: Dictionary = baseline[pattern]
		if (
			actual.phase != expected.phase
			or int(actual.dashes) != int(expected.dashes)
			or absf(actual.x - expected.x) > 0.001
			or absf(actual.y - expected.y) > 0.001
		):
			failures += 1
			push_error("Changed dash technique: " + pattern)
	print("DASH TECH COMPLETE patterns=60 preserved=", baseline.size(), " failures=", failures)
	fixture.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(1 if failures else 0)
