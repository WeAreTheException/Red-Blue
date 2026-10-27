extends SceneTree
## Offline authoring tool. The resulting TileSet uses Godot's native terrain brush.
const OUTPUT := "res://Environment/Tiles/SnowTerrain/"
const SOURCE := "res://Environment/Tiles/Tiled/AdvePreview/AdveTiles.tres"
const SIDES := [
	TileSet.CELL_NEIGHBOR_TOP_SIDE,
	TileSet.CELL_NEIGHBOR_RIGHT_SIDE,
	TileSet.CELL_NEIGHBOR_BOTTOM_SIDE,
	TileSet.CELL_NEIGHBOR_LEFT_SIDE
]
var imported: TileSet
var world: TileSet


func _initialize() -> void:
	call_deferred("build")


func source(id: int, title: String) -> TileSetAtlasSource:
	var atlas := TileSetAtlasSource.new()
	atlas.resource_name = title
	atlas.texture = imported.get_source(imported.get_source_id(0)).texture
	atlas.texture_region_size = Vector2i(8, 8)
	world.add_source(atlas, id)
	return atlas


func add_tile(atlas: TileSetAtlasSource, coords: Vector2i, mask: int, weight := 1.0) -> void:
	var original: TileSetAtlasSource = imported.get_source(imported.get_source_id(0))
	assert(original.has_tile(coords), "Tile absent from YATI atlas: " + str(coords))
	var alternative := 0
	if atlas.has_tile(coords):
		alternative = atlas.create_alternative_tile(coords)
	else:
		atlas.create_tile(coords)
	var tile := atlas.get_tile_data(coords, alternative)
	tile.terrain_set = 1 if atlas == world.get_source(1) else 0
	tile.terrain = 0
	tile.probability = weight
	for side in range(4):
		tile.set_terrain_peering_bit(SIDES[side], 0 if mask & (1 << side) else -1)
	tile.set_collision_polygons_count(0, 1)
	tile.set_collision_polygon_points(
		0, 0, PackedVector2Array([Vector2(-4, -4), Vector2(4, -4), Vector2(4, 4), Vector2(-4, 4)])
	)
	tile.set_custom_data("surface", "grass" if atlas == world.get_source(1) else "snow")


func build() -> void:
	imported = load(SOURCE)
	world = TileSet.new()
	world.resource_name = "Snow and Grass - Native Smart Terrain"
	world.tile_size = Vector2i(8, 8)
	world.add_physics_layer()
	world.set_physics_layer_collision_layer(0, 2)
	world.set_physics_layer_collision_mask(0, 0)
	world.add_custom_data_layer()
	world.set_custom_data_layer_name(0, "surface")
	world.set_custom_data_layer_type(0, TYPE_STRING)
	# Each biome has its own native terrain set. Painting one never picks the other.
	for biome in range(2):
		world.add_terrain_set()
		world.set_terrain_set_mode(biome, TileSet.TERRAIN_MODE_MATCH_SIDES)
		world.add_terrain(biome)
		world.set_terrain_name(biome, 0, "Snow" if biome == 0 else "Grass")
		world.set_terrain_color(biome, 0, Color("dce6f1") if biome == 0 else Color("28724e"))
	var snow := source(0, "Snow edges, corners and fill")
	var grass := source(1, "Grass edges, corners and fill")
	for biome in range(2):
		var atlas := snow if biome == 0 else grass
		var top := 15 if biome == 0 else 8
		for y in range(5):
			for x in range(1, 6):
				var mask := 15
				if y == 0:
					mask &= ~1
				if x == 5:
					mask &= ~2
				if y == 4:
					mask &= ~4
				if x == 1:
					mask &= ~8
				var weight := 0.15 if mask == 15 and y == 1 else 1.0
				add_tile(atlas, Vector2i(x, top + y), mask, weight)
		# Use existing caps for narrow shapes; no source pixels are changed.
		for fallback in [
			[0, Vector2i(7, 16 if biome == 0 else 9)],
			[1, Vector2i(3, top + 4)],
			[2, Vector2i(1, top + 2)],
			[4, Vector2i(3, top)],
			[8, Vector2i(5, top + 2)],
			[5, Vector2i(1, top + 2)],
			[10, Vector2i(3, top)]
		]:
			add_tile(atlas, fallback[1], fallback[0])
	var details := source(2, "Decoration only - plants and icicles")
	var cutout := ShaderMaterial.new()
	cutout.shader = load(OUTPUT + "DecorCutout.gdshader")
	for y in [7, 20]:
		for x in range(1, 6):
			var coords := Vector2i(x, y)
			details.create_tile(coords)
			var data := details.get_tile_data(coords, 0)
			data.material = cutout
			data.set_custom_data("surface", "decoration")
	assert(ResourceSaver.save(world, OUTPUT + "SnowTerrain.tres") == OK)
	print("SNOW TERRAIN BUILT: native rules, random variants, full-cell collision")
	quit()
