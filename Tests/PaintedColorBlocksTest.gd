extends Node
var checks: int = 0
var failures: int = 0
var room: Node2D
var player: PlayerRoot
var system: ColorSystemRoot


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("PAINTED BLOCKS: " + message)


func _ready() -> void:
	call_deferred("run")


func change_to(color: int) -> bool:
	if system.color_state.current_color == color:
		return true
	var outcome: Array[bool] = []
	var done := func(_color): outcome.append(true)
	var failed := func(_color): outcome.append(false)
	system.color_transaction_finished.connect(done)
	system.color_transaction_failed.connect(failed)
	system.color_state.request_color_change(color)
	for i in range(400):
		await get_tree().process_frame
		if not outcome.is_empty():
			break
	system.color_transaction_finished.disconnect(done)
	system.color_transaction_failed.disconnect(failed)
	check(not outcome.is_empty(), "color transaction completes")
	await get_tree().physics_frame
	return not outcome.is_empty() and outcome[0]


func hits(x: float, y0: float, y1: float) -> bool:
	var query := PhysicsRayQueryParameters2D.create(Vector2(x, y0), Vector2(x, y1), 2)
	return not player.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func park(at: Vector2) -> void:
	player.global_position = at
	player.velocity = Vector2.ZERO
	player.movement.reset_movement()
	player.set_physics_process(false)


func merge_checks() -> void:
	var ring: Array[Vector2i] = []
	for y in range(-2, 3):
		for x in range(-2, 3):
			if abs(x) == 2 or abs(y) == 2:
				ring.append(Vector2i(x, y))
	var rectangles := PaintedColorLayer.merge_cells(ring)
	check(rectangles.size() < ring.size(), "merging avoids one collider per tile")
	for y in range(-3, 4):
		for x in range(-3, 4):
			var count := 0
			for rect in rectangles:
				if rect.has_point(Vector2i(x, y)):
					count += 1
			check(
				count == (1 if ring.has(Vector2i(x, y)) else 0),
				"ring cells / hole preserved exactly"
			)


