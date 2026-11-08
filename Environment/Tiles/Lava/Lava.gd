@tool
extends TileMapLayer

@export_range(0.0,1.0,0.05) var horizontal_speed_multiplier := 0.8
@export_range(1.,2.,0.5) var sink_depth := 2.
@export_range(0.,6.,0.25) var wave_height := 3.0
@export_range(12.,80.,1.) var gradient_depth := 32.0
@export_group("Color Block Motion")
## Used by Lava2.tscn. The original Lava.tscn retains its existing wave motion.
@export var use_color_block_motion := false
@export_range(0.,16.,0.5) var corner_radius := 4.0
@export_range(1.,4.,0.5) var corner_pixel_size := 1.0
@export_range(0.,8.,0.25) var side_distortion_amount := 1.5
@export_range(0.,8.,0.25) var vertical_distortion_amount := 6.0
@export_range(0.,5.,0.05) var distortion_speed := 5.0
@export_range(0.,4.,0.05) var distortion_frequency := 1.0
@export_range(0.,1.,0.05) var minimum_squeeze := 0.15
@export_range(0.,1.,0.05) var corner_stability := 0.55
@export_range(0.25,2.,0.25) var distortion_pixel_step := 0.5
@export_range(0.,20.,0.25) var distortion_seed := 1.0
@export_group("CMYK Halftone")
@export_range(0.,0.6,0.01) var ink_strength := 0.16
@export_range(3.,24.,0.5) var dot_spacing := 7.0
@export_range(-16.,16.,0.25) var flow_speed := 2.0
var columns: Array[Rect2] = []
var occupied_cells: Dictionary = {}
var cavity := Vector2(-10000,0)
var impact := Vector2(-10000,10)
var clock_time := 0.
var visual_origin := Vector2.ZERO
var visual_size := Vector2(8.0, 8.0)
var floor_body: StaticBody2D

func _ready() -> void:
 if Engine.is_editor_hint(): return
 process_physics_priority = -90
 var first_cell := true
 var min_cell := Vector2i.ZERO
 var max_cell := Vector2i.ZERO
 for cell in get_used_cells():
  occupied_cells[cell] = true
  if first_cell:
   min_cell = cell
   max_cell = cell
   first_cell = false
  else:
   min_cell = Vector2i(mini(min_cell.x, cell.x), mini(min_cell.y, cell.y))
   max_cell = Vector2i(maxi(max_cell.x, cell.x), maxi(max_cell.y, cell.y))
 if not first_cell:
  visual_origin = Vector2(min_cell) * 8.0
  visual_size = Vector2(max_cell - min_cell + Vector2i.ONE) * 8.0
 for cell: Vector2i in occupied_cells:
  if occupied_cells.has(cell + Vector2i.UP): continue
  var length := 1
  while occupied_cells.has(cell + Vector2i.DOWN * length): length += 1
  columns.append(Rect2(Vector2(cell)*8.,Vector2(8,length*8)))
 clear()
 add_to_group("burning_lava")
 floor_body = StaticBody2D.new()
 floor_body.collision_layer = 2
 floor_body.collision_mask = 0
 add_child(floor_body)
 for column in columns:
  var support := CollisionShape2D.new()
  var rect := RectangleShape2D.new()
  rect.size = Vector2(column.size.x,2)
  support.shape = rect
  support.one_way_collision = true
  # Keep the physical floor at the visible surface. sink_depth now affects
  # only the shader cavity, so reactive color swaps cannot push the player
  # into terrain or make them appear to sink.
  support.position = column.position + Vector2(column.size.x / 2, 1.0)
  floor_body.add_child(support)
 var mat := ShaderMaterial.new()
 mat.shader = preload("res://Environment/Tiles/Lava/LavaColorBlock.gdshader") if use_color_block_motion else preload("res://Environment/Tiles/Lava/Lava.gdshader")
 mat.set_shader_parameter("wave_height",wave_height)
 mat.set_shader_parameter("gradient_depth",gradient_depth)
 mat.set_shader_parameter("ink_strength",ink_strength)
 mat.set_shader_parameter("dot_spacing",dot_spacing)
 mat.set_shader_parameter("flow_speed",flow_speed)
 if use_color_block_motion:
  mat.set_shader_parameter("content_origin", visual_origin)
  mat.set_shader_parameter("content_size", visual_size)
  mat.set_shader_parameter("corner_radius", corner_radius)
  mat.set_shader_parameter("corner_pixel_size", corner_pixel_size)
  mat.set_shader_parameter("side_distortion_amount", side_distortion_amount)
  mat.set_shader_parameter("vertical_distortion_amount", vertical_distortion_amount)
  mat.set_shader_parameter("distortion_speed", distortion_speed)
  mat.set_shader_parameter("distortion_frequency", distortion_frequency)
  mat.set_shader_parameter("minimum_squeeze", minimum_squeeze)
  mat.set_shader_parameter("corner_stability", corner_stability)
  mat.set_shader_parameter("distortion_pixel_step", distortion_pixel_step)
  mat.set_shader_parameter("distortion_seed", distortion_seed)
 material = mat
 if not use_color_block_motion:
  _create_outline()
 queue_redraw()


func set_lava_active(active: bool) -> void:
 # Reactive terrain uses this to swap the real lava on only while orange.
 # Regular Lava.tscn remains active by default.
 visible = active
 if floor_body != null:
  floor_body.collision_layer = 2 if active else 0
 if active:
  add_to_group("burning_lava")
 else:
  remove_from_group("burning_lava")


func _create_outline() -> void:
 # The shader owns the animated top crest. These lines complete the same bright
 # yellow border around the exposed sides and bottom, without seams in the
 # middle of a painted lava area.
 for cell: Vector2i in occupied_cells:
  var origin := Vector2(cell) * 8.0
  if not occupied_cells.has(cell + Vector2i.LEFT):
   _add_outline_segment(origin, origin + Vector2.DOWN * 8.0)
  if not occupied_cells.has(cell + Vector2i.RIGHT):
   _add_outline_segment(origin + Vector2.RIGHT * 8.0, origin + Vector2(8.0, 8.0))
  if not occupied_cells.has(cell + Vector2i.DOWN):
   _add_outline_segment(origin + Vector2.DOWN * 8.0, origin + Vector2(8.0, 8.0))


func _add_outline_segment(from: Vector2, to: Vector2) -> void:
 var line := Line2D.new()
 line.width = 1.0
 line.default_color = Color(1.0, 0.91, 0.21, 1.0)
 line.antialiased = false
 line.points = PackedVector2Array([from, to])
 line.z_index = 1
 add_child(line)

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
