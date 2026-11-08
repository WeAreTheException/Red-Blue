extends AudioStreamPlayer

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_ALWAYS
 # Do not rely solely on the scene autoplay flag: chapters may be entered
 # from a paused finish screen, so explicitly begin the assigned soundtrack.
 if stream != null:
  play()

func _exit_tree() -> void:
 stop()
 stream = null
