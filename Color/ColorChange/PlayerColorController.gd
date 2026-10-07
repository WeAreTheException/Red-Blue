extends Node
class_name PlayerColorController


const ACTION_SWAP: StringName = &"SWAP"


@export_group("Starting Color")

@export_enum(
	"RED",
	"BLUE"
)
var starting_color: int = (
	ColorState.PlayerColor.RED
)


@export_group("Player Visual")

@export var player_visual: ColorRect

@export var red_color: Color = Color8(
	173,
	50,
	12,
	255
)

@export var blue_color: Color = Color8(
	43,
	60,
	154,
	255
)

@export var inside_block_color: Color = Color.WHITE


var color_state: ColorState = null
var color_system: ColorSystemRoot = null

var ejection_bridge: PlayerColorEjectionBridge = null

var _inside_color_block: bool = false


func _ready() -> void:
	_connect_to_color_system()
	_connect_to_ejection_bridge()


func _input(
	event: InputEvent
) -> void:
	if color_state == null:
		return

	if not event.is_action_pressed(
		ACTION_SWAP
	):
		return

	color_state.request_toggle()


func _connect_to_color_system() -> void:
	color_system = (
		ColorSystemRoot.instance
	)

	if color_system == null:
		push_error(
			"PlayerColorController could not find ColorSystemRoot."
		)
		return

	color_state = (
		color_system.color_state
	)

	if color_state == null:
		push_error(
			"ColorSystemRoot has no ColorState assigned."
		)
		return

	color_state.color_changed.connect(
		_on_color_changed
	)

	color_state.initial_color_set.connect(
		_on_initial_color_set
	)

	color_system.color_transaction_started.connect(
		_on_color_transaction_started
	)

	color_system.color_transaction_failed.connect(
		_on_color_transaction_failed
	)

	if not color_state.has_initial_color:
		color_state.set_initial_color(
			starting_color
		)

	else:
		_apply_player_color(
			color_state.current_color
		)


func _connect_to_ejection_bridge() -> void:
	var search_root: Node = (
		get_parent()
	)

	while (
		search_root != null
		and not (
			search_root is PlayerRoot
		)
	):
		search_root = (
			search_root.get_parent()
		)

	if search_root == null:
		push_error(
			"PlayerColorController could not find PlayerRoot."
		)
		return

	ejection_bridge = (
		_find_ejection_bridge(
			search_root
		)
	)

	if ejection_bridge == null:
		push_error(
			"PlayerColorController could not find PlayerColorEjectionBridge."
		)
		return

	ejection_bridge.ejection_debug_changed.connect(
		_on_ejection_debug_changed
	)


func _find_ejection_bridge(
	node: Node
) -> PlayerColorEjectionBridge:
	if node is PlayerColorEjectionBridge:
		return (
			node as PlayerColorEjectionBridge
		)

	for child in node.get_children():
		var found := (
			_find_ejection_bridge(
				child
			)
		)

		if found != null:
			return found

	return null


func _on_color_transaction_started(
	_previous_color: int,
	new_color: int
) -> void:
	if _inside_color_block:
		return

	_apply_player_color(
		new_color
	)


func _on_color_transaction_failed(
	_requested_color: int
) -> void:
	_inside_color_block = false

	if color_state == null:
		return

	_apply_player_color(
		color_state.current_color
	)


func _on_color_changed(
	_previous_color: int,
	new_color: int
) -> void:
	if _inside_color_block:
		return

	_apply_player_color(
		new_color
	)


func _on_initial_color_set(
	new_color: int
) -> void:
	_apply_player_color(
		new_color
	)


func _on_ejection_debug_changed(
	is_ejecting: bool,
	_direction_name: StringName,
	route_name: StringName,
	_distance: int,
	_color_boost_applied: bool
) -> void:
	var real_ejection := (
		route_name == &"UP"
		or route_name == &"NUDGE_UP"
	)

	# Ignore SIDE_CORRECTION completely.
	if not real_ejection:
		return

	if is_ejecting:
		_inside_color_block = true

		_apply_inside_block_color()

	else:
		_inside_color_block = false

		if color_state != null:
			_apply_player_color(
				color_state.current_color
			)


func _apply_inside_block_color() -> void:
	if player_visual == null:
		return

	player_visual.color = (
		inside_block_color
	)


func _apply_player_color(
	player_color: int
) -> void:
	if player_visual == null:
		return

	if (
		player_color
		== ColorState.PlayerColor.BLUE
	):
		player_visual.color = (
			blue_color
		)

	else:
		player_visual.color = (
			red_color
		)
