extends Node

var checks: int = 0
var failures: int = 0
var player: PlayerRoot
var sweat: PlayerSweat


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("PLAYER EFFECTS: " + message)


func _ready() -> void:
	call_deferred("run")


func run() -> void:
	player = load("res://Player/Player.tscn").instantiate()
	player.position = Vector2(100, 100)
	add_child(player)
	player.set_physics_process(false)
	sweat = player.get_node("Sweat") as PlayerSweat
	sweat.set_process(false)
	var state := player.movement.movement_state
	check(not InputMap.has_action("ATTACK"), "attack input removed")
	check(player.get_node_or_null("PlayerMelee") == null, "melee removed")
	check(player.get_node_or_null("PlayerShooter") == null, "shooting removed")
	state.StateMachineState = player.StNormal
	sweat._process(0.0)
	check(sweat.animation == &"idle", "normal movement has no sweat")
	state.StateMachineState = player.StClimb
	state.climbNoMoveTimer = 0.0
	state.Stamina = 100.0
	state.onGround = false
	state.Speed.y = -45.0
	sweat._process(0.0)
	check(sweat.animation == &"climb", "upward climb starts sweat")
	await sweat.animation_finished
	check(sweat.animation == &"climbLoop", "climb intro continues to loop")
	sweat._process(0.0)
	check(sweat.animation == &"climbLoop", "loop does not restart")
	state.Speed.y = 0.0
	sweat._process(0.0)
	check(sweat.animation == &"still", "wall hold sweat")
	state.Speed.y = 80.0
	sweat._process(0.0)
	check(sweat.animation == &"still", "wall descent sweat")
	player.ClimbInfiniteStamina = false
	state.Stamina = player.ClimbTiredThreshold
	sweat._process(0.0)
	check(sweat.animation == &"danger", "danger at low stamina threshold")
	state.climbNoMoveTimer = 0.1
	sweat._process(0.0)
	check(sweat.animation == &"danger", "danger overrides grab delay")
	player.ClimbInfiniteStamina = true
	state.climbNoMoveTimer = 0.0
	sweat._process(0.0)
	check(sweat.animation == &"still", "infinite stamina prevents false danger")
	state.Facing = -1
	sweat._process(0.0)
	check(sweat.flip_h, "sweat follows facing")
	player.movement.player_grab._climb_jump()
	check(sweat.animation == &"jump", "climb jump triggers sweat")
	sweat._process(0.0)
	check(sweat.animation == &"jump", "jump sweat survives leaving climb")
	await sweat.animation_finished
	check(sweat.animation == &"idle", "jump sweat finishes")
	state.StateMachineState = player.StNormal
	sweat._process(0.0)
	check(sweat.animation == &"idle", "leaving climb clears sweat")
	var death := player.get_death()
	var initial_position := player.position
	player.position += Vector2(50, 0)
	death.die()
	check(death.is_dead and not player.movement.movement_enabled, "death locks movement")
	check(not player.player_visual.visible, "death hides body")
	check(
		death.feedback.particles.visible and not death.feedback.particles.gathering,
		"death burst starts"
	)
	var burst_origin := death.feedback.particles.global_position
	sweat._process(0.0)
	check(not sweat.visible, "no sweat while dead")
	await death.respawn_started
	await get_tree().process_frame
	check(player.position.is_equal_approx(initial_position), "respawn moves to checkpoint")
	check(death.feedback.particles.gathering, "respawn gathers particles")
	check(
		not death.feedback.particles.global_position.is_equal_approx(burst_origin),
		"respawn particles use new location"
	)
	check(not player.player_visual.visible, "body hidden until gathering finishes")
	await death.respawn_finished
	check(not death.is_dead and player.movement.movement_enabled, "respawn restores movement")
	check(
		player.player_visual.visible and not death.feedback.particles.visible,
		"respawn restores body and clears particles"
	)
	death.die()
	await death.respawn_finished
	check(
		player.player_visual.scale.is_equal_approx(Vector2.ONE * player.player_visual.art_scale),
		"repeat death preserves visual scale"
	)
	# Environmental projectiles remain lethal after removing player weapon branches.
	var bullet := load("res://Combat/Bullet/Bullet.tscn").instantiate() as Bullet
	add_child(bullet)
	bullet.set_physics_process(false)
	bullet._on_body_entered(player)
	check(death.is_dead, "environmental projectiles still kill")
	await death.respawn_finished
	player.queue_free()
	await get_tree().process_frame
	print("PLAYER EFFECTS COMPLETE checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)
