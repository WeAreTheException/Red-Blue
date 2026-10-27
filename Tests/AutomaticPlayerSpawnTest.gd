extends Node
var checks := 0
var failures := 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("AUTO PLAYER: " + message)


func _ready() -> void:
	call_deferred("run")


func settle() -> void:
	for frame in range(3):
		await get_tree().process_frame


func marker(parent: Node, id: StringName, at: Vector2) -> RespawnMarker:
	var node := RespawnMarker.new()
	node.spawn_id = id
	node.position = at
	parent.add_child(node)
	return node


func cleanup(node: Node) -> void:
	remove_child(node)
	node.queue_free()
	await settle()


func run() -> void:
	var fixture := Node2D.new()
	fixture.position = Vector2(100, 50)
	add_child(fixture)
	marker(fixture, &"from_right", Vector2(200, 70))
	var start := marker(fixture, &"default", Vector2(24, 80))
	await settle()
	var spawned := PlayerLocator.get_player()
	check(spawned != null, "standalone markers create player")
	check(
		get_tree().get_nodes_in_group("players").size() == 1,
		"multiple markers create only one player"
	)
	check(spawned.respawn_point == start, "default marker wins over earlier entry marker")
	check(spawned.get_parent() == self, "player belongs to scene rather than marker")
	# Position can advance under gravity, so verify the initialized respawn location.
	check(
		spawned.respawn_point.global_position == Vector2(124, 130),
		"transformed marker position respected"
	)
	marker(fixture, &"extra", Vector2(300, 10))
	await settle()
	check(PlayerLocator.get_player() == spawned, "late marker reuses existing player")
	spawned.get_parent().remove_child(spawned)
	spawned.queue_free()
	await cleanup(fixture)
	fixture = Node2D.new()
	add_child(fixture)
	marker(fixture, &"default", Vector2(20, 80))
	var manual = load("res://Player.tscn").instantiate()
	manual.position = Vector2(77, 44)
	fixture.add_child(manual)
	manual.set_physics_process(false)
	await settle()
	check(PlayerLocator.get_player() == manual, "manual player found even when added after marker")
	check(get_tree().get_nodes_in_group("players").size() == 1, "manual player is not duplicated")
	check(manual.position == Vector2(77, 44), "standalone marker does not reposition manual player")
	await cleanup(fixture)
	fixture = Node2D.new()
	add_child(fixture)
	var entry := marker(fixture, &"from_left", Vector2(24, 120))
	await settle()
	spawned = PlayerLocator.get_player()
	check(
		spawned != null and spawned.respawn_point == entry,
		"first marker is fallback without default"
	)
	spawned.get_parent().remove_child(spawned)
	spawned.queue_free()
	await cleanup(fixture)
	var chapter = load("res://Levels/Chapter_1/CHAPTER1.tscn").instantiate()
	add_child(chapter)
	await settle()
	spawned = PlayerLocator.get_player()
	check(spawned != null and spawned.get_parent() == chapter, "chapter owns automatic player")
	check(chapter.get_node("Rooms").player == spawned, "manager resolves automatic player")
	check(
		spawned.respawn_point == chapter.get_node("Rooms/Ch1_L1/Spawn"),
		"manager selects starting room spawn"
	)
	check(
		get_tree().get_nodes_in_group("players").size() == 1,
		"chapter entry markers do not duplicate player"
	)
	await cleanup(chapter)
	for room_name in ["Ch1_L2", "Ch1_L1A"]:
		chapter = load("res://Levels/Chapter_1/CHAPTER1.tscn").instantiate()
		var rooms: Node = chapter.get_node("Rooms")
		var first_room: Node = rooms.get_node(room_name)
		rooms.move_child(first_room, 0)
		add_child(chapter)
		await settle()
		spawned = PlayerLocator.get_player()
		check(
			rooms._current_room == first_room, "child ordering selects starting level " + room_name
		)
		check(
			spawned.respawn_point == first_room.get_node("Spawn"),
			"reordered level uses its own default spawn " + room_name
		)
		check(
			get_tree().get_nodes_in_group("players").size() == 1,
			"reordered chapter creates exactly one player"
		)
		check(
			spawned.scene_file_path == "res://Player.tscn",
			"automatic spawn uses authored player scene"
		)
		await cleanup(chapter)
	var source := FileAccess.get_file_as_string("res://Levels/Chapter_1/CHAPTER1.tscn")
	check(not source.contains("[editable"), "chapter has no editable level children")
	check(not source.contains('parent="Rooms/'), "chapter has no nested level overrides")
	check(
		not source.contains("res://Turnip/"),
		"chapter cannot replace strawberry with old Turnip script"
	)
	print("AUTO PLAYER COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
