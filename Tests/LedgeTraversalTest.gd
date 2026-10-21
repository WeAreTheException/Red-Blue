extends Node
var current: PlayerRoot
var hops: int = 0
var failures: int = 0
var cases: int = 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("LEDGE: " + message)


func _ready() -> void:
	PlayerEvents.climb_hopped.connect(
		func(who):
			if who == current:
				hops += 1
	)
	call_deferred("run")


func run() -> void:
	for tiled in [false, true]:
		for direction in [1, -1]:
			for horizontal in [false, true]:
				var fixture := Node2D.new()
				add_child(fixture)
				if tiled:
					var layer := TileMapLayer.new()
					layer.tile_set = load("res://Environment/Tiles/SolidTerrain.tres")
					fixture.add_child(layer)
					for x in range(4):
						for y in range(8):
							layer.set_cell(Vector2i(x, y), 0, Vector2i.ZERO)
					layer.update_internals()
				else:
					var block := StaticBody2D.new()
					block.collision_layer = 2
					var shape := CollisionShape2D.new()
					var rect := RectangleShape2D.new()
					rect.size = Vector2(32, 64)
					shape.shape = rect
					shape.position = Vector2(16, 32)
					block.add_child(shape)
					fixture.add_child(block)
				current = load("res://Player/Player.tscn").instantiate()
				current.position = Vector2(-4 if direction == 1 else 36, 32)
				fixture.add_child(current)
				current.set_physics_process(false)
				var state := current.movement.movement_state
				state.Facing = direction
				await get_tree().physics_frame
				await get_tree().physics_frame
				Input.action_press("GRAB")
				Input.action_press("UP")
				if horizontal:
					Input.action_press("RIGHT" if direction == 1 else "LEFT")
				hops = 0
				var regrabs := 0
				for i in range(100):
					current.movement.update(1.0 / 60.0)
					if hops > 0 and state.StateMachineState == current.StClimb:
						regrabs += 1
					if i > 20 and state.onGround and current.position.y < 1:
						break
				cases += 1
				var label := (
					"tilemap=%s direction=%s horizontal=%s" % [tiled, direction, horizontal]
				)
				check(hops == 1, "exactly one ledge hop: " + label)
				check(regrabs == 0, "no fall and regrab: " + label)
				check(state.onGround and current.position.y <= 0.0, "lands on top: " + label)
				check(
					current.position.x > 0 and current.position.x < 32, "moves over ledge: " + label
				)
				for action in ["GRAB", "UP", "RIGHT", "LEFT"]:
					Input.action_release(action)
				fixture.queue_free()
				await get_tree().process_frame
	print("LEDGE TRAVERSAL COMPLETE cases=", cases, " checks=", cases * 4, " failures=", failures)
	get_tree().quit(1 if failures else 0)
