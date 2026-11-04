extends TileMapLayer
## Decorative water line; follows the committed player color.

func _ready() -> void:
	material = material.duplicate() as ShaderMaterial
	var state := ColorSystemRoot.instance.color_state
	state.color_changed.connect(_on_color_changed)
	state.initial_color_set.connect(_apply_color)
	_apply_color(state.current_color)

func _on_color_changed(_previous: int, current: int) -> void:
	_apply_color(current)

func _apply_color(current: int) -> void:
	(material as ShaderMaterial).set_shader_parameter("orange", current == ColorState.PlayerColor.RED)
