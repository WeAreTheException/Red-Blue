extends AudioStreamPlayer

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_ALWAYS

func _exit_tree() -> void:
 stop()
 stream = null