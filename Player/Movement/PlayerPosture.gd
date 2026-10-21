extends RefCounted
class_name PlayerPosture

var player: PlayerRoot
var state: PlayerMovementState
var collision: PlayerCollision
var collider: CollisionShape2D
var normal_shape: RectangleShape2D
var duck_shape: RectangleShape2D
var normal_position: Vector2
var duck_position: Vector2
var visual_top: float
var visual_bottom: float


func setup(
	source_player: PlayerRoot, source_state: PlayerMovementState, source_collision: PlayerCollision
) -> void:
	player = source_player
	state = source_state
	collision = source_collision
	collider = player.get_node("CollisionShape2D") as CollisionShape2D
	# Keep collider resources private to each player instance.
	normal_shape = collider.shape.duplicate() as RectangleShape2D
	normal_position = collider.position
	duck_shape = normal_shape.duplicate() as RectangleShape2D
	duck_shape.size.y = minf(player.DuckHeight, normal_shape.size.y)
	duck_position = normal_position + Vector2(0, (normal_shape.size.y - duck_shape.size.y) * 0.5)
	visual_top = player.player_visual.offset_top
	visual_bottom = player.player_visual.offset_bottom
	sync()


func can_stand(offset: Vector2 = Vector2.ZERO) -> bool:
	return not collision.solid_at(offset, normal_shape, normal_position)


func set_ducking(duck: bool) -> bool:
	if not duck and (state.Ducking or collider.shape == duck_shape) and not can_stand():
		return false
	state.Ducking = duck
	sync()
	return true


func sync() -> void:
	# Other movement actions can request standing; a low ceiling still wins.
	if not state.Ducking and collider.shape == duck_shape and not can_stand():
		state.Ducking = true
	var next_shape := duck_shape if state.Ducking else normal_shape
	if collider.shape != next_shape:
		collider.shape = next_shape
	collider.position = duck_position if state.Ducking else normal_position
	player.player_visual.offset_top = (
		visual_bottom - duck_shape.size.y if state.Ducking else visual_top
	)


func update_normal() -> void:
	if state.onGround and state.moveY == 1:
		set_ducking(true)
	elif state.Ducking:
		set_ducking(false)


func reset() -> void:
	state.Ducking = false
	collider.shape = normal_shape
	collider.position = normal_position
	player.player_visual.offset_top = visual_top
