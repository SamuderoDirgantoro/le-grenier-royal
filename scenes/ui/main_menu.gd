extends Control

const GAME_SCENE: String = "res://scenes/main/main.tscn"

@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var credit_panel: PanelContainer = $CreditPanel
@onready var menu_container: VBoxContainer = $MenuContainer

@onready var bgm_slider: HSlider = $SettingsPanel/VBox/BGM_Slider
@onready var sfx_slider: HSlider = $SettingsPanel/VBox/SFX_Slider
@onready var fullscreen_check: CheckButton = $SettingsPanel/VBox/FullscreenCheck
@onready var borderless_check: CheckButton = $SettingsPanel/VBox/BorderlessCheck
@onready var harvest_sfx_check: CheckButton = $SettingsPanel/VBox/HarvestSfxCheck


func _ready() -> void:
	AudioManager.play_main_menu_music()
	settings_panel.visible = false
	credit_panel.visible = false

	menu_container.get_node("BtnPlay").pressed.connect(_on_play_pressed)
	menu_container.get_node("BtnSettings").pressed.connect(_open_settings)
	menu_container.get_node("BtnCredit").pressed.connect(_open_credit)
	menu_container.get_node("BtnExit").pressed.connect(_on_exit_pressed)
	$SettingsPanel/VBox/BtnCloseSettings.pressed.connect(_close_settings)
	$CreditPanel/VBox/BtnCloseCredit.pressed.connect(_close_credit)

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


func _open_settings() -> void:
	settings_panel.visible = true
	credit_panel.visible = false


func _close_settings() -> void:
	settings_panel.visible = false


func _open_credit() -> void:
	credit_panel.visible = true
	settings_panel.visible = false


func _close_credit() -> void:
	credit_panel.visible = false


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_exit_pressed() -> void:
	get_tree().quit()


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
