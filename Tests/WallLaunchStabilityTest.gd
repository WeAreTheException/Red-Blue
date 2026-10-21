extends Node
var player: PlayerRoot
var fixture: Node2D
var samples: Array = []
var checks: int = 0
var failures: int = 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("WALL STABILITY: " + message)


func _ready() -> void:
	call_deferred("run")


func run() -> void:
	seed(1234)
	for direction in [1, -1]:
		for hyper in [true, false]:
			if is_instance_valid(fixture):
				fixture.queue_free()
				await get_tree().process_frame
			fixture = Node2D.new()
			add_child(fixture)
			var wall := StaticBody2D.new()
			wall.collision_layer = 2
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(32, 1000)
			shape.shape = rect
			shape.position = Vector2(direction * 16, -250)
			wall.add_child(shape)
			fixture.add_child(wall)
			var bounds := CameraBounds.new()
			var bounds_shape := CollisionShape2D.new()
			var bounds_rect := RectangleShape2D.new()
			bounds_rect.size = Vector2(2000, 2000)
			bounds_shape.shape = bounds_rect
			bounds.add_child(bounds_shape)
			bounds.bounds_shape = bounds_shape
			bounds.horizontal_mode = CameraBounds.HorizontalMode.FOLLOW
			bounds.vertical_mode = CameraBounds.VerticalMode.FOLLOW
			fixture.add_child(bounds)
			player = load("res://Player/Player.tscn").instantiate()
			player.position = Vector2(-direction * 4, 0)
			fixture.add_child(player)
			player.movement.movement_state.Facing = direction
			await get_tree().physics_frame
			var follow := (
				get_tree().get_first_node_in_group(CameraFollow.CAMERA_FOLLOW_GROUP) as CameraFollow
			)
			follow.snap_to_player()
			var camera := follow.camera as CameraShake
			camera._current_offset = Vector2.ZERO
			camera._time_left = 0.0
			Input.action_press("UP")
			if hyper:
				Input.action_press("RIGHT" if direction == 1 else "LEFT")
			Input.action_press("DASH")
			Input.action_press("JUMP")
			for i in range(20):
				await get_tree().physics_frame
				if player.movement.movement_state.Speed.x * direction < 0.0:
					break
			for action in ["LEFT", "RIGHT", "DASH", "JUMP"]:
				Input.action_release(action)
			var trace: Array = []
			for i in range(40):
				await get_tree().physics_frame
				trace.append(
					[
						i,
						player.position.x,
						player.position.y,
						player.velocity.x,
						player.velocity.y,
						camera.global_position.x,
						camera.global_position.y,
						camera.offset.x,
						camera.offset.y,
						player.movement.movement_state.moveX
					]
				)
			var monotonic := true
			var no_shake := true
			for j in range(trace.size()):
				no_shake = no_shake and absf(trace[j][7]) + absf(trace[j][8]) < 0.001
				if j > 0:
					monotonic = monotonic and (trace[j][1] - trace[j - 1][1]) * direction <= 0.001
			check(monotonic, "up-only input has no sideways reversals")
			check(no_shake, "wall launch cancels leftover dash camera shake")
			check(camera._time_left <= 0.0, "wall launch stops active shake generator")
			# Pixel units remain consistent at the native render resolution / 6x zoom.
			camera._current_offset = Vector2(8, -3)
			camera._apply_offset()
			check(
				(camera.offset * camera.zoom).is_equal_approx(Vector2(8, -3)),
				"shake strength is measured in rendered pixels"
			)
			camera._on_dash_direction_set(player, Vector2.UP)
			camera._physics_process(1.0 / 60.0)
			check(camera._time_left > 0.0, "ordinary dash keeps its shake")
			PlayerEvents.broadcast_movement_state(
				player, &"HYPER WALL JUMP" if hyper else &"SUPER WALL JUMP"
			)
			var previous := camera._current_offset.length()
			var settling := true
			for j in range(30):
				camera._physics_process(1.0 / 60.0)
				settling = settling and camera._current_offset.length() <= previous + 0.001
				previous = camera._current_offset.length()
			check(
				settling and camera.offset == Vector2.ZERO,
				"existing shake settles without another kick"
			)
			Input.action_release("UP")
	fixture.queue_free()
	await get_tree().process_frame
	print("WALL STABILITY COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
