extends Node

var follow: CameraFollow
var player: PlayerRoot
var failures: int = 0
var checks: int = 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("CAMERA HIGH RES: " + message)


func _ready() -> void:
	call_deferred("run")


func run() -> void:
	var bounds := CameraBounds.new()
	bounds.horizontal_mode = CameraBounds.HorizontalMode.FOLLOW
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(4000, 2000)
	shape.shape = rect
	bounds.add_child(shape)
	bounds.bounds_shape = shape
	add_child(bounds)
	player = load("res://Player/Player.tscn").instantiate() as PlayerRoot
	add_child(player)
	player.set_physics_process(false)
	follow = get_tree().get_first_node_in_group(CameraFollow.CAMERA_FOLLOW_GROUP) as CameraFollow
	follow.set_physics_process(false)
	follow.player = player
	follow.current_bounds = bounds
	follow.camera.set_physics_process(false)
	follow.print_debug = false
	await get_tree().process_frame
	for direction in [-1.0, 1.0]:
		follow._follow_position = Vector2.ZERO
		follow._look_ahead_x = 0
		var stops := 0
		var min_step := INF
		var max_step := 0.0
		for frame in range(180):
			player.position.x = direction * (frame + 1) * 1.5
			player.velocity.x = direction * 90
			var before := follow._follow_position.x
			follow._update_look_ahead(1.0 / 60.0)
			follow._update_horizontal_follow(1.0 / 60.0)
			if frame >= 90:
				var step: float = (follow._follow_position.x - before) * direction
				if absf(step) < 0.0001:
					stops += 1
				min_step = minf(min_step, step)
				max_step = maxf(max_step, step)
		print(
			"STEADY CAMERA direction=",
			direction,
			" stops=",
			stops,
			" min_step=",
			min_step,
			" max_step=",
			max_step
		)
		check(
			stops == 0,
			"look-ahead cannot stop following a steadily walking player " + str(direction)
		)
		check(
			min_step > 1.49 and max_step < 1.51,
			"steady walking produces steady camera speed " + str(direction)
		)
		# Releasing input should settle, without alternating camera directions.
		var previous_step := 0.0
		var reversals := 0
		for frame in range(120):
			player.velocity.x = 0
			var before := follow._follow_position.x
			follow._update_look_ahead(1.0 / 60.0)
			follow._update_horizontal_follow(1.0 / 60.0)
			var step: float = follow._follow_position.x - before
			if (
				absf(step) > 0.001
				and absf(previous_step) > 0.001
				and signf(step) != signf(previous_step)
			):
				reversals += 1
			if absf(step) > 0.001:
				previous_step = step
		check(reversals <= 1, "look-ahead release settles without oscillation " + str(direction))
	# Equal framing error: walking eases gently, fast movement catches up sooner.
	player.position.x = 80.0
	follow._look_ahead_x = 0.0
	follow._follow_position = Vector2.ZERO
	player.velocity.x = 90.0
	follow._update_horizontal_follow(1.0 / 60.0)
	var walk_step := follow._follow_position.x
	check(walk_step < 6.0, "walking eases into a large framing change")
	follow._follow_position = Vector2.ZERO
	player.velocity.x = 240.0
	follow._update_horizontal_follow(1.0 / 60.0)
	check(follow._follow_position.x > walk_step, "dash response stays faster than walking")
	follow._follow_position = Vector2.ZERO
	for frame in range(180):
		player.position.x = (frame + 1) * 4.0
		follow._update_look_ahead(1.0 / 60.0)
		follow._update_horizontal_follow(1.0 / 60.0)
	check(player.position.x - follow._follow_position.x < 60.0, "sustained fast traversal stays comfortably onscreen")
	var shake := follow.camera as CameraShake
	for zoom in [Vector2(6, 6), Vector2(3, 4), Vector2(4.8, 4.8), Vector2.ONE]:
		follow.camera.zoom = zoom
		for point in [Vector2(0.13, -0.29), Vector2(-0.13, 0.29), Vector2(23.21, -15.38)]:
			follow._follow_position = point
			follow._apply_camera_position()
			var pixels: Vector2 = follow.global_position * zoom
			check(
				pixels.is_equal_approx(pixels.round()),
				"camera lies on viewport pixel grid " + str(zoom)
			)
			var error: Vector2 = (follow.global_position - point) * zoom
			check(
				absf(error.x) <= 0.501 and absf(error.y) <= 0.501,
				"camera rounding stays within half a viewport pixel " + str(zoom)
			)
			shake._current_offset = point
			shake._apply_offset()
			var shake_error: Vector2 = shake.offset * zoom - point
			check(
				absf(shake_error.x) <= 0.501 and absf(shake_error.y) <= 0.501,
				"shake uses viewport pixel precision " + str(zoom)
			)
	follow.camera.zoom = Vector2(6, 6)
	follow.pixel_snap = false
	follow._follow_position = Vector2(0.13, 0.29)
	follow._apply_camera_position()
	check(
		follow.global_position.is_equal_approx(follow._follow_position),
		"pixel snapping can still be disabled"
	)
	check(
		not ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel"),
		"global transform snapping cannot override camera precision"
	)
	check(
		(
			ProjectSettings.get_setting("display/window/size/viewport_width") == 1920
			and ProjectSettings.get_setting("display/window/size/viewport_height") == 1080
		),
		"render resolution remains 1920x1080"
	)
	player.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("CAMERA HIGH RES COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
