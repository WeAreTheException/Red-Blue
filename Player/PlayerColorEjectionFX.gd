extends Node
class_name PlayerColorEjectionFX


@export_group("Visual")

@export var player_visual: ColorRect

@export var ejection_color: Color = Color.WHITE


var player: PlayerRoot = null

var _normal_color: Color = Color.WHITE

var is_ejecting: bool = false


func _ready() -> void:
	player = get_parent() as PlayerRoot

	if player == null:
		push_error(
			"PlayerColorEjectionFX must be a direct child of PlayerRoot."
		)

		return

	if player_visual == null:
		push_error(
			"PlayerColorEjectionFX has no Player Visual assigned."
		)

		return


	PlayerEvents.color_ejection_started.connect(
		_on_color_ejection_started
	)

	PlayerEvents.color_ejection_finished.connect(
		_on_color_ejection_finished
	)


func _on_color_ejection_started(
	event_player: PlayerRoot
) -> void:
	if event_player != player:
		return

	if is_ejecting:
		return

	is_ejecting = true


	_normal_color = (
		player_visual.color
	)


	player_visual.color = (
		ejection_color
	)


func _on_color_ejection_finished(
	event_player: PlayerRoot
) -> void:
	if event_player != player:
		return

	if not is_ejecting:
		return

	is_ejecting = false


	player_visual.color = (
		_normal_color
	)
