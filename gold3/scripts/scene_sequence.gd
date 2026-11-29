extends Node3D
## One active scene keeps each room's camera, lighting and physics independent.

signal stage_changed(index: int)

const SCENES := [
	"res://scenes/01_cabin.tscn",
	"res://scenes/02_corridor.tscn",
	"res://scenes/03_church.tscn",
]
const TITLES := ["木屋", "走廊", "教堂"]
const HINTS := [
	"WASD 移动 · 右键拖动环视 · Q 观物 · 拖动框上沿 · E 辨认 / 取样 · Tab 手记",
	"WASD 移动 · 右键拖动环视 · 门前按 F 开门进入教堂 · Q 观物 · E 辨认",
	"WASD 移动 · 右键拖动环视 · Shift 加速 · 空格跳跃 · Q 观物 · E 辨认",
]
const FADE_OUT_SECONDS := 0.10
const FADE_IN_SECONDS := 0.12

var current_index := -1
var is_switching := false
# Keep resources, not live rooms: every visit still starts from a fresh instance.
var _scene_cache: Dictionary[int, PackedScene] = {}
var _load_requests: Dictionary[int, bool] = {}
var _warm_queue: Array[int] = []
var _tabs: Array[Button] = []
var _previous: Button
var _next: Button
var _hint: Label
var _fade: ColorRect
var _loading: Label

@onready var stage: Node3D = $Stage


func _ready() -> void:
	set_process(false)
	_build_navigation()
	go_to_scene(0)


func previous_scene() -> void:
	go_to_scene(current_index - 1)


func next_scene() -> void:
	go_to_scene(current_index + 1)


func go_to_scene(index: int) -> void:
	if is_switching or index < 0 or index >= SCENES.size() or index == current_index:
		return
	var prologue := get_node_or_null("Prologue")
	if prologue != null and prologue.blocks_navigation():
		return
	is_switching = true
	_update_navigation()
	# Read from disk while fading instead of waiting for the screen to go black.
	if _request_scene(index) != OK:
		_load_failed(index)
		return
	_loading.text = "正在进入%s…" % TITLES[index]
	_loading.show()
	_fade.show()
	var fade_out := create_tween()
	fade_out.tween_property(_fade, "color:a", 1.0, FADE_OUT_SECONDS)
	await fade_out.finished
	var path: String = SCENES[index]
	while not _scene_cache.has(index) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var packed := _collect_loaded_scene(index)
	if packed == null:
		_load_requests.erase(index)
		_load_failed(index)
		return
	var room := packed.instantiate()
	# Remove the old WorldEnvironment and camera before adding the new room.
	for old_room in stage.get_children():
		stage.remove_child(old_room)
		# The room has already left the tree, so deferred deletion cannot leave
		# its camera, environment, input or physics active in the new room.
		old_room.queue_free()
	stage.add_child(room)
	if index == 1:
		room.get_node("Architecture/GreatDoor").entry_requested.connect(next_scene)
	current_index = index
	_hint.text = HINTS[index]
	_loading.hide()
	await get_tree().process_frame
	var fade_in := create_tween()
	fade_in.tween_property(_fade, "color:a", 0.0, FADE_IN_SECONDS)
	await fade_in.finished
	_fade.hide()
	is_switching = false
	_update_navigation()
	stage_changed.emit(current_index)
	_warm_scene_cache()


func _request_scene(index: int) -> Error:
	if _scene_cache.has(index):
		return OK
	if _load_requests.has(index):
		var status := ResourceLoader.load_threaded_get_status(SCENES[index])
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS or status == ResourceLoader.THREAD_LOAD_LOADED:
			return OK
		_collect_loaded_scene(index)
	var error := ResourceLoader.load_threaded_request(SCENES[index], "PackedScene")
	if error == OK:
		_load_requests[index] = true
	return error


func _collect_loaded_scene(index: int) -> PackedScene:
	if _scene_cache.has(index):
		return _scene_cache[index]
	if not _load_requests.has(index):
		return null
	var status := ResourceLoader.load_threaded_get_status(SCENES[index])
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return null
	if status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_load_requests.erase(index)
		return null
	# Collect failed requests too: the loader releases their request references
	# here, allowing a later foreground request to retry the same path.
	var packed := ResourceLoader.load_threaded_get(SCENES[index]) as PackedScene
	_load_requests.erase(index)
	if packed != null:
		_scene_cache[index] = packed
	return packed


