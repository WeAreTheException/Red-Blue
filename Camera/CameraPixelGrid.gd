extends RefCounted
class_name CameraPixelGrid


# Quantize to viewport pixels, retaining finer world positions when zoomed in.
static func snap_position(value: Vector2, zoom: Vector2) -> Vector2:
	var pixels_per_unit := Vector2(maxf(absf(zoom.x), 0.001), maxf(absf(zoom.y), 0.001))
	return (value * pixels_per_unit).round() / pixels_per_unit
