extends Node
var checks := 0
var failures := 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func _ready() -> void:
	call_deferred("run")


func run() -> void:
	var room: Node2D = load("res://Levels/Sandbox/ColorBlocksTest.tscn").instantiate()
	add_child(room)
	var player: PlayerRoot = room.get_node("Player")
	player.set_physics_process(false)
	var art := player.player_visual
	check(art is Sprite2D and art.texture != null, "shared player has art sprite")
	var state := player.movement.movement_state
	state.Facing = -1
	art._process(0.0)
	check(not art.flip_h, "left uses source orientation")
	state.Facing = 1
	art._process(0.0)
	check(art.flip_h, "right flips source")
	var system := ColorSystemRoot.instance
	for color_id in [ColorState.PlayerColor.BLUE, ColorState.PlayerColor.RED]:
		if system.color_state.current_color != color_id:
			system.color_state.request_color_change(color_id)
			await system.color_transaction_finished
		var expected := (
			Color("72f8ff") if color_id == ColorState.PlayerColor.BLUE else Color("f2ab37")
		)
		check(
			art.material.get_shader_parameter("dress_color").is_equal_approx(expected),
			"color switch updates dress"
		)
		check(art.modulate.is_equal_approx(Color.WHITE), "body is not tinted wholesale")
	var foot := art.to_global(art.get_rect().end)
	art.set_ducked(true, 0.5)
	check(is_equal_approx(art.to_global(art.get_rect().end).y, foot.y), "crouch keeps feet planted")
	check(is_equal_approx(art.scale.y, art.art_scale * 0.5), "crouch scales art")
	art.set_ducked(false)
	var trail: PlayerTrail = player.get_node("DashTrail")
	trail._images_emitted_this_dash = 0
	trail._emit_afterimage()
	var ghost: Sprite2D = trail._afterimages.back()
	check(
		ghost.texture == art.texture and ghost.flip_h == art.flip_h,
		"dash ghost preserves texture and facing"
	)
	check(ghost.material != art.material, "dash ghost owns its palette snapshot")
	var snapshot: Color = ghost.material.get_shader_parameter("dress_color")
	art.color = Color("72f8ff")
	check(
		ghost.material.get_shader_parameter("dress_color") == snapshot,
		"changing dress leaves existing ghost intact"
	)
	var legacy := EnvironmentBody.new()
	legacy.affiliation = ColorState.Affiliation.BLUE
	legacy.position = Vector2(500, 500)
	var polygon := Polygon2D.new()
	polygon.polygon = PackedVector2Array([Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)])
	legacy.add_child(polygon)
	var collision := CollisionPolygon2D.new()
	collision.polygon = polygon.polygon
	legacy.add_child(collision)
	room.add_child(legacy)
	check(not legacy.fill_polygons.is_empty(), "legacy block creates its raised fill")
	var controller := player.get_node("Color/PlayerColorController")
	controller._on_ejection_debug_changed(true, &"UP", &"UP", 10, false)
	check(art.visible and art.modulate.a > 0.0, "ejection keeps character visible")
	for fill in legacy.fill_polygons:
		check(player.z_index + art.z_index > legacy.z_index + fill.z_index, "player draws above legacy block fill during ejection")
	controller._on_ejection_debug_changed(false, &"UP", &"UP", 0, false)
	print("PLAYER ART COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
