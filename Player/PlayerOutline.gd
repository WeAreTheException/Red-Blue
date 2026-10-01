extends ColorRect
class_name PlayerOutline


@export_group("Outline")

@export var red_outline_color: Color = Color(
	"#ad320c"
):
	set(value):
		red_outline_color = value
		_update_outline_color()


@export var blue_outline_color: Color = Color(
	"#2b3c9a"
):
	set(value):
		blue_outline_color = value
		_update_outline_color()


@export_range(
	0.0,
	8.0,
	1.0
)
var outline_size: float = 1.0:
	set(value):
		outline_size = value
		_update_shader_size()


var player: PlayerRoot = null

var _shader_material: ShaderMaterial

var _color_system: ColorSystemRoot


func _ready() -> void:
	player = get_parent() as PlayerRoot

	if player == null:
		push_error(
			"PlayerOutline: ColorRect must be a direct child of PlayerRoot."
		)

		return


	if not material is ShaderMaterial:
		push_error(
			"PlayerOutline: ColorRect needs a ShaderMaterial."
		)

		return


	_shader_material = (
		material.duplicate()
		as ShaderMaterial
	)

	material = _shader_material


	resized.connect(
		_on_rect_resized
	)


	_update_shader_size()


	_color_system = ColorSystemRoot.instance

	if _color_system == null:
		push_error(
			"PlayerOutline: ColorSystemRoot.instance is null."
		)

		return


	if not (
		_color_system
		.color_transaction_finished
		.is_connected(
			_on_color_transaction_finished
		)
	):
		_color_system.color_transaction_finished.connect(
			_on_color_transaction_finished
		)


	_update_outline_color()
	_update_dash_outline()


func _physics_process(
	_delta: float
) -> void:
	_update_dash_outline()


func _update_dash_outline() -> void:
	if _shader_material == null:
		return

	if player == null:
		return

	if player.movement == null:
		return

	if player.movement.movement_state == null:
		return

	_shader_material.set_shader_parameter(
		"outline_enabled",
		player.movement.movement_state.Dashes > 0
	)


func _on_color_transaction_finished(
	new_color: int
) -> void:
	_apply_outline_color(
		new_color
	)


func _update_outline_color() -> void:
	if _shader_material == null:
		return

	if _color_system == null:
		return

	if _color_system.color_state == null:
		return

	_apply_outline_color(
		_color_system.color_state.current_color
	)


func _apply_outline_color(
	player_color: int
) -> void:
	if _shader_material == null:
		return

	match player_color:
		ColorState.PlayerColor.RED:
			_shader_material.set_shader_parameter(
				"outline_color",
				red_outline_color
			)

		ColorState.PlayerColor.BLUE:
			_shader_material.set_shader_parameter(
				"outline_color",
				blue_outline_color
			)


func _update_shader_size() -> void:
	if _shader_material == null:
		return

	_shader_material.set_shader_parameter(
		"rect_size",
		size
	)

	_shader_material.set_shader_parameter(
		"outline_size",
		outline_size
	)


func _on_rect_resized() -> void:
	_update_shader_size()
