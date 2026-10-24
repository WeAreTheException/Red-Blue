extends Node2D
var checks := 0
var failures := 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("PLAYER CRT: " + message)


func _ready() -> void:
	call_deferred("run")


func capture() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func run() -> void:
	RenderingServer.set_default_clear_color(Color("141c24"))
	var reference = load("res://Levels/Chapter_1/Ch1_L1.tscn").instantiate()
	var overlay = reference.get_node("ColorRect")
	check(not overlay.visible, "old full-screen overlay disabled")
	var source: ShaderMaterial = overlay.material
	var player = load("res://Player/Player.tscn").instantiate()
	player.position = Vector2(160, 140)
	player.scale = Vector2(1.5, 1.5)
	# Deliberately replace the shader as in the accidental editor change.
	var wrong := ShaderMaterial.new()
	wrong.shader = load("res://Levels/Sandbox/CRT.gdshader")
	player.get_node("CharacterArt").material = wrong
	add_child(player)
	player.set_physics_process(false)
	var art = player.get_node("CharacterArt")
	check(
		art.material.shader.resource_path == "res://Shaders/PlayerDress.gdshader",
		"wrong sprite shader repaired"
	)
	for key in [&"scanlines", &"scanline_size", &"mask_strength", &"vignette", &"brightness"]:
		check(
			is_equal_approx(
				art.material.get_shader_parameter(key), source.get_shader_parameter(key)
			),
			"CRT matches Ch1_L1 " + str(key)
		)
	art.color = Color("72f8ff")
	check(
		art.material.get_shader_parameter("dress_color").is_equal_approx(Color("72f8ff")),
		"blue dress recolor retained"
	)
	art.color = Color("f2ab37")
	check(
		art.material.get_shader_parameter("dress_color").is_equal_approx(Color("f2ab37")),
		"yellow dress recolor retained"
	)
	if DisplayServer.get_name() != "headless":
		var camera := Camera2D.new()
		camera.position = Vector2(160, 90)
		camera.zoom = Vector2(6, 6)
		add_child(camera)
		camera.make_current()
		for frame in range(3):
			await get_tree().process_frame
		art.material.set_shader_parameter("crt_enabled", false)
		var before: Image = await capture()
		art.material.set_shader_parameter("crt_enabled", true)
		var after: Image = await capture()
		check(
			before.get_pixel(10, 10).is_equal_approx(after.get_pixel(10, 10)),
			"background pixels unaffected"
		)
		var changed := 0
		for y in range(240, 840, 8):
			for x in range(672, 1248, 8):
				if not before.get_pixel(x, y).is_equal_approx(after.get_pixel(x, y)):
					changed += 1
		check(changed > 20, "CRT visibly affects character pixels")
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--capture="):
				after.save_png(argument.trim_prefix("--capture="))
	reference.free()
	print("PLAYER CRT COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
