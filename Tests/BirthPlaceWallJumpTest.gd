extends Node
var checks: int = 0
var failures: int = 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("BIRTHPLACE WALL: " + message)


func _ready() -> void:
	call_deferred("run")


func run() -> void:
	for direction in [1, -1]:
		for hyper in [true, false]:
			var room: Node2D = load("res://Levels/BirthPlace.tscn").instantiate()
			add_child(room)
			var player := room.get_node("Player3") as PlayerRoot
			player.global_position = Vector2(312 if direction == 1 else -148, -32)
			player.movement.reset_movement()
			player.movement.movement_state.Facing = direction
			await get_tree().physics_frame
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
			var launched := false
			for i in range(20):
				await get_tree().physics_frame
				if player.movement.movement_state.Speed.x * direction < -1.0:
					launched = true
					break
			check(launched, "actual BirthPlace wall launch")
			for action in ["LEFT", "RIGHT", "DASH"]:
				Input.action_release(action)
			var previous: Vector2 = player.global_position
			var monotonic := true
			var no_shake := true
			var alive := true
			for i in range(40):
				await get_tree().physics_frame
				var at: Vector2 = player.global_position
				monotonic = monotonic and (at.x - previous.x) * direction <= 0.1
				previous = at
				no_shake = no_shake and camera.offset.length() <= 0.01
				alive = alive and not player.get_death().is_dead
			check(monotonic, "up-only has no horizontal reversals in BirthPlace")
			check(no_shake, "BirthPlace camera has no leftover launch shake")
			check(alive, "launch remains clear of scene hazards")
			Input.action_release("UP")
			Input.action_release("JUMP")
			room.queue_free()
			await get_tree().process_frame
	print("BIRTHPLACE WALL COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
