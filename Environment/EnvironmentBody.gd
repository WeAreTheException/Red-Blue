extends StaticBody2D
class_name EnvironmentBody


signal active_changed(
	is_active: bool
)

signal activation_overlap(
	player: PlayerRoot
)


enum HazardType {
	ANY_TOUCH,
	DIRECTIONAL_SPIKE
}


@export_group("Environment")

@export_enum(
	"RED",
	"BLUE",
	"NEUTRAL"
)
var affiliation: int = (
	ColorState.Affiliation.NEUTRAL
)


@export_group("Hazard")

@export var hostile: bool = false

@export_enum(
	"ANY_TOUCH",
	"DIRECTIONAL_SPIKE"
)
var hazard_type: int = (
	HazardType.ANY_TOUCH
)


@export_group("Visual")

@export_range(
	0.0,
	1.0,
	0.01
)
var inactive_opacity: float = 0.25

@export_range(
	0.1,
	8.0,
	0.1
)
var border_size: float = 1.0


@export_group("Debug")

@warning_ignore("shadowed_global_identifier")
@export var print_debug: bool = true


const RED_COLOR: Color = Color8(
	213,
	32,
	32,
	255
)

const BLUE_COLOR: Color = Color8(
	67,
	110,
	177,
	255
)

const RED_BORDER_COLOR: Color = Color8(
	232,
	102,
	102,
	255
)

const BLUE_BORDER_COLOR: Color = Color8(
	175,
	187,
	228,
	255
)

const NEUTRAL_COLOR: Color = Color8(
	173,
	170,
	170,
	255
)

const NEUTRAL_HOSTILE_COLOR: Color = Color8(
	25,
	25,
	25,
	255
)


const SPIKE_DIRECTION_EPSILON: float = 0.01


var color_system_root: ColorSystemRoot = null

var polygons: Array[Polygon2D] = []
var fill_polygons: Array[Polygon2D] = []
var sprites: Array[Sprite2D] = []

var collision_polygons: Array[CollisionPolygon2D] = []

var is_active: bool = true

var _hazard_area: Area2D = null
var _hazard_collision_polygons: Array[CollisionPolygon2D] = []


func _ready() -> void:
	_find_children()

	_create_fill_polygons()

	_apply_visual(
		true
	)

	if hostile:
		_create_hazard_area()

	call_deferred(
		"_register_with_color_system"
	)


func _physics_process(
	_delta: float
) -> void:
	if not hostile:
		return

	if not is_active:
		return

	if (
		hazard_type
		!= HazardType.DIRECTIONAL_SPIKE
	):
		return

	if _hazard_area == null:
		return

	if not _hazard_area.monitoring:
		return

	# Directional spikes are checked continuously.
	#
	# This matters because the player can enter
	# the spike overlap while moving safely,
	# then later reverse direction into it.
	for body in _hazard_area.get_overlapping_bodies():
		if not body is PlayerRoot:
			continue

		_try_hit_player(
			body as PlayerRoot
		)


func _exit_tree() -> void:
	if color_system_root != null:
		color_system_root.unregister_reactive(
			self
		)


func _find_children() -> void:
	polygons.clear()
	fill_polygons.clear()
	sprites.clear()
	collision_polygons.clear()

	for child in get_children():
		if child is Polygon2D:
			polygons.append(
				child as Polygon2D
			)

		elif child is Sprite2D:
			sprites.append(
				child as Sprite2D
			)

		elif child is CollisionPolygon2D:
			collision_polygons.append(
				child as CollisionPolygon2D
			)

	if polygons.is_empty():
		push_warning(
			"EnvironmentBody has no direct child Polygon2D."
		)

	if collision_polygons.is_empty():
		push_warning(
			"EnvironmentBody has no direct child CollisionPolygon2D."
		)


func _create_fill_polygons() -> void:
	fill_polygons.clear()

	for source_polygon in polygons:
		if source_polygon == null:
			continue

		if source_polygon.polygon.size() < 3:
			continue

		var inset_parts: Array[PackedVector2Array] = (
			Geometry2D.offset_polygon(
				source_polygon.polygon,
				-border_size
			)
		)

		for inset_polygon in inset_parts:
			if inset_polygon.size() < 3:
				continue

			var fill_polygon := Polygon2D.new()

			fill_polygon.name = (
				"EnvironmentFill"
			)

			fill_polygon.polygon = (
				inset_polygon
			)

			fill_polygon.transform = (
				source_polygon.transform
			)

			fill_polygon.z_index = (
				source_polygon.z_index + 1
			)

			add_child(
				fill_polygon
			)

			fill_polygons.append(
				fill_polygon
			)


