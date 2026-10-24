extends Node
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("AUTHORED PLAYER: " + message)

func _ready() -> void:
	call_deferred("run")

func wall(at: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 2
	body.position = at
	var collider := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	collider.shape = rect
	body.add_child(collider)
	add_child(body)
	return body

func run() -> void:
	var player = load("res://Player.tscn").instantiate()
	var art = player.get_node("CharacterArt")
	var collider = player.get_node("CollisionShape2D")
	art.scale = Vector2(0.3, 0.42)
	art.position = Vector2(2, -3)
	art.offset = Vector2(-30, -62)
	collider.shape = collider.shape.duplicate()
	collider.shape.size = Vector2(10, 14)
	collider.position = Vector2(-1, -7)
	collider.scale = Vector2(1.2, 1.3)
	add_child(player)
	player.set_physics_process(false)
	check(art.scale.is_equal_approx(Vector2(0.3, 0.42)), "startup preserves nonuniform sprite scale")
	check(art.position == Vector2(2, -3) and art.offset == Vector2(-30, -62), "startup preserves sprite position and offset")
	check(collider.shape.size == Vector2(10, 14), "startup preserves collider dimensions")
	check(collider.position == Vector2(-1, -7) and collider.scale == Vector2(1.2, 1.3), "startup preserves collider transform")
	var foot: float = art.to_global(art.get_rect().end).y
	var physical_foot: float = collider.global_position.y + collider.shape.size.y * collider.global_scale.y * 0.5
	player.movement.player_posture.set_ducking(true)
	check(is_equal_approx(art.to_global(art.get_rect().end).y, foot), "crouch keeps edited sprite feet planted")
	check(is_equal_approx(collider.global_position.y + collider.shape.size.y * collider.global_scale.y * 0.5, physical_foot), "crouch keeps scaled collision feet planted")
	player.movement.player_posture.set_ducking(false)
	check(art.scale.is_equal_approx(Vector2(0.3, 0.42)) and art.position == Vector2(2, -3), "standing restores authored sprite transform")
	check(collider.shape.size == Vector2(10, 14) and collider.position == Vector2(-1, -7), "standing restores authored collision")
	for side in [-1, 1]:
		var bounds: Rect2 = collider.global_transform * Rect2(-collider.shape.size * 0.5, collider.shape.size)
		var edge: float = bounds.end.x if side > 0 else bounds.position.x
		var block := wall(Vector2(edge + side * 5.5, -20), Vector2(10, 100))
		await get_tree().physics_frame
		await get_tree().physics_frame
		player.movement.player_grab.climb_dir = side
		check(not player.movement.player_grab._slip_check(), "climb probe reaches scaled wall edge " + str(side))
		remove_child(block)
		block.queue_free()
		await get_tree().physics_frame
	var thin := wall(Vector2(4.9, -7), Vector2(0.4, 10))
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(not player.movement.player_posture.can_stand(), "standing query includes collider scale")
	remove_child(thin)
	thin.queue_free()
	await get_tree().physics_frame
	player.movement.reset_movement()
	check(art.scale.is_equal_approx(Vector2(0.3, 0.42)), "movement reset preserves visual sizing")
	player.get_death().die()
	await player.get_death().respawn_finished
	player.set_physics_process(false)
	check(art.scale.is_equal_approx(Vector2(0.3, 0.42)) and art.position == Vector2(2, -3), "death and respawn preserve sprite edits")
	check(collider.shape.size == Vector2(10, 14) and collider.position == Vector2(-1, -7), "death and respawn preserve collider edits")
	print("AUTHORED PLAYER COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
