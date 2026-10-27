extends Node2D

var checks := 0
var failures := 0
var player: PlayerRoot
var bursts: PlayerBlockBursts
var emitted := 0


func _ready() -> void:
	get_tree().create_timer(20.0, true, false, true).timeout.connect(func(): get_tree().quit(1))
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("BLOCK BURSTS: " + message)


func run() -> void:
	player = load("res://Player.tscn").instantiate()
	player.position = Vector2(160, 140)
	add_child(player)
	player.set_physics_process(false)
	bursts = player.get_node("BlockTravelBursts")
	bursts.child_entered_tree.connect(
		func(child):
			if child is AnimatedSprite2D:
				emitted += 1
	)
	check(bursts.BURST_FRAMES.get_frame_count(&"burst") == 5, "five supplied break frames")
	check(not bursts.BURST_FRAMES.get_animation_loop(&"burst"), "burst animation never loops")
	check(bursts.BURST_FRAMES.get_animation_speed(&"burst") == 25.0, "original 0.04 second frames")
	bursts.begin_travel()
	bursts.advance_travel(0.02)
	check(emitted == 0, "no pulse before 0.04 seconds")
	player.position.y -= 4
	bursts.advance_travel(0.02)
	check(emitted == 1, "pulse on Celeste 0.04 cadence")
	var first := bursts.get_child(0) as AnimatedSprite2D
	var origin := first.global_position
	player.position.x += 40
	check(first.global_position == origin, "burst stays in world after player moves")
	check(
		first.global_scale == Vector2.ONE * bursts.burst_scale,
		"player scale never stretches bursts"
	)
	check(first.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "pixel art stays sharp")
	bursts.advance_travel(0.12)
	check(emitted == 4, "cadence handles larger time steps")
	bursts.stop_travel()
	bursts.advance_travel(1.0)
	check(emitted == 4, "stopped emitter creates no more bursts")
	await get_tree().create_timer(0.24).timeout
	check(bursts.get_child_count() == 0, "finished animations clean themselves up")
	var block := PaintedColorRegion.new()
	block.configure(
		[Rect2(120, 40, 80, 100)], 1 - ColorSystemRoot.instance.color_state.current_color, 0.2
	)
	add_child(block)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.position = Vector2(160, 100)
	bursts.update_pass_through(0.04)
	check(bursts.is_emitting, "moving inside an inactive block emits too")
	var before := emitted
	bursts.update_pass_through(0.04)
	check(not bursts.is_emitting and emitted == before, "standing still emits nothing")
	player.position.x = 250
	bursts.update_pass_through(0.04)
	check(emitted == before, "movement outside blocks emits nothing")
	bursts.stop_travel(true)
	await get_tree().process_frame
	var bridge := player.get_ejection_bridge()
	bridge.ejection_hitstop_time = 0.01
	var controller := ColorSystemRoot.instance.get_node("HitstopController") as HitstopController
	var count_at_freeze := {"count": 0, "freezes": 0}
	var start := func(_duration):
		count_at_freeze.count = emitted
		count_at_freeze.freezes += 1
		check(not bursts.is_emitting, "no emission during entry/exit freeze")
	var finish := func():
		check(emitted == count_at_freeze.count, "hitstop cannot advance burst cadence")
	controller.hitstop_started.connect(start)
	controller.hitstop_finished.connect(finish)
	player.position = Vector2(160, 140)
	player.movement.movement_state.Speed = Vector2(0, -160)
	bridge.begin_color_transaction()
	before = emitted
	await bridge.apply_position_correction(
		{
			"success": true,
			"route": &"UP",
			"distance": 96,
			"horizontal_min_x": 160.0,
			"horizontal_max_x": 160.0
		}
	)
	check(emitted - before >= 14 and emitted - before <= 16, "real ejection emits at 25Hz")
	check(count_at_freeze.freezes == 1, "only start hitstop remains")
	bridge.finish_color_transaction(true)
	check(not bursts.is_emitting, "exit stops emission")
	controller.hitstop_started.disconnect(start)
	controller.hitstop_finished.disconnect(finish)
	bursts.begin_travel()
	bursts.advance_travel(0.04)
	bridge.cancel_color_transaction()
	await get_tree().process_frame
	check(
		not bursts.is_emitting and bursts.get_child_count() == 0, "cancel clears lingering bursts"
	)
	bursts.begin_travel()
	bursts.advance_travel(0.04)
	player.movement.disable_movement()
	bursts._process(0.0)
	await get_tree().process_frame
	check(bursts.get_child_count() == 0, "death/disabled movement clears effects")
	player.movement.enable_movement()
	await tint_checks()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture=") and DisplayServer.get_name() != "headless":
			await capture_preview(arg.trim_prefix("--capture="))
	print("BLOCK BURSTS COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)


func tint_checks() -> void:
	var colors: Array[Color] = []
	for affiliation in [ColorState.Affiliation.RED, ColorState.Affiliation.BLUE]:
		var region := PaintedColorRegion.new()
		region.configure([Rect2(320, 40, 80, 100)], affiliation, 0.2)
		add_child(region)
		await get_tree().physics_frame
		player.position = Vector2(360, 100)
		bursts.begin_travel()
		bursts.advance_travel(0.04)
		var burst := bursts.get_child(bursts.get_child_count() - 1) as AnimatedSprite2D
		var tint := burst.material as ShaderMaterial
		var body: Color = tint.get_shader_parameter("body_color")
		colors.append(body)
		var gradient := region.gradient_attachment(burst.global_position, burst.global_position)
		check(
			body.is_equal_approx(gradient.top.lerp(gradient.bottom, gradient.amount)),
			"burst samples actual block gradient"
		)
		check(
			(
				(body.r > body.g and body.g > body.b)
				if affiliation == ColorState.Affiliation.RED
				else (body.g > body.r and body.b > body.r)
			),
			"burst matches yellow/blue block rather than source PNG"
		)
		var highlight: Color = tint.get_shader_parameter("highlight_color")
		check(highlight.get_luminance() > body.get_luminance(), "tint preserves brighter highlight")
		# Existing puffs keep their own palette when another block is entered.
		player.position.x = 430
		bursts.advance_travel(0.04)
		check(
			(tint.get_shader_parameter("body_color") as Color).is_equal_approx(body),
			"already emitted bursts keep their block color"
		)
		bursts.stop_travel(true)
		region.queue_free()
		await get_tree().process_frame
	check(not colors[0].is_equal_approx(colors[1]), "yellow and blue bursts use distinct palettes")


func capture_preview(path: String) -> void:
	var background := ColorRect.new()
	background.color = Color("141c23")
	background.position = Vector2(-200, -200)
	background.size = Vector2(1000, 1000)
	background.z_index = -20
	add_child(background)
	var camera := Camera2D.new()
	camera.position = Vector2(160, 90)
	camera.zoom = Vector2(6, 6)
	add_child(camera)
	camera.make_current()
	player.position = Vector2(160, 135)
	bursts.begin_travel()
	for i in range(4):
		player.position.y -= 6
		bursts.advance_travel(0.04)
		await get_tree().create_timer(0.04).timeout
	bursts.stop_travel()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