func _register_with_color_system() -> void:
	color_system_root = (
		ColorSystemRoot.instance
	)

	if color_system_root == null:
		await get_tree().process_frame

		color_system_root = (
			ColorSystemRoot.instance
		)

	if color_system_root == null:
		push_error(
			"EnvironmentBody could not find ColorSystemRoot."
		)

		return

	color_system_root.register_reactive(
		self
	)


func should_be_active(
	player_color: int
) -> bool:
	if (
		affiliation
		== ColorState.Affiliation.NEUTRAL
	):
		return true

	if (
		affiliation
		== ColorState.Affiliation.RED
		and player_color
		== ColorState.PlayerColor.RED
	):
		return true

	if (
		affiliation
		== ColorState.Affiliation.BLUE
		and player_color
		== ColorState.PlayerColor.BLUE
	):
		return true

	return false


func begin_activation() -> void:
	_apply_visual(
		true
	)


func complete_activation() -> void:
	var changed: bool = (
		not is_active
	)

	is_active = true

	_apply_visual(
		true
	)

	_set_collision_active(
		true
	)

	_set_hazard_active(
		true
	)

	if changed:
		active_changed.emit(
			true
		)


func deactivate() -> void:
	var changed: bool = (
		is_active
	)

	is_active = false

	_apply_visual(
		false
	)

	_set_collision_active(
		false
	)

	_set_hazard_active(
		false
	)

	if changed:
		active_changed.emit(
			false
		)


func set_active_immediate(
	active: bool
) -> void:
	var changed: bool = (
		is_active != active
	)

	is_active = active

	_apply_visual(
		active
	)

	_set_collision_active(
		active
	)

	_set_hazard_active(
		active
	)

	if changed:
		active_changed.emit(
			active
		)


func notify_activation_overlap(
	player: PlayerRoot
) -> void:
	activation_overlap.emit(
		player
	)

	if hostile:
		_try_hit_player(
			player
		)


func get_collision_polygons() -> Array[CollisionPolygon2D]:
	return collision_polygons


func _apply_visual(
	active: bool
) -> void:
	var environment_color: Color = (
		_get_affiliation_color()
	)

	var border_color: Color = (
		_get_border_color()
	)

	for polygon in polygons:
		if polygon == null:
			continue

		polygon.color = (
			border_color
		)

		if active:
			polygon.modulate.a = 1.0

		else:
			polygon.modulate.a = (
				inactive_opacity
			)

	for fill_polygon in fill_polygons:
		if fill_polygon == null:
			continue

		fill_polygon.color = (
			environment_color
		)

		if active:
			fill_polygon.modulate.a = 1.0

		else:
			fill_polygon.modulate.a = (
				inactive_opacity
			)

	for sprite in sprites:
		if sprite == null:
			continue

		if active:
			sprite.modulate.a = 1.0

		else:
			sprite.modulate.a = (
				inactive_opacity
			)


func _set_collision_active(
	active: bool
) -> void:
	for collision_polygon in collision_polygons:
		if collision_polygon == null:
			continue

		collision_polygon.set_deferred(
			"disabled",
			not active
		)


func _get_affiliation_color() -> Color:
	match affiliation:
		ColorState.Affiliation.RED:
			return RED_COLOR

		ColorState.Affiliation.BLUE:
			return BLUE_COLOR

		ColorState.Affiliation.NEUTRAL:
			if hostile:
				return NEUTRAL_HOSTILE_COLOR

			return NEUTRAL_COLOR

		_:
			return NEUTRAL_COLOR


func _get_border_color() -> Color:
	match affiliation:
		ColorState.Affiliation.RED:
			return RED_BORDER_COLOR

		ColorState.Affiliation.BLUE:
			return BLUE_BORDER_COLOR

		ColorState.Affiliation.NEUTRAL:
			if hostile:
				return NEUTRAL_HOSTILE_COLOR

			return NEUTRAL_COLOR

		_:
			return NEUTRAL_COLOR


