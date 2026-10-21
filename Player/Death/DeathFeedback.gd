extends Node
class_name DeathFeedback

@export_range(0.1, 1.0, 0.01) var death_duration: float = 0.35
@export_range(0.1, 1.0, 0.01) var respawn_duration: float = 0.25

var player: PlayerRoot
var player_visual: ColorRect
var normal_scale: Vector2 = Vector2.ONE
var particles: PlayerLifeParticles


func _ready() -> void:
	player = get_parent().get_parent() as PlayerRoot
	if player == null:
		return
	player_visual = player.player_visual
	if player_visual != null:
		normal_scale = player_visual.scale
	particles = PlayerLifeParticles.new()
	particles.visible = false
	add_child(particles)


func play_death() -> void:
	if player_visual == null:
		return
	var origin := player_visual.global_position + player_visual.size * 0.5
	player_visual.visible = false
	particles.begin(origin, player_visual.color, false)
	var tween := create_tween()
	tween.tween_property(particles, "progress", 1.0, death_duration)
	await tween.finished
	particles.visible = false


func play_respawn() -> void:
	if player_visual == null:
		return
	var origin := player_visual.global_position + player_visual.size * 0.5
	player_visual.visible = false
	particles.begin(origin, player_visual.color, true)
	var tween := create_tween()
	tween.tween_property(particles, "progress", 1.0, respawn_duration)
	await tween.finished
	particles.visible = false
	player_visual.scale = normal_scale
	player_visual.visible = true
