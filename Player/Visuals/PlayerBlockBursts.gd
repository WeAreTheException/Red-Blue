extends Node2D
class_name PlayerBlockBursts

const BURST_TINT: Shader = preload("res://Player/Visuals/Effects/BlockBurstTint.gdshader")
const BURST_FRAMES: SpriteFrames = preload("res://Player/Visuals/Effects/SnowballBurst.tres")

@export var enabled := true
@export_range(0.01, 0.2, 0.005) var burst_interval := 0.04
@export_range(0.1, 2.0, 0.05) var burst_scale := 0.5
@export_range(0.0, 1.0, 0.05) var burst_opacity := 0.8

var player: PlayerRoot
var is_emitting := false
var _elapsed := 0.0
var _previous_position := Vector2.ZERO
var _normal_previous_position := Vector2.ZERO
var _last_palette: Dictionary = {}


func _ready() -> void:
	player = get_parent() as PlayerRoot
	_normal_previous_position = _effect_position()


func _process(_delta: float) -> void:
	if player != null and (not player.movement.movement_enabled or player.get_death().is_dead):
		stop_travel(true)


func begin_travel() -> void:
	_elapsed = 0.0
	is_emitting = enabled
	_previous_position = _effect_position()
	_update_palette(_previous_position)


func advance_travel(delta: float) -> void:
	if not is_emitting or not enabled or delta <= 0.0:
		return
	var current := _effect_position()
	var interval := maxf(0.01, burst_interval)
	var pulse_count := int(floorf((_elapsed + delta + 0.000001) / interval))
	for i in range(pulse_count):
		var at_time := interval - _elapsed + i * interval
		var origin := _previous_position.lerp(current, clampf(at_time / delta, 0.0, 1.0))
		_spawn_burst(origin)
	_elapsed = maxf(0.0, _elapsed + delta - pulse_count * interval)
	_previous_position = current


func update_pass_through(delta: float) -> void:
	# Normal movement through an inactive block also gets the effect. Ejection
	# owns its own travel updates while ordinary player physics is suspended.
	var current := _effect_position()
	var moved := current.distance_squared_to(_normal_previous_position) > 0.0001
	_normal_previous_position = current
	if player.get_ejection_bridge().is_color_transaction_active:
		return
	if not player.movement.movement_enabled or player.get_death().is_dead:
		stop_travel(true)
	elif moved and _inside_color_block(current):
		if not is_emitting:
			begin_travel()
		advance_travel(delta)
	else:
		stop_travel()


func _inside_color_block(at: Vector2) -> bool:
	var system := ColorSystemRoot.instance
	if system == null:
		return false
	for reactive in system._reactives:
		if not is_instance_valid(reactive):
			continue
		if reactive is PaintedColorRegion:
			var point: Vector2 = reactive.to_local(at)
			for rectangle in reactive.rectangles:
				if rectangle.has_point(point):
					return true
		elif (
			reactive is EnvironmentBody
			and not reactive.hostile
			and reactive.affiliation != ColorState.Affiliation.NEUTRAL
		):
			for polygon in reactive.collision_polygons:
				if Geometry2D.is_point_in_polygon(polygon.to_local(at), polygon.polygon):
					return true
	return false


func stop_travel(clear_bursts := false) -> void:
	is_emitting = false
	_elapsed = 0.0
	if clear_bursts:
		for child in get_children():
			child.queue_free()


func _effect_position() -> Vector2:
	var collider := player.get_node("CollisionShape2D") as CollisionShape2D
	return collider.global_position


func _update_palette(at: Vector2) -> void:
	var system := ColorSystemRoot.instance
	if system != null:
		for reactive in system._reactives:
			if not is_instance_valid(reactive):
				continue
			if reactive is PaintedColorRegion:
				if reactive.rectangles.is_empty():
					continue
				var gradient: Dictionary = reactive.gradient_attachment(at, at)
				if not gradient.is_empty():
					_set_palette(gradient.top, gradient.bottom, gradient.amount)
					return
			elif (
				reactive is EnvironmentBody
				and not reactive.hostile
				and reactive.affiliation != ColorState.Affiliation.NEUTRAL
			):
				for polygon in reactive.collision_polygons:
					if Geometry2D.is_point_in_polygon(polygon.to_local(at), polygon.polygon):
						var yellow: bool = reactive.affiliation == ColorState.Affiliation.RED
						_set_palette(
							Color("f2ab37") if yellow else Color("72f8ff"),
							Color("cd5f2a") if yellow else Color("0098b9"),
							0.0
						)
						return
	# At the boundary, retain the block we just left instead of the player's
	# newly switched color (or the neutral in-block character tint).
	if _last_palette.is_empty():
		var yellow: bool = (
			system == null or system.color_state.current_color == ColorState.PlayerColor.RED
		)
		_set_palette(
			Color("f2ab37") if yellow else Color("72f8ff"),
			Color("cd5f2a") if yellow else Color("0098b9"),
			0.0
		)


func _set_palette(top: Color, bottom: Color, amount: float) -> void:
	_last_palette = {
		"body": top.lerp(bottom, amount),
		"shadow": bottom.darkened(0.35),
		"highlight": top.lerp(Color.WHITE, 0.65)
	}


func _spawn_burst(origin: Vector2) -> void:
	var burst := AnimatedSprite2D.new()
	burst.name = "BlockBurst"
	burst.sprite_frames = BURST_FRAMES
	_update_palette(origin)
	var tint := ShaderMaterial.new()
	tint.shader = BURST_TINT
	tint.set_shader_parameter("body_color", _last_palette.body)
	tint.set_shader_parameter("shadow_color", _last_palette.shadow)
	tint.set_shader_parameter("highlight_color", _last_palette.highlight)
	burst.material = tint
	burst.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	burst.z_index = 1
	# Bursts stay where they spawned, independently of player scale/movement.
	burst.top_level = true
	add_child(burst)
	burst.global_position = origin
	burst.scale = Vector2.ONE * burst_scale
	burst.modulate.a = burst_opacity
	burst.animation_finished.connect(burst.queue_free, CONNECT_ONE_SHOT)
	burst.play(&"burst")
