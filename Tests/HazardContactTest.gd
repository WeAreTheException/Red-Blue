extends Node

var fixture: Node2D
var player: PlayerRoot
var deaths: int = 0
var failures: int = 0
var checks: int = 0


func _ready() -> void:
	PlayerEvents.player_died.connect(
		func(who):
			if who == player:
				deaths += 1
	)
	get_tree().create_timer(30.0, true, false, true).timeout.connect(
		func():
			push_error("Hazard tests timed out")
			get_tree().quit(1)
	)
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("HAZARD: " + message)


func fresh() -> void:
	if is_instance_valid(fixture):
		fixture.queue_free()
		await get_tree().process_frame
	fixture = Node2D.new()
	add_child(fixture)
	player = load("res://Player/Player.tscn").instantiate() as PlayerRoot
	player.position = Vector2(-200, -200)
	fixture.add_child(player)
	player.set_physics_process(false)
	deaths = 0
	await get_tree().physics_frame


func spike(
	rotation: float, directional: bool = false, color: int = ColorState.Affiliation.NEUTRAL
) -> EnvironmentBody:
	var result := EnvironmentBody.new()
	result.rotation = rotation
	result.affiliation = color
	result.collision_layer = 2
	result.collision_mask = 0
	result.hostile = true
	result.print_debug = false
	result.hazard_type = (
		EnvironmentBody.HazardType.DIRECTIONAL_SPIKE
		if directional
		else EnvironmentBody.HazardType.ANY_TOUCH
	)
	var collider := CollisionPolygon2D.new()
	collider.polygon = PackedVector2Array(
		[Vector2(-40, 0), Vector2(40, 0), Vector2(40, 12), Vector2(-40, 12)]
	)
	result.add_child(collider)
	var visual := Polygon2D.new()
	visual.polygon = collider.polygon
	result.add_child(visual)
	fixture.add_child(result)
	return result


func finish_death() -> void:
	if player.get_death().is_dead:
		await player.get_death().respawn_finished
	check(player.movement.movement_enabled, "movement restored after hazard respawn")


func run() -> void:
	await fresh()
	spike(0)
	await get_tree().physics_frame
	player.position = Vector2(0, -40)
	for frame in range(60):
		player.movement.update(1.0 / 60.0)
		await get_tree().physics_frame
		if deaths > 0:
			break
	check(deaths == 1, "falling onto solid spikes starts death")
	await finish_death()
	for rotation in [0.0, PI * 0.5, PI, -PI * 0.5]:
		await fresh()
		var hazard := spike(rotation, true)
		await get_tree().physics_frame
		var facing := Vector2.UP.rotated(rotation)
		player.position = facing * 24
		player.movement.movement_state.Speed = -facing * 120
		if absf(facing.x) > 0.5:
			player.movement.player_collision.MoveHExact(roundi(-facing.x * 40))
		else:
			player.movement.player_collision.MoveVExact(roundi(-facing.y * 40))
		check(deaths == 1, "directional solid spike kills incoming player " + str(rotation))
		await finish_death()
	await fresh()
	var harmless := spike(0)
	harmless.hostile = false
	await get_tree().physics_frame
	player.position = Vector2(0, -12)
	player.movement.movement_state.Speed.y = 120
	player.movement.player_collision.MoveVExact(20)
	check(deaths == 0, "non-hostile solid stays safe")
	await fresh()
	var inactive := spike(0)
	await get_tree().physics_frame
	inactive.deactivate()
	await get_tree().physics_frame
	player.position = Vector2(0, -12)
	player.movement.movement_state.Speed.y = 120
	player.movement.player_collision.MoveVExact(30)
	check(deaths == 0, "inactive colored spike stays safe")
	await fresh()
	spike(0, true)
	await get_tree().physics_frame
	player.position = Vector2(0, 35)
	player.movement.movement_state.Speed.y = -120
	player.movement.player_collision.MoveVExact(-40)
	check(deaths == 0, "directional spike back face remains safe")
	await fresh()
	spike(0)
	await get_tree().physics_frame
	var bridge := player.get_ejection_bridge()
	ColorSystemRoot.instance.player_ejection_bridge = bridge
	bridge._ejection_hazard_protected = true
	bridge._ejection_hazard_grace_timer = 1.0
	player.position = Vector2(0, -12)
	player.movement.movement_state.Speed.y = 120
	player.movement.player_collision.MoveVExact(20)
	check(deaths == 0, "color-ejection grace still protects solid contact")
	bridge._clear_ejection_hazard_protection()
	await fresh()
	spike(PI * 0.5)
	await get_tree().physics_frame
	player.position = Vector2(30, 0)
	player.movement.movement_state.StateMachineState = player.StDash
	player.movement.movement_state.Speed = Vector2(-240, 0)
	player.movement.player_collision.MoveHExact(-50)
	check(deaths == 1, "dash cannot corner-correct through a lethal solid")
	await finish_death()
	await fresh()
	spike(-PI * 0.5, true)
	await get_tree().physics_frame
	player.position = Vector2(-24, 0)
	player.movement.movement_state.Speed = Vector2.ZERO
	player.movement.player_collision.carry_motion(Vector2(40, 0))
	check(deaths == 1, "platform carry into spike kills even with zero self movement")
	await finish_death()
	await fresh()
	var active_color := ColorSystemRoot.instance.color_state.current_color
	var colored := spike(0, false, active_color)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(colored.is_active, "matching-color spike is active")
	player.position = Vector2(0, -12)
	player.movement.movement_state.Speed.y = 120
	player.movement.player_collision.MoveVExact(20)
	check(deaths == 1, "active colored spike kills on solid contact")
	await finish_death()
	await fresh()
	active_color = ColorSystemRoot.instance.color_state.current_color
	colored = spike(0, false, 1 - active_color)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(not colored.is_active, "other-color spike is inactive")
	player.position = Vector2(0, -12)
	player.movement.movement_state.Speed.y = 120
	player.movement.player_collision.MoveVExact(30)
	check(deaths == 0, "inactive colored spike does not kill")
	fixture.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("HAZARD CONTACT COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
