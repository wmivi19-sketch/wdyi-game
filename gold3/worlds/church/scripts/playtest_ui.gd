extends CanvasLayer

@onready var player = get_parent().get_node("TestPlayer")
var _status: Label
var _picker: FileDialog

func _ready() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color(0.075, 0.064, 0.061, 0.92)
	surface.border_color = Color(0.58, 0.46, 0.31, 0.56)
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(9)
	panel.add_theme_stylebox_override("panel", surface)
	add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_"+side, 12)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	margin.add_child(column)
	var help := Label.new()
	help.text = "WASD / 方向键移动  ·  Shift 加速\n空格跳跃  ·  R 回到起点"
	help.add_theme_font_size_override("font_size", 13)
	help.add_theme_color_override("font_color", Color(0.91, 0.86, 0.78))
	column.add_child(help)
	var row := HBoxContainer.new()
	column.add_child(row)
	var choose := _art_button("更换贴图…")
	choose.tooltip_text = "选择人物图片（PNG、WebP、JPG 或 SVG）"
	choose.pressed.connect(_open_picker)
	row.add_child(choose)
	var restore := _art_button("恢复默认")
	restore.pressed.connect(func():
		player.character_texture = load("res://worlds/church/assets/characters/test_adventurer.svg")
		_show_status("已恢复默认人物"))
	row.add_child(restore)
	_status = Label.new()
	_status.hide()
	_status.clip_text = true
	_status.add_theme_font_size_override("font_size", 12)
	column.add_child(_status)
	_picker = FileDialog.new()
	_picker.title = "选择测试人物贴图"
	_picker.access = FileDialog.ACCESS_FILESYSTEM
	_picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_picker.filters = PackedStringArray(["*.png, *.webp, *.jpg, *.jpeg, *.svg ; 人物图片"])
	_picker.file_selected.connect(_load_art)
	_picker.canceled.connect(func(): player.input_blocked = false)
	add_child(_picker)

func _art_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(96, 29)
	button.add_theme_font_size_override("font_size", 13)
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("302923") if state == "normal" else Color("544331")
		style.border_color = Color("625140")
		style.set_border_width_all(1)
		style.set_corner_radius_all(5)
		button.add_theme_stylebox_override(state, style)
	return button

func _show_status(text: String) -> void:
	_status.text = text
	_status.tooltip_text = text
	_status.show()

func _open_picker() -> void:
	player.input_blocked = true
	_picker.popup_centered(Vector2i(900, 600))

func _load_art(path: String) -> void:
	var result: Error = player.load_art_file(path)
	_show_status("已载入：" + path.get_file() if result == OK else "无法读取图片，请换一张。")
	player.input_blocked = false
