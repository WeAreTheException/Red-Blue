@tool
extends RefCounted
const TEMPLATE := "res://Levels/Templates/LevelTemplate.tscn"


static func create_level(path: String) -> Error:
	if FileAccess.file_exists(path):
		return ERR_ALREADY_EXISTS
	var source := load(TEMPLATE) as PackedScene
	if source == null:
		return ERR_FILE_NOT_FOUND
	var edit_state := (
		PackedScene.GEN_EDIT_STATE_MAIN
		if Engine.is_editor_hint()
		else PackedScene.GEN_EDIT_STATE_DISABLED
	)
	var level := source.instantiate(edit_state)
	level.name = path.get_file().get_basename()
	var scene := PackedScene.new()
	var error := scene.pack(level)
	if error == OK:
		error = ResourceSaver.save(scene, path)
	level.free()
	return error
