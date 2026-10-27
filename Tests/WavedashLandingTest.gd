extends Node

const DT := 1.0 / 60.0
var checks := 0
var failures := 0
var player: PlayerRoot


func _ready() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("WAVEDASH: " + message)


func run() -> void:
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 2
	var collider := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(4000, 32)
	collider.shape = rectangle
	collider.position.y = 16
	floor_body.add_child(collider)
	add_child(floor_body)
	for scene in ["res://Player/Player.tscn", "res://Player.tscn"]:
		for direction in [-1, 1]:
			# Early landing + late jump; dash ends before landing + buffered jump;
			# late landing + release DOWN; expired window must stay a normal jump.
			for example in [
				[12, 10, false, true],
				[24, 8, false, true],
				[32, 14, true, true],
				[12, 16, false, false]
			]:
				await run_example(scene, direction, example)
	for action in ["LEFT", "RIGHT", "DOWN", "JUMP", "DASH"]:
		Input.action_release(action)
	print("WAVEDASH LANDING COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)


func run_example(scene: String, direction: int, example: Array) -> void:
	for action in ["LEFT", "RIGHT", "DOWN", "JUMP", "DASH"]:
		Input.action_release(action)
	player = load(scene).instantiate()
	player.position = Vector2(0, -example[0])
	add_child(player)
	player.set_physics_process(false)
	player.DashHitstopTime = 0.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_press("RIGHT" if direction > 0 else "LEFT")
	Input.action_press("DOWN")
	Input.action_press("DASH")
	var launched := false
	for frame in range(24):
		var jump_now: bool = frame == example[1]
		if example[2]:
			# Release DOWN on landing; Inspector dash-speed edits change its frame.
			jump_now = (
				player.movement.movement_state.onGround
				and player.movement.movement_state.Dashes > 0
			)
		if jump_now:
			if example[2]:
				Input.action_release("DOWN")
			Input.action_press("JUMP")
		player.movement.update(DT)
		var state := player.movement.movement_state
		if state.Speed.y < 0.0:
			launched = true
			var label := scene + " direction=" + str(direction) + " case=" + str(example)
			if example[3]:
				check(
					is_equal_approx(
						state.Speed.x, player.SuperJumpH * player.DuckSuperJumpXMult * direction
					),
					"authored horizontal speed " + label
				)
				check(
					is_equal_approx(state.Speed.y, player.JumpSpeed * player.DuckSuperJumpYMult),
					"authored hyper arc " + label
				)
				check(state.movement_phase == &"WAVEDASH", "wavedash feedback " + label)
				check(state.Dashes == 1, "dash refilled " + label)
			else:
				check(state.movement_phase == &"JUMP", "grace expires " + label)
			check(
				state.wavedashJumpTimer == 0.0 and not state.jump_pressed, "consumed once " + label
			)
			break
		await get_tree().physics_frame
	check(launched, "jump accepted " + scene + str(example))
	player.queue_free()
	await get_tree().process_frame
