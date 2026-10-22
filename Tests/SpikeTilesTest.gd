extends Node
var checks := 0
var failures := 0
var player: PlayerRoot
var room: Node2D


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("SPIKE TILES: " + message)


func _ready() -> void:
	get_tree().create_timer(30.0, true, false, true).timeout.connect(func(): get_tree().quit(1))
	call_deferred("run")


func settle() -> void:
	for i in range(3):
		await get_tree().physics_frame


func change_to(color: int) -> void:
	player.position = Vector2(-144, 72)
	var system := ColorSystemRoot.instance
	if system.color_state.current_color != color:
		system.color_state.request_color_change(color)
		await system.color_transaction_finished
	await settle()


func hits(x: float) -> bool:
	var query := PhysicsRayQueryParameters2D.create(Vector2(x - 2, 60), Vector2(x - 2, 70), 2)
	return not player.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func run() -> void:
	room = load("res://Levels/Sandbox/SpikeTilesTest.tscn").instantiate()
	# Own the fixture cells independently of edits made to the playable test room.
	for spec in [["Normal", -12], ["Yellow", -3], ["Blue", 6]]:
		var layer := room.get_node(spec[0] + "Spikes") as PaintedSpikeLayer
		layer.tile_set = load("res://Environment/Tiles/Spikes/SpikeBrush.tres")
		layer.clear()
		for x in range(spec[1], spec[1] + 4):
			layer.set_cell(Vector2i(x, 8), 0, Vector2i.ZERO)
		for direction in range(4):
			layer.set_cell(Vector2i(spec[1] + direction, 1), direction, Vector2i.ZERO)
	add_child(room)
	player = room.get_node("Player")
	player.set_physics_process(false)
	await settle()
	var system := ColorSystemRoot.instance
	var initial_count := system._reactives.size()
	var normal := room.get_node("NormalSpikes") as PaintedSpikeLayer
	var yellow := room.get_node("YellowSpikes") as PaintedSpikeLayer
	var blue := room.get_node("BlueSpikes") as PaintedSpikeLayer
	for layer in [normal, yellow, blue]:
		check(not layer.collision_enabled, "native collision disabled")
		check(layer.bodies.size() == 4, "one body per painted facing")
		var shapes := 0
		for body in layer.bodies:
			shapes += body.collision_polygons.size()
			check(
				(
					body.hostile
					and body.collision_layer == 0
					and body.get_collision_polygons().is_empty()
				),
				"body reuses existing hazard behavior"
			)
		check(shapes == 8, "every tile has a hazard collider")
		for direction in range(4):
			var atlas := layer.tile_set.get_source(direction) as TileSetAtlasSource
			check(
				atlas.texture.resource_path.ends_with("CelesteSpikes.png"),
				"standard art comes from supplied sheet"
			)
	await change_to(ColorState.PlayerColor.RED)
	check(not hits(-92) and not hits(-20) and not hits(52), "all spike strips are non-solid")
	check(is_equal_approx(blue.self_modulate.a, blue.inactive_opacity), "inactive spikes are dim")
	var identity := yellow.bodies[0].get_instance_id()
	await change_to(ColorState.PlayerColor.BLUE)
	check(
		normal.bodies[0].is_active and not yellow.bodies[0].is_active and blue.bodies[0].is_active,
		"normal stays active as colored collision swaps"
	)
	check(yellow.bodies[0].get_instance_id() == identity, "color switch keeps geometry")
	for body in normal.bodies:
		for strip in body._hazard_collision_polygons:
			var bounds := Rect2(strip.polygon[0], Vector2.ZERO)
			for point in strip.polygon:
				bounds = bounds.expand(point)
			check(is_equal_approx(bounds.size.y, 3.0), "every strip is three pixels thick")
	var original_tiles := normal.get_used_cells().size()
	normal.set_cell(Vector2i(16, 4), 0, Vector2i.ZERO)
	await settle()
	var count := 0
	for body in normal.bodies:
		count += body.collision_polygons.size()
	check(count == original_tiles + 1, "painting regenerates hazard collision")
	normal.erase_cell(Vector2i(16, 4))
	await settle()
	check(system._reactives.size() == initial_count, "rebuild unregisters old hazard bodies")
	normal.set_cell(Vector2i(16, 4), 0, Vector2i.ZERO, TileSetAtlasSource.TRANSFORM_FLIP_V)
	check(
		normal._cell_direction(Vector2i(16, 4)) == Vector2i.DOWN,
		"painted flip changes hazard facing"
	)
	normal.erase_cell(Vector2i(16, 4))
	room.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	check(system._reactives.is_empty(), "room cleanup unregisters all spike bodies")
	print("SPIKE TILES COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
