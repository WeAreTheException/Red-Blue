extends Node

signal player_registered(player: PlayerRoot)

signal player_unregistered(player: PlayerRoot)

var player: PlayerRoot = null


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)

	get_tree().node_removed.connect(_on_node_removed)

	call_deferred("_find_existing_player")


func get_player() -> PlayerRoot:
	if (
		is_instance_valid(player)
		and player.is_inside_tree()
		and not player.is_queued_for_deletion()
	):
		return player

	player = null

	_find_existing_player()

	return player


func _on_node_added(node: Node) -> void:
	if not node is PlayerRoot:
		return

	_set_player(node as PlayerRoot)


func _on_node_removed(node: Node) -> void:
	if player == null:
		return

	if node != player:
		return

	var previous_player := player

	player = null

	player_unregistered.emit(previous_player)

	call_deferred("_find_existing_player")


func _find_existing_player() -> void:
	if (
		is_instance_valid(player)
		and player.is_inside_tree()
		and not player.is_queued_for_deletion()
	):
		return

	player = null

	for node in get_tree().get_nodes_in_group(PlayerRoot.PLAYER_GROUP):
		if node is PlayerRoot and not node.is_queued_for_deletion():
			_set_player(node as PlayerRoot)
			return


func _set_player(new_player: PlayerRoot) -> void:
	if new_player == null:
		return

	if player != null and is_instance_valid(player) and player == new_player:
		return

	player = new_player

	player_registered.emit(player)
