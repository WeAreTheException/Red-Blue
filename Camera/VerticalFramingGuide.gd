extends Node2D
## Shared camera diagnostic across levels. F8 toggles the guide.
var enabled := true
func _ready() -> void:
	if not get_tree().get_nodes_in_group("camera_framing_guides").is_empty():
		set_process(false)
		set_process_unhandled_input(false)
		queue_free()
		return
	add_to_group("camera_framing_guides")
	var canvas := CanvasLayer.new()
	canvas.layer = 90
	add_child(canvas)
	var draw_node := Control.new()
	draw_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(draw_node)
	draw_node.draw.connect(_draw_overlay.bind(draw_node))
	set_meta("overlay",draw_node)
func _process(_delta: float) -> void:
	get_meta("overlay").queue_redraw()
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		enabled = not enabled
func _draw_overlay(control: Control) -> void:
	if not enabled: return
	var follow = get_tree().get_first_node_in_group("camera_follow")
	var camera := get_viewport().get_camera_2d()
	if follow == null or camera == null or not is_instance_valid(follow.player): return
	var size := get_viewport_rect().size
	var center: float = size.y * follow.vertical_screen_fraction
	var scale_y := camera.zoom.y
	var band: float = follow.vertical_soft_zone * scale_y
	var margin: float = 0.0
	control.draw_rect(Rect2(0,center+margin-band,size.x,band*2),Color(1,0.75,0.2,0.09))
	control.draw_line(Vector2(0,center),Vector2(size.x,center),Color(0.3,0.95,1,0.8),2)
	for y in [center+margin-band,center+margin+band]:
		control.draw_line(Vector2(0,y),Vector2(size.x,y),Color(1,0.75,0.2,0.45),1)
	control.draw_string(ThemeDB.fallback_font,Vector2(20,center-10),"%d%% UP / %d%% FROM TOP  |  gold = soft framing band  |  F8 hide" % [roundi((1.0-follow.vertical_screen_fraction)*100),roundi(follow.vertical_screen_fraction*100)],HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color(0.7,1,1))
