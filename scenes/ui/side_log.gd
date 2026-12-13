extends PanelContainer
## Side Battle Log: menampilkan EventBus.log_append dengan warna tag.

@onready var counter_label: Label = $VBoxContainer/HeaderHBox/CounterLabel
@onready var scroll_container: ScrollContainer = $VBoxContainer/ScrollContainer
@onready var log_vbox: VBoxContainer = $VBoxContainer/ScrollContainer/LogVBox

var event_count: int = 0
const MAX_ENTRIES: int = 200  # batasi biar tidak lemot


func _ready() -> void:
	EventBus.log_append.connect(_on_log_append)
	_add_log_entry("Front-line telemetry initialized... Campaign commenced.", "")


func _on_log_append(text: String, color_tag: String) -> void:
	_add_log_entry(text, color_tag)


func _add_log_entry(text: String, color_tag: String) -> void:
	# Batasi jumlah log agar tidak memory leak
	if log_vbox.get_child_count() >= MAX_ENTRIES:
		var oldest := log_vbox.get_child(0)
		# remove_child dulu supaya count langsung turun (queue_free baru dieksekusi akhir frame)
		log_vbox.remove_child(oldest)
		oldest.queue_free()

	var entry := RichTextLabel.new()
	entry.bbcode_enabled = true
	entry.fit_content = true
	entry.scroll_active = false
	entry.custom_minimum_size = Vector2(0, 0)
	entry.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	entry.add_theme_font_size_override("normal_font_size", 11)

	# Warna berdasarkan tag (sesuai HTML asli)
	var color_hex := "#b0bec5" # default abu
	var bg_color := Color(1, 1, 1, 0.05)
	var border_color := Color("#555555")

	match color_tag:
		"crit_a":
			color_hex = "#90caf9" # Biru terang
			bg_color = Color(0.1, 0.46, 0.82, 0.1)
			border_color = Color("#64b5f6")
		"crit_b":
			color_hex = "#ffab91" # Merah terang
			bg_color = Color(0.83, 0.18, 0.18, 0.1)
			border_color = Color("#ff8a80")
		"laststand":
			color_hex = "#ffe082" # Kuning terang
			bg_color = Color(1.0, 0.6, 0.0, 0.1)
			border_color = Color("#ff9800")

	# Setup stylebox dengan border kiri tebal
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_width_left = 3
	style.border_color = border_color
	style.set_corner_radius_all(4)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	entry.add_theme_stylebox_override("normal", style)

	# Tulis teks dengan warna (escape '[' agar isi log tidak dianggap BBCode)
	var safe_text: String = text.replace("[", "[lb]")
	entry.text = "[color=%s]%s[/color]" % [color_hex, safe_text]
	log_vbox.add_child(entry)

	# Update counter
	event_count += 1
	counter_label.text = "%d Events" % event_count

	# Auto-scroll ke bawah setelah frame berikutnya (tunggu layout)
	await get_tree().process_frame
	scroll_container.scroll_vertical = int(scroll_container.get_v_scroll_bar().max_value)
