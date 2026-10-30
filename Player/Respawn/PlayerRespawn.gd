extends Node
class_name PlayerRespawn

var player: PlayerRoot
var _initial_position: Vector2


func _ready() -> void:
	player = get_parent() as PlayerRoot
	if player != null:
		_initial_position = player.global_position


func respawn() -> bool:
	if not is_instance_valid(player):
		return false

	# Standalone player instances can respawn before touching a checkpoint.
	if is_instance_valid(player.respawn_point):
		player.global_position = (
			player.respawn_point.get_spawn_position()
			if player.respawn_point.has_method("get_spawn_position")
			else player.respawn_point.global_position
		)
	else:
		player.global_position = _initial_position

	if is_instance_valid(player.respawn_point):
		var doorway := player.respawn_point.get_parent() as RoomGateway
		if doorway != null:
			doorway.suppress_arrival(player)

	player.velocity = Vector2.ZERO
	player.movement.reset_movement()
	for node in get_tree().get_nodes_in_group(CameraFollow.CAMERA_FOLLOW_GROUP):
		if node is CameraFollow:
			node.snap_to_player()
	return true