func _create_hazard_area() -> void:
	if _hazard_area != null:
		return

	_hazard_area = Area2D.new()

	_hazard_area.name = (
		"EnvironmentHazard"
	)

	_hazard_area.collision_layer = 0

	# Player is on collision layer 1.
	_hazard_area.collision_mask = 1

	_hazard_area.monitoring = true
	_hazard_area.monitorable = true

	add_child(
		_hazard_area
	)

	_hazard_collision_polygons.clear()

	for source_polygon in collision_polygons:
		if source_polygon == null:
			continue

		if source_polygon.polygon.size() < 3:
			continue

		# Exact copy of the real environment collider.
		#
		# No expansion.
		# No hidden contact margin.
		_create_hazard_polygon(
			source_polygon.polygon,
			source_polygon.transform
		)

	_hazard_area.body_entered.connect(
		_on_hazard_body_entered
	)

	if print_debug:
		print(
			"HOSTILE ENVIRONMENT READY | COLLIDERS: ",
			_hazard_collision_polygons.size()
		)


func _create_hazard_polygon(
	points: PackedVector2Array,
	source_transform: Transform2D
) -> void:
	var hazard_polygon := (
		CollisionPolygon2D.new()
	)

	hazard_polygon.polygon = (
		points
	)

	hazard_polygon.transform = (
		source_transform
	)

	_hazard_area.add_child(
		hazard_polygon
	)

	_hazard_collision_polygons.append(
		hazard_polygon
	)


func _set_hazard_active(
	active: bool
) -> void:
	if _hazard_area == null:
		return

	_hazard_area.set_deferred(
		"monitoring",
		active and hostile
	)


func _on_hazard_body_entered(
	body: Node2D
) -> void:
	if print_debug:
		print(
			"HOSTILE BODY ENTERED: ",
			body.name
		)

	if not hostile:
		return

	if not is_active:
		return

	if not body is PlayerRoot:
		return

	_try_hit_player(
		body as PlayerRoot
	)


func _try_hit_player(
	player: PlayerRoot
) -> void:
	if player == null:
		return

	if (
		hazard_type
		== HazardType.DIRECTIONAL_SPIKE
	):
		if not _player_is_moving_into_spike(
			player
		):
			if print_debug:
				print(
					"SPIKE SAFE | NOT MOVING INTO SPIKE"
				)

			return

	_hit_player(
		player
	)


func _player_is_moving_into_spike(
	player: PlayerRoot
) -> bool:
	if player == null:
		return false

	if player.movement == null:
		return false

	if (
		player.movement.movement_state
		== null
	):
		return false

	var state: PlayerMovementState = (
		player.movement.movement_state
	)

	var player_speed: Vector2 = (
		state.Speed
	)

	# Every spike is authored facing LOCAL UP.
	#
	# Rotate the entire EnvironmentBody root.
	#
	# 0 degrees   = UP
	# 90 degrees  = RIGHT
	# 180 degrees = DOWN
	# -90 degrees = LEFT
	var spike_facing_direction: Vector2 = (
		Vector2.UP.rotated(
			global_rotation
		)
	)

	# How much of the player's velocity is
	# travelling INTO the spike face.
	#
	# Example:
	#
	# UP spike:
	# spike direction = (0, -1)
	#
	# player falling:
	# player speed = (0, +100)
	#
	# dot = -100
	# into speed = +100
	var into_speed: float = (
		-player_speed.dot(
			spike_facing_direction
		)
	)

	if print_debug:
		print(
			"SPIKE CHECK | FACING: ",
			spike_facing_direction,
			" | SPEED: ",
			player_speed,
			" | INTO: ",
			into_speed
		)

	return (
		into_speed
		> SPIKE_DIRECTION_EPSILON
	)


func _hit_player(
	player: PlayerRoot
) -> void:
	if player == null:
		return

	# Do not kill the player during an upward
	# color ejection or its short grace period.
	if _player_has_ejection_hazard_protection(
		player
	):
		if print_debug:
			print(
				"HOSTILE ENVIRONMENT: EJECTION PROTECTED"
			)

		return

	var player_death: PlayerDeath = null

	for child in player.get_children():
		if child is PlayerDeath:
			player_death = (
				child as PlayerDeath
			)

			break

	if player_death == null:
		print(
			"HOSTILE ENVIRONMENT: PLAYER DEATH MISSING"
		)

		return

	if player_death.is_dead:
		return

	if print_debug:
		print(
			"HOSTILE ENVIRONMENT: KILL PLAYER"
		)

	player_death.die()


func _player_has_ejection_hazard_protection(
	target_player: PlayerRoot
) -> bool:
	var color_system: ColorSystemRoot = (
		ColorSystemRoot.instance
	)

	if color_system == null:
		return false

	var bridge: PlayerColorEjectionBridge = (
		color_system.player_ejection_bridge
	)

	if bridge == null:
		return false

	if not is_instance_valid(
		bridge
	):
		return false

	if bridge.player != target_player:
		return false

	return bridge.is_hazard_protected()
