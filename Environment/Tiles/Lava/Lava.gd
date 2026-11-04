@tool
extends TileMapLayer

@export_range(0.0,1.0,0.05) var horizontal_speed_multiplier := 0.8
@export_range(1.,2.,0.5) var sink_depth := 2.
@export_range(0.,6.,0.25) var wave_height := 3.0
@export_range(12.,80.,1.) var gradient_depth := 32.0
@export_group("CMYK Halftone")
@export_range(0.,0.6,0.01) var ink_strength := 0.16
@export_range(3.,24.,0.5) var dot_spacing := 7.0
@export_range(-16.,16.,0.25) var flow_speed := 2.0
var columns: Array[Rect2] = []
var cavity := Vector2(-10000,0)
var impact := Vector2(-10000,10)
var clock_time := 0.

func _ready() -> void:
 if Engine.is_editor_hint(): return
 process_physics_priority = -90
 var occupied := {}
 for cell in get_used_cells(): occupied[cell] = true
 for cell: Vector2i in occupied:
  if occupied.has(cell + Vector2i.UP): continue
  var length := 1
  while occupied.has(cell + Vector2i.DOWN * length): length += 1
  columns.append(Rect2(Vector2(cell)*8.,Vector2(8,length*8)))
 clear()
 add_to_group("burning_lava")
 var floor_body := StaticBody2D.new()
 floor_body.collision_layer = 2
 floor_body.collision_mask = 0
 add_child(floor_body)
 for column in columns:
  var support := CollisionShape2D.new()
  var rect := RectangleShape2D.new()
  rect.size = Vector2(column.size.x,2)
  support.shape = rect
  support.one_way_collision = true
  support.position = column.position + Vector2(column.size.x/2,sink_depth+1)
  floor_body.add_child(support)
 var mat := ShaderMaterial.new()
 mat.shader = preload("res://Environment/Tiles/Lava/Lava.gdshader")
 mat.set_shader_parameter("wave_height",wave_height)
 mat.set_shader_parameter("gradient_depth",gradient_depth)
 mat.set_shader_parameter("ink_strength",ink_strength)
 mat.set_shader_parameter("dot_spacing",dot_spacing)
 mat.set_shader_parameter("flow_speed",flow_speed)
 material = mat
 queue_redraw()

func _draw() -> void:
 for column in columns:
  var a := column.position-Vector2(0,8)
  var b := column.end
  var corners := PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)])
  var uv := PackedVector2Array()
  for point in corners: uv.append(point-Vector2(0,column.position.y))
  draw_polygon(corners,PackedColorArray([Color.WHITE]),uv)

func _physics_process(delta: float) -> void:
 if Engine.is_editor_hint(): return
 clock_time += delta
 impact.y += delta
 (material as ShaderMaterial).set_shader_parameter("cavity",cavity)
 (material as ShaderMaterial).set_shader_parameter("t",clock_time)
 (material as ShaderMaterial).set_shader_parameter("impact",impact)



func touching(box: Rect2) -> bool:
 var local_box := global_transform.affine_inverse()*box
 local_box.size.y += 1.0
 for column in columns:
  if column.intersects(local_box,true): return true
 return false

