extends CanvasLayer
## Full-resolution screen overlay, independent of player/camera scale.
const WIPE_SHADER = preload("res://Player/Death/ScreenWipe/HalftoneWipe.gdshader")
var progress := 0.0
var panel: ColorRect
var wipe_material: ShaderMaterial


func _ready() -> void:
	layer = 80
	panel = ColorRect.new()
	panel.name = "Halftone"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	wipe_material = ShaderMaterial.new()
	wipe_material.shader = WIPE_SHADER
	wipe_material.set_shader_parameter("base_color", Color("011424"))
	wipe_material.set_shader_parameter("width", 0.4)
	wipe_material.set_shader_parameter("shape_tiling", 64.0)
	wipe_material.set_shader_parameter("shape_feathering", 0.04)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.BLACK, Color.WHITE])
	var sweep := GradientTexture2D.new()
	sweep.gradient = gradient
	sweep.width = 256
	sweep.height = 1
	sweep.fill_from = Vector2.RIGHT
	sweep.fill_to = Vector2.ZERO
	wipe_material.set_shader_parameter("gradient_texture", sweep)
	var circle_gradient := Gradient.new()
	circle_gradient.offsets = PackedFloat32Array([0.0, 1.0])
	circle_gradient.colors = PackedColorArray([Color.WHITE, Color.BLACK])
	var circle := GradientTexture2D.new()
	circle.gradient = circle_gradient
	circle.width = 64
	circle.height = 64
	circle.fill = GradientTexture2D.FILL_RADIAL
	circle.fill_from = Vector2(0.5, 0.5)
	circle.fill_to = Vector2(1.0, 0.5)
	wipe_material.set_shader_parameter("shape_texture", circle)
	panel.material = wipe_material
	panel.resized.connect(_update_resolution)
	_update_resolution()
	set_progress(0.0)


func _update_resolution() -> void:
	wipe_material.set_shader_parameter("node_resolution", panel.size.max(Vector2.ONE))


func set_progress(value: float) -> void:
	progress = clampf(value, 0.0, 1.0)
	if wipe_material != null:
		wipe_material.set_shader_parameter("factor", progress)
	if panel != null:
		panel.visible = progress > 0.0


