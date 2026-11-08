extends CanvasLayer

func _ready() -> void:
 $Root/Center/Content/Play.grab_focus()
 $Root/Center/Content/Play.pressed.connect(_play)
 $Root/Center/Content/Climax.pressed.connect(_play_climax)
 $Root/Center/Content/Quit.pressed.connect(func(): get_tree().quit())
 if OS.get_cmdline_user_args().has("--verify-startup"):
  get_node("/root/RunControls").call_deferred("verify_startup")

func _play() -> void:
 _open_scene("res://Levels/Demo/DemoChapter.tscn")


func _play_climax() -> void:
 _open_scene("res://Levels/LavaLevels/LavaRisingClimax.tscn")


func _open_scene(scene_path: String) -> void:
 get_tree().paused = false
 var error := get_tree().change_scene_to_file(scene_path)
 if error != OK:
  push_error("Could not open %s: %s" % [scene_path, error_string(error)])