func run() -> void:
	merge_checks()
	material_checks()
	system = ColorSystemRoot.instance
	var initial_reactives := system._reactives.size()
	room = load("res://Levels/Sandbox/ColorBlocksTest.tscn").instantiate()
	# Own the fixture cells so editing the playable sandbox cannot invalidate tests.
	var yellow_fixture := room.get_node("YellowBlocks") as PaintedColorLayer
	var blue_fixture := room.get_node("BlueBlocks") as PaintedColorLayer
	yellow_fixture.clear()
	blue_fixture.clear()
	for x in range(-15, -11):
		for y in range(3, 9):
			yellow_fixture.set_cell(Vector2i(x, y), 0, Vector2i.ZERO)
	for y in range(3, 9):
		yellow_fixture.set_cell(Vector2i(1, y), 0, Vector2i.ZERO)
	for x in range(1, 6):
		yellow_fixture.set_cell(Vector2i(x, 8), 0, Vector2i.ZERO)
	for x in range(-8, -4):
		for y in range(3, 9):
			blue_fixture.set_cell(Vector2i(x, y), 0, Vector2i.ZERO)
	for x in range(8, 14):
		blue_fixture.set_cell(Vector2i(x, 4), 0, Vector2i.ZERO)
	for y in range(5, 9):
		blue_fixture.set_cell(Vector2i(8, y), 0, Vector2i.ZERO)
		blue_fixture.set_cell(Vector2i(13, y), 0, Vector2i.ZERO)
	add_child(room)
	player = room.get_node("Player") as PlayerRoot
	player.set_physics_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	var red := room.get_node("YellowBlocks") as PaintedColorLayer
	var blue := room.get_node("BlueBlocks") as PaintedColorLayer
	check(
		red.regions.size() == 2 and blue.regions.size() == 2,
		"connected islands produce four block regions"
	)
	check(
		not red.collision_enabled and not blue.collision_enabled,
		"no duplicate native tile colliders"
	)
	check(
		red.regions[0].get_child(red.regions[0].get_child_count() - 1).material is ShaderMaterial,
		"painted regions use BirthPlace shader"
	)
	check(red.regions[0].collision_shapes.size() == 1, "24-cell rectangle becomes one collider")
	check(red.regions[1].collision_shapes.size() == 2, "L shape uses two exact colliders")
	check(blue.regions[1].collision_shapes.size() == 3, "arch preserves opening")
	check(await change_to(ColorState.PlayerColor.RED), "select red")
	check(hits(-104, 10, 70), "active red is solid")
	check(not hits(-48, 10, 70), "inactive blue is passable")
	check(not hits(88, 44, 70), "arch opening never filled")
	park(Vector2(-104, 24))
	player.movement.update(1.0 / 60.0)
	check(player.movement.movement_state.onGround, "player stands on generated color collision")
	park(Vector2(-124, 64))
	player.movement.movement_state.Facing = 1
	Input.action_press("GRAB")
	Input.action_press("UP")
	for i in range(20):
		player.movement.update(1.0 / 60.0)
	check(
		(
			player.movement.movement_state.StateMachineState == player.StClimb
			and player.position.y < 60
		),
		"painted blocks support climbing"
	)
	Input.action_release("GRAB")
	Input.action_release("UP")

	park(Vector2(-144, 72))
	check(await change_to(ColorState.PlayerColor.BLUE), "select blue")
	check(not hits(-104, 10, 70) and hits(-48, 10, 70), "collision swaps with color")
	check(
		(
			is_equal_approx(blue.regions[0].modulate.a, 1.0)
			and is_equal_approx(red.regions[0].modulate.a, red.inactive_opacity)
		),
		"opacity indicates active state"
	)
	var ids: Array[int] = []
	for region in red.regions:
		ids.append(region.get_instance_id())
	for i in range(6):
		check(await change_to(i % 2), "repeated color changes succeed")
	check(red.regions[0].get_instance_id() == ids[0], "color switches do not rebuild geometry")
	check(await change_to(ColorState.PlayerColor.RED), "prepare deep blue overlap")
	park(Vector2(-48, 64))
	check(await change_to(ColorState.PlayerColor.BLUE), "activating block ejects embedded player")
	check(player.position.y <= 24.01, "player exits above rectangle before collision enables")
	check(
		not player.movement.player_collision.solid_at(Vector2.ZERO), "ejected player is not trapped"
	)
	park(Vector2(-144, 72))
	check(await change_to(ColorState.PlayerColor.RED), "prepare lethal ejection")
	var ceiling := StaticBody2D.new()
	ceiling.collision_layer = 2
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(48, 8)
	shape.shape = rectangle
	ceiling.position = Vector2(-48, 20)
	ceiling.add_child(shape)
	room.add_child(ceiling)
	await get_tree().physics_frame
	park(Vector2(-48, 64))
	var death_count := [0]
	var died := func(): death_count[0] += 1
	player.get_death().death_started.connect(died)
	check(await change_to(ColorState.PlayerColor.BLUE), "ceiling does not cancel the color switch")
	check(death_count[0] == 1, "blocked ejection kills on ceiling contact")
	player.get_death().death_started.disconnect(died)
	check(
		system.color_state.current_color == ColorState.PlayerColor.BLUE,
		"lethal ejection still commits requested color"
	)
	check(
		blue.regions[0].is_active and not red.regions[0].is_active,
		"lethal ejection commits block collision states"
	)
	check(
		not player.get_ejection_bridge().is_color_transaction_active,
		"lethal ejection releases transaction"
	)
	ceiling.queue_free()
	if player.get_death().is_dead:
		await player.get_death().respawn_finished
	park(Vector2(-144, 72))
	blue.set_cell(Vector2i(17, 8), 0, Vector2i.ZERO)
	blue.set_cell(Vector2i(18, 9), 0, Vector2i.ZERO)
	await get_tree().process_frame
	await get_tree().process_frame
	check(blue.regions.size() == 4, "diagonally touching cells remain separate regions")
	check(system._reactives.size() == initial_reactives + 6, "rebuild unregisters old regions")
	blue.erase_cell(Vector2i(17, 8))
	blue.erase_cell(Vector2i(18, 9))
	await get_tree().process_frame
	await get_tree().process_frame
	check(blue.regions.size() == 2, "erasing cells removes their collision")
	room.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	check(system._reactives.size() == initial_reactives, "all generated regions unregister on exit")
	print("PAINTED BLOCKS COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)


func material_checks() -> void:
	var source: Node2D = load("res://Levels/BirthPlace.tscn").instantiate()
	var originals: Array[ShaderMaterial] = []
	for node in source.find_children("*", "ColorRect", true, false):
		var candidate := node.material as ShaderMaterial
		if (
			candidate != null
			and candidate.shader != null
			and candidate.shader.resource_path == "res://Levels/ColorBlock.gdshader"
		):
			var top: Color = candidate.get_shader_parameter("top_color")
			if top.is_equal_approx(Color("f2ab37")) or top.is_equal_approx(Color("72f8ff")):
				originals.append(candidate)
	check(originals.size() == 2, "find both BirthPlace reference materials")
	for original in originals:
		var yellow: bool = original.get_shader_parameter("top_color").is_equal_approx(
			Color("f2ab37")
		)
		var preset: ShaderMaterial = load(
			(
				"res://Color/PaintedBlocks/YellowBlockMaterial.tres"
				if yellow
				else "res://Color/PaintedBlocks/BlueBlockMaterial.tres"
			)
		)
		for uniform in original.shader.get_shader_uniform_list():
			var key: StringName = uniform.name
			# Corner pins are per-island spike state, not a shared material/palette setting.
			if key == &"pinned_corners":
				continue
			check(
				original.get_shader_parameter(key) == preset.get_shader_parameter(key),
				"BirthPlace material parameter preserved: " + key
			)
	source.free()
	var shared: PlayerRoot = load("res://Player/Player.tscn").instantiate()
	var controller := shared.get_node("Color/PlayerColorController")
	var visual := shared.get_node("CharacterArt")
	check(controller.red_color.is_equal_approx(Color("f2ab37")), "yellow player fill")
	check(controller.blue_color.is_equal_approx(Color("72f8ff")), "blue player fill")
	check(visual is PlayerArt, "player uses character artwork")
	check(visual.texture != null, "character texture is assigned")
	shared.free()
