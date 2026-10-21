@tool
extends TileMapLayer
class_name PaintedColorLayer

@export_enum("RED", "BLUE") var affiliation: int = ColorState.Affiliation.RED:
	set(value):
		affiliation = value
		_refresh_editor_tint()
		_queue_rebuild()
@export var red_color: Color = Color("d52020"):
	set(value):
		red_color = value
		_refresh_editor_tint()
		_queue_rebuild()
@export var blue_color: Color = Color("436eb1"):
	set(value):
		blue_color = value
		_refresh_editor_tint()
		_queue_rebuild()
@export_range(0.0, 1.0, 0.05) var inactive_opacity: float = 0.2:
	set(value):
		inactive_opacity = value
		_queue_rebuild()

var regions: Array[PaintedColorRegion] = []
var _rebuild_queued: bool = false


func _ready() -> void:
	# Native tile collision is deliberately unused: the generated regions own it.
	collision_enabled = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	changed.connect(_queue_rebuild)
	_refresh_editor_tint()
	if not Engine.is_editor_hint():
		_queue_rebuild()


func _update_cells(_coords: Array[Vector2i], _forced_cleanup: bool) -> void:
	if is_inside_tree():
		_queue_rebuild()


func _refresh_editor_tint() -> void:
	self_modulate = (
		(red_color if affiliation == ColorState.Affiliation.RED else blue_color)
		if Engine.is_editor_hint()
		else Color(1, 1, 1, 0)
	)


func _queue_rebuild() -> void:
	if Engine.is_editor_hint() or not is_inside_tree() or _rebuild_queued:
		return
	_rebuild_queued = true
	call_deferred("_rebuild_deferred")


func _rebuild_deferred() -> void:
	if not _rebuild_queued:
		return
	rebuild()


func rebuild() -> void:
	_rebuild_queued = false
	if Engine.is_editor_hint():
		return
	# Rebuild only when authored cells change, never during ordinary movement/color swaps.
	for region in regions:
		remove_child(region)
		region.queue_free()
	regions.clear()
	if tile_set == null or not enabled or not is_visible_in_tree():
		return
	var remaining: Dictionary = {}
	for cell in get_used_cells():
		remaining[cell] = true
	var ordered := get_used_cells()
	ordered.sort_custom(_cell_before)
	for cell in ordered:
		if not remaining.has(cell):
			continue
		var connected: Array[Vector2i] = [cell]
		remaining.erase(cell)
		var cursor := 0
		while cursor < connected.size():
			var current := connected[cursor]
			cursor += 1
			for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var neighbor: Vector2i = current + step
				if remaining.has(neighbor):
					remaining.erase(neighbor)
					connected.append(neighbor)
		var rectangles: Array[Rect2] = []
		var size := Vector2(tile_set.tile_size)
		for rectangle in merge_cells(connected):
			rectangles.append(
				Rect2(Vector2(rectangle.position) * size, Vector2(rectangle.size) * size)
			)
		var region := PaintedColorRegion.new()
		region.name = "BlockRegion%d" % regions.size()
		region.configure(
			rectangles,
			affiliation,
			red_color if affiliation == ColorState.Affiliation.RED else blue_color,
			inactive_opacity
		)
		add_child(region)
		regions.append(region)


static func _cell_before(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)


static func merge_cells(cells: Array[Vector2i]) -> Array[Rect2i]:
	var rectangles: Array[Rect2i] = []
	var remaining: Dictionary = {}
	for cell in cells:
		remaining[cell] = true
	var ordered := cells.duplicate()
	ordered.sort_custom(_cell_before)
	for origin in ordered:
		if not remaining.has(origin):
			continue
		var width := 1
		while remaining.has(origin + Vector2i(width, 0)):
			width += 1
		var height := 1
		while true:
			var full_row := true
			for x in range(width):
				if not remaining.has(origin + Vector2i(x, height)):
					full_row = false
					break
			if not full_row:
				break
			height += 1
		for y in range(height):
			for x in range(width):
				remaining.erase(origin + Vector2i(x, y))
		rectangles.append(Rect2i(origin, Vector2i(width, height)))
	return rectangles
