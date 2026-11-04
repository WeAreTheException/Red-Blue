extends Node
class_name DeathFeedback

@export_range(0.1, 1.0, 0.01) var death_duration: float = 0.35
@export_range(0.1, 1.0, 0.01) var respawn_duration: float = 0.25
@export_group("Death Screen Wipe")
@export_range(0.05, 1.0, 0.01) var wipe_cover_duration: float = 0.28
@export_range(0.05, 1.0, 0.01) var wipe_reveal_duration: float = 0.28
const SCREEN_WIPE = preload("res://Player/Death/ScreenWipe/DeathScreenWipe.gd")
var screen_wipe: CanvasLayer

var player: PlayerRoot
var player_visual: PlayerArt
var normal_scale: Vector2 = Vector2.ONE
var particles: PlayerLifeParticles


func _ready() -> void:
	player = get_parent().get_parent() as PlayerRoot
	if player == null:
		return
	player_visual = player.player_visual
	if player_visual != null:
		normal_scale = player_visual.scale
	screen_wipe = SCREEN_WIPE.new()
	add_child(screen_wipe)
	particles = PlayerLifeParticles.new()
	particles.visible = false
	add_child(particles)


func play_death(burn_death: bool = false) -> void:
	if player_visual == null:
		return
	var origin := player_visual.effect_origin()
	player_visual.visible = false
	if burn_death:
		await get_tree().create_timer(0.45, false).timeout
	else:
		particles.begin(origin, player_visual.color, false)
		var tween := create_tween()
		tween.tween_property(particles, "progress", 1.0, death_duration)
		await tween.finished
		particles.visible = false
	var cover := create_tween()
	cover.tween_method(screen_wipe.set_progress, 0.0, 1.0, wipe_cover_duration)
	await cover.finished


func play_respawn() -> void:
	if player_visual == null:
		return
	var origin := player_visual.effect_origin()
	player_visual.visible = false
	particles.begin(origin, player_visual.color, true)
	var tween := create_tween().set_parallel(true)
	tween.tween_method(screen_wipe.set_progress, 1.0, 0.0, wipe_reveal_duration)
	tween.tween_property(particles, "progress", 1.0, respawn_duration)
	await tween.finished
	particles.visible = false
	player_visual.scale = normal_scale
	player_visual.visible = true

