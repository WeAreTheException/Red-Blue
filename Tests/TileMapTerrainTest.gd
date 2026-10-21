extends Node

var checks: int = 0
var failures: int = 0
var player: PlayerRoot


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("TILEMAP: " + message)


func release_inputs() -> void:
	for action in ["LEFT", "RIGHT", "UP", "DOWN", "JUMP", "DASH", "GRAB"]:
		Input.action_release(action)


func _ready() -> void:
	call_deferred("run")


func run() -> void:
	var room: Node2D = load("res://Levels/Sandbox/TileMapPlayground.tscn").instantiate()
	add_child(room)
	player = room.get_node("Player") as PlayerRoot
	player.set_physics_process(false)
	var layer := room.get_node("SolidTerrain") as TileMapLayer
	# Keep the regression fixture independent of edits in the paint playground.
	room.position = Vector2.ZERO
	layer.position = Vector2.ZERO
	layer.clear()
	for x in range(-20, 20):
		for y in range(9, 12):
			layer.set_cell(Vector2i(x, y), 0, Vector2i.ZERO)
	for x in range(2, 5):
		for y in range(3, 9):
			layer.set_cell(Vector2i(x, y), 0, Vector2i.ZERO)
	player.position = Vector2(-128, 72)
	player.respawn_point.position = Vector2(-128, 72)
	player.movement.reset_movement()
	layer.update_internals()
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(layer.get_script() == null, "terrain requires no environment script")
	check(layer.tile_set.tile_size == Vector2i(8, 8), "8px grid")
	check(layer.tile_set.get_physics_layer_collision_layer(0) == 2, "world collision layer")
	check(layer.get_used_cells().size() > 100, "painted sample level")
	var texture := (layer.tile_set.get_source(0) as TileSetAtlasSource).texture
	check(texture.get_image().get_pixel(4, 4).is_equal_approx(Color("090d11")), "exact tile color")
	for x in [-127.0, -120.0, -119.99, -112.0]:
		var query := PhysicsRayQueryParameters2D.create(Vector2(x, 60), Vector2(x, 80), 2)
		var hit := player.get_world_2d().direct_space_state.intersect_ray(query)
		check(not hit.is_empty() and hit.collider == layer, "solid floor across tile seam")
	player.movement.update(1.0 / 60.0)
	check(player.movement.movement_state.onGround, "player stands on tile terrain")
	var expected_distance := 0.0
	var expected_speed := 0.0
	Input.action_press("RIGHT")
	for i in range(30):
		player.movement.update(1.0 / 60.0)
		expected_speed = move_toward(expected_speed, player.MaxRun, player.RunAccel / 60.0)
		expected_distance += expected_speed / 60.0
	check(
		absf(player.position.x - (-128.0 + roundf(expected_distance))) < 0.1,
		"run distance unchanged across seams"
	)
	check(absf(player.position.y - 72.0) < 0.1, "no vertical seam bumps")
	release_inputs()
	player.position = Vector2(-128, 72)
	player.movement.reset_movement()
	player.movement.update(1.0 / 60.0)
	Input.action_press("JUMP")
	var apex := 72.0
	for i in range(70):
		player.movement.update(1.0 / 60.0)
		apex = minf(apex, player.position.y)
	release_inputs()
	check(absf(72.0 - apex - 30.075) < 0.1, "jump height unchanged")
	check(player.movement.movement_state.onGround, "jump lands on tiles")
	player.position = Vector2(12, 64)
	player.movement.reset_movement()
	player.movement.movement_state.Facing = 1
	check(player.movement.player_collision.wall_contact(1), "tile wall detected")
	Input.action_press("GRAB")
	Input.action_press("UP")
	for i in range(20):
		player.movement.update(1.0 / 60.0)
	check(
		player.movement.movement_state.StateMachineState == player.StClimb,
		"grab works on tile wall"
	)
	check(player.position.y < 60.0, "climb moves up tile wall")
	release_inputs()
	player.position = Vector2(100, -50)
	check((player.get_node("Respawn") as PlayerRespawn).respawn(), "checkpoint respawn works")
	check(player.position.is_equal_approx(Vector2(-128, 72)), "checkpoint position")
	room.queue_free()
	await get_tree().process_frame
	print("TILEMAP COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