func _warm_scene_cache() -> void:
	# Load the likely next room first; avoid starting all disk reads at once.
	for offset in range(1, SCENES.size()):
		var index := (current_index + offset) % SCENES.size()
		if not _scene_cache.has(index) and not _warm_queue.has(index):
			_warm_queue.append(index)
	set_process(not _warm_queue.is_empty())


func _process(_delta: float) -> void:
	while not _warm_queue.is_empty():
		var index := _warm_queue[0]
		if _scene_cache.has(index):
			_warm_queue.pop_front()
			continue
		if not _load_requests.has(index) and _request_scene(index) != OK:
			_warm_queue.pop_front()
			continue
		if ResourceLoader.load_threaded_get_status(SCENES[index]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if _collect_loaded_scene(index) == null:
			_load_requests.erase(index)
		_warm_queue.pop_front()
	set_process(false)


func _load_failed(index: int) -> void:
	push_error("无法载入场景：%s" % SCENES[index])
	_loading.hide()
	_fade.hide()
	_fade.color.a = 0.0
	is_switching = false
	_update_navigation()
	_hint.text = "载入%s失败，请重试。" % TITLES[index]


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	# Let the church's file picker handle keys while replacing character art.
	var room := stage.get_child(0) if stage.get_child_count() > 0 else null
	if room != null:
		var player := room.get_node_or_null("TestPlayer")
		if player != null and player.get("input_blocked"):
			return
	match event.keycode:
		KEY_1, KEY_KP_1:
			go_to_scene(0)
		KEY_2, KEY_KP_2:
			go_to_scene(1)
		KEY_3, KEY_KP_3:
			go_to_scene(2)
		KEY_PAGEUP:
			previous_scene()
		KEY_PAGEDOWN:
			next_scene()
		_:
			return
	get_viewport().set_input_as_handled()


func _update_navigation() -> void:
	_previous.disabled = is_switching or current_index <= 0
	_next.disabled = is_switching or current_index >= SCENES.size() - 1
	_next.text = "前往回廊 →" if current_index == 0 else "步入教堂 →" if current_index == 1 else "已到教堂"
	for index in range(_tabs.size()):
		_tabs[index].disabled = is_switching
		_tabs[index].set_pressed_no_signal(index == current_index)


func _style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func _button(label: String, node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(124, 34)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_stylebox_override("normal", _style(Color("202126"), Color("494640")))
	button.add_theme_stylebox_override("hover", _style(Color("37342e"), Color("c2a372")))
	button.add_theme_stylebox_override("pressed", _style(Color("796143"), Color("dcc191")))
	return button


func _build_navigation() -> void:
	var layer := CanvasLayer.new()
	layer.name = "SceneNavigation"
	layer.layer = 30
	add_child(layer)
	var frame := Control.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(frame)
	var anchor := CenterContainer.new()
	frame.add_child(anchor)
	anchor.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	anchor.offset_top = -94.0
	anchor.offset_bottom = -12.0
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color(0.055, 0.06, 0.075, 0.94), Color("514536")))
	anchor.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	panel.add_child(column)
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_color", Color("d2c8b8"))
	column.add_child(_hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	_previous = _button("← 返回上一处", "Previous")
	_previous.pressed.connect(previous_scene)
	row.add_child(_previous)
	var group := ButtonGroup.new()
	for index in range(TITLES.size()):
		var tab := _button("%02d  %s" % [index + 1, TITLES[index]], "Stage%d" % (index + 1))
		tab.toggle_mode = true
		tab.button_group = group
		tab.tooltip_text = "数字键 %d 切换到%s" % [index + 1, TITLES[index]]
		tab.pressed.connect(go_to_scene.bind(index))
		row.add_child(tab)
		_tabs.append(tab)
	_next = _button("下一场景 →", "Next")
	_next.pressed.connect(next_scene)
	row.add_child(_next)
	_fade = ColorRect.new()
	_fade.name = "Transition"
	_fade.color = Color(0.025, 0.025, 0.03, 1.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading = Label.new()
	_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading.add_theme_font_size_override("font_size", 24)
	_fade.add_child(_loading)
	_loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
