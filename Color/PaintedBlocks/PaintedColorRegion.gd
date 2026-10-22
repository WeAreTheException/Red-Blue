extends StaticBody2D
class_name PaintedColorRegion

signal active_changed(is_active: bool)
signal activation_overlap(player: PlayerRoot)

var affiliation: int = ColorState.Affiliation.RED
var inactive_opacity: float = 0.2
var is_active: bool = true
var rectangles: Array[Rect2] = []
var collision_shapes: Array[CollisionShape2D] = []
var color_system: ColorSystemRoot


func configure(rects: Array[Rect2], color_id: int, opacity: float) -> void:
	affiliation = color_id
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
	_build_visual()


func _ready() -> void:
	add_to_group("painted_color_regions")
	get_tree().call_group("spike_gradient_layers", "refresh_attached_colors")
	color_system = ColorSystemRoot.instance
	if color_system != null:
		color_system.register_reactive(self)


func _exit_tree() -> void:
	get_tree().call_group("spike_gradient_layers", "refresh_attached_colors")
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


func _build_visual() -> void:
	if rectangles.is_empty():
		return
	var bounds := rectangles[0]
	for rectangle in rectangles:
		bounds = bounds.merge(rectangle)
	var preset: ShaderMaterial = (
		preload("res://Color/PaintedBlocks/YellowBlockMaterial.tres")
		if affiliation == ColorState.Affiliation.RED
		else preload("res://Color/PaintedBlocks/BlueBlockMaterial.tres")
	)
	var surface := ColorRect.new()
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.position = bounds.position - Vector2.ONE
	surface.size = bounds.size + Vector2(2, 2)
	var effect := preset.duplicate() as ShaderMaterial
	effect.set_shader_parameter("content_size", bounds.size)
	if rectangles.size() > 1:
		var distance := _make_distance_texture(bounds)
		effect.set_shader_parameter("use_shape_distance", true)
		effect.set_shader_parameter("shape_distance", distance)
		effect.set_shader_parameter("distance_size", Vector2(distance.get_size()))
	surface.material = effect
	add_child(surface)


func _make_distance_texture(bounds: Rect2) -> ImageTexture:
	# Build once when painted cells change. Two chamfer passes keep cost linear
	# in island area; no texture work happens during movement or color swaps.
	const PAD := 4
	var size := Vector2i(bounds.size) + Vector2i(PAD * 2, PAD * 2)
	var inside := PackedByteArray()
	inside.resize(size.x * size.y)
	var distance := PackedFloat32Array()
	distance.resize(inside.size())
	for y in range(size.y):
		for x in range(size.x):
			var point := bounds.position + Vector2(x - PAD + 0.5, y - PAD + 0.5)
			for rectangle in rectangles:
				if rectangle.has_point(point):
					inside[y * size.x + x] = 1
					break
	for y in range(size.y):
		for x in range(size.x):
			var index := y * size.x + x
			distance[index] = 100000.0
			for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var neighbor: Vector2i = Vector2i(x, y) + step
				if (
					neighbor.x >= 0
					and neighbor.x < size.x
					and neighbor.y >= 0
					and neighbor.y < size.y
					and inside[index] != inside[neighbor.y * size.x + neighbor.x]
				):
					distance[index] = 0.5
	for direction in [1, -1]:
		var ys := range(size.y) if direction == 1 else range(size.y - 1, -1, -1)
		var xs := range(size.x) if direction == 1 else range(size.x - 1, -1, -1)
		for y in ys:
			for x in xs:
				var index: int = y * size.x + x
				for offset in [
					Vector2i(-direction, 0),
					Vector2i(0, -direction),
					Vector2i(-direction, -direction),
					Vector2i(direction, -direction)
				]:
					var n: Vector2i = Vector2i(x, y) + offset
					if n.x >= 0 and n.x < size.x and n.y >= 0 and n.y < size.y:
						distance[index] = minf(
							distance[index], distance[n.y * size.x + n.x] + Vector2(offset).length()
						)
	for index in range(distance.size()):
		if inside[index]:
			distance[index] = -distance[index]
	var image := Image.create_from_data(
		size.x, size.y, false, Image.FORMAT_RF, distance.to_byte_array()
	)
	return ImageTexture.create_from_image(image)


func gradient_attachment(world_base: Vector2, world_probe: Vector2) -> Dictionary:
	var probe := to_local(world_probe)
	var contains := false
	var bounds := rectangles[0]
	for rectangle in rectangles:
		bounds = bounds.merge(rectangle)
		contains = contains or rectangle.has_point(probe)
	if not contains:
		return {}
	var surface := get_child(get_child_count() - 1) as ColorRect
	var effect := surface.material as ShaderMaterial
	return {
		"top": effect.get_shader_parameter("top_color"),
		"bottom": effect.get_shader_parameter("bottom_color"),
		"amount": clampf((to_local(world_base).y - bounds.position.y) / bounds.size.y, 0.0, 1.0)
	}


func refresh_spike_corners() -> void:
	if not is_inside_tree() or rectangles.is_empty():
		return
	var bounds := rectangles[0]
	for rectangle in rectangles:
		bounds = bounds.merge(rectangle)
	var corners := [
		bounds.position,
		Vector2(bounds.end.x, bounds.position.y),
		Vector2(bounds.position.x, bounds.end.y),
		bounds.end
	]
	var pins := Vector4.ZERO
	for layer in get_tree().get_nodes_in_group("spike_gradient_layers"):
		if not layer is PaintedSpikeLayer or layer.tile_set == null:
			continue
		if layer.affiliation != affiliation or not layer.enabled or not layer.is_visible_in_tree():
			continue
		for cell in layer.get_used_cells():
			var facing := Vector2(layer._cell_direction(cell))
			var base: Vector2 = (
				layer.map_to_local(cell) - facing * Vector2(layer.tile_set.tile_size) * 0.5
			)
			var probe := to_local(layer.to_global(base - facing * 0.5))
			var attached := false
			for rectangle in rectangles:
				attached = attached or rectangle.has_point(probe)
			if not attached:
				continue
			var local_base := to_local(layer.to_global(base))
			# One tile plus the rounded corner: distant spikes leave corners free.
			var reach := float(maxi(layer.tile_set.tile_size.x, layer.tile_set.tile_size.y)) + 4.0
			for index in range(4):
				if local_base.distance_to(corners[index]) <= reach:
					pins[index] = 1.0
	var surface := get_child(get_child_count() - 1) as ColorRect
	(surface.material as ShaderMaterial).set_shader_parameter("pinned_corners", pins)
