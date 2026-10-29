@tool
extends TileMapLayer
## Connected ledges crumble together. Visual shake never moves their collision.
@export_range(0.05, 2.0) var warning_time := 0.35
@export_range(0.1, 10.0) var respawn_time := 2.0
@export_range(0.0, 0.1) var tile_stagger := 0.025
@export_range(0.0, 10.0) var shake_frequency := 4.0
var _active: Dictionary = {}
var _previous_player_bounds := Rect2()
var _has_previous_player_bounds := false


func _ready() -> void:
	physics_quadrant_size = 1
	if not Engine.is_editor_hint():
		add_to_group("temporary_platforms")
		PlayerEvents.player_respawned.connect(_reset)


func trigger(cell: Vector2i) -> void:
	if get_cell_source_id(cell) < 0 or _active.has(cell):
		return
	var pending: Array[Vector2i] = [cell]
	var seen: Dictionary = {}
	while not pending.is_empty():
		var next: Vector2i = pending.pop_front()
		if seen.has(next) or get_cell_source_id(next) < 0 or _active.has(next):
			continue
		seen[next] = true
		_active[next] = {
			"time": -seen.size() * tile_stagger,
			"hidden": false,
			"source": get_cell_source_id(next),
			"atlas": get_cell_atlas_coords(next),
			"alternative": get_cell_alternative_tile(next),
		}
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			pending.append(next + offset)
	notify_runtime_tile_data_update()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var player := PlayerLocator.get_player()
	if player != null and not player.is_queued_for_deletion():
		_trigger_side_contacts(player)
		var hit := player.move_and_collide(Vector2.DOWN, true)
		if hit != null and hit.get_collider() == self and hit.get_normal().y < -0.5:
			trigger(get_coords_for_body_rid(hit.get_collider_rid()))
	if _active.is_empty():
		return
	for cell in _active.keys():
		var state: Dictionary = _active[cell]
		state.time += delta
		if state.time >= warning_time and not state.hidden:
			state.hidden = true
			# Remove the real cell so both rendering and physics disappear together.
			erase_cell(cell)
		if state.time >= warning_time + respawn_time and not _occupied(cell):
			_restore_cell(cell, state)
			_active.erase(cell)
	notify_runtime_tile_data_update()
	queue_redraw()


func _trigger_side_contacts(player: PlayerRoot) -> void:
	# Detect resting side contact too, even when no movement collision is produced.
	var collider := player.get_node("CollisionShape2D") as CollisionShape2D
	var shape := collider.shape as RectangleShape2D
	var body := global_transform.affine_inverse() * (
		collider.global_transform * Rect2(-shape.size * 0.5, shape.size)
	)
	var previous := _previous_player_bounds if _has_previous_player_bounds else body
	_previous_player_bounds = body
	_has_previous_player_bounds = true
	var nearby := body.merge(previous).grow(1.0)
	var first := local_to_map(nearby.position)
	var last := local_to_map(nearby.end)
	var half := Vector2(tile_set.tile_size) * 0.5
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			if get_cell_source_id(cell) < 0:
				continue
			var tile := Rect2(map_to_local(cell) - half, half * 2.0)
			# Require vertical overlap; touching the underside alone does not crumble it.
			if body.end.y <= tile.position.y or body.position.y >= tile.end.y:
				continue
			var from_left := (
				previous.end.x <= tile.position.x + 1.0
				and body.end.x >= tile.position.x - 1.0
				and body.position.x < tile.position.x
			)
			var from_right := (
				previous.position.x >= tile.end.x - 1.0
				and body.position.x <= tile.end.x + 1.0
				and body.end.x > tile.end.x
			)
			if from_left or from_right:
				trigger(cell)


func _occupied(cell: Vector2i) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(8, 8) * global_scale.abs()
	query.shape = box
	query.transform = Transform2D(global_rotation, to_global(map_to_local(cell)))
	query.collision_mask = 1
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _use_tile_data_runtime_update(coords: Vector2i) -> bool:
	return _active.has(coords) and not _active[coords].hidden


func _tile_data_runtime_update(coords: Vector2i, data: TileData) -> void:
	var state: Dictionary = _active[coords]
	if state.time >= 0 and shake_frequency > 0:
		# Brief one-pixel nudges, with long rests; never oscillate two pixels.
		var phase := fposmod(state.time * shake_frequency + coords.x * 0.13, 1.0)
		if phase < 0.2:
			data.texture_origin.y += 1


func _draw() -> void:
	for cell in _active:
		if _active[cell].hidden:
			draw_rect(
				Rect2(map_to_local(cell) - Vector2(4, 4), Vector2(8, 8)),
				Color("7c88a1"),
				false,
				1.0
			)


func _restore_cell(cell: Vector2i, state: Dictionary) -> void:
	# Recreate native TileMap physics from the unchanged atlas collider.
	set_cell(cell, state.source, state.atlas, state.alternative)


func _reset(_player: Node = null) -> void:
	_has_previous_player_bounds = false
	for cell in _active:
		if _active[cell].hidden:
			_restore_cell(cell, _active[cell])
	_active.clear()
	notify_runtime_tile_data_update()
	queue_redraw()
