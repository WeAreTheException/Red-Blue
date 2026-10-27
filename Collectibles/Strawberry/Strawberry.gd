extends Area2D

signal picked_up(player: PlayerRoot)
signal earned
signal returned_to_spawn

enum State { IDLE, PENDING, EARNED }

@export var collection_id: StringName = &""
@export var level_root: Node2D
@export_range(0.05, 0.5, 0.01) var follow_delay := 0.12
@export_range(1.0, 40.0, 1.0) var follow_smoothing := 18.0
@export_range(0.1, 1.0, 0.05) var collected_scale := 0.5
@export_range(1.0, 16.0, 0.5) var hover_side_gap := 5.0
@export_range(0.0, 12.0, 0.5) var hover_height := 3.0

var state := State.IDLE
var carrier: PlayerRoot
var origin_room: Node
var collection_key := ""
var _spawn_position: Vector2
var _initialized := false
var _age := 0.0
var _history: Array[Vector2] = []
var _idle_art_scale := Vector2.ONE
@onready var art: AnimatedSprite2D = $Art


func _ready() -> void:
	_spawn_position = global_position
	_idle_art_scale = art.scale
	body_entered.connect(try_pickup)
	art.animation_finished.connect(_on_animation_finished)
	call_deferred("_initialize")


func _initialize() -> void:
	origin_room = level_root if is_instance_valid(level_root) else _find_room()
	var run_root := origin_room
	if origin_room.get_parent() != null and origin_room.get_parent().is_in_group("room_manager"):
		run_root = origin_room.get_parent().get_parent()
	StrawberryProgress.begin_run(run_root)
	var room_key: String = origin_room.scene_file_path
	if room_key.is_empty():
		room_key = String(origin_room.name)
	var local_id := String(collection_id)
	if local_id.is_empty():
		local_id = String(origin_room.get_path_to(self))
	collection_key = room_key + "::" + local_id
	_initialized = true
	if StrawberryProgress.is_earned(collection_key):
		state = State.EARNED
		visible = false
		set_deferred("monitoring", false)


func _find_room() -> Node:
	var node := get_parent()
	var scene_root: Node
	while node != null:
		if node.get_parent() != null and node.get_parent().is_in_group("room_manager"):
			return node
		if scene_root == null and not node.scene_file_path.is_empty():
			scene_root = node
		node = node.get_parent()
	return scene_root if scene_root != null else get_parent()


func try_pickup(body: Node2D) -> void:
	if not _initialized or state != State.IDLE or not body is PlayerRoot:
		return
	var player := body as PlayerRoot
	if player.get_death().is_dead:
		return
	if not StrawberryProgress.track_pending(self):
		return
	carrier = player
	state = State.PENDING
	art.scale = _idle_art_scale * collected_scale
	# Followers keep up with the player during the chapter's paused camera pan.
	# Engine time-scale hitstop still freezes their animation/movement normally.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_history.clear()
	set_deferred("monitoring", false)
	carrier.get_death().death_started.connect(return_to_spawn)
	picked_up.emit(player)


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	_age += delta
	art.position.y = sin(_age * 3.0) * 1.5
	if state != State.PENDING:
		return
	if not is_instance_valid(carrier):
		return_to_spawn()
		return
	var slot := StrawberryProgress.follow_slot(self, carrier)
	_history.append(_follow_anchor())
	var samples := maxi(1, ceili((follow_delay + slot * 0.08) / delta))
	while _history.size() > samples:
		_history.pop_front()
	global_position = global_position.lerp(_history[0], 1.0 - exp(-follow_smoothing * delta))


func _follow_anchor() -> Vector2:
	var visual := carrier.player_visual
	var bounds := visual.global_transform * visual.get_rect()
	var facing := carrier.movement.movement_state.Facing
	# Hover behind and above the actual sprite silhouette, never on its body.
	return Vector2(
		bounds.get_center().x - facing * (bounds.size.x * 0.5 + hover_side_gap),
		bounds.position.y - hover_height
	)


func return_to_spawn() -> void:
	if state != State.PENDING:
		return
	_release_carrier()
	StrawberryProgress.forget_pending(self)
	state = State.IDLE
	process_mode = Node.PROCESS_MODE_INHERIT
	_history.clear()
	global_position = _spawn_position
	visible = true
	art.scale = _idle_art_scale
	art.play(&"idle")
	art.set_frame_and_progress(0, 0.0)
	set_deferred("monitoring", true)
	returned_to_spawn.emit()


func bank() -> void:
	if state != State.PENDING:
		return
	var visual := carrier.player_visual
	var bounds := visual.global_transform * visual.get_rect()
	global_position = Vector2(bounds.get_center().x, bounds.position.y - 4.0)
	_release_carrier()
	state = State.EARNED
	process_mode = Node.PROCESS_MODE_INHERIT
	_history.clear()
	art.position = Vector2.ZERO
	art.play(&"collect")
	earned.emit()


func _release_carrier() -> void:
	if (
		is_instance_valid(carrier)
		and carrier.get_death().death_started.is_connected(return_to_spawn)
	):
		carrier.get_death().death_started.disconnect(return_to_spawn)
	carrier = null


func _on_animation_finished() -> void:
	if state == State.EARNED:
		visible = false


func _exit_tree() -> void:
	_release_carrier()
	if is_instance_valid(StrawberryProgress):
		StrawberryProgress.forget_pending(self)
