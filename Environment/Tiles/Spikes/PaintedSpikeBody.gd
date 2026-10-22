extends EnvironmentBody
class_name PaintedSpikeBody


# Keep the proven EnvironmentBody damage, contact, switching and grace logic.
# Native TileMap drawing supplies the art; these bodies own only physics.
func _find_children() -> void:
	polygons.clear()
	fill_polygons.clear()
	sprites.clear()
	collision_polygons.clear()
	for child in get_children():
		if child is CollisionPolygon2D:
			collision_polygons.append(child)


func _create_fill_polygons() -> void:
	pass


func _apply_visual(active: bool) -> void:
	var layer := get_parent() as PaintedSpikeLayer
	if layer != null:
		layer.set_spikes_active(active)
