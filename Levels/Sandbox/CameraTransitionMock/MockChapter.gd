extends Node2D

signal transition_started
signal transition_finished

enum Phase { PLAYING, FREEZE, PAN, SETTLE }

@export_range(0.0, 0.2, 0.01) var freeze_time: float = 0.04
@export_range(0.1, 1.5, 0.01) var pan_time: float = 0.45
@export_range(0.0, 0.2, 0.01) var settle_time: float = 0.02
@export var entrance_inset: float = 24.0
@export var exit_inset: float = 16.0
@export var follow_response: float = 10.0

@onready var player: PlayerRoot = $Gameplay/Player
@onready var camera: Camera2D = $Camera2D
@onready var status: Label = $HUD/Panel/Status

var rooms: Array[Node2D] = []
var active_room: int = 0
var destination: int = 0
var phase: Phase = Phase.PLAYING
var elapsed: float = 0.0
var camera_position: Vector2
var pan_from: Vector2
var pan_to: Vector2
var player_from: Vector2
var player_to: Vector2
var saved_speed: Vector2
var transitions: int = 0
var disabled_cameras: Array[CameraFollow] = []
var reset_requested: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 100
	# Keep the experiment independent of the project's existing camera manager.
	for node in get_tree().get_nodes_in_group(CameraFollow.CAMERA_FOLLOW_GROUP):
		if node is CameraFollow:
			disabled_cameras.append(node)
			node.set_process(false)
			node.set_physics_process(false)
			node.camera.enabled = false
	for child in $Gameplay/Rooms.get_children():
		rooms.append(child as Node2D)
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.process_physics_priority = 101
	camera.make_current()
	player.get_death().respawn_finished.connect(_on_respawn)
	reset_demo()


func room_rect(index: int) -> Rect2:
	var room := rooms[index]
	var size: Vector2 = room.get_meta("room_size")
	return Rect2(room.global_position, size)


func camera_target(index: int, at: Vector2) -> Vector2:
	var bounds := room_rect(index)
	var half_view := get_viewport_rect().size / camera.zoom * 0.5
	var center := bounds.get_center()
	for axis in range(2):
		if bounds.size[axis] > half_view[axis] * 2.0:
			center[axis] = clampf(
				at[axis],
				bounds.position[axis] + half_view[axis],
				bounds.end[axis] - half_view[axis]
			)
	return center


func _physics_process(delta: float) -> void:
	if reset_requested and not player.get_death().is_dead:
		reset_requested = false
		reset_demo()
	if phase != Phase.PLAYING:
		advance_transition(delta)
		return
	if player.get_death().is_dead:
		return
	var bounds := room_rect(active_room)
	if (
		active_room < rooms.size() - 1
		and player.global_position.x >= bounds.end.x - exit_inset
		and player.movement.movement_state.Speed.x > 0.0
	):
		begin_transition(active_room + 1)
		return
	if (
		active_room > 0
		and player.global_position.x <= bounds.position.x + exit_inset
		and player.movement.movement_state.Speed.x < 0.0
	):
		# This mock's side doors are all on the lower floor, including the tall room.
		if player.global_position.y >= 120.0:
			begin_transition(active_room - 1)
			return
	var target := camera_target(active_room, player.global_position)
	camera_position = camera_position.lerp(target, 1.0 - exp(-follow_response * delta))
	apply_camera()
	update_status()


func begin_transition(next_room: int) -> void:
	if (
		phase != Phase.PLAYING
		or next_room == active_room
		or next_room < 0
		or next_room >= rooms.size()
	):
		return
	destination = next_room
	var direction := 1 if destination > active_room else -1
	var bounds := room_rect(destination)
	player_from = player.global_position
	player_to = player_from
	player_to.x = (
		bounds.position.x + entrance_inset if direction > 0 else bounds.end.x - entrance_inset
	)
	pan_from = camera_position
	pan_to = camera_target(destination, player_to)
	saved_speed = player.movement.movement_state.Speed
	elapsed = 0.0
	phase = Phase.FREEZE
	# Only this controller, camera and HUD run while gameplay is paused.
	get_tree().paused = true
	transition_started.emit()
	update_status()


func advance_transition(delta: float) -> void:
	elapsed += delta
	match phase:
		Phase.FREEZE:
			if elapsed >= freeze_time:
				phase = Phase.PAN
				elapsed = 0.0
		Phase.PAN:
			var t := clampf(elapsed / maxf(pan_time, 0.001), 0.0, 1.0)
			var eased := t * t * (3.0 - 2.0 * t)
			player.global_position = player_from.lerp(player_to, eased)
			camera_position = pan_from.lerp(pan_to, eased)
			apply_camera()
			if t >= 1.0:
				active_room = destination
				player.respawn_point = rooms[active_room].get_node("Spawn") as RespawnMarker
				phase = Phase.SETTLE
				elapsed = 0.0
		Phase.SETTLE:
			if elapsed >= settle_time:
				finish_transition()
	update_status()


func finish_transition() -> void:
	player.global_position = player_to
	camera_position = pan_to
	apply_camera()
	# Preserve the actual movement state, dash timers and momentum. Do not respawn/reset.
	player.movement.movement_state.Speed = saved_speed
	player.velocity = saved_speed
	# Entering a new room restores the dash without interrupting an active dash.
	player.movement.player_dash.RefillDash()
	player.movement.movement_state.dashCooldownTimer = 0.0
	# Inputs pressed during the pause should not become a surprise buffered action.
	var input := player.movement.player_input
	input.consume_jump()
	input.consume_dash()
	phase = Phase.PLAYING
	get_tree().paused = false
	transitions += 1
	transition_finished.emit()


func apply_camera() -> void:
	camera.global_position = CameraPixelGrid.snap_position(camera_position, camera.zoom)


func update_status() -> void:
	var mode: String = ["FIXED", "HORIZONTAL FOLLOW", "VERTICAL FOLLOW"][active_room]
	var action: String = ["PLAY", "FREEZE", "PAN", "SETTLE"][phase]
	status.text = (
		"CAMERA MOCK  |  Room %d: %s  |  %s\nWalk through the side doors. Grab outer walls to climb the tall room.\nExisting controls  |  1: die / respawn  |  R: restart mock"
		% [active_room + 1, mode, action]
	)


func _unhandled_key_input(event: InputEvent) -> void:
	if (
		event is InputEventKey
		and event.pressed
		and not event.echo
		and event.physical_keycode == KEY_R
	):
		reset_requested = true


func reset_demo() -> void:
	get_tree().paused = false
	phase = Phase.PLAYING
	active_room = 0
	transitions = 0
	player.respawn_point = rooms[0].get_node("Spawn") as RespawnMarker
	player.get_node("Respawn").respawn()
	camera_position = camera_target(0, player.global_position)
	apply_camera()
	update_status()


func _on_respawn() -> void:
	camera_position = camera_target(active_room, player.global_position)
	apply_camera()


func _exit_tree() -> void:
	if get_tree() != null:
		get_tree().paused = false
	for follow in disabled_cameras:
		if is_instance_valid(follow):
			follow.set_process(true)
			follow.set_physics_process(true)
			follow.camera.enabled = true
