extends RefCounted
class_name PlayerSwim
## Celeste's SwimBegin/SwimUpdate rules, using scalable probes in water regions.

var player: PlayerRoot
var movement: PlayerMovement
var state: PlayerMovementState
var region: Area2D
var _touching: Area2D
var _ripple_time := 0.0
var _can_enter := false

func setup(source: PlayerRoot, controller: PlayerMovement, data: PlayerMovementState) -> void:
	player = source
	movement = controller
	state = data
	player.InWater = false

func _probe(distance: float) -> Vector2:
	var collider := player.get_node("CollisionShape2D") as CollisionShape2D
	var height := (collider.global_transform * movement.player_posture.normal_shape.get_rect()).size.y
	return Vector2.UP * distance * height / 11.0

func _swim_check(water: Area2D) -> bool:
	return is_instance_valid(water) and water.overlaps_player(player) and water.overlaps_player(player,_probe(8))

func _near_surface(distance: float) -> bool:
	return is_instance_valid(region) and not region.overlaps_player(player,_probe(distance))

func sample(delta: float) -> void:
	_ripple_time = maxf(0.0,_ripple_time-delta)
	_can_enter = false
	var touching: Area2D = null
	var candidate: Area2D = null
	for water in player.get_tree().get_nodes_in_group(&"water_regions"):
		if water.overlaps_player(player):
			touching = water
			if _swim_check(water):
				candidate = water
	if touching != _touching:
		if is_instance_valid(touching):
			touching.splash_at(player.global_position,clampf(absf(state.Speed.y)/100.0,0.4,2.0))
		elif is_instance_valid(_touching):
			_touching.splash_at(player.global_position,0.7)
	_touching = touching
	player.InWater = touching != null
	if candidate != null:
		region = candidate
		_can_enter = true


func CanEnter() -> bool:
	var bridge := player.get_ejection_bridge()
	return (
		_can_enter
		and is_instance_valid(region)
		and state.StateMachineState == player.StNormal
		and (bridge == null or not bridge.is_color_transaction_active)
	)


func Begin() -> int:
	if state.Speed.y > 0.0:
		state.Speed.y *= player.SwimEntryYMult
	state.Stamina = player.ClimbMaxStamina
	state.jumpGraceTimer = 0.0
	state.wallSlideDir = 0
	state.wavedashJumpTimer = 0.0
	state.ultraDashEligible = false
	movement.player_platform.reset()
	movement.emit_movement_state(&"SWIM")
	return player.StSwim

func update(delta: float) -> int:
	if not _swim_check(region):
		return player.StNormal
	movement.player_posture.set_ducking(false)
	if state.dashRefillCooldownTimer <= 0.0:
		movement.player_dash.RefillDash()
	if movement.player_dash.CanDash():
		# Celeste enters the dash state from swimming without spending a dash.
		movement.player_dash.StartDash()
		state.Dashes = mini(player.MaxDashes,state.Dashes+1)
		return player.StDash
	var underwater := not _near_surface(9)
	if not underwater and state.Speed.y >= 0.0 and movement.player_grab.CanGrab():
		if not movement.player_collision.MoveVExact(-1):
			return movement.player_grab.StartGrab()
	var aim := Vector2(state.moveX,state.moveY).normalized()
	var max_x := player.SwimUnderwaterMax if underwater else player.SwimMax
	var reduce_x := absf(state.Speed.x) > player.SwimMax and signf(state.Speed.x) == signf(aim.x)
	state.Speed.x = move_toward(state.Speed.x,max_x*aim.x,(player.SwimReduce if reduce_x else player.SwimAccel)*delta)
	if aim.y == 0.0 and _near_surface(18):
		state.Speed.y = move_toward(state.Speed.y,player.SwimMaxRise,player.SwimAccel*delta)
	elif aim.y >= 0.0 or underwater:
		var reduce_y := absf(state.Speed.y) > player.SwimMax and signf(state.Speed.y) == signf(aim.y)
		state.Speed.y = move_toward(state.Speed.y,player.SwimMax*aim.y,(player.SwimReduce if reduce_y else player.SwimAccel)*delta)
	if not underwater and state.moveX != 0:
		if movement.player_collision.wall_contact(state.moveX) and not movement.player_collision.wall_contact(state.moveX,1.0,_probe(3).y):
			movement.player_grab._climb_hop()
			return player.StNormal
	if state.jump_pressed and _near_surface(14):
		movement.player_jump.Jump()
		return player.StNormal
	if not underwater and absf(state.Speed.x) > 6.0 and _ripple_time <= 0.0:
		region.splash_at(player.global_position,0.25)
		_ripple_time = 0.15
	movement.emit_movement_state(&"SWIM")
	return player.StSwim

func after_move() -> void:
	if state.StateMachineState == player.StClimb:
		for water in player.get_tree().get_nodes_in_group(&"water_regions"):
			if not _swim_check(water):
				continue
			region = water
			# Celeste lets a wall grab pull out of the upper half of a pool.
			if region.player_rect(player).get_center().y < region.size.y * 0.5:
				for i in ceili(region.size.y * region.global_transform.y.length() + 32):
					if not _swim_check(region) or movement.player_collision.MoveVExact(-1):
						break
			if _swim_check(region):
				movement.player_grab.ClimbEnd()
				movement.transition_to(Begin(), &"WATER_REENTER")
			break
	if state.StateMachineState == player.StSwim:
		# Gently buoyant motion stays at the surface; a jump/dash can escape it.
		if is_instance_valid(region) and region.horizontal_overlap(player) and state.Speed.y < 0.0 and state.Speed.y >= player.SwimMaxRise:
			for i in 32:
				if _swim_check(region):
					break
				state.Speed.y = 0.0
				if movement.player_collision.MoveVExact(1):
					break
		if not _swim_check(region):
			movement.transition_to(player.StNormal, &"WATER_EXIT")
	sample(0.0)
