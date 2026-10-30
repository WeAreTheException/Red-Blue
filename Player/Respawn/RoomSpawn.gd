extends Marker2D
class_name RoomSpawn
## A room's initial/death spawn. No area, collider or doorway is required.
@export var spawn_id: StringName = &"default"
@export var player_scene: PackedScene


func get_spawn_position() -> Vector2:
	return global_position


func _ready() -> void:
	call_deferred("_spawn_if_standalone")


func _spawn_if_standalone() -> void:
	if get_tree().get_first_node_in_group("room_manager") != null:
		return
	if PlayerLocator.get_player() != null:
		return
	ensure_player(get_tree().current_scene)
	get_tree().call_group("camera_follow", "snap_to_player")


func ensure_player(parent: Node = null) -> PlayerRoot:
	var existing := PlayerLocator.get_player()
	if existing != null:
		return existing
	if parent == null:
		parent = get_tree().current_scene
	var scene := player_scene if player_scene != null else load("res://Player.tscn") as PackedScene
	var spawned := scene.instantiate() as PlayerRoot
	if spawned == null:
		push_error("RoomSpawn: Player scene must have a PlayerRoot root.")
		return null
	spawned.name = "Player"
	spawned.process_mode = Node.PROCESS_MODE_PAUSABLE
	spawned.position = (
		(parent as Node2D).to_local(global_position) if parent is Node2D else global_position
	)
	spawned.respawn_point = self
	parent.add_child(spawned)
	return spawned
