extends Node

const DT := 1.0 / 60.0
var checks := 0
var failures := 0


func _ready() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("STRAWBERRY FEEL: " + message)


func run() -> void:
	var frames: SpriteFrames = load("res://Collectibles/Strawberry/StrawberryFrames.tres")
	check(frames.get_frame_count(&"idle") == 7, "idle uses seven non-flashing frames")
	for i in range(frames.get_frame_count(&"idle")):
		check(
			frames.get_frame_texture(&"idle", i).resource_path.contains("/noFlash/"),
			"idle contains no glint/flash frame"
		)
	for root_scale in [0.5, 0.9, 1.2, 1.8]:
		var fixture := Node2D.new()
		fixture.name = "ScaleFixture"
		add_child(fixture)
		var player := load("res://Player.tscn").instantiate() as PlayerRoot
		player.scale = Vector2.ONE * root_scale
		var art := player.get_node("CharacterArt") as PlayerArt
		art.scale = Vector2(0.30, 0.42)
		fixture.add_child(player)
		player.set_physics_process(false)
		var berry: Node = load("res://Collectibles/Strawberry/Strawberry.tscn").instantiate()
		berry.level_root = fixture
		berry.position = Vector2(80, 50)
		fixture.add_child(berry)
		berry.set_physics_process(false)
		await get_tree().process_frame
		await get_tree().process_frame
		var original_root := player.scale
		var original_art := art.scale
		var idle_size: Vector2 = berry.art.scale
		player.position = Vector2(80, 50)
		berry.try_pickup(player)
		check(
			berry.art.scale.is_equal_approx(idle_size * 0.5), "pickup halves only berry visual size"
		)
		check(
			player.scale == original_root and art.scale == original_art,
			"pickup preserves authored root and sprite scale"
		)
		var bounds := art.global_transform * art.get_rect()
		var anchor: Vector2 = berry._follow_anchor()
		check(
			(
				absf(anchor.x - bounds.get_center().x) > bounds.size.x * 0.5
				and anchor.y < bounds.position.y
			),
			"strawberry hovers outside scaled sprite bounds"
		)
		for frame in range(60):
			player.position.x += 60.0 * DT
			berry._physics_process(DT)
		var walk_gap: float = berry._follow_anchor().x - berry.global_position.x
		check(walk_gap > 4.0 and walk_gap < 20.0, "normal movement keeps its gentle drag")
		berry.return_to_spawn()
		player.position = Vector2(80, 50)
		berry.try_pickup(player)
		for frame in range(60):
			player.position.x += 325.0 * DT
			berry._physics_process(DT)
		var fast_gap: float = berry._follow_anchor().x - berry.global_position.x
		check(
			fast_gap / walk_gap > 4.5 and fast_gap / walk_gap < 6.5,
			"speed changes trail distance without extra speed-based delay"
		)
		for frame in range(90):
			berry._physics_process(DT)
		check(
			berry.global_position.distance_to(berry._follow_anchor()) < 1.0,
			"berry catches up smoothly after player stops"
		)
		check(
			player.scale == original_root and art.scale == original_art,
			"following never rewrites player size"
		)
		player.get_death().die()
		check(berry.art.scale == idle_size, "death restores full pickup size")
		check(
			berry.art.animation == &"idle" and berry.art.frame == 0,
			"return restarts the non-flashing idle"
		)
		await player.get_death().respawn_finished
		player.set_physics_process(false)
		check(
			player.scale == original_root and art.scale == original_art,
			"death and respawn preserve chosen scales"
		)
		berry.try_pickup(player)
		StrawberryProgress.complete_level(player, fixture)
		check(berry.state == berry.State.EARNED, "banking works for each player scale")
		check(
			player.scale == original_root and art.scale == original_art,
			"banking never changes player size"
		)
		fixture.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	check(StrawberryProgress.earned_count == 0, "leaving run clears run-local earned state")
	var defaults: Node = load("res://Collectibles/Strawberry/Strawberry.tscn").instantiate()
	check(is_equal_approx(defaults.follow_delay, 0.12), "original fixed delay restored")
	check(is_equal_approx(defaults.follow_smoothing, 18.0), "original follow smoothing restored")
	defaults.free()
	print("STRAWBERRY FEEL COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
