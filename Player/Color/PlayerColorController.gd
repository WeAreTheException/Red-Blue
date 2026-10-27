extends Node
class_name PlayerColorController

const ACTION_SWAP: StringName = &"SWAP"

@export_group("Starting Color")

@export_enum("YELLOW", "BLUE") var starting_color: int = ColorState.PlayerColor.RED

@export_group("Player Visual")

@export var player_visual: PlayerArt

@export var red_color: Color = Color("f2ab37")

@export var blue_color: Color = Color("72f8ff")

@export_range(0.0, 1.0, 0.05) var inside_block_opacity: float = 0.45

var color_state: ColorState = null
var color_system: ColorSystemRoot = null

var ejection_bridge: PlayerColorEjectionBridge = null

var _inside_color_block: bool = false
var _incoming_color: int = ColorState.PlayerColor.RED
var _immersion_color := Color("cd5f2a")


func _ready() -> void:
	_connect_to_color_system()
	_connect_to_ejection_bridge()


func _process(_delta: float) -> void:
	if not _inside_color_block:
		return
	if (
		not ejection_bridge.is_color_transaction_active
		or ejection_bridge.player.get_death().is_dead
	):
		_inside_color_block = false
		_apply_player_color(color_state.current_color)
		return
	_apply_inside_block_color()


func _input(event: InputEvent) -> void:
	if color_state == null:
		return

	if not event.is_action_pressed(ACTION_SWAP):
		return

	color_state.request_toggle()


func _connect_to_color_system() -> void:
	color_system = (ColorSystemRoot.instance)

	if color_system == null:
		push_error("PlayerColorController could not find ColorSystemRoot.")
		return

	color_state = (color_system.color_state)

	if color_state == null:
		push_error("ColorSystemRoot has no ColorState assigned.")
		return

	color_state.color_changed.connect(_on_color_changed)

	color_state.initial_color_set.connect(_on_initial_color_set)

	color_system.color_transaction_started.connect(_on_color_transaction_started)

	color_system.color_transaction_failed.connect(_on_color_transaction_failed)

	if not color_state.has_initial_color:
		color_state.set_initial_color(starting_color)

	else:
		_apply_player_color(color_state.current_color)


func _connect_to_ejection_bridge() -> void:
	var search_root: Node = get_parent()

	while search_root != null and not (search_root is PlayerRoot):
		search_root = (search_root.get_parent())

	if search_root == null:
		push_error("PlayerColorController could not find PlayerRoot.")
		return

	ejection_bridge = (search_root as PlayerRoot).get_ejection_bridge()

	if ejection_bridge == null:
		push_error("PlayerColorController could not find PlayerColorEjectionBridge.")
		return

	ejection_bridge.ejection_debug_changed.connect(_on_ejection_debug_changed)


func _on_color_transaction_started(_previous_color: int, new_color: int) -> void:
	_incoming_color = new_color
	_immersion_color = (
		Color("cd5f2a") if new_color == ColorState.PlayerColor.RED else Color("0098b9")
	)
	if _inside_color_block:
		return

	_apply_player_color(new_color)


func _on_color_transaction_failed(_requested_color: int) -> void:
	_inside_color_block = false

	if color_state == null:
		return

	_apply_player_color(color_state.current_color)


func _on_color_changed(_previous_color: int, new_color: int) -> void:
	if _inside_color_block:
		return

	_apply_player_color(new_color)


func _on_initial_color_set(new_color: int) -> void:
	_apply_player_color(new_color)


func _on_ejection_debug_changed(
	is_ejecting: bool,
	_direction_name: StringName,
	route_name: StringName,
	_distance: int,
	_color_boost_applied: bool
) -> void:
	var real_ejection := route_name == &"UP" or route_name == &"NUDGE_UP"

	if is_ejecting and real_ejection:
		_inside_color_block = true
		_apply_inside_block_color()
	elif not is_ejecting and _inside_color_block:
		# Also handle cancellation's NONE route, not only successful exits.
		_inside_color_block = false
		if color_state != null:
			_apply_player_color(color_state.current_color)


func _apply_inside_block_color() -> void:
	if player_visual == null:
		return

	var at := ejection_bridge.player_collision_shape.global_position
	for reactive in color_system._reactives:
		if not is_instance_valid(reactive) or not reactive is PaintedColorRegion:
			continue
		if reactive.affiliation != _incoming_color or reactive.rectangles.is_empty():
			continue
		var gradient: Dictionary = reactive.gradient_attachment(at, at)
		if not gradient.is_empty():
			_immersion_color = gradient.top.lerp(gradient.bottom, gradient.amount)
			break
	player_visual.set_block_tint(true, _immersion_color, inside_block_opacity)


func _apply_player_color(player_color: int) -> void:
	if player_visual == null:
		return

	player_visual.set_block_tint(false)
	if player_color == ColorState.PlayerColor.BLUE:
		player_visual.color = (blue_color)

	else:
		player_visual.color = (red_color)
