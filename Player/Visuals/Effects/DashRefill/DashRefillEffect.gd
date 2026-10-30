extends Node2D
## Plays only when an unavailable dash becomes available; never on initial spawn.
@export_enum("Charge 01", "Charge 02") var animation_variant: int = 0
@export var effect_size: float = 24.0
@export var frame_time: float = 0.025
@export_range(0.0, 1.0, 0.05) var opacity: float = 0.9
var player: PlayerRoot
var sprite: AnimatedSprite2D
var palette: ShaderMaterial
var previous_dashes: int = -1
var play_count := 0
const SHEETS = [
	preload("res://Player/Visuals/Effects/DashRefill/charge_blue_01.png"),
	preload("res://Player/Visuals/Effects/DashRefill/charge_blue_02.png")
]


func _ready() -> void:
	player = get_parent() as PlayerRoot
	process_physics_priority = 200
	sprite = AnimatedSprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_index = -1
	palette = ShaderMaterial.new()
	palette.shader = preload("res://Player/Visuals/Effects/DashRefill/ChargePalette.gdshader")
	sprite.material = palette
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for index in 2:
		var name := StringName(str(index))
		frames.add_animation(name)
		frames.set_animation_loop(name, false)
		frames.set_animation_speed(name, 20)
		var sheet: Texture2D = SHEETS[index]
		var size := Vector2(sheet.get_width() / 20.0, sheet.get_height())
		for frame in 20:
			var texture := AtlasTexture.new()
			texture.atlas = sheet
			texture.region = Rect2(Vector2(frame * size.x, 0), size)
			frames.add_frame(name, texture)
	sprite.sprite_frames = frames
	add_child(sprite)
	sprite.hide()
	sprite.animation_finished.connect(func(): sprite.hide())
	player.get_death().death_started.connect(_hide)
	player.get_death().respawn_finished.connect(_reset_baseline)


func _physics_process(_delta: float) -> void:
	if player.movement.movement_state == null:
		return
	var dashes: int = player.movement.movement_state.Dashes
	if player.get_death().is_dead:
		previous_dashes = -1
		return
	if previous_dashes == 0 and dashes > 0:
		play_refill()
	elif dashes == 0:
		sprite.hide()
		sprite.stop()
	previous_dashes = dashes


func _process(_delta: float) -> void:
	if sprite == null or not sprite.visible:
		return
	if player.player_visual != null:
		global_position = player.player_visual.effect_origin()
	var index := clampi(animation_variant, 0, 1)
	var sheet: Texture2D = SHEETS[index]
	sprite.scale = Vector2.ONE * effect_size / maxf(sheet.get_width() / 20.0, sheet.get_height())
	sprite.speed_scale = 0.05 / maxf(0.005, frame_time)
	sprite.modulate.a = opacity
	var controller := player.get_node("Color/PlayerColorController") as PlayerColorController
	var blue := controller.color_state != null and controller.color_state.current_color == 1
	palette.set_shader_parameter("body_color", Color("72f8ff") if blue else Color("f2ab37"))
	palette.set_shader_parameter("highlight_color", Color("d8ddfa") if blue else Color("faf5d8"))


func play_refill() -> void:
	player.player_visual.begin_outline_refill()
	play_count += 1
	sprite.stop()
	sprite.play(StringName(str(clampi(animation_variant, 0, 1))))
	sprite.show()
	_process(0.0)


func _hide() -> void:
	sprite.stop()
	sprite.hide()
	previous_dashes = -1


func _reset_baseline() -> void:
	_hide()
	if player.movement.movement_state != null:
		previous_dashes = player.movement.movement_state.Dashes
