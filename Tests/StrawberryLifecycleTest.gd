extends Node

var checks := 0
var failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(25.0, true, false, true).timeout.connect(func(): get_tree().quit(1))
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("STRAWBERRY: " + message)


func settle() -> void:
	for frame in range(3):
		await get_tree().physics_frame


func run() -> void:
	var progress := StrawberryProgress
	var chapter := load("res://Levels/Chapter_1/CHAPTER1.tscn").instantiate() as Node2D
	add_child(chapter)
	chapter.get_node("Music").stop()
	await settle()
	var manager := chapter.get_node("Rooms") as RoomManager
	var player := chapter.get_node("Player") as PlayerRoot
	player.set_physics_process(false)
	var first_room := manager.get_node("Ch1_L1") as Node2D
	var next_room := manager.get_node("Ch1_L2") as Node2D
	var berry: Node = first_room.get_node("Strawberry")
	var spawn_position: Vector2 = berry.global_position
	check(first_room.get_node_or_null("Turnip") == null, "strawberry replaces only Ch1_L1 turnip")
	check(spawn_position == Vector2(96, 48), "original pickup position preserved")
	check(berry.origin_room == first_room, "berry recognizes its owning level inside chapter")
	check(berry.collection_key.ends_with("::ch1_l1_strawberry"), "stable explicit collection ID")
	player.global_position = spawn_position + Vector2(0, 5)
	await settle()
	check(berry.state == berry.State.PENDING, "real Area2D overlap picks up berry")
	check(
		progress.pending_count == 1 and progress.earned_count == 0,
		"pickup is pending, never earned"
	)
	check(
		not progress.has_method("load_progress"),
		"strawberry progress is run-local, not loaded from disk"
	)
	player.movement.movement_state.onGround = true
	await get_tree().create_timer(0.1).timeout
	check(progress.earned_count == 0, "landing cannot bank a strawberry")
	player.global_position.x += 40
	var before: Vector2 = berry.global_position
	for frame in range(12):
		await get_tree().physics_frame
	check(berry.global_position.x > before.x, "pending berry follows player movement")
	check(berry.global_position.x < player.global_position.x, "follower has intentional delay")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture=") and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--capture="))
	player.get_death().die()
	check(berry.state == berry.State.IDLE, "death resets pending berry immediately")
	check(berry.global_position == spawn_position, "death returns berry to pickup location")
	check(progress.pending_count == 0 and progress.earned_count == 0, "death grants no credit")
	await player.get_death().respawn_finished
	player.set_physics_process(false)
	player.global_position = spawn_position + Vector2(0, 5)
	await settle()
	check(berry.state == berry.State.PENDING, "berry must be picked up again after death")
	manager.transition_to_room_node(first_room, &"default")
	check(progress.earned_count == 0, "same-room/invalid completion grants nothing")
	manager.transition_to_room_node(next_room, &"from_left")
	check(
		manager._transitioning and progress.earned_count == 0,
		"transition start does not award early"
	)
	var follower_before_pan: Vector2 = berry.global_position
	await get_tree().create_timer(0.18, true).timeout
	check(
		berry.global_position.distance_to(follower_before_pan) > 1.0,
		"pending follower keeps moving during paused camera pan"
	)
	check(progress.earned_count == 0, "pending remains unearned mid-pan")
	await manager.transition_finished
	player.set_physics_process(false)
	check(
		progress.earned_count == 1 and progress.pending_count == 0,
		"successful forward transition banks source-level berry"
	)
	check(berry.state == berry.State.EARNED, "berry is permanently earned after crossing")
	check(berry.art.animation == &"collect", "collection animation plays only when banked")
	check(progress.is_earned(berry.collection_key), "earned berry is recorded for this run")
	player.get_death().die()
	await player.get_death().respawn_finished
	player.set_physics_process(false)
	check(
		progress.earned_count == 1 and berry.state == berry.State.EARNED,
		"death in next level keeps earned berry"
	)
	check(
		progress.earned_count == 1 and progress.is_earned(berry.collection_key),
		"earned ID remains valid within the same chapter run"
	)
	var reload_berry: Node = load("res://Collectibles/Strawberry/Strawberry.tscn").instantiate()
	reload_berry.collection_id = &"ch1_l1_strawberry"
	reload_berry.level_root = first_room
	first_room.add_child(reload_berry)
	await settle()
	check(
		reload_berry.state == reload_berry.State.EARNED and not reload_berry.visible,
		"earned strawberry stays consumed when revisiting within the same chapter run"
	)
	# A berry from L2 cannot be banked by merely stepping backwards into L1.
	var back_berry: Node = load("res://Collectibles/Strawberry/Strawberry.tscn").instantiate()
	back_berry.collection_id = &"test_l2_berry"
	back_berry.level_root = next_room
	back_berry.position = Vector2(80, 40)
	next_room.add_child(back_berry)
	await settle()
	back_berry.try_pickup(player)
	check(progress.pending_count == 1, "second level can carry its own pending berry")
	manager.transition_to_room_node(first_room, &"from_right")
	await manager.transition_finished
	player.set_physics_process(false)
	check(
		progress.earned_count == 1 and progress.pending_count == 1,
		"automatic backward transition does not count as completion"
	)
	manager.transition_to_room_node(next_room, &"from_left")
	await manager.transition_finished
	player.set_physics_process(false)
	check(
		progress.earned_count == 1 and progress.pending_count == 1,
		"entering a berry's level does not bank it"
	)
	manager.transition_to_room_node(first_room, &"from_right", false, 1)
	await manager.transition_finished
	player.set_physics_process(false)
	check(
		progress.earned_count == 2 and back_berry.state == back_berry.State.EARNED,
		"explicit completion supports nonlinear exits"
	)
	var unbanked: Node = load("res://Collectibles/Strawberry/Strawberry.tscn").instantiate()
	unbanked.collection_id = &"test_no_completion"
	unbanked.level_root = first_room
	unbanked.position = Vector2(104, 48)
	first_room.add_child(unbanked)
	await settle()
	unbanked.try_pickup(player)
	manager.transition_to_room_node(next_room, &"from_left", false, 2)
	await manager.transition_finished
	player.set_physics_process(false)
	check(
		progress.earned_count == 2 and progress.pending_count == 1,
		"do-not-complete exit keeps berry pending"
	)
	player.get_death().die()
	check(
		unbanked.state == unbanked.State.IDLE and progress.pending_count == 0,
		"unearned berry resets even after a non-completing crossing"
	)
	await player.get_death().respawn_finished
	player.set_physics_process(false)
	# Interrupt an in-flight completion by unloading the chapter.
	var interrupted: Node = load("res://Collectibles/Strawberry/Strawberry.tscn").instantiate()
	interrupted.collection_id = &"test_interrupted"
	interrupted.level_root = next_room
	next_room.add_child(interrupted)
	await settle()
	interrupted.try_pickup(player)
	var interrupted_key: String = interrupted.collection_key
	manager.transition_to_room_node(first_room, &"from_right", false, 1)
	check(progress.earned_count == 2, "in-flight transition remains unearned")
	chapter.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	check(not get_tree().paused, "interrupted transition releases world pause")
	check(
		not progress.is_earned(interrupted_key) and progress.pending_count == 0,
		"interrupted transition does not bank pending berry"
	)
	check(progress.earned_count == 0, "unloading the chapter resets earned progress")
	var restarted := load("res://Levels/Chapter_1/CHAPTER1.tscn").instantiate() as Node2D
	add_child(restarted)
	restarted.get_node("Music").stop()
	await settle()
	var restarted_berry: Node = restarted.get_node("Rooms/Ch1_L1/Strawberry")
	check(
		restarted_berry.state == restarted_berry.State.IDLE and restarted_berry.visible,
		"restarting the scene restores previously earned strawberry"
	)
	check(progress.earned_count == 0 and progress.pending_count == 0, "new run starts fresh")
	restarted.queue_free()
	await get_tree().process_frame
	print("STRAWBERRY COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
