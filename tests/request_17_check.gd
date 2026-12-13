extends Node
## Temporary verification for Request 17. Deleted after use.

var _failures: Array[String] = []


func _ready() -> void:
	_check_project_settings()
	_check_audio_manager()
	_check_main_menu_scene()
	_check_partner_label()
	_check_wagon_distance()
	if _failures.is_empty():
		print("REQUEST17_CHECK: PASS")
	else:
		print("REQUEST17_CHECK: FAIL")
		for f in _failures:
			print("  - ", f)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _fail(msg: String) -> void:
	_failures.append(msg)


func _check_project_settings() -> void:
	var main_scene: String = ProjectSettings.get_setting("application/run/main_scene", "")
	if main_scene != "res://scenes/ui/main_menu.tscn":
		_fail("main scene is %s, expected res://scenes/ui/main_menu.tscn" % main_scene)
	var autoload_value: String = ProjectSettings.get_setting("autoload/AudioManager", "")
	if autoload_value.is_empty():
		_fail("AudioManager is not registered as an autoload")


func _check_audio_manager() -> void:
	if not Engine.has_singleton("AudioManager"):
		# Autoloads are nodes, not singletons; check the tree instead.
		pass
	var am: Node = get_node_or_null("/root/AudioManager")
	if am == null:
		_fail("AudioManager autoload node not found at /root/AudioManager")
		return
	if not am.has_method("update_bgm_volume") or not am.has_method("update_sfx_volume"):
		_fail("AudioManager is missing update_bgm_volume / update_sfx_volume")
		return
	am.update_bgm_volume(0.25)
	am.update_sfx_volume(0.5)
	if not is_equal_approx(am.bgm_volume, 0.25):
		_fail("AudioManager.bgm_volume did not update (got %s)" % am.bgm_volume)
	if not is_equal_approx(am.sfx_volume, 0.5):
		_fail("AudioManager.sfx_volume did not update (got %s)" % am.sfx_volume)


func _check_main_menu_scene() -> void:
	var scene: PackedScene = load("res://scenes/ui/main_menu.tscn") as PackedScene
	if scene == null:
		_fail("main_menu.tscn failed to load")
		return
	var menu: Control = scene.instantiate() as Control
	if menu == null:
		_fail("main_menu.tscn root is not a Control")
		return
	add_child(menu)
	await get_tree().process_frame

	var buttons := {
		"BtnPlay": menu.get_node_or_null("MenuContainer/BtnPlay"),
		"BtnSettings": menu.get_node_or_null("MenuContainer/BtnSettings"),
		"BtnCredit": menu.get_node_or_null("MenuContainer/BtnCredit"),
		"BtnExit": menu.get_node_or_null("MenuContainer/BtnExit"),
	}
	for name in buttons:
		var btn: Node = buttons[name]
		if btn == null:
			_fail("missing menu node %s" % name)
		elif not btn is TextureButton:
			_fail("%s is not a TextureButton (got %s)" % [name, btn.get_class()])

	var bg: TextureRect = menu.get_node_or_null("Background") as TextureRect
	if bg == null or bg.texture == null:
		_fail("Background TextureRect missing or has no texture")

	var settings_panel: PanelContainer = menu.get_node_or_null("SettingsPanel") as PanelContainer
	var credit_panel: PanelContainer = menu.get_node_or_null("CreditPanel") as PanelContainer
	if settings_panel == null or credit_panel == null:
		_fail("SettingsPanel / CreditPanel missing")
		return
	if settings_panel.visible or credit_panel.visible:
		_fail("settings/credit panels should start hidden")

	var bgm: HSlider = menu.get_node_or_null("SettingsPanel/VBox/BGM_Slider") as HSlider
	var sfx: HSlider = menu.get_node_or_null("SettingsPanel/VBox/SFX_Slider") as HSlider
	var fs: CheckButton = menu.get_node_or_null("SettingsPanel/VBox/FullscreenCheck") as CheckButton
	var bl: CheckButton = menu.get_node_or_null("SettingsPanel/VBox/BorderlessCheck") as CheckButton
	for node in [bgm, sfx, fs, bl]:
		if node == null:
			_fail("settings control missing")

	if bgm != null:
		bgm.value = 0.3
		await get_tree().process_frame
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null and not is_equal_approx(am.bgm_volume, 0.3):
			_fail("BGM slider did not drive AudioManager (got %s)" % am.bgm_volume)

	# Panels must be modal pop-ups, not full-screen overlays.
	if settings_panel.visible:
		settings_panel.visible = false
	menu.queue_free()


func _check_partner_label() -> void:
	var scene: PackedScene = load("res://scenes/entities/partner/partner.tscn") as PackedScene
	if scene == null:
		_fail("partner.tscn failed to load")
		return
	var partner: CharacterBody2D = scene.instantiate() as CharacterBody2D
	add_child(partner)
	var label: Label = partner.get_node_or_null("StatusLabel") as Label
	if label == null:
		_fail("StatusLabel node is missing (expected it hidden)")
	elif label.visible:
		_fail("Partner StatusLabel is still visible")
	partner.queue_free()


func _check_wagon_distance() -> void:
	var wagon_script: GDScript = load("res://scenes/entities/wagon/wagon.gd") as GDScript
	if wagon_script == null:
		_fail("wagon.gd failed to load")
		return
	var consts: Dictionary = wagon_script.get_script_constant_map()
	var return_x: float = consts.get("RETURN_X", 0.0)
	if return_x > -500.0:
		_fail("Wagon RETURN_X is %s, expected it to travel well past the left edge (<= -500)" % return_x)
	var scene: PackedScene = load("res://scenes/entities/wagon/wagon.tscn") as PackedScene
	if scene == null:
		_fail("wagon.tscn failed to load")
		return
	var wagon: Node2D = scene.instantiate() as Node2D
	add_child(wagon)
	wagon.start_arriving(1)
	await get_tree().process_frame
	wagon.position.x = 1420.0
	wagon.state = 2  # State.RETURNING
	for i in range(240):
		await get_tree().process_frame
		if wagon.position.x <= return_x:
			break
	if wagon.position.x > return_x + 1.0:
		_fail("Wagon stopped retreating at x=%.1f (RETURN_X=%.1f)" % [wagon.position.x, return_x])
	wagon.queue_free()
