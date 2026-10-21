extends Node
var failures: int = 0

# Values supplied in the player inspector reference screenshots.
const EXPECTED_DEFAULTS: Dictionary = {
	"MaxRun": 90.0,
	"RunAccel": 1000.0,
	"RunReduce": 400.0,
	"AirMult": 0.65,
	"MaxFall": 120.0,
	"Gravity": 900.0,
	"HalfGravThreshold": 40.0,
	"FastMaxFall": 240.0,
	"FastMaxAccel": 300.0,
	"JumpGraceTime": 0.1,
	"JumpSpeed": -110.0,
	"JumpHBoost": 40.0,
	"VarJumpTime": 0.2,
	"CeilingVarJumpGrace": 0.05,
	"UpwardCornerCorrection": 4,
	"BounceSpeed": -140.0,
	"BounceVarJumpTime": 0.2,
	"BounceAutoJumpTime": 0.1,
	"SuperBounceSpeed": -185.0,
	"SuperBounceVarJumpTime": 0.2,
	"SuperBounceAutoJumpTime": 0.0,
	"SideBounceHSpeed": 240.0,
	"SideBounceVSpeed": -140.0,
	"SideBounceVarJumpTime": 0.2,
	"SideBounceAutoJumpTime": 0.0,
	"SideBounceForceTime": 0.3,
	"SuperJumpH": 260.0,
	"DuckSuperJumpXMult": 1.25,
	"DuckSuperJumpYMult": 0.5,
	"WallJumpCheckDist": 3,
	"WallJumpForceTime": 0.16,
	"WallJumpHSpeed": 130.0,
	"WallSpeedRetentionTime": 0.06,
	"WallSlideStartMax": 20.0,
	"WallSlideTime": 1.2,
	"SuperWallJumpSpeed": -160.0,
	"SuperWallJumpVarTime": 0.25,
	"SuperWallJumpForceTime": 0.2,
	"SuperWallJumpH": 170.0,
	"ClimbInfiniteStamina": true,
	"ClimbMaxStamina": 110.0,
	"ClimbTiredThreshold": 20.0,
	"ClimbCheckDist": 2,
	"ClimbUpCheckDist": 2,
	"ClimbNoMoveTime": 0.1,
	"ClimbUpSpeed": -45.0,
	"ClimbDownSpeed": 80.0,
	"ClimbSlipSpeed": 30.0,
	"ClimbAccel": 900.0,
	"ClimbGrabYMult": 0.2,
	"ClimbUpCost": 45.455,
	"ClimbStillCost": 10.0,
	"ClimbJumpCost": 27.5,
	"MaxDashes": 1,
	"DashSpeed": 240.0,
	"EndDashSpeed": 160.0,
	"EndDashUpMult": 0.75,
	"DashTime": 0.1,
	"DashCooldown": 0.2,
	"DashRefillCooldown": 0.1,
	"DashCornerCorrection": 4,
	"DashVFloorSnapDist": 3,
	"DashAttackTime": 0.3,
	"DodgeSlideSpeedMult": 1.2,
	"DashHitstopTime": 0.05,
	"VineGrabGraceTime": 0.1,
	"VineAttachTime": 0.08,
	"VineGrabHitstopTime": 0.08,
	"VineJumpRegrabLockTime": 0.12,
	"VineExitHSpeed": 180.0,
	"VineExitVSpeed": -90.0,
	"VineJumpBoostY": -20.0,
	"LaunchedBoostCheckSpeedSq": 10000.0,
	"LaunchedJumpCheckSpeedSq": 48400.0,
	"SpacePhysicsMult": 0.6,
	"SwimDashSpeedMult": 0.75,
	"InSpace": false,
	"InCold": false,
	"InWater": false
}


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("VALIDATION: " + message)


func _ready() -> void:
	get_tree().create_timer(30.0, true, false, true).timeout.connect(
		func():
			push_error("Smoke test timed out")
			get_tree().quit(1)
	)
	call_deferred("run")


func players(node: Node) -> Array[PlayerRoot]:
	var result: Array[PlayerRoot] = []
	if node is PlayerRoot:
		result.append(node)
	for child in node.get_children():
		result.append_array(players(child))
	return result


func run() -> void:
	var expected_defaults: Dictionary = EXPECTED_DEFAULTS.duplicate()
	# These two values are now tuned on the shared scene by the level author.
	var template: PlayerRoot = load("res://Player/Player.tscn").instantiate()
	expected_defaults["MaxRun"] = template.MaxRun
	expected_defaults["AirMult"] = template.AirMult
	template.free()
	var script_paths: Array[String] = []
	var scene_paths: Array[String] = []
	collect_resources("res://", script_paths, scene_paths)
	for path in script_paths:
		check(load(path) != null, "load script " + path)
	for path in scene_paths:
		print("VALIDATING ", path)
		var packed = load(path) as PackedScene
		check(packed != null, "load " + path)
		if packed == null:
			continue
		var scene = packed.instantiate()
		check(scene != null, "instantiate " + path)
		if scene == null:
			continue
		if path in ["res://Color/ColorSystem.tscn", "res://Camera/Camera.tscn"]:
			scene.free()
			continue
		get_tree().root.add_child(scene)
		get_tree().current_scene = scene
		await get_tree().process_frame
		await get_tree().physics_frame
		for player in players(scene):
			for property in expected_defaults:
				var actual = player.get(property)
				var expected = expected_defaults[property]
				var matches: bool = (
					actual == expected
					if expected is bool
					else absf(float(actual) - float(expected)) < 0.001
				)
				check(matches, path + " default " + property)
			check(player.player_visual != null, path + " visual link")
			var respawn = player.get_node("Respawn") as PlayerRespawn
			check(respawn != null, path + " respawn component")
			if respawn != null:
				var expected = (
					player.respawn_point.global_position
					if is_instance_valid(player.respawn_point)
					else respawn._initial_position
				)
				player.global_position += Vector2(20, -10)
				check(respawn.respawn(), path + " respawn succeeded")
				check(
					player.global_position.is_equal_approx(expected), path + " respawn destination"
				)
			check(PlayerLocator.get_player() != null, path + " player locator")
		scene.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	await integration_checks()
	print("VALIDATION COMPLETE failures=", failures, " scenes=", scene_paths.size())
	get_tree().quit(1 if failures else 0)


