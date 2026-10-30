@tool
extends EditorPlugin
const FACTORY = preload("res://addons/level_templates/LevelFactory.gd")
var dialog: EditorFileDialog


func _enter_tree() -> void:
	add_tool_menu_item("New Level...", _new_level)
	dialog = EditorFileDialog.new()
	dialog.title = "Create Level from Template"
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dialog.access = FileDialog.ACCESS_RESOURCES
	dialog.filters = PackedStringArray(["*.tscn ; Godot Scene"])
	dialog.current_dir = "res://Levels/Chapter_1"
	dialog.file_selected.connect(_create_level)
	get_editor_interface().get_base_control().add_child(dialog)


func _exit_tree() -> void:
	remove_tool_menu_item("New Level...")
	if is_instance_valid(dialog):
		dialog.queue_free()


func _new_level() -> void:
	dialog.current_file = "NewLevel.tscn"
	dialog.popup_centered_ratio(0.65)


func _create_level(path: String) -> void:
	if FileAccess.file_exists(path):
		push_warning("Choose a new filename; existing levels are never overwritten.")
		return
	var error := FACTORY.create_level(path)
	if error != OK:
		push_error("Could not create level: " + error_string(error))
		return
	get_editor_interface().get_resource_filesystem().scan()
	get_editor_interface().open_scene_from_path(path)
