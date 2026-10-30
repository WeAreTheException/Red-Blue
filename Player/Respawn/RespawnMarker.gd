@tool
extends Area2D
class_name RespawnMarker

@export_tool_button("Snap marker to 8px grid") var snap_marker: Callable = _snap_marker

func _snap_marker() -> void:
	position = position.snapped(Vector2(8, 8))

@export_group("Room Spawn")

@export var spawn_id: StringName = &"default"

# Optional override; otherwise use the project's authored player scene.
@export var spawn_point: Node2D

func get_spawn_position() -> Vector2:
	return spawn_point.global_position if is_instance_valid(spawn_point) else global_position

@export var player_scene: PackedScene

@export_group("Debug")

@export var print_debug: bool = false


func _ready() -> void:
	if Engine.is_editor_hint(): return
	body_entered.connect(_on_body_entered)
	add_to_group("respawn_markers")
	call_deferred("_spawn_if_missing")


func _on_body_entered(body: Node2D) -> void:
	var player := body as PlayerRoot

	if player == null:
		return

	player.respawn_point = self

	if print_debug:
		print("RESPAWN POINT SET -> ", name, " | ", global_position)


func ensure_player(parent: Node = null) -> PlayerRoot:
	var existing := PlayerLocator.get_player()
	if existing != null:
		return existing
	if parent == null:
		parent = _scene_root()
	var scene := player_scene if player_scene != null else load("res://Player.tscn") as PackedScene
	var spawned := scene.instantiate() as PlayerRoot
	if spawned == null:
		push_error("RespawnMarker: Player scene must have a PlayerRoot root.")
		return null
	spawned.name = "Player"
	spawned.process_mode = Node.PROCESS_MODE_PAUSABLE
	spawned.position = (
		(parent as Node2D).to_local(get_spawn_position()) if parent is Node2D else get_spawn_position()
	)
	spawned.respawn_point = self
	parent.add_child(spawned)
	return spawned


func _spawn_if_missing() -> void:
	if PlayerLocator.get_player() != null:
		return
	# A chapter manager chooses its starting room and marker, independently of ready order.
	if get_tree().get_first_node_in_group("room_manager") != null:
		return
	var scene := _scene_root()
	var selected: RespawnMarker = null
	for node in get_tree().get_nodes_in_group("respawn_markers"):
		if not scene.is_ancestor_of(node):
			continue
		if selected == null:
			selected = node as RespawnMarker
		if node.spawn_id == &"from_left" and selected.spawn_id != &"default":
			selected = node as RespawnMarker
		if node.spawn_id == &"default":
			selected = node as RespawnMarker
			break
	if selected != self:
		return
	ensure_player(scene)
	get_tree().call_group("camera_follow", "snap_to_player")


func _scene_root() -> Node:
	var scene := get_tree().current_scene
	if scene != null and scene.is_ancestor_of(self):
		return scene
	var top: Node = self
	while top.get_parent() != get_tree().root:
		top = top.get_parent()
	return top
