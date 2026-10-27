extends Sprite2D
class_name PlayerArt

const DRESS_SHADER: Shader = preload("res://Shaders/PlayerDress.gdshader")
const ART_TEXTURE: Texture2D = preload("res://Shaders/CharacterAttempt1-Finished.png")

# Transform > Scale in the editor is the source of truth.
var _standing_scale := Vector2(0.25, 0.25)
var _standing_position := Vector2.ZERO
var art_scale: float:
	get:
		return _standing_scale.x
@export var color: Color = Color("f2ab37"):
	set(value):
		color = value
		_update_dress()

var player: PlayerRoot
var _dress: ShaderMaterial


func _ready() -> void:
	player = get_parent() as PlayerRoot
	_standing_scale = scale
	_standing_position = position
	if texture == null:
		texture = ART_TEXTURE
		centered = false
		offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Preserve Inspector shader settings, while repairing an accidentally replaced shader.
	if material is ShaderMaterial and (material as ShaderMaterial).shader == DRESS_SHADER:
		_dress = material.duplicate() as ShaderMaterial
	else:
		_dress = ShaderMaterial.new()
		_dress.shader = DRESS_SHADER
	var crt_defaults := {
		"crt_enabled": true,
		"scanlines": 0.12,
		"scanline_size": 8.0,
		"mask_strength": 0.08,
		"vignette": 0.0,
		"brightness": 1.07
	}
	for key in crt_defaults:
		if _dress.get_shader_parameter(key) == null:
			_dress.set_shader_parameter(key, crt_defaults[key])
	material = _dress
	_update_dress()
	set_ducked(false)
	_process(0.0)


func _process(_delta: float) -> void:
	if player != null and player.movement != null and player.movement.movement_state != null:
		flip_h = player.movement.movement_state.Facing > 0


func _update_dress() -> void:
	if _dress != null:
		_dress.set_shader_parameter("dress_color", color)
	modulate.a = color.a


func set_block_tint(active: bool, tint: Color = Color.WHITE, opacity: float = 0.45) -> void:
	if _dress == null:
		return
	_dress.set_shader_parameter("block_tint_enabled", active)
	_dress.set_shader_parameter("block_tint_color", tint)
	_dress.set_shader_parameter("block_tint_opacity", opacity)


func set_ducked(duck: bool, height_ratio: float = 1.0) -> void:
	scale = Vector2(
		_standing_scale.x, _standing_scale.y * height_ratio if duck else _standing_scale.y
	)
	# Crouch around the authored feet even when the sprite offset was edited.
	position = (
		_standing_position
		+ Vector2(0, get_rect().end.y * (_standing_scale.y - scale.y)).rotated(rotation)
	)


func effect_origin() -> Vector2:
	return to_global(get_rect().get_center())
