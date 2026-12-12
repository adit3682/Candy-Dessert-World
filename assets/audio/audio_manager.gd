extends Node

## AudioManager global (Autoload) untuk mengelola BGM agar tidak terduplikasi saat berpindah level.

const DEFAULT_BGM_PATH := "res://assets/audio/music/bgm_candy_world.mp3"

var bgm_player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BGMPlayer"
	add_child(bgm_player)

	var default_stream := load(DEFAULT_BGM_PATH) as AudioStream
	if default_stream:
		play_bgm(default_stream)


func play_bgm(stream: AudioStream, volume_db: float = -8.0) -> void:
	if stream == null:
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	if bgm_player.stream == stream and bgm_player.playing:
		return

	bgm_player.stream = stream
	bgm_player.volume_db = volume_db
	bgm_player.play()


func stop_bgm() -> void:
	if bgm_player and bgm_player.playing:
		bgm_player.stop()


func set_bgm_paused(paused: bool) -> void:
	if bgm_player:
		bgm_player.stream_paused = paused
