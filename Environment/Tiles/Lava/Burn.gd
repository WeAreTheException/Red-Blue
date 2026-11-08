extends Node
const SHEETS = [
 [preload("res://Environment/Tiles/Lava/FX/blood_01.png"), preload("res://Environment/Tiles/Lava/FX/blood_02.png"), preload("res://Environment/Tiles/Lava/FX/blood_03.png")],
 [preload("res://Environment/Tiles/Lava/FX/explosion_01.png"), preload("res://Environment/Tiles/Lava/FX/explosion_02.png"), preload("res://Environment/Tiles/Lava/FX/explosion_03.png")],
 [preload("res://Environment/Tiles/Lava/FX/explosion_big_01.png"), preload("res://Environment/Tiles/Lava/FX/explosion_big_02.png"), preload("res://Environment/Tiles/Lava/FX/explosion_big_03.png")],
 [preload("res://Environment/Tiles/Lava/FX/death_01.png"), preload("res://Environment/Tiles/Lava/FX/death_02.png"), preload("res://Environment/Tiles/Lava/FX/death_03.png")]
]
var heat := 0.
var away := 0.
var stage := 0
var pool: TileMapLayer
## Seconds of uninterrupted lava contact required to die.
@export_range(0.1, 5.0, 0.05) var burn_time := 1.0
## Time spent out of lava before the burn meter begins to drain.
@export_range(0.0, 5.0, 0.05) var burn_cooldown_delay := 3.0
@onready var player := get_parent() as PlayerRoot

func _ready() -> void:
 process_physics_priority = -80
 player.get_death().death_started.connect(_reset)

func _reset() -> void:
 heat = 0.
 away = 0.
 stage = 0
 if is_instance_valid(pool): pool.cavity.y = 0.
 pool = null
 player.set_meta(&"lava_speed",1.)
 player.player_visual.self_modulate = Color.WHITE

func _physics_process(delta: float) -> void:
 if player.get_death().is_dead: return
 var shape := player.get_node("CollisionShape2D") as CollisionShape2D
 var box := shape.global_transform * shape.shape.get_rect()
 var contact: TileMapLayer
 for lava in get_tree().get_nodes_in_group("burning_lava"):
  if lava.touching(box):
   contact = lava
   break
 if contact != pool:
  if is_instance_valid(pool): pool.cavity.y = 0.
  pool = contact
  player.set_meta(&"lava_speed",pool.horizontal_speed_multiplier if pool else 1.)
  if pool:
   pool.impact = Vector2(pool.to_local(player.global_position).x,0)
   _effect(0,box.end-Vector2(box.size.x/2,0),20)
 if pool:
  pool.cavity = Vector2(pool.to_local(player.global_position).x,pool.sink_depth+1.)
  heat = minf(1.,heat + delta / maxf(0.01, burn_time))
  away = 0.
 elif heat > 0.:
  var grace := maxf(0.,burn_cooldown_delay-away)
  away += delta
  heat = maxf(0.,heat-maxf(0.,delta-grace))
 else: return
 var next_stage := 3 if heat >= 0.85 else (2 if heat >= 0.58 else (1 if heat >= 0.28 else 0))
 if next_stage > stage:
  _effect(2 if next_stage == 3 else 1,box.get_center(),36 if next_stage == 3 else 22)
 stage = next_stage
 var flash := (0.35+0.65*absf(sin(heat*25.))) if heat > 0. else 0.
 player.player_visual.self_modulate = Color.WHITE.lerp(Color(1,0.15,0.08),flash)
 if heat >= 0.99999:
  player.get_death().die(true)
  if player.get_death().is_dead: _effect(3,box.get_center(),32)

func _effect(kind: int, point: Vector2, width: float) -> void:
 var sprite := Sprite2D.new()
 sprite.texture = SHEETS[kind].pick_random()
 sprite.hframes = 24 if kind in [0,3] else 16
 sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
 sprite.scale = Vector2.ONE * width / (sprite.texture.get_width()/float(sprite.hframes))
 sprite.z_as_relative = false
 sprite.z_index = 8
 if kind == 0: sprite.material = preload("res://Environment/Tiles/Lava/Ember.tres")
 player.get_parent().add_child(sprite)
 sprite.global_position = point
 var tween := sprite.create_tween()
 tween.tween_method(func(frame: float): sprite.frame = mini(int(frame),sprite.hframes-1),0.,float(sprite.hframes),0.45)
 tween.tween_callback(sprite.queue_free)

