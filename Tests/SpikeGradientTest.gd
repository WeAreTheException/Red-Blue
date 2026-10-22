extends Node
var checks := 0
var failures := 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("SPIKE GRADIENT: " + message)


func _ready() -> void:
	call_deferred("run")


func settle() -> void:
	for frame in range(4):
		await get_tree().process_frame


func run() -> void:
	var fixture := Node2D.new()
	add_child(fixture)
	var blocks: PaintedColorLayer = (
		load("res://Color/PaintedBlocks/YellowBlocks.tscn").instantiate()
	)
	blocks.position = Vector2(16, 8)
	for x in range(3):
		for y in range(5):
			blocks.set_cell(Vector2i(x, y), 0, Vector2i.ZERO)
	fixture.add_child(blocks)
	var spikes: PaintedSpikeLayer = (
		load("res://Environment/Tiles/Spikes/YellowSpikes.tscn").instantiate()
	)
	spikes.position = blocks.position
	spikes.tile_set = load("res://Environment/Tiles/Spikes/YellowSpike2Brush.tres")
	for x in range(3):
		spikes.set_cell(Vector2i(x, -1), 0, Vector2i.ZERO)
		spikes.set_cell(Vector2i(x, 5), 2, Vector2i.ZERO)
	for y in range(5):
		spikes.set_cell(Vector2i(-1, y), 3, Vector2i.ZERO)
		spikes.set_cell(Vector2i(3, y), 1, Vector2i.ZERO)
	spikes.set_cell(Vector2i(10, 10), 0, Vector2i.ZERO)
	fixture.add_child(spikes)
	await settle()
	check(spikes._gradient_materials.size() == 16, "all attached spikes find block")
	check(
		not spikes._gradient_materials.has(Vector2i(10, 10)), "standalone spike keeps original PNG"
	)
	for x in range(3):
		check(
			is_zero_approx(
				spikes._gradient_materials[Vector2i(x, -1)].get_shader_parameter(
					"attachment_gradient"
				)
			),
			"top uses yellow"
		)
		check(
			is_equal_approx(
				spikes._gradient_materials[Vector2i(x, 5)].get_shader_parameter(
					"attachment_gradient"
				),
				1.0
			),
			"bottom uses orange"
		)
	for y in range(5):
		for x in [-1, 3]:
			var effect: ShaderMaterial = spikes._gradient_materials[Vector2i(x, y)]
			check(
				is_equal_approx(
					effect.get_shader_parameter("attachment_gradient"), (y + 0.5) / 5.0
				),
				"side samples attachment height"
			)
			check(
				effect.get_shader_parameter("top_color").is_equal_approx(Color("f2ab37")),
				"copies block top palette"
			)
			check(
				effect.get_shader_parameter("bottom_color").is_equal_approx(Color("cd5f2a")),
				"copies block bottom palette"
			)
	spikes.set_spikes_active(false)
	check(
		is_equal_approx(spikes.self_modulate.a, spikes.inactive_opacity),
		"inactive opacity preserved"
	)
	check(spikes.self_modulate.r == 1.0, "no whole-sprite tint")
	spikes.match_block_gradient = false
	await settle()
	check(spikes._gradient_materials.is_empty(), "toggle restores authored art")
	spikes.match_block_gradient = true
	await settle()
	check(spikes._gradient_materials.size() == 16, "toggle restores matching")
	var region := get_tree().get_first_node_in_group("painted_color_regions") as PaintedColorRegion
	var surface := region.get_child(region.get_child_count() - 1) as ColorRect
	var block_effect := surface.material as ShaderMaterial
	check(
		block_effect.get_shader_parameter("pinned_corners") == Vector4.ONE,
		"spikes pin all four corners"
	)
	spikes.clear()
	spikes.set_cell(Vector2i(0, -1), 0, Vector2i.ZERO)
	await settle()
	check(
		block_effect.get_shader_parameter("pinned_corners") == Vector4(1, 0, 0, 0),
		"only nearby top-left corner pinned"
	)
	spikes.clear()
	spikes.set_cell(Vector2i(-1, 2), 3, Vector2i.ZERO)
	await settle()
	check(
		block_effect.get_shader_parameter("pinned_corners") == Vector4.ZERO,
		"distant side spike leaves corners free"
	)
	spikes.clear()
	await settle()
	check(
		block_effect.get_shader_parameter("pinned_corners") == Vector4.ZERO,
		"erasing spikes releases corners"
	)
	blocks.erase_cell(Vector2i(1, 4))
	await settle()
	check(
		not spikes._gradient_materials.has(Vector2i(1, 5)), "erasing mount removes stale color link"
	)
	fixture.remove_child(blocks)
	blocks.queue_free()
	await settle()
	check(spikes._gradient_materials.is_empty(), "removing block restores original spike colors")
	fixture.queue_free()
	await get_tree().process_frame
	print("SPIKE GRADIENT COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