func make_room(room_name: String, x: float, scene_path: String) -> Node2D:
	var room := Node2D.new()
	room.name = room_name
	room.position.x = x
	room.scene_file_path = scene_path
	var bounds := CameraBounds.new()
	bounds.name = "Bounds"
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(320, 180)
	shape.shape = rectangle
	bounds.add_child(shape)
	bounds.bounds_shape = shape
	room.add_child(bounds)
	var spawn := RespawnMarker.new()
	spawn.name = "Spawn"
	spawn.spawn_id = &"from_left"
	room.add_child(spawn)
	return room


func integration_checks() -> void:
	print("INTEGRATION CHECKS")
	var fixture := Node2D.new()
	var player := load("res://Player/Player.tscn").instantiate() as PlayerRoot
	fixture.add_child(player)
	var manager := RoomManager.new()
	manager.print_debug = false
	fixture.add_child(manager)
	var room_a := make_room("RoomA", 0, "res://Tests/fixture_a.tscn")
	var room_b := make_room("RoomB", 500, "res://Tests/fixture_b.tscn")
	manager.add_child(room_a)
	manager.add_child(room_b)
	var destination := PackedScene.new()
	destination.take_over_path(room_b.scene_file_path)
	get_tree().root.add_child(fixture)
	get_tree().current_scene = fixture
	await get_tree().process_frame
	player.set_physics_process(false)
	check(manager.player == player, "room manager discovers instanced player")
	check(PlayerLocator.get_player() == player, "locator reacquires replacement player")
	check(player.respawn_point == room_a.get_node("Spawn"), "initial room checkpoint")
	var camera := (
		get_tree().get_first_node_in_group(CameraFollow.CAMERA_FOLLOW_GROUP) as CameraFollow
	)
	camera.snap_to_player()
	check(camera.player == player, "camera discovers instanced player")
	var state := player.movement.movement_state
	player.movement.player_jump.Jump()
	check(state.Speed.y == -110.0, "jump uses shared defaults")
	player.movement.player_bounce.Bounce()
	check(state.Speed.y == -140.0, "spring bounce uses shared defaults")
	player.movement.player_dash.StartDash()
	await get_tree().create_timer(0.08, true, false, true).timeout
	check(is_equal_approx(Engine.time_scale, 1.0), "dash hitstop restores time scale")
	player.get_node("Respawn").respawn()
	var color_system := ColorSystemRoot.instance
	var previous_color := color_system.color_state.current_color
	color_system.color_state.request_toggle()
	await color_system.color_transaction_finished
	check(
		color_system.color_state.current_color != previous_color,
		"color switching with instanced player"
	)
	check(
		color_system.player_ejection_bridge == player.get_ejection_bridge(),
		"color system binds player's bridge"
	)
	player.set_physics_process(false)
	player.global_position = room_b.global_position
	player.movement.movement_state.Speed = Vector2(70, -20)
	await manager.transition_to_room(destination, &"from_left")
	player.set_physics_process(false)
	check(player.respawn_point == room_b.get_node("Spawn"), "room transition updates checkpoint")
	check(
		player.movement.movement_state.Speed == Vector2(70, -20),
		"room transition preserves movement speed"
	)
	check(
		camera.current_bounds == room_b.get_node("Bounds"), "room transition updates camera bounds"
	)
	manager.velocity_mode = RoomManager.TransitionVelocityMode.CLEAR
	var return_destination := PackedScene.new()
	return_destination.take_over_path(room_a.scene_file_path)
	player.global_position = room_a.global_position
	await manager.transition_to_room(return_destination, &"from_left")
	player.set_physics_process(false)
	check(player.movement.movement_state.Speed == Vector2.ZERO, "clear velocity transition mode")
	player.global_position = Vector2(20, -10)
	var death := player.get_death()
	death.die()
	await death.respawn_finished
	check(not death.is_dead, "death sequence completes")
	check(
		player.global_position.is_equal_approx(room_a.global_position),
		"death returns to room checkpoint"
	)
	check(player.player_visual.visible, "respawn restores player visual")
	check(player.movement.movement_enabled, "respawn restores movement")
	check(camera.current_bounds == room_a.get_node("Bounds"), "respawn restores camera bounds")
	fixture.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func collect_resources(directory: String, scripts: Array[String], scenes: Array[String]) -> void:
	for folder in DirAccess.get_directories_at(directory):
		if folder.begins_with(".") or folder in ["addons", "Tests"]:
			continue
		collect_resources(directory.path_join(folder), scripts, scenes)
	for filename in DirAccess.get_files_at(directory):
		var path := directory.path_join(filename)
		if filename.ends_with(".gd"):
			scripts.append(path)
		elif filename.ends_with(".tscn"):
			scenes.append(path)
