extends Node
var checks := 0
var failures := 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("ROOM BOUNDARY: " + message)


func _ready() -> void:
	call_deferred("run")


func run() -> void:
	var fixture := Node2D.new()
	fixture.position = Vector2(100, 50)
	add_child(fixture)
	var bounds := CameraBounds.new()
	bounds.horizontal_mode = CameraBounds.HorizontalMode.FOLLOW
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(640, 180)
	shape.shape = rect
	shape.position = Vector2(320, 90)
	bounds.add_child(shape)
	fixture.add_child(bounds)
	var player = load("res://Player.tscn").instantiate()
	player.position = Vector2(50, 130)
	fixture.add_child(player)
	player.set_physics_process(false)
	var spawn := RespawnMarker.new()
	spawn.position = player.position
	fixture.add_child(spawn)
	player.respawn_point = spawn
	await get_tree().process_frame
	var follow = get_tree().get_first_node_in_group("camera_follow")
	follow.set_physics_process(false)
	follow.snap_to_player()
	for at in [Vector2(80, 150), Vector2(760, 150), Vector2(200, 30), Vector2(200, 260)]:
		player.global_position = at
		check(bounds.should_kill_player(player), "all four outside edges lethal " + str(at))
	player.global_position = Vector2(98, 150)
	check(not bounds.should_kill_player(player), "partial overlap has no premature death")
	bounds.boundary_margin = 32.0
	player.global_position = Vector2(80, 150)
	check(not bounds.should_kill_player(player), "optional boundary margin respected")
	bounds.boundary_margin = 0.0
	bounds.kill_outside_room = false
	check(not bounds.should_kill_player(player), "boundary can be disabled per room")
	bounds.kill_outside_room = true
	player.global_position = Vector2(650, 180)
	follow._follow_position = Vector2(260, 140)
	follow._check_room_boundary()
	check(not player.get_death().is_dead, "camera lag within a large room never kills")
	player.global_position = Vector2(200, 260)
	follow._room_transition_locked = true
	follow._check_room_boundary()
	check(not player.get_death().is_dead, "crossing pan is protected")
	follow._room_transition_locked = false
	follow._last_boundary_bounds = bounds
	follow.current_bounds = null
	follow._initialized = false
	follow._check_room_boundary()
	check(player.get_death().is_dead, "outside room triggers actual death")
	await player.get_death().respawn_finished
	check(
		player.global_position.is_equal_approx(spawn.global_position),
		"boundary death respawns at marker"
	)
	check(not player.get_death().is_dead, "respawn completes")
	check(not bounds.should_kill_player(player), "spawn is safe after death")
	fixture.queue_free()
	await get_tree().process_frame
	follow.set_physics_process(true)
	print("ROOM BOUNDARY COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
