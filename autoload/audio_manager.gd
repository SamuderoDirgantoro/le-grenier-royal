extends Node
## Audio terpusat: BGM main menu, BGM gameplay bergilir, dan SFX.
## Semua tombol UI memakai UIFeedback; aktivitas player memakai
## EventBus.sfx_requested.

const BGM_BUS_NAME: String = "BGM"
const SFX_BUS_NAME: String = "SFX"

const MAIN_MENU_MUSIC: AudioStream = preload("res://assets/audio/music/Irlin's Dew - Main_Menu.mp3")
const GAMEPLAY_MUSIC: Array[AudioStream] = [
	preload("res://assets/audio/music/Accept My Fate - BG.mp3"),
	preload("res://assets/audio/music/Lord's Granary - BG.mp3"),
]
const SFX_LIB: Dictionary = {
	"click": preload("res://assets/audio/sfx/Click SFX.mp3"),
	"harvest": preload("res://assets/audio/sfx/Click SFX.mp3"),
	"notification": preload("res://assets/audio/sfx/Notification SFX.mp3"),
}

var bgm_volume: float = 1.0:
	set(value):
		bgm_volume = clampf(value, 0.0, 1.0)
		_apply_bgm_volume()

var sfx_volume: float = 1.0:
	set(value):
		sfx_volume = clampf(value, 0.0, 1.0)
		_apply_sfx_volume()

var harvest_sfx_enabled: bool = true

var _music: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _music_mode: String = ""
var _gameplay_index: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()

	_music = AudioStreamPlayer.new()
	_music.name = "MusicPlayer"
	_music.bus = BGM_BUS_NAME
	_music.finished.connect(_on_music_finished)
	add_child(_music)

	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.name = "SFXPlayer%d" % i
		p.bus = SFX_BUS_NAME
		add_child(p)
		_sfx_pool.append(p)

	if EventBus.has_signal("sfx_requested"):
		EventBus.sfx_requested.connect(play_sfx)

	_apply_bgm_volume()
	_apply_sfx_volume()


func play_main_menu_music() -> void:
	_music_mode = "menu"
	_music.stream = MAIN_MENU_MUSIC
	if _music.stream is AudioStreamMP3:
		(_music.stream as AudioStreamMP3).loop = true
	_music.play()


func play_gameplay_music() -> void:
	_music_mode = "gameplay"
	_gameplay_index = (_gameplay_index + 1) % GAMEPLAY_MUSIC.size()
	_play_current_gameplay_track()


func play_sfx(sfx_name: String) -> void:
	if not SFX_LIB.has(sfx_name):
		return
	if sfx_name == "harvest" and not harvest_sfx_enabled:
		return
	var volume_scale: float = 0.5 if sfx_name == "click" else 1.0
	var volume_db: float = linear_to_db(sfx_volume * volume_scale)
	for p in _sfx_pool:
		if not p.playing:
			p.stream = SFX_LIB[sfx_name]
			p.volume_db = volume_db
			p.play()
			return
	var first: AudioStreamPlayer = _sfx_pool[0]
	first.stream = SFX_LIB[sfx_name]
	first.volume_db = volume_db
	first.play()


func update_bgm_volume(val: float) -> void:
	bgm_volume = val


func update_sfx_volume(val: float) -> void:
	sfx_volume = val


func _play_current_gameplay_track() -> void:
	if _music_mode != "gameplay" or GAMEPLAY_MUSIC.is_empty():
		return
	_music.stream = GAMEPLAY_MUSIC[_gameplay_index]
	if _music.stream is AudioStreamMP3:
		(_music.stream as AudioStreamMP3).loop = false
	_music.play()


func _on_music_finished() -> void:
	if _music_mode == "gameplay":
		_gameplay_index = (_gameplay_index + 1) % GAMEPLAY_MUSIC.size()
		_play_current_gameplay_track()


func _ensure_buses() -> void:
	if AudioServer.get_bus_index(BGM_BUS_NAME) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BGM_BUS_NAME)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	if AudioServer.get_bus_index(SFX_BUS_NAME) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, SFX_BUS_NAME)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")


func _apply_bgm_volume() -> void:
	var idx: int = AudioServer.get_bus_index(BGM_BUS_NAME)
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, linear_to_db(bgm_volume))


func _apply_sfx_volume() -> void:
	var idx: int = AudioServer.get_bus_index(SFX_BUS_NAME)
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, linear_to_db(sfx_volume))
