@tool
extends TileMapLayer
## End braces appear only where a plank meets a solid tile, including another layer.

const CUTOUT := preload("res://Environment/Tiles/OneWayPlatforms/PlankCutout.gdshader")
var _caps: Array[ShaderMaterial] = []
var _support_states: Dictionary = {}
var _queued := false
var _refresh_time := 0.0

func _ready() -> void:
	for hidden in [true, false]:
		var cap := ShaderMaterial.new()
		cap.shader = CUTOUT
		cap.set_shader_parameter("hide_support", hidden)
		_caps.append(cap)
	get_tree().node_added.connect(_on_node_added)
	_queue_update()

func _process(delta: float) -> void:
	# set_cell/erase_cell do not emit TileMapLayer.changed. Poll gently so
	# painting, erasing, and moving adjacent layers update in the editor too.
	_refresh_time -= delta
	if _refresh_time <= 0.0:
		_refresh_time = 0.1
		_queue_update()

func _on_node_added(node: Node) -> void:
	if node is TileMapLayer:
		_queue_update()

func _queue_update() -> void:
	if _queued or not is_inside_tree():
		return
	_queued = true
	_refresh_supports.call_deferred()

func _is_cap(coords: Vector2i) -> bool:
	if tile_set == null:
		return false
	var id := get_cell_source_id(coords)
	if id < 0:
		return false
	var source := tile_set.get_source(id)
	var atlas := get_cell_atlas_coords(coords)
	return source.resource_name == "One-way wooden planks" and atlas.y == 0 and atlas.x in [0, 4]

func _refresh_supports() -> void:
	_queued = false
	if not is_inside_tree():
		return
	var scene: Node = get_tree().edited_scene_root if Engine.is_editor_hint() else get_tree().current_scene
	if scene == null:
		scene = get_tree().root
	var layers := scene.find_children("*", "TileMapLayer", true, false)
	if scene is TileMapLayer:
		layers.append(scene)
	for layer in layers:
		if not layer.changed.is_connected(_queue_update):
			layer.changed.connect(_queue_update)
		if not layer.item_rect_changed.is_connected(_queue_update):
			layer.item_rect_changed.connect(_queue_update)
	var next := {}
	for coords in get_used_cells():
		if not _is_cap(coords):
			continue
		var direction := Vector2i.LEFT if get_cell_atlas_coords(coords).x == 0 else Vector2i.RIGHT
		var point := to_global(map_to_local(coords + direction))
		next[coords] = _has_solid_tile(point, layers)
	if next != _support_states:
		_support_states = next
		notify_runtime_tile_data_update()

func _has_solid_tile(point: Vector2, layers: Array[Node]) -> bool:
	for node in layers:
		var layer := node as TileMapLayer
		if not layer.enabled or not layer.collision_enabled or layer.tile_set == null:
			continue
		if layer.tile_set.get_physics_layers_count() == 0:
			continue
		if (layer.tile_set.get_physics_layer_collision_layer(0) & 2) == 0:
			continue
		var data := layer.get_cell_tile_data(layer.local_to_map(layer.to_local(point)))
		if data == null:
			continue
		for polygon in data.get_collision_polygons_count(0):
			if not data.is_collision_polygon_one_way(0, polygon):
				return true
	return false

func _use_tile_data_runtime_update(coords: Vector2i) -> bool:
	return not _caps.is_empty() and _is_cap(coords)

func _tile_data_runtime_update(coords: Vector2i, data: TileData) -> void:
	data.material = _caps[1 if _support_states.get(coords, false) else 0]
