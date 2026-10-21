extends Node

var camera_follow: CameraFollow
var previous_x: float
var physics_position: Vector2
var configured: bool = false
var frames: int = 0
var mismatches: int = 0
var render_changes: int = 0
var fixture: Node2D


func _ready() -> void:
	process_physics_priority = 200
	call_deferred("run")


func run() -> void:
	fixture = Node2D.new()
	add_child(fixture)
	var bounds := CameraBounds.new()
	bounds.horizontal_mode = CameraBounds.HorizontalMode.FOLLOW
	bounds.horizontal_follow_dead_zone_px = 0
	bounds.horizontal_look_ahead_px = 0
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(2000, 2000)
	shape.shape = rectangle
	bounds.add_child(shape)
	bounds.bounds_shape = shape
	fixture.add_child(bounds)
	var player := load("res://Player/Player.tscn").instantiate() as PlayerRoot
	fixture.add_child(player)
	camera_follow = (
		get_tree().get_first_node_in_group(CameraFollow.CAMERA_FOLLOW_GROUP) as CameraFollow
	)
	camera_follow.print_debug = false
	camera_follow.position_deadband_px = 0
	await get_tree().process_frame
	camera_follow.snap_to_player()
	previous_x = camera_follow._follow_position.x
	physics_position = camera_follow.global_position
	Input.action_press("RIGHT")
	configured = true


func _physics_process(delta: float) -> void:
	if not configured:
		return
	var player := PlayerLocator.get_player()
	var expected := lerpf(
		previous_x,
		player.global_position.x,
		1.0 - exp(-camera_follow.current_bounds.horizontal_follow_speed * delta)
	)
	if absf(camera_follow._follow_position.x - expected) > 0.001:
		mismatches += 1
	previous_x = camera_follow._follow_position.x
	physics_position = camera_follow.global_position
	frames += 1
	if frames == 30:
		configured = false
		Input.action_release("RIGHT")
		call_deferred("finish")


func _process(_delta: float) -> void:
	if configured and frames > 0 and camera_follow.global_position != physics_position:
		render_changes += 1


func finish() -> void:
	fixture.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print(
		"CAMERA TIMING COMPLETE frames=",
		frames,
		" follow_mismatches=",
		mismatches,
		" between_tick_moves=",
		render_changes
	)
	get_tree().quit(1 if mismatches > 0 or render_changes > 0 else 0)
