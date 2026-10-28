extends Node
var checks := 0
var failures := 0
var fixture: Node2D
var player: PlayerRoot
var deaths := 0
var completed := 0
var failed := 0
var system: ColorSystemRoot


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("LETHAL EJECTION: " + message)


func _ready() -> void:
	system = ColorSystemRoot.instance
	PlayerEvents.player_died.connect(
		func(who):
			if who == player:
				deaths += 1
	)
	system.color_transaction_finished.connect(func(_color): completed += 1)
	system.color_transaction_failed.connect(func(_color): failed += 1)
	get_tree().create_timer(20.0, true, false, true).timeout.connect(func(): get_tree().quit(1))
	call_deferred("run")


func rect_body(position: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 2
	body.position = position
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = size
	body.add_child(shape)
	fixture.add_child(body)
	return body


func fresh() -> void:
	if is_instance_valid(fixture):
		fixture.queue_free()
		await get_tree().process_frame
	fixture = Node2D.new()
	add_child(fixture)
	system.player_ejection_bridge = null
	system.color_state.set_initial_color(ColorState.PlayerColor.RED)
	player = load("res://Player/Player.tscn").instantiate()
	player.position = Vector2(256, 128)
	fixture.add_child(player)
	player.set_physics_process(false)
	player.get_ejection_bridge().ejection_hitstop_time = 0
	var block := EnvironmentBody.new()
	block.affiliation = ColorState.Affiliation.BLUE
	block.collision_layer = 2
	block.print_debug = false
	var shape := CollisionPolygon2D.new()
	shape.polygon = PackedVector2Array(
		[Vector2.ZERO, Vector2(64, 0), Vector2(64, 64), Vector2(0, 64)]
	)
	block.add_child(shape)
	var visual := Polygon2D.new()
	visual.polygon = shape.polygon
	block.add_child(visual)
	fixture.add_child(block)
	for i in range(3):
		await get_tree().physics_frame
	player.position = Vector2(32, 48)
	deaths = 0
	completed = 0
	failed = 0


func spike(rotation: float, active := true) -> CelesteSpike:
	var result := CelesteSpike.new()
	result.position = Vector2(32, -8 if rotation != 0 else 0)
	result.rotation = rotation
	result.print_debug = false
	var shape := CollisionPolygon2D.new()
	shape.polygon = PackedVector2Array(
		[Vector2(-16, -8), Vector2(16, -8), Vector2(16, 0), Vector2(-16, 0)]
	)
	result.add_child(shape)
	var visual := Polygon2D.new()
	visual.polygon = shape.polygon
	result.add_child(visual)
	fixture.add_child(result)
	for i in range(2):
		await get_tree().physics_frame
	if not active:
		result.deactivate()
	return result


func swap() -> void:
	system.color_state.request_color_change(ColorState.PlayerColor.BLUE)
	for i in range(150):
		await get_tree().physics_frame
		if completed > 0 or failed > 0:
			return
	check(false, "transaction completes promptly")


func check_cleanup() -> void:
	var bridge := player.get_ejection_bridge()
	check(not bridge.is_color_transaction_active, "death releases transaction")
	check(bridge.exit_phase == bridge.ExitPhase.NONE, "death cannot grant exit hop or jump")
	var stopped := player.position
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(player.position == stopped, "forced travel stops immediately on death")
	if player.get_death().is_dead:
		await player.get_death().respawn_finished
	check(player.movement.movement_enabled, "respawn restores movement")


func run() -> void:
	await fresh()
	await swap()
	check(completed == 1 and failed == 0, "clear ejection succeeds")
	check(deaths == 0 and player.position.y <= 0.01, "clear route survives and exits block")
	await fresh()
	rect_body(Vector2(32, 0), Vector2(64, 8))
	await get_tree().physics_frame
	await get_tree().physics_frame
	await swap()
	check(completed == 1 and failed == 0, "ceiling no longer rejects or rolls back the swap")
	check(
		system.color_state.current_color == ColorState.PlayerColor.BLUE, "requested color commits"
	)
	check(deaths == 1, "ceiling collision kills once")
	check(player.position.y > 0, "ceiling prevents tunneling instead of teleporting through")
	await check_cleanup()
	for angle in [0.0, PI]:
		await fresh()
		await spike(angle)
		await swap()
		check(completed == 1 and failed == 0, "spike does not cancel the requested swap")
		check(deaths == 1, "active spike contact kills during forced travel " + str(angle))
		await check_cleanup()
	await fresh()
	var activating := await spike(0)
	activating.affiliation = ColorState.Affiliation.BLUE
	activating.set_active_immediate(false)
	await get_tree().physics_frame
	await swap()
	check(completed == 1 and deaths == 1, "newly activated colored spikes kill before the exit hop")
	await check_cleanup()
	await fresh()
	var inactive := await spike(PI)
	inactive.affiliation = ColorState.Affiliation.RED
	inactive.deactivate()
	await get_tree().physics_frame
	await swap()
	check(deaths == 0 and completed == 1, "inactive spikes remain harmless")
	# Steering under a future ceiling is permitted; immediate side walls still block.
	await fresh()
	rect_body(Vector2(44, 0), Vector2(8, 8))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var bridge := player.get_ejection_bridge()
	check(
		not bridge.bridge_horizontal_move_blocked(Vector2(12, 0), 48),
		"future overhead danger does not prevent steering"
	)
	rect_body(Vector2(44, 42), Vector2(8, 16))
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(
		bridge.bridge_horizontal_move_blocked(Vector2(12, 0), 48),
		"immediate solid side wall still blocks steering"
	)
	fixture.queue_free()
	await get_tree().process_frame
	print("LETHAL EJECTION COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
