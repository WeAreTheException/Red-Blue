extends Node
var checks := 0
var failures := 0
var player: PlayerRoot
var fixture: Node2D


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("CELESTE SPIKES: " + message)


func _ready() -> void:
	call_deferred("run")


func spike(angle: float) -> CelesteSpike:
	var body := CelesteSpike.new()
	body.rotation = angle
	body.print_debug = false
	var polygon := CollisionPolygon2D.new()
	polygon.polygon = PackedVector2Array(
		[Vector2(-4, -4), Vector2(4, -4), Vector2(4, 4), Vector2(-4, 4)]
	)
	body.add_child(polygon)
	var visual := Polygon2D.new()
	visual.polygon = polygon.polygon
	body.add_child(visual)
	fixture.add_child(body)
	# Matrix tests call would_kill directly so asynchronous deaths cannot interrupt them.
	body.set_physics_process(false)
	body._hazard_area.body_entered.disconnect(body._on_hazard_body_entered)
	return body


func run() -> void:
	fixture = Node2D.new()
	add_child(fixture)
	player = load("res://Player/Player.tscn").instantiate()
	player.position = Vector2(-100, -100)
	fixture.add_child(player)
	player.set_physics_process(false)
	var state := player.movement.movement_state
	check(
		CelesteSpike.player_rect(player, true).size == Vector2(8, 9),
		"normal hurtbox matches Celeste"
	)
	player.movement.player_posture.set_ducking(true)
	check(
		CelesteSpike.player_rect(player, true).size == Vector2(8, 4), "duck hurtbox matches Celeste"
	)
	player.movement.player_posture.set_ducking(false)
	for angle in [0.0, PI * 0.5, PI, -PI * 0.5]:
		var body := spike(angle)
		var facing := body.facing_direction()
		player.position = (
			Vector2(0, 4)
			if is_zero_approx(angle)
			else Vector2(0, 2.5).rotated(angle) + Vector2(0, 6.5)
		)
		state.Speed = -facing * 120
		check(body.would_kill(player), "incoming overlap kills " + str(angle))
		state.Speed = facing * 120
		check(not body.would_kill(player), "moving away is safe " + str(angle))
		state.Speed = Vector2.ZERO
		check(body.would_kill(player), "zero speed is lethal " + str(angle))
		state.Speed = facing.orthogonal() * 120
		check(body.would_kill(player), "parallel movement is lethal " + str(angle))
		if absf(facing.x) > 0.5:
			state.Speed = Vector2(0, 120)
			check(body.would_kill(player), "straight fall against wall spike kills " + str(angle))
			state.Speed = Vector2(0, -120)
			check(body.would_kill(player), "straight rise against wall spike kills " + str(angle))
		else:
			state.Speed = Vector2(120, 0)
			check(body.would_kill(player), "horizontal movement has no false escape " + str(angle))
		state.Speed = -facing * 0.000001
		check(body.would_kill(player), "no speed epsilon " + str(angle))
		check(
			body.collision_layer == 0 and body.get_collision_polygons().is_empty(),
			"spikes never block movement/ejection"
		)
		body.set_active_immediate(false)
		check(not body.would_kill(player), "inactive color is harmless")
		body.set_active_immediate(true)
		body.queue_free()
	var up := spike(0.0)
	state.Speed = Vector2.ZERO
	player.position = Vector2(0, 5)
	check(not up.would_kill(player), "up spike rejects feet below strip bottom")
	player.position = Vector2(0, 3)
	check(not up.would_kill(player), "bottom two physical pixels are safe")
	player.position = Vector2(0, 4)
	check(up.would_kill(player), "next pixel reaches spike hurtbox")
	var bridge := player.get_ejection_bridge()
	ColorSystemRoot.instance.player_ejection_bridge = bridge
	bridge._ejection_hazard_protected = true
	up._try_hit_player(player)
	check(not player.get_death().is_dead, "ejection protection preserved")
	bridge._clear_ejection_hazard_protection()
	up._try_hit_player(player)
	check(player.get_death().is_dead, "stationary overlap triggers real death")
	await player.get_death().respawn_finished
	player.set_physics_process(false)
	check(player.player_visual.visible, "spike death restores character art")
	state = player.movement.movement_state
	player.position = Vector2(-100, -100)
	up.set_physics_process(true)
	up._hazard_area.body_entered.connect(up._on_hazard_body_entered)
	for i in range(3):
		await get_tree().physics_frame
	player.position = Vector2(0, 4)
	state.Speed = Vector2.UP * 120
	for i in range(3):
		await get_tree().physics_frame
	check(not player.get_death().is_dead, "actual Area overlap moving away is safe")
	state.Speed = Vector2.ZERO
	for i in range(3):
		await get_tree().physics_frame
	check(player.get_death().is_dead, "remaining overlapped becomes lethal at zero speed")
	await player.get_death().respawn_finished
	player.set_physics_process(false)
	player.position = Vector2(-100, -100)
	var colored := spike(0.0)
	colored.position = Vector2(32, 0)
	colored.affiliation = 1 - ColorSystemRoot.instance.color_state.current_color
	for i in range(3):
		await get_tree().physics_frame
	check(not colored.is_active, "nonmatching colored strip starts inactive")
	player.position = Vector2(32, 4)
	player.movement.movement_state.Speed = Vector2.ZERO
	var before := player.position
	var system := ColorSystemRoot.instance
	system.color_state.request_color_change(colored.affiliation)
	await system.color_transaction_finished
	check(player.position == before, "activating spike does not eject player as a solid")
	CelesteSpike.check_player(player)
	check(player.get_death().is_dead, "activating spike around stationary player is lethal")
	await player.get_death().respawn_finished
	player.set_physics_process(false)
	check(player.player_visual.visible, "colored spike respawn restores art")
	fixture.queue_free()
	await get_tree().process_frame
	print("CELESTE SPIKES COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
