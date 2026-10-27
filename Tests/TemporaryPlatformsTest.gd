extends Node
var failures := 0
var checks := 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("TEMPORARY PLATFORM: " + message)


func _ready() -> void:
	call_deferred("run")


func run() -> void:
	var player: PlayerRoot = load("res://Player.tscn").instantiate()
	player.position = Vector2(-200, -200)
	add_child(player)
	player.set_physics_process(false)
	var stone: TileMapLayer = (
		load("res://Environment/Tiles/TemporaryPlatforms/TemporaryPlatforms.tscn").instantiate()
	)
	stone.warning_time = 0.05
	stone.respawn_time = 0.1
	stone.tile_stagger = 0.0
	for x in range(3):
		stone.set_cell(Vector2i(x, 8), 0, Vector2i.ZERO)
	stone.set_cell(Vector2i(9, 8), 0, Vector2i.ZERO)
	add_child(stone)
	stone.set_physics_process(false)
	stone.update_internals()
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.position = Vector2(12, 64)
	var hit := player.move_and_collide(Vector2(0, 5), true)
	check(hit != null and hit.get_collider() == stone, "player lands on native one-way tiles")
	check(
		not player.movement.player_collision.solid_point(Vector2(12, 65)),
		"one-way terrain excluded from solid clearance checks"
	)
	stone._physics_process(0.01)
	check(stone._active.size() == 3, "top landing triggers connected ledge only")
	stone.update_internals()
	await get_tree().physics_frame
	hit = player.move_and_collide(Vector2(0, 5), true)
	check(hit != null, "shaking retains supporting collision")
	stone._physics_process(0.06)
	stone.update_internals()
	await get_tree().physics_frame
	await get_tree().physics_frame
	hit = player.move_and_collide(Vector2(0, 5), true)
	check(hit == null, "hidden platforms remove collision")
	check(stone._active[Vector2i(1, 8)].hidden, "hidden tile retains outline state")
	player.position = Vector2(12, 68)
	await get_tree().physics_frame
	stone._physics_process(0.2)
	check(stone._active.has(Vector2i(1, 8)), "respawn waits while player occupies tile")
	player.position = Vector2(-200, -200)
	await get_tree().physics_frame
	stone._physics_process(0.02)
	stone.update_internals()
	check(stone._active.is_empty(), "clear tiles respawn safely")
	await get_tree().physics_frame
	player.position = Vector2(12, 64)
	hit = player.move_and_collide(Vector2(0, 5), true)
	check(hit != null and hit.get_collider() == stone, "respawn restores supporting collision")
	for cycle in range(3):
		player.position = Vector2(-200, -200)
		stone.trigger(Vector2i(0, 8))
		stone._physics_process(0.06)
		stone.update_internals()
		await get_tree().physics_frame
		await get_tree().physics_frame
		player.position = Vector2(12, 64)
		check(
			player.move_and_collide(Vector2(0, 5), true) == null, "repeat crumble removes collision"
		)
		player.position = Vector2(-200, -200)
		await get_tree().physics_frame
		stone._physics_process(0.2)
		stone.update_internals()
		await get_tree().physics_frame
		await get_tree().physics_frame
		player.position = Vector2(12, 64)
		hit = player.move_and_collide(Vector2(0, 5), true)
		check(hit != null and hit.get_collider() == stone, "repeat respawn restores collision")
	var atlas: TileSetAtlasSource = stone.tile_set.get_source(0)
	var tile := atlas.get_tile_data(Vector2i.ZERO, 0)
	check(tile.get_collision_polygons_count(0) == 1, "shared atlas collider remains intact")
	var drawing := TileData.new()
	stone._active[Vector2i(0, 8)] = {"time": 0.0, "hidden": false}
	for frame in range(60):
		drawing.texture_origin = Vector2i.ZERO
		stone._active[Vector2i(0, 8)].time = frame / 60.0
		stone._tile_data_runtime_update(Vector2i(0, 8), drawing)
		check(
			drawing.texture_origin.y >= 0 and drawing.texture_origin.y <= 1,
			"shake stays within one pixel"
		)
	stone._active.clear()
	player.position = Vector2(12, 85)
	hit = player.move_and_collide(Vector2(0, -30), true)
	check(hit == null, "player can jump through ledge from below")
	stone.trigger(Vector2i(0, 8))
	stone._physics_process(0.06)
	stone.update_internals()
	stone._reset(player)
	stone.update_internals()
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.position = Vector2(12, 64)
	hit = player.move_and_collide(Vector2(0, 5), true)
	check(hit != null and hit.get_collider() == stone, "death reset restores collision")
	check(stone._active.is_empty(), "death resets crumbled tiles")
	stone.queue_free()
	player.queue_free()
	print("TEMPORARY PLATFORM COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
