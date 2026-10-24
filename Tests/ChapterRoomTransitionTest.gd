extends Node
var checks := 0
var failures := 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("CHAPTER TRANSITION: " + message)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("run")


func run() -> void:
	var chapter = load("res://Levels/Chapter_1/CHAPTER1.tscn").instantiate()
	chapter.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(chapter)
	await get_tree().process_frame
	var manager = chapter.get_node("Rooms")
	var player = chapter.get_node("Player")
	var follow = get_tree().get_first_node_in_group("camera_follow")
	var end_speed := [Vector2.ZERO]
	manager.transition_finished.connect(func(): end_speed[0] = player.movement.movement_state.Speed)
	var clock := Timer.new()
	clock.wait_time = 0.01
	clock.autostart = true
	var ticks := [0]
	clock.timeout.connect(func(): ticks[0] += 1)
	chapter.add_child(clock)
	for entry in [
		["Ch1_L1/ExitToL2", "Ch1_L2", Vector2(304, 60), Vector2(90, 0)],
		["Ch1_L2/ExitToL1", "Ch1_L1", Vector2(336, 60), Vector2(-90, 0)]
	]:
		player.global_position = entry[2]
		player.velocity = entry[3]
		player.movement.movement_state.Speed = entry[3]
		player.movement.movement_state.Dashes = 0
		var before: Vector2 = player.global_position
		var frozen_ticks: int = ticks[0]
		manager.get_node(entry[0])._on_body_entered(player)
		check(manager._transitioning and get_tree().paused, "exit freezes gameplay")
		check(is_equal_approx(manager._player_to.y, before.y), "side crossing preserves height")
		var moved_during_pan := false
		for frame in range(120):
			await get_tree().process_frame
			if not manager._transitioning:
				break
			check(ticks[0] == frozen_ticks, "room clock frozen during pan")
			var screen_delta: Vector2 = player.global_position - follow._follow_position
			check(
				absf(screen_delta.x) < 160 and absf(screen_delta.y) < 90,
				"player stays in camera during pan"
			)
			moved_during_pan = moved_during_pan or player.global_position.distance_to(before) > 1.0
		check(
			not manager._transitioning and not get_tree().paused,
			"transition finishes and restores gameplay"
		)
		check(moved_during_pan, "player travels with camera")
		check(
			manager._current_room == manager.get_node(entry[1]), "destination becomes current room"
		)
		check(
			player.respawn_point.get_parent() == manager._current_room,
			"destination respawn assigned"
		)
		check(player.movement.movement_state.Dashes > 0, "dash restored")
		check(end_speed[0] == entry[3], "momentum preserved at transition completion")
		check(
			follow.current_bounds == manager._current_room.get_node("CameraBounds"),
			"destination camera bounds assigned"
		)
	# Exercise the real Area2D signal with held movement, not only direct callbacks.
	manager.get_node("Ch1_L1/ExitToL2")._triggered = false
	player.global_position = Vector2(280, 64)
	player.velocity = Vector2(90, 0)
	player.movement.movement_state.Speed = player.velocity
	follow.snap_to_player()
	Input.action_press("RIGHT")
	for frame in range(180):
		await get_tree().physics_frame
		if manager._current_room == manager.get_node("Ch1_L2") and not manager._transitioning:
			break
	Input.action_release("RIGHT")
	check(
		manager._current_room == manager.get_node("Ch1_L2"),
		"walking through actual exit triggers transition"
	)
	check(not get_tree().paused, "walking transition unpauses")
	player.set_physics_process(false)
	player.global_position = Vector2(2000, 500)
	follow.current_bounds = null
	follow._initialized = false
	follow._check_room_boundary()
	check(
		player.get_death().is_dead,
		"unconnected chapter boundary kills even after camera loses bounds"
	)
	await player.get_death().respawn_finished
	check(
		player.respawn_point.get_parent() == manager._current_room,
		"boundary death keeps current room checkpoint"
	)
	check(
		not manager.get_active_bounds().should_kill_player(player),
		"chapter respawn returns inside room"
	)
	chapter.queue_free()
	await get_tree().process_frame
	print("CHAPTER TRANSITION COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
