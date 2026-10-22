@tool
extends TileMapLayer
class_name PaintedSpikeLayer

@export_enum("YELLOW", "BLUE", "NORMAL") var affiliation: int = ColorState.Affiliation.NEUTRAL:
	set(value):
		affiliation = value
		_refresh_tint()
		_queue_rebuild()
@export_enum("Any touch", "Into spike face")
var damage_rule: int = EnvironmentBody.HazardType.ANY_TOUCH:
	set(value):
		damage_rule = value
		_queue_rebuild()
@export_range(0.0, 1.0, 0.05) var inactive_opacity: float = 0.25:
	set(value):
		inactive_opacity = value
		_refresh_tint()

var bodies: Array[PaintedSpikeBody] = []
var _rebuild_queued := false
var _active := true
var _last_signature: Array = []
# TileMap appearance changes can emit changed too; only authored changes rebuild bodies.


func _ready() -> void:
	collision_enabled = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	changed.connect(_queue_rebuild)
	_refresh_tint()
	_queue_rebuild()


func _update_cells(_coords: Array[Vector2i], _forced_cleanup: bool) -> void:
	_queue_rebuild()


func _refresh_tint() -> void:
	var tint := Color.WHITE
	if affiliation == ColorState.Affiliation.RED:
		tint = Color("f2ab37")
	elif affiliation == ColorState.Affiliation.BLUE:
		tint = Color("72f8ff")
	tint.a = 1.0 if _active or Engine.is_editor_hint() else inactive_opacity
	if not self_modulate.is_equal_approx(tint):
		self_modulate = tint


func set_spikes_active(active: bool) -> void:
	_active = active
	_refresh_tint()


func _queue_rebuild() -> void:
	if Engine.is_editor_hint() or not is_inside_tree() or _rebuild_queued:
		return
	_rebuild_queued = true
	call_deferred("_rebuild_deferred")


func _rebuild_deferred() -> void:
	if not _rebuild_queued:
		return
	_rebuild_queued = false
	var signature: Array = [affiliation, damage_rule, enabled, is_visible_in_tree(), tile_set]
	for cell in get_used_cells():
		signature.append(
			[
				cell,
				get_cell_source_id(cell),
				get_cell_atlas_coords(cell),
				get_cell_alternative_tile(cell)
			]
		)
	if signature == _last_signature:
		return
	_last_signature = signature
	rebuild()


func rebuild() -> void:
	_rebuild_queued = false
	if Engine.is_editor_hint():
		return
	for body in bodies:
		remove_child(body)
		body.queue_free()
	bodies.clear()
	if tile_set == null or not enabled or not is_visible_in_tree():
		return
	var by_direction: Dictionary = {}
	for cell in get_used_cells():
		var direction := _cell_direction(cell)
		if not by_direction.has(direction):
			by_direction[direction] = []
		by_direction[direction].append(cell)
	for direction in by_direction:
		var body := PaintedSpikeBody.new()
		body.name = "SpikeDirection%d" % bodies.size()
		body.rotation = Vector2.UP.angle_to(Vector2(direction))
		body.affiliation = affiliation
		body.hostile = true
		body.hazard_type = damage_rule
		body.print_debug = false
		body.collision_layer = 2
		body.collision_mask = 0
		var half := Vector2(tile_set.tile_size) * 0.5
		for cell in by_direction[direction]:
			var collider := CollisionPolygon2D.new()
			collider.position = map_to_local(cell).rotated(-body.rotation)
			collider.polygon = PackedVector2Array(
				[
					Vector2(-half.x, half.y),
					Vector2(-half.x * 0.5, -half.y * 0.5),
					Vector2(0, half.y),
					Vector2(half.x * 0.5, -half.y * 0.5),
					half
				]
			)
			# A brush may supply a custom silhouette, e.g. a single Spike2 tip.
			var tile_data := get_cell_tile_data(cell)
			if tile_set.get_physics_layers_count() > 0 and tile_data != null and tile_data.get_collision_polygons_count(0) > 0:
				var points := tile_data.get_collision_polygon_points(0, 0)
				for index in range(points.size()):
					points[index] = points[index].rotated(-body.rotation)
				collider.polygon = points
			body.add_child(collider)
		add_child(body)
		bodies.append(body)


func _cell_direction(cell: Vector2i) -> Vector2i:
	var index := posmod(get_cell_source_id(cell), 4)
	var direction: Vector2i = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][index]
	var alternative := get_cell_alternative_tile(cell)
	if alternative & TileSetAtlasSource.TRANSFORM_TRANSPOSE:
		direction = Vector2i(direction.y, direction.x)
	if alternative & TileSetAtlasSource.TRANSFORM_FLIP_H:
		direction.x = -direction.x
	if alternative & TileSetAtlasSource.TRANSFORM_FLIP_V:
		direction.y = -direction.y
	return direction
