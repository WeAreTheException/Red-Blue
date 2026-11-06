extends AnimatableBody2D
## A single moving solid, reusing the standard temporary tile's feedback/timers.

var home := Vector2.ZERO
var copy_offset := 0.0
var tile_size := Vector2(8,8)
var _in_lane := true
var _despawned := false
var _shape: CollisionShape2D
var _visual: TileMapLayer

func _ready() -> void:
	sync_to_physics = false
	# Moving tiles live on their own layer. The player checks both the world
	# terrain layer (2) and this moving-platform layer (4).
	collision_layer = 4
	collision_mask = 0
	process_physics_priority = 20
	_visual = $TemporaryTile
	_shape = CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = tile_size
	_shape.shape = rectangle
	_shape.position = tile_size * 0.5
	add_child(_shape)

func place(next: Vector2, left: float, width: float) -> void:
	if _despawned:
		return
	# Wrapping happens off the playable strip. Never teleport a rider with it.
	if absf(next.x-position.x) > maxf(width,8.0):
		var player := PlayerLocator.get_player()
		if player != null and player.movement.player_platform.support == self:
			player.movement.player_platform.reset()
	var active := next.x+tile_size.x > left and next.x < left+width
	if active and _would_hit_world_terrain(next):
		_despawn()
		return
	position = next
	if _in_lane and not active and is_instance_valid(_visual):
		_visual._reset()
	_in_lane = active
	visible = active
	if is_instance_valid(_visual):
		_visual.set_physics_process(active)
	_sync_collision()

func _physics_process(_delta: float) -> void:
	_sync_collision()

func _sync_collision() -> void:
	if not is_instance_valid(_shape) or not is_instance_valid(_visual):
		return
	var solid := not _despawned and _in_lane and _visual.get_cell_source_id(Vector2i.ZERO) >= 0
	collision_layer = 4 if solid else 0
	_shape.disabled = not solid


func _would_hit_world_terrain(next: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var box := RectangleShape2D.new()
	box.size = tile_size
	query.shape = box
	query.transform = Transform2D(0.0, next + tile_size * 0.5)
	# Layer 2 is the project's world-terrain layer. Moving platforms use layer 4,
	# so they never delete each other.
	query.collision_mask = 2
	query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		var collider := hit.get("collider") as Node
		if collider != null and collider != _visual:
			return true
	return false


func _despawn() -> void:
	_despawned = true
	visible = false
	if is_instance_valid(_visual):
		_visual.set_physics_process(false)
	_sync_collision()
