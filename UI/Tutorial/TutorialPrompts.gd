extends Node2D
## Scene-local tutorial presentation. Input icons are resolved from InputMap bindings.
@export_range(0.2, 0.9, 0.05) var controller_deadzone: float = 0.4
@export var icon_size: float = 16.0
@export var text_size: int = 8
@export var minimum_read_time: float = 1.5
var displayed_index: int = -1
var displayed_time: float = 0.0
var pending_completion: bool = false
var device := "KEYBOARD"
var controller_id := -1
var lessons: Array[Dictionary] = []
var textures: Dictionary = {}
var panel := StyleBoxFlat.new()
const ASSETS := "res://UI/Tutorial/KenneyPixel16/Icons/"
const SPECS := [
	["Walk", "WalkTrigger", "MOVE", 0.0, 64.0, Vector2(32, 108)],
	["Jump", "JumpTrigger", "JUMP", 64.0, 128.0, Vector2(84, 80)],
	["Climb", "ClimTirgger", "CLIMB", 128.0, 184.0, Vector2(148, 40)],
	["DashHorizontal", "ClimTirgger2", "DASH", 184.0, 360.0, Vector2(244, 24)],
	["DashDiagonalLabel", "ClimTirgger3", "DIAGONAL DASH", 400.0, 560.0, Vector2(480, 8)],
	["ColorSwitch", "ClimTirgger4", "SWITCH COLOR", 560.0, 760.0, Vector2(620, -24)]
]


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.bg_color = Color("011424")
	panel.bg_color.a = 0.9
	panel.set_corner_radius_all(3)
	for spec in SPECS:
		var anchor := get_parent().get_node(spec[0]) as Label
		anchor.hide()
		var area: Area2D
		if spec[1] == "":
			area = Area2D.new()
			area.name = "WalkTrigger"
			add_child(area)
			area.add_child(CollisionShape2D.new())
		else:
			area = get_parent().get_node(spec[1]) as Area2D
		lessons.append(
			{
				"anchor": anchor,
				"area": area,
				"title": spec[2],
				"active": false,
				"done": false,
				"alpha": 0.0,
				"color": -1
			}
		)
	var events := get_node("/root/PlayerEvents")
	events.movement_state_changed.connect(_on_movement)
	events.dash_direction_set.connect(_on_dash)
	events.climb_started.connect(_on_climb)
	events.player_died.connect(_on_death)
	Input.joy_connection_changed.connect(_on_connection)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		device = "KEYBOARD"
	elif event is InputEventMouseButton and event.pressed:
		device = "MOUSE"
	elif (
		(event is InputEventJoypadButton and event.pressed)
		or (event is InputEventJoypadMotion and absf(event.axis_value) > controller_deadzone)
	):
		controller_id = event.device
		var name := Input.get_joy_name(controller_id).to_lower()
		device = (
			"PS4"
			if (
				"sony" in name
				or "dual" in name
				or "playstation" in name
				or "ps4" in name
				or "ps5" in name
			)
			else "XBOX"
		)


func _on_connection(id: int, connected: bool) -> void:
	if not connected and id == controller_id:
		device = "KEYBOARD"
		controller_id = -1


func _physics_process(delta: float) -> void:
	var candidate := -1
	var nearest := INF
	var actors: Dictionary = {}
	for i in lessons.size():
		var lesson := lessons[i]
		for body in lesson.area.get_overlapping_bodies():
			if body is PlayerRoot and not body.get_death().is_dead:
				actors[i] = body
				var distance := absf(body.global_position.x - lesson.anchor.global_position.x)
				if not lesson.done and distance < nearest:
					candidate = i
					nearest = distance
	if displayed_index >= 0:
		displayed_time += delta
		if pending_completion and displayed_time >= minimum_read_time:
			lessons[displayed_index].done = true
			pending_completion = false
		if displayed_time < minimum_read_time:
			candidate = displayed_index
		elif lessons[displayed_index].done and candidate == displayed_index:
			candidate = -1
	if candidate != displayed_index:
		for lesson in lessons:
			lesson.active = false
			lesson.alpha = 0.0
		displayed_index = candidate
		displayed_time = 0.0
		pending_completion = false
		if candidate >= 0 and actors.has(candidate):
			lessons[candidate].color = actors[candidate].get_node("Color/PlayerColorController").color_state.current_color
	for i in lessons.size():
		lessons[i].active = i == displayed_index and not lessons[i].done
	if displayed_index < 0 or not actors.has(displayed_index): return
	var lesson := lessons[displayed_index]
	var actor = actors[displayed_index]
	var color: int = actor.get_node("Color/PlayerColorController").color_state.current_color
	if lesson.title == "SWITCH COLOR" and color != lesson.color: _complete(lesson)
	var state = actor.movement.movement_state
	if lesson.title == "MOVE" and state.moveX != 0 and absf(state.Speed.x) > 5: _complete(lesson)
	if lesson.title == "CLIMB" and state.StateMachineState == actor.StClimb and state.grab_check: _complete(lesson)


func _process(delta: float) -> void:
	for lesson in lessons:
		lesson.alpha = move_toward(
			lesson.alpha, 1.0 if lesson.active and not lesson.done else 0.0, delta * 8.0
		)
	queue_redraw()


func _complete(lesson: Dictionary) -> void:
	if displayed_time < minimum_read_time:
		pending_completion = true
		return
	lesson.done = true
	lesson.active = false


func _on_movement(actor: PlayerRoot, action: StringName) -> void:
	if action != &"JUMP":
		return
	for lesson in lessons:
		if lesson.active and lesson.title == "JUMP" and lesson.area.overlaps_body(actor):
			_complete(lesson)


