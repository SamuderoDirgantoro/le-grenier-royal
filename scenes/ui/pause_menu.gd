extends CanvasLayer
## Pause menu (ESC) untuk scene play. Semua tombol kembali ke keadaan awal:
## Resume menutup menu, Settings dan Exit kembali ke main menu.

@onready var panel: PanelContainer = $Dim/Panel
@onready var resume_btn: Button = $Dim/Panel/VBox/ResumeBtn
@onready var settings_btn: Button = $Dim/Panel/VBox/SettingsBtn
@onready var exit_btn: Button = $Dim/Panel/VBox/ExitBtn
@onready var settings_panel: PanelContainer = $Dim/SettingsPanel
@onready var bgm_slider: HSlider = $Dim/SettingsPanel/VBox/BGM_Slider
@onready var sfx_slider: HSlider = $Dim/SettingsPanel/VBox/SFX_Slider
@onready var fullscreen_check: CheckButton = $Dim/SettingsPanel/VBox/FullscreenCheck
@onready var borderless_check: CheckButton = $Dim/SettingsPanel/VBox/BorderlessCheck
@onready var harvest_sfx_check: CheckButton = $Dim/SettingsPanel/VBox/HarvestSfxCheck

const MAIN_MENU: String = "res://scenes/ui/main_menu.tscn"

var _paused: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	settings_panel.visible = false
	resume_btn.pressed.connect(_on_resume)
	settings_btn.pressed.connect(_on_settings)
	exit_btn.pressed.connect(_on_exit)
	settings_panel.get_node("VBox/BtnCloseSettings").pressed.connect(_close_settings)

	bgm_slider.value = AudioManager.bgm_volume
	sfx_slider.value = AudioManager.sfx_volume
	bgm_slider.value_changed.connect(AudioManager.update_bgm_volume)
	sfx_slider.value_changed.connect(AudioManager.update_sfx_volume)

	fullscreen_check.set_pressed_no_signal(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	borderless_check.set_pressed_no_signal(
		DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS))
	harvest_sfx_check.set_pressed_no_signal(AudioManager.harvest_sfx_enabled)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	borderless_check.toggled.connect(_on_borderless_toggled)
	harvest_sfx_check.toggled.connect(_on_harvest_sfx_toggled)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE:
			_toggle_pause()
			get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	if _paused:
		_resume()
	else:
		_pause()


func _pause() -> void:
	_paused = true
	visible = true
	settings_panel.visible = false
	get_tree().paused = true


func _resume() -> void:
	_paused = false
	get_tree().paused = false
	visible = false
	settings_panel.visible = false


func _on_resume() -> void:
	_resume()


func _on_settings() -> void:
	bgm_slider.set_value_no_signal(AudioManager.bgm_volume)
	sfx_slider.set_value_no_signal(AudioManager.sfx_volume)
	harvest_sfx_check.set_pressed_no_signal(AudioManager.harvest_sfx_enabled)
	settings_panel.visible = true


func _close_settings() -> void:
	settings_panel.visible = false


func _on_exit() -> void:
	AudioManager.play_main_menu_music()
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU)


func _on_fullscreen_toggled(toggled_on: bool) -> void:
	if toggled_on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		borderless_check.set_pressed_no_signal(false)


func _on_borderless_toggled(toggled_on: bool) -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, toggled_on)


func _on_harvest_sfx_toggled(toggled_on: bool) -> void:
	AudioManager.harvest_sfx_enabled = toggled_on
