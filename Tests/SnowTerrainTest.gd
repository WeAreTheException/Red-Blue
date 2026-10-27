extends Node
const SIDES := [
	TileSet.CELL_NEIGHBOR_TOP_SIDE,
	TileSet.CELL_NEIGHBOR_RIGHT_SIDE,
	TileSet.CELL_NEIGHBOR_BOTTOM_SIDE,
	TileSet.CELL_NEIGHBOR_LEFT_SIDE
]
const OFFSETS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
var checks := 0
var failures := 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("SNOW TERRAIN: " + message)


func _ready() -> void:
	call_deferred("run")


func run() -> void:
	var tiles: TileSet = load("res://Environment/Tiles/SnowTerrain/SnowTerrain.tres")
	check(tiles.tile_size == Vector2i(8, 8), "eight pixel tiles")
	check(
		tiles.get_terrain_set_mode(0) == TileSet.TERRAIN_MODE_MATCH_SIDES,
		"native four-way terrain rules"
	)
	check(tiles.get_physics_layer_collision_layer(0) == 2, "normal world collision layer")
	var masks: Dictionary = {}
	for source_id in [0, 1]:
		masks.clear()
		var atlas: TileSetAtlasSource = tiles.get_source(source_id)
		for i in range(atlas.get_tiles_count()):
			var at := atlas.get_tile_id(i)
			for a in range(atlas.get_alternative_tiles_count(at)):
				var tile := atlas.get_tile_data(at, atlas.get_alternative_tile_id(at, a))
				var mask := 0
				for side in range(4):
					if tile.get_terrain_peering_bit(SIDES[side]) == 0:
						mask |= 1 << side
				masks[mask] = true
				check(tile.get_collision_polygons_count(0) == 1, "terrain has solid collider")
				check(
					(
						tile.get_collision_polygon_points(0, 0)
						== PackedVector2Array(
							[Vector2(-4, -4), Vector2(4, -4), Vector2(4, 4), Vector2(-4, 4)]
						)
					),
					"full-cell collision"
				)
				check(tile.terrain_set == source_id, "snow and grass use separate brush rules")
		check(masks.size() == 16, "each brush supports all cardinal shapes")
	var layer := TileMapLayer.new()
	layer.tile_set = tiles
	check(layer.get_script() == null, "smart painting needs no custom TileMap script")
	add_child(layer)
	var cells: Array[Vector2i] = []
	# Thick and thin strips, columns, isolated cells, stairs and concave joins.
	for y in range(3):
		for x in range(8):
			cells.append(Vector2i(x, y))
	for x in range(8):
		cells.append(Vector2i(x, 6))
	for y in range(5):
		cells.append(Vector2i(12, y))
	cells.append(Vector2i(16, 0))
	for x in range(20, 25):
		for y in range(x - 20, 7):
			cells.append(Vector2i(x, y))
	layer.set_cells_terrain_connect(cells, 0, 0, false)
	check(layer.get_used_cells().size() == cells.size(), "painting preserves requested footprint")
	for cell in cells:
		var tile := layer.get_cell_tile_data(cell)
		check(tile != null, "native brush fills every requested cell")
		for side in range(4):
			var expected := 0 if cells.has(cell + OFFSETS[side]) else -1
			check(
				tile.get_terrain_peering_bit(SIDES[side]) == expected,
				"native brush chooses correct exposed edge"
			)
	# Both brushes randomize only within the biome selected by the level author.
	for biome in range(2):
		layer.clear()
		cells.clear()
		for strip in range(6):
			for x in range(30):
				for y in range(3):
					cells.append(Vector2i(x, strip * 5 + y))
		layer.set_cells_terrain_connect(cells, biome, 0, false)
		var choices: Dictionary = {}
		for cell in cells:
			check(
				layer.get_cell_source_id(cell) == biome,
				"selected brush never mixes in the other biome"
			)
			choices[layer.get_cell_atlas_coords(cell)] = true
		check(choices.size() >= 9, "within-biome visual variants retained")
	var decorations: TileSetAtlasSource = tiles.get_source(2)
	for i in range(decorations.get_tiles_count()):
		check(
			(
				(
					decorations
					. get_tile_data(decorations.get_tile_id(i), 0)
					. get_collision_polygons_count(0)
				)
				== 0
			),
			"decoration has no collision"
		)
	layer.clear()
	layer.set_cells_terrain_connect(
		[Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE], 0, 0, false
	)
	layer.update_internals()
	var player: PlayerRoot = load("res://Player.tscn").instantiate()
	player.position = Vector2(4, -2)
	add_child(player)
	player.set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var hit := player.move_and_collide(Vector2(0, 5), true)
	check(
		hit != null and hit.get_collider() == layer and hit.get_normal().y < -0.5,
		"authored player lands on painted terrain"
	)
	player.position = Vector2(-12, 8)
	hit = player.move_and_collide(Vector2(20, 0), true)
	check(
		hit != null and hit.get_collider() == layer and hit.get_normal().x < -0.5,
		"painted sides collide with player"
	)
	player.position = Vector2(4, 36)
	hit = player.move_and_collide(Vector2(0, -30), true)
	check(
		hit != null and hit.get_collider() == layer and hit.get_normal().y > 0.5,
		"terrain is fully solid from below"
	)
	player.queue_free()
	var gym: Node = load("res://Levels/Sandbox/TerrainPainting/TerrainPaintGym.tscn").instantiate()
	check(gym.get_node("SnowTerrain").get_script() == null, "gym uses native editable terrain")
	check(gym.get_node("SnowDecoration").collision_enabled == false, "separate decoration layer")
	check(gym.get_node("CameraBounds").bounds_shape != null, "gym has camera bounds")
	gym.free()
	layer.queue_free()
	print("SNOW TERRAIN COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
