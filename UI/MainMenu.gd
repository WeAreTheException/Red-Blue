extends CanvasLayer

func _ready() -> void:
 $Root/Center/Content/Play.grab_focus()
 $Root/Center/Content/Play.pressed.connect(_play)
 $Root/Center/Content/Quit.pressed.connect(func(): get_tree().quit())
 if OS.get_cmdline_user_args().has("--verify-startup"):
  get_node("/root/RunControls").call_deferred("verify_startup")

func _play() -> void:
 get_tree().paused = false
 var error := get_tree().change_scene_to_file("res://Levels/Chapter_1/CHAPTER1.tscn")
 if error != OK: push_error("Could not start chapter: " + error_string(error))

