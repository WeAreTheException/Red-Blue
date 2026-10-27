extends Node
var failures := 0
var checks := 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("YATI: " + message)


func _ready() -> void:
	var packed: PackedScene = load("res://Environment/Tiles/Tiled/AdvePreview/map.tmx")
	check(packed != null, "TMX imports as PackedScene")
	var map := packed.instantiate()
	var layers: Array = (
		[map] if map is TileMapLayer else map.find_children("*", "TileMapLayer", true, false)
	)
	check(layers.size() == 1, "authored layer imports")
	var layer: TileMapLayer = layers[0]
	check(layer.tile_set.tile_size == Vector2i(8, 8), "TSX grid respected")
	var xml := FileAccess.get_file_as_string("res://Environment/Tiles/Tiled/AdvePreview/map.tmx")
	var csv := xml.get_slice('<data encoding="csv">', 1).get_slice("</data>", 0)
	var ids := csv.strip_edges().split(",")
	var expected_cells := 0
	for i in range(ids.size()):
		var gid := int(ids[i]) & 0x0fffffff
		var cell := Vector2i(i % 54, floori(i / 54.0))
		if gid == 0:
			check(layer.get_cell_source_id(cell) == -1, "empty tile preserved")
			continue
		expected_cells += 1
		var expected := Vector2i((gid - 1) % 24, floori((gid - 1) / 24.0))
		check(
			layer.get_cell_atlas_coords(cell) == expected,
			"TMX tile ID maps to exact TSX atlas coordinates"
		)
	check(layer.get_used_cells().size() == expected_cells, "every source cell preserved")
	check(layer.tile_set.get_physics_layers_count() == 0, "no collisions invented for art-only TSX")
	var atlas_map: Node = load("res://Environment/Tiles/Tiled/AdvePreview/atlas.tmx").instantiate()
	var atlas_layer: TileMapLayer = (
		atlas_map
		if atlas_map is TileMapLayer
		else atlas_map.find_children("*", "TileMapLayer", true, false)[0]
	)
	check(atlas_layer.get_used_cells().size() == 504, "full atlas exposes all 504 tiles")
	check(
		(
			atlas_layer.tile_set.resource_path
			== "res://Environment/Tiles/Tiled/AdvePreview/AdveTiles.tres"
		),
		"YATI exports native TileSet resource"
	)
	map.free()
	atlas_map.free()
	print("YATI COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
