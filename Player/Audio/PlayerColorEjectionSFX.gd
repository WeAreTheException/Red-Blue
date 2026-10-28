extends AudioStreamPlayer
## One uninterrupted travel loop per upward ejection; independent of frame rate.
@export_group("Ejection Loop")
@export_range(-40.0, 12.0, 0.5) var loop_volume_db := 4.0
@export_range(0.0, 0.1, 0.005) var fade_in_time := 0.015
@export_range(0.0, 0.15, 0.005) var fade_out_time := 0.035

var _player: PlayerRoot
var _bridge: Node
var _fade: Tween
var _travelling := false
var _entry_audio: AudioStreamPlayer
var _exit_audio: AudioStreamPlayer
var _last_entry := -1
var _last_exit := -1
@export_range(-40.0, 12.0, 0.5) var transition_volume_db := 0.0


func _ready() -> void:
	_player = get_parent() as PlayerRoot
	if _player == null:
		push_error("PlayerColorEjectionSFX must be a direct child of PlayerRoot.")
		return
	_entry_audio = AudioStreamPlayer.new()
	_exit_audio = AudioStreamPlayer.new()
	add_child(_entry_audio)
	add_child(_exit_audio)
	_entry_audio.volume_db = transition_volume_db
	_exit_audio.volume_db = transition_volume_db
	_bridge = _player.get_ejection_bridge()
	if _bridge == null:
		return
	# Private loop settings leave the source WAV and other users untouched.
	if stream is AudioStreamWAV:
		var sample := stream.duplicate() as AudioStreamWAV
		sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sample.loop_begin = 0
		sample.loop_end = roundi(sample.get_length() * sample.mix_rate)
		stream = sample
	_bridge.ejection_travel_started.connect(start_travel)
	_bridge.ejection_travel_finished.connect(stop_travel)
	_player.get_death().death_started.connect(_on_death)
	volume_db = -60.0


func _process(_delta: float) -> void:
	if _travelling and (not is_instance_valid(_bridge) or not _bridge.is_color_transaction_active):
		stop_travel()
	# Engine time scale does not pause Godot audio automatically.
	if playing or stream_paused:
		stream_paused = is_zero_approx(Engine.time_scale)


func start_travel() -> void:
	if stream == null:
		return
	_kill_fade()
	if not _travelling:
		_play_transition(true)
	_travelling = true
	stream_paused = false
	if not playing:
		volume_db = -60.0 if fade_in_time > 0 else loop_volume_db
		play()
	if fade_in_time <= 0:
		volume_db = loop_volume_db
	else:
		_fade = create_tween()
		_fade.tween_property(self, "volume_db", loop_volume_db, fade_in_time)


func stop_travel() -> void:
	if _travelling and not _player.get_death().is_dead:
		_play_transition(false)
	_travelling = false
	_kill_fade()
	if not playing and not stream_paused:
		return
	if fade_out_time <= 0:
		stop()
		volume_db = -60.0
	else:
		_fade = create_tween()
		_fade.tween_property(self, "volume_db", -60.0, fade_out_time)
		_fade.tween_callback(stop)


func _on_death() -> void:
	_travelling = false
	_kill_fade()
	stop()
	volume_db = -60.0


func _kill_fade() -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = null



func _play_transition(entering: bool) -> void:
	# Separate voices keep footsteps, jumps and the travel loop from cutting these off.
	var last := _last_entry if entering else _last_exit
	var index := randi_range(0, 2)
	if index >= last and last >= 0:
		index += 1
	if last < 0:
		index = randi_range(0, 3)
	var kind := "enter" if entering else "exit"
	var audio := _entry_audio if entering else _exit_audio
	audio.stream = load("res://Sound/Sfx/Movement/dreamblock_%s_%02d.wav" % [kind, index + 1])
	audio.volume_db = transition_volume_db
	audio.play()
	if entering:
		_last_entry = index
	else:
		_last_exit = index
