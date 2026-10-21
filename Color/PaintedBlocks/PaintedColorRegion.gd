extends StaticBody2D
class_name PaintedColorRegion

signal active_changed(is_active: bool)
signal activation_overlap(player: PlayerRoot)

var affiliation: int = ColorState.Affiliation.RED
var block_color: Color = Color("d52020")
var inactive_opacity: float = 0.2
var is_active: bool = true
var rectangles: Array[Rect2] = []
var collision_shapes: Array[CollisionShape2D] = []
var color_system: ColorSystemRoot


func configure(rects: Array[Rect2], color_id: int, tint: Color, opacity: float) -> void:
	affiliation = color_id
	block_color = tint
	inactive_opacity = opacity
	rectangles = rects
	collision_layer = 2
	collision_mask = 0
	for rectangle in rectangles:
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rectangle.size
		collider.shape = shape
		collider.position = rectangle.get_center()
		add_child(collider)
		collision_shapes.append(collider)


func _ready() -> void:
	color_system = ColorSystemRoot.instance
	if color_system != null:
		color_system.register_reactive(self)


func _exit_tree() -> void:
	if is_instance_valid(color_system):
		color_system.unregister_reactive(self)


func should_be_active(player_color: int) -> bool:
	return affiliation == player_color


func begin_activation() -> void:
	# Preview the incoming color, but keep its collision off until ejection finishes.
	_set_visual(true)


func complete_activation() -> void:
	set_active_immediate(true)


func deactivate() -> void:
	set_active_immediate(false)


func set_active_immediate(active: bool) -> void:
	var changed := is_active != active
	is_active = active
	_set_visual(active)
	for collider in collision_shapes:
		collider.set_deferred("disabled", not active)
	if changed:
		active_changed.emit(active)


func notify_activation_overlap(player: PlayerRoot) -> void:
	activation_overlap.emit(player)


func has_solid_collision() -> bool:
	return not collision_shapes.is_empty()


func get_collision_shapes() -> Array[CollisionShape2D]:
	return collision_shapes


func _set_visual(active: bool) -> void:
	modulate.a = 1.0 if active else inactive_opacity
	queue_redraw()


func _draw() -> void:
	for rectangle in rectangles:
		draw_rect(rectangle, block_color)
