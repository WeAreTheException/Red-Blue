extends Node2D

var checks := 0
var failures := 0


func _ready() -> void:
	get_tree().create_timer(15.0, true, false, true).timeout.connect(func(): get_tree().quit(1))
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("JELLY TINT: " + message)


func run() -> void:
	var system := ColorSystemRoot.instance
	system.color_state.set_initial_color(ColorState.PlayerColor.BLUE)
	var player := load("res://Player.tscn").instantiate() as PlayerRoot
	player.position = Vector2(160, 140)
	add_child(player)
	player.set_physics_process(false)
	var art := player.player_visual
	var controller := player.get_node("Color/PlayerColorController") as PlayerColorController
	var bridge := player.get_ejection_bridge()
	var material := art.material as ShaderMaterial
	var background := ColorRect.new()
	background.color = Color("141c23")
	background.size = Vector2(320, 180)
	background.z_index = -20
	add_child(background)
	if DisplayServer.get_name() != "headless":
		var camera := Camera2D.new()
		camera.position = Vector2(160, 90)
		camera.zoom = Vector2(6, 6)
		add_child(camera)
		camera.make_current()
	check(not material.get_shader_parameter("block_tint_enabled"), "normal art starts untinted")
	for target in [ColorState.PlayerColor.RED, ColorState.PlayerColor.BLUE]:
		player.position = Vector2(160, 140)
		player.movement.movement_state.Speed = Vector2.ZERO
		var block := PaintedColorRegion.new()
		block.configure([Rect2(140, 50, 40, 100)], target, 0.2)
		add_child(block)
		await get_tree().physics_frame
		await get_tree().physics_frame
		system.color_state.request_color_change(target)
		check(controller._inside_color_block, "immersion begins when ejection triggers")
		check(
			material.get_shader_parameter("block_tint_enabled"),
			"whole character tinted during start freeze"
		)
		check(
			is_equal_approx(material.get_shader_parameter("block_tint_opacity"), 0.45),
			"jelly has low opacity"
		)
		var tint: Color = material.get_shader_parameter("block_tint_color")
		check(
			(
				(tint.r > tint.g and tint.g > tint.b)
				if target == 0
				else (tint.b > tint.r and tint.g > tint.r)
			),
			"tint matches activating block rather than previous outfit"
		)
		check(material.get_shader_parameter("crt_enabled"), "character CRT stays enabled")
		if DisplayServer.get_name() != "headless":
			for frame in range(2):
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--capture="):
					var suffix := "-yellow.png" if target == 0 else "-blue.png"
					get_viewport().get_texture().get_image().save_png(
						arg.trim_prefix("--capture=") + suffix
					)
		if system._transaction_active:
			await system.color_transaction_finished
		check(
			not material.get_shader_parameter("block_tint_enabled"),
			"normal outfit returns after exit"
		)
		check(art.color.a == 1.0, "normal opacity returns after exit")
		check(
			art.color.is_equal_approx(
				controller.red_color if target == 0 else controller.blue_color
			),
			"correct switched outfit returns"
		)
		block.queue_free()
		await get_tree().process_frame
	# Cancellation uses route NONE and must clear the whole-sprite tint too.
	bridge.begin_color_transaction()
	controller._on_color_transaction_started(1, 0)
	controller._on_ejection_debug_changed(true, &"UP", &"UP", 8, false)
	check(material.get_shader_parameter("block_tint_enabled"), "cancel fixture entered jelly mode")
	bridge.cancel_color_transaction()
	check(not material.get_shader_parameter("block_tint_enabled"), "cancel restores normal sprite")
	check(not controller._inside_color_block, "cancel clears immersion state")
	print("JELLY TINT COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
