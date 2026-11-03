extends AnimatableBody2D
## Constant-speed falling solid. Terrain never stops it; only the player is pushed.

@export var fall_speed: float = 48.0
@export var platform_size := Vector2(24, 24)
@export var fall_distance: float = 440.0
var _travelled := 0.0
var _remainder := 0.0

func _ready() -> void:
	process_physics_priority = -100
	# PlayerPlatformMotion handles riding; do not also use engine transform syncing.
	sync_to_physics = false
	collision_layer = 2
	collision_mask = 0
	var rectangle := RectangleShape2D.new()
	rectangle.size = platform_size
	$CollisionShape2D.shape = rectangle
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-platform_size * 0.5, platform_size), Color("011424"))
	draw_rect(Rect2(-platform_size * 0.5 + Vector2.ONE, platform_size - Vector2.ONE * 2), Color("849bad"))
	draw_line(-platform_size * 0.5 + Vector2(2, 2), Vector2(platform_size.x * 0.5 - 2, -platform_size.y * 0.5 + 2), Color("c6d9dd"))

func _physics_process(delta: float) -> void:
	_remainder += maxf(fall_speed, 0.0) * delta
	var pixels := floori(_remainder)
	_remainder -= pixels
	for step in pixels:
		_push_player_below()
		global_position.y += 1.0
		_travelled += 1.0
	if _travelled >= fall_distance:
		queue_free()

func _push_player_below() -> void:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = $CollisionShape2D.shape
	query.transform = $CollisionShape2D.global_transform.translated(Vector2.DOWN)
	query.collision_mask = 1
	for result in get_world_2d().direct_space_state.intersect_shape(query):
		var player := result.collider as PlayerRoot
		if player == null or player.get_death().is_dead:
			continue
		var collider := player.get_node("CollisionShape2D") as CollisionShape2D
		if collider == null or collider.disabled:
			continue
		var player_rect: Rect2 = collider.global_transform * collider.shape.get_rect()
		var bottom := global_position.y + platform_size.y * 0.5 + 1.0
		var push := bottom - player_rect.position.y
		if push <= 0.0:
			continue
		var before := player.global_position.y
		player.movement.player_collision.carry_motion(Vector2(0, push), self)
		# A solid floor may trap the player, but can never stop this obstacle.
		if player.global_position.y - before < push - 0.1:
			player.get_death().die()
