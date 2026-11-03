extends TileMapLayer
## Same painted tiles: blue player = ice, yellow/red player = lethal lava.

var _lava := false
const SURFACE_SHADER := preload("res://Environment/Tiles/SlipperyTerrain/IceLava.gdshader")
var _surface_material: ShaderMaterial

func _ready() -> void:
	_surface_material = ShaderMaterial.new()
	_surface_material.shader = SURFACE_SHADER
	material = _surface_material
	var state := ColorSystemRoot.instance.color_state
	state.color_changed.connect(_on_color_changed)
	state.initial_color_set.connect(_apply_color)
	_apply_color(state.current_color)

func is_ice() -> bool:
	return not _lava

func _on_color_changed(_previous: int, current: int) -> void:
	_apply_color(current)

func _apply_color(current: int) -> void:
	_lava = current == ColorState.PlayerColor.RED
	_surface_material.set_shader_parameter("top_color", Color("f2ab37") if _lava else Color(0.75, 0.95, 1.0))
	_surface_material.set_shader_parameter("bottom_color", Color("cd5f2a") if _lava else Color(0.25, 0.65, 0.8))

func on_player_collision(player: PlayerRoot, _incoming_speed: Vector2) -> void:
	if _lava:
		player.get_death().die()

func _physics_process(_delta: float) -> void:
	if not _lava:
		return
	var player := PlayerLocator.get_player()
	if player == null or player.get_death().is_dead:
		return
	# Resting contact must also kill, including switching color while standing still.
	var collider := player.get_node("CollisionShape2D") as CollisionShape2D
	if collider.disabled:
		return
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = collider.shape
	query.transform = collider.global_transform
	query.margin = 0.001
	query.collision_mask = tile_set.get_physics_layer_collision_layer(0)
	# Pixel movement intentionally rests up to one pixel short of a solid.
	# Match that contact reach on every side, rather than requiring overlap.
	for offset in [Vector2.ZERO, Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		query.transform = collider.global_transform.translated(offset)
		for result in get_world_2d().direct_space_state.intersect_shape(query):
			if result.collider == self:
				on_player_collision(player, Vector2.ZERO)
				return
