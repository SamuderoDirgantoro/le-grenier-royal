class_name PanelCollapseHelper
extends RefCounted
## Adds a [-]/[+] toggle to a PanelContainer's header.
## The header is the first HBoxContainer child of the panel's main VBox.

static func attach(panel: PanelContainer, button_name: String = "CollapseButton") -> Button:
	if panel == null:
		return null
	var vbox: Node = _find_main_vbox(panel)
	if vbox == null:
		return null
	var header: Node = null
	for child in vbox.get_children():
		if child is HBoxContainer and _is_header(child):
			header = child
			break
	if header == null:
		header = _build_header(vbox)
	if header == null:
		return null
	var btn: Button = header.get_node_or_null(button_name) as Button
	if btn == null:
		btn = Button.new()
		btn.name = button_name
		btn.custom_minimum_size = Vector2(30, 20)
		btn.focus_mode = Control.FOCUS_NONE
		header.add_child(btn)
	btn.text = "[-]"
	btn.pressed.connect(func() -> void: set_collapsed(panel, not is_collapsed(panel)))
	return btn


static func is_collapsed(panel: PanelContainer) -> bool:
	if panel == null:
		return false
	var vbox: Node = _find_main_vbox(panel)
	if vbox == null:
		return false
	var header: Node = _resolve_header(vbox)
	for child in vbox.get_children():
		if child != header and child is Control:
			return not (child as Control).visible
	return false


static func set_collapsed(panel: PanelContainer, collapsed: bool) -> void:
	if panel == null:
		return
	var vbox: Node = _find_main_vbox(panel)
	if vbox == null:
		return
	var header: Node = _resolve_header(vbox)
	for child in vbox.get_children():
		if child != header and child is Control:
			(child as Control).visible = not collapsed
	var btn: Button = header.get_node_or_null("CollapseButton") as Button if header else null
	if btn != null:
		btn.text = "[+]" if collapsed else "[-]"


static func _find_main_vbox(panel: PanelContainer) -> Node:
	for child in panel.get_children():
		if child is VBoxContainer:
			return child
	return null


static func _find_header(vbox: Node) -> Node:
	for child in vbox.get_children():
		if child is HBoxContainer:
			return child
	return null


## True when the HBox is a real header (it carries a title label) rather than a
## content row that merely happens to be an HBox.
static func _is_header(hbox: Node) -> bool:
	for child in hbox.get_children():
		if child is Label:
			return true
	return false


static func _resolve_header(vbox: Node) -> Node:
	for child in vbox.get_children():
		if child is HBoxContainer and _is_header(child):
			return child
	return null


static func _build_header(vbox: Node) -> Node:
	var header := HBoxContainer.new()
	header.name = "Header"
	var title: Control = null
	for child in vbox.get_children():
		if child is Label and title == null:
			title = child as Label
	if title != null:
		vbox.remove_child(title)
		header.add_child(title)
		if title is Label:
			(title as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(header)
	vbox.move_child(header, 0)
	return header