func _on_dash(actor: PlayerRoot, direction: Vector2) -> void:
	for lesson in lessons:
		if not lesson.active or not lesson.area.overlaps_body(actor):
			continue
		if lesson.title == "DASH" and absf(direction.x) > 0.5 and absf(direction.y) < 0.1:
			_complete(lesson)
		if lesson.title == "DIAGONAL DASH" and absf(direction.x) > 0.5 and absf(direction.y) > 0.5:
			_complete(lesson)


func _on_climb(actor: PlayerRoot) -> void:
	for lesson in lessons:
		if lesson.active and lesson.title == "CLIMB" and lesson.area.overlaps_body(actor):
			_complete(lesson)


func _on_death(_actor: PlayerRoot) -> void:
	displayed_index = -1
	displayed_time = 0.0
	pending_completion = false
	for lesson in lessons:
		lesson.done = false
		lesson.active = false
		lesson.alpha = 0.0


func _binding(action: String) -> String:
	var pad := device in ["XBOX", "PS4"]
	var fallback := ""
	for event in InputMap.action_get_events(action):
		var file := ""
		if pad and event is InputEventJoypadButton:
			var mapping := {
				0: "A",
				1: "B",
				2: "X",
				3: "Y",
				9: "L",
				10: "R",
				11: "CONTROLPADUP",
				12: "CONTROLPADDOWN",
				13: "CONTROLPADLEFT",
				14: "CONTROLPADRIGHT"
			}
			file = mapping.get(event.button_index, "")
			if device == "PS4":
				file = (
					{"A": "X", "B": "CIRCLE", "X": "SQUARE", "Y": "TRIANGLE", "L": "L1", "R": "R1"}
					. get(file, file)
				)
		elif pad and event is InputEventJoypadMotion:
			file = (
				("L2" if event.axis == JOY_AXIS_TRIGGER_LEFT else "R2")
				if device == "PS4"
				else ("LT" if event.axis == JOY_AXIS_TRIGGER_LEFT else "RT")
			)
			if event.axis < JOY_AXIS_TRIGGER_LEFT:
				file = "LEFTSTICK"
		elif not pad and event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode else event.keycode
			file = {KEY_SPACE: "SPACE", KEY_CTRL: "CTRL", KEY_SHIFT: "SHIFT", KEY_TAB: "TAB"}.get(
				code, OS.get_keycode_string(code).to_upper()
			)
			file = "KEYBOARD/KEYS/" + file
		elif not pad and event is InputEventMouseButton:
			file = (
				"MOUSE/"
				+ {1: "MOUSEBUTTONLEFT", 2: "MOUSEBUTTONRIGHT", 3: "MOUSEBUTTONMIDDLE"}.get(
					event.button_index, ""
				)
			)
		if file == "":
			continue
		var path := ASSETS + ((device + "/") if pad else "") + file + ".tres"
		if ResourceLoader.exists(path):
			if device == "MOUSE" and file.begins_with("MOUSE/"):
				return path
			if fallback == "":
				fallback = path
	return fallback


func _icons(title: String) -> Array[String]:
	var actions: Array[String] = []
	match title:
		"MOVE":
			actions = ["LEFT", "RIGHT"]
		"JUMP":
			actions = ["JUMP"]
		"CLIMB":
			actions = ["GRAB", "UP"]
		"DASH":
			actions = ["RIGHT", "DASH"]
		"DIAGONAL DASH":
			actions = ["UP", "RIGHT", "DASH"]
		"SWITCH COLOR":
			actions = ["SWAP"]
	var icons: Array[String] = []
	for action in actions:
		var path := _binding(action)
		if path != "" and not icons.has(path):
			icons.append(path)
	return icons


func _draw() -> void:
	var font: Font = preload("res://UI/BoldPixels.ttf")
	var raster_scale := maxf(1.0, get_global_transform_with_canvas().get_scale().abs().x)
	var raster_size := maxi(1, roundi(text_size * raster_scale))
	for lesson in lessons:
		var alpha: float = lesson.alpha
		if alpha <= 0.0:
			continue
		var center := to_local(lesson.anchor.global_position)
		var icons := _icons(lesson.title)
		var text_width := (
			font.get_string_size(lesson.title, HORIZONTAL_ALIGNMENT_LEFT, -1, raster_size).x / raster_scale
		)
		var widths: Array[float] = []
		var row_width := 0.0
		for path in icons:
			if not textures.has(path):
				textures[path] = load(path)
			var texture: Texture2D = textures[path]
			var width := minf(
				icon_size * 3.0, texture.get_width() * icon_size / texture.get_height()
			)
			widths.append(width)
			row_width += width + 3
		row_width = maxf(0, row_width - 3)
		var width := maxf(text_width, row_width) + 12
		panel.bg_color.a = 0.88 * alpha
		draw_style_box(panel, Rect2(center - Vector2(width * 0.5, 5), Vector2(width, 34)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / raster_scale)
		draw_string(
			font,
			(center + Vector2(-text_width * 0.5, 4)) * raster_scale,
			lesson.title,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			raster_size,
			Color(0.98, 0.96, 0.85, alpha)
		)
		draw_set_transform(Vector2.ZERO)
		var x := center.x - row_width * 0.5
		for i in icons.size():
			var texture: Texture2D = textures[icons[i]]
			draw_texture_rect(
				texture,
				Rect2(Vector2(x, center.y + 9), Vector2(widths[i], icon_size)),
				false,
				Color(1, 1, 1, alpha)
			)
			x += widths[i] + 3
