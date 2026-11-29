extends CanvasLayer
## Lightweight narrative and observation layered over the three untouched rooms.

const CATALOG := preload("res://scripts/prologue_catalog.gd")
const PROGRESS := preload("res://scripts/prologue_progress.gd")
const FRAME := preload("res://scripts/observation_frame.gd")
const INK := Color("e9dec7")
const GOLD := Color("c5a773")
const MUTED := Color("b4aa97")

var progress := PROGRESS.new()
var current_stage := -1
var lens_active := false
var target_id := ""
var journal_open := false
var _sequence: Node3D
var _room: Node3D
var _points: Dictionary = {}
var _markers: Dictionary = {}
var _ui: Control
var _chapter: PanelContainer
var _chapter_title: Label
var _chapter_subtitle: Label
var _objective: Label
var _quick: VBoxContainer
var _counter: Label
var _lens_button: Button
var _journal_button: Button
var _frame: Control
var _detail: PanelContainer
var _detail_title: Label
var _detail_tag: Label
var _detail_art: TextureRect
var _detail_body: Label
var _detail_use: Label
var _detail_echo: Label
var _detail_action: Button
var _toast: PanelContainer
var _toast_text: Label
var _toast_time := 0.0
var _journal: Control
var _journal_panel: PanelContainer
var _journal_list: VBoxContainer
var _journal_text: VBoxContainer
var _journal_summary: Label
var _journal_id := ""
var _blocked_player: Node
var _previous_player_block := false
var _blocked_camera: Camera3D
var _previous_camera_process := true
var _previous_camera_input := true
var _last_switching := false


func _ready() -> void:
	_sequence = get_parent()
	layer = 40
	progress.persistence_enabled = progress.persistence_enabled and not ("--no-prologue-save" in OS.get_cmdline_user_args())
	progress.load_progress()
	_build_ui()
	_sequence.stage_changed.connect(_stage_changed)
	get_viewport().size_changed.connect(_layout)
	_layout()
	if _sequence.current_index >= 0 and not _sequence.is_switching:
		_stage_changed(_sequence.current_index)


func _style(alpha: float = 0.94) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.050, 0.044, alpha)
	style.border_color = Color(0.58, 0.48, 0.32, 0.72)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style


func _label(text: String, font_size: int = 15, color: Color = INK, wrap := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size.y = 34
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_disabled_color", MUTED)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := _style(0.92)
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		style.content_margin_left = 12
		style.content_margin_right = 12
		if state == "hover" or state == "pressed":
			style.bg_color = Color("49402f")
			style.border_color = GOLD
		if state == "disabled":
			style.bg_color = Color(0.05, 0.045, 0.04, 0.8)
			style.border_color.a = 0.25
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(callback)
	return button


func _column(parent: Node, separation := 10) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", separation)
	parent.add_child(column)
	return column


func _rule(parent: Node) -> void:
	var rule := HSeparator.new()
	rule.modulate = Color(0.65, 0.54, 0.36, 0.5)
	parent.add_child(rule)


func _build_ui() -> void:
	_ui = Control.new()
	_ui.name = "FirstLight"
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	_chapter = PanelContainer.new()
	_chapter.custom_minimum_size.x = 370
	_chapter.add_theme_stylebox_override("panel", _style(0.89))
	_chapter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_chapter)
	var column := _column(_chapter, 5)
	_chapter_subtitle = _label("序章 / 初识", 12, GOLD)
	column.add_child(_chapter_subtitle)
	_chapter_title = _label("灰烬尚温", 23)
	column.add_child(_chapter_title)
	_objective = _label("按 Q 唤出观物框。", 14, INK, true)
	_objective.size.x = 334
	column.add_child(_objective)
	_quick = _column(_ui, 8)
	_counter = _label("样本 0 / 6", 13, INK)
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_quick.add_child(_counter)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_quick.add_child(row)
	_lens_button = _button("观物  Q", toggle_lens)
	row.add_child(_lens_button)
	_journal_button = _button("手记  Tab", toggle_journal)
	row.add_child(_journal_button)
	_frame = FRAME.new()
	_frame.name = "ObservationFrame"
	_ui.add_child(_frame)
	_frame.moved.connect(_frame_moved)
	_frame.drag_changed.connect(func(_active: bool): _update_input_block())
	_frame.position = Vector2(430, 260)
	_frame.hide()
	_build_detail()
	_toast = PanelContainer.new()
	_toast.add_theme_stylebox_override("panel", _style(0.93))
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_toast)
	_toast_text = _label("", 15, INK, true)
	_toast_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_child(_toast_text)
	_toast.hide()
	_build_journal()


func _build_detail() -> void:
	_detail = PanelContainer.new()
	_detail.name = "MaterialDetail"
	_detail.add_theme_stylebox_override("panel", _style())
	_ui.add_child(_detail)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail.add_child(scroll)
	var column := _column(scroll, 10)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_label("观 物 札 记", 12, GOLD))
	_detail_title = _label("将物件移入框中", 24, INK, true)
	column.add_child(_detail_title)
	_detail_tag = _label("", 12, GOLD, true)
	column.add_child(_detail_tag)
	_detail_art = TextureRect.new()
	_detail_art.custom_minimum_size = Vector2(0, 82)
	_detail_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_art.modulate = Color(0.92, 0.86, 0.74)
	column.add_child(_detail_art)
	_rule(column)
	_detail_body = _label("", 15, INK, true)
	column.add_child(_detail_body)
	_detail_use = _label("", 13, MUTED, true)
	column.add_child(_detail_use)
	_detail_action = _button("E  辨认", interact)
	column.add_child(_detail_action)
	_detail_echo = _label("", 14, GOLD, true)
	column.add_child(_detail_echo)
	column.add_child(_label("拖动框的上沿定位  ·  Q 收起", 12, MUTED, true))
	_detail.hide()


func _build_journal() -> void:
	_journal = Control.new()
	_journal.name = "FieldJournal"
	_journal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_journal)
	var shade := ColorRect.new()
	shade.color = Color(0.018, 0.015, 0.012, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_journal.add_child(shade)
	_journal_panel = PanelContainer.new()
	_journal_panel.add_theme_stylebox_override("panel", _style(0.99))
	_journal.add_child(_journal_panel)
	var column := _column(_journal_panel, 12)
	var title_row := HBoxContainer.new()
	column.add_child(title_row)
	var title := _label("旅 人 手 记", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	title_row.add_child(_button("收起  Tab / Esc", toggle_journal))
	_journal_summary = _label("", 14, GOLD, true)
	column.add_child(_journal_summary)
	_rule(column)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 24)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size.x = 190
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(list_scroll)
	_journal_list = _column(list_scroll, 7)
	_journal_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var text_scroll := ScrollContainer.new()
	text_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(text_scroll)
	_journal_text = _column(text_scroll, 14)
	_journal_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal.hide()


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	_chapter.position = Vector2(22, 20)
	_chapter.custom_minimum_size.x = minf(370, view.x * 0.48)
	_chapter.size = Vector2(_chapter.custom_minimum_size.x, 0)
	_quick.position = Vector2(view.x - 254, 22)
	_quick.size = Vector2(232, 0)
	_detail.position = Vector2(view.x - 322, 136)
	_detail.size = Vector2(300, maxf(200, view.y - 244))
	_toast.position = Vector2(view.x * 0.5 - minf(380, view.x * 0.38), view.y - 162)
	_toast.size = Vector2(minf(760, view.x * 0.76), 0)
	_journal_panel.position = Vector2(maxf(22, (view.x - 930) * 0.5), 42)
	_journal_panel.size = Vector2(minf(930, view.x - 44), maxf(280, view.y - 84))
	_frame.clamp_to_view()
	_fit_overlays.call_deferred()


func _fit_overlays() -> void:
	# Wrapped text can report a tall minimum before its first layout pass.
	# Fit again after the containers have received their actual width.
	_chapter.size.y = 0
	_toast.size.y = 0


func _stage_changed(index: int) -> void:
	_release_input_block()
	current_stage = index
	_room = _sequence.stage.get_child(0)
	# Asset-replacement tools stay available when the church is run on its own.
	var playtest := _room.get_node_or_null("PlaytestUI")
	if playtest != null:
		playtest.hide()
	for marker in _markers.values():
		marker.queue_free()
	_markers.clear()
	_points.clear()
	for item in CATALOG.for_stage(index):
		var point := Node3D.new()
		point.name = "Observe_" + item.id
		_room.add_child(point)
		if item.has("node"):
			var source := _room.get_node_or_null(item.node) as Node3D
			if source == null:
				push_error("Missing observation anchor: " + item.node)
				point.queue_free()
				continue
			point.global_position = source.global_position + item.offset
		else:
			point.position = item.point
		_points[item.id] = point
		var marker := _button("◇", focus_entry.bind(item.id))
		marker.name = "Marker_" + item.id
		marker.custom_minimum_size = Vector2(30, 30)
		marker.size = Vector2(30, 30)
		for state in ["normal", "hover", "pressed", "disabled"]:
			var dot := StyleBoxFlat.new()
			dot.bg_color = Color(0.04, 0.035, 0.03, 0.55 if state == "normal" else 0.95)
			dot.border_color = Color("aa926b")
			dot.border_color.a = 0.4 if state == "normal" else 1.0
			dot.set_border_width_all(1)
			dot.set_corner_radius_all(15)
			marker.add_theme_stylebox_override(state, dot)
		marker.tooltip_text = item.object + " · 点击定位观物框"
		marker.add_theme_font_size_override("font_size", 18)
		_ui.add_child(marker)
		_ui.move_child(marker, 0)
		_markers[item.id] = marker
	_chapter_title.text = "%02d / %s" % [index + 1, CATALOG.CHAPTERS[index].title]
	_chapter_subtitle.text = "初 识  /  " + CATALOG.CHAPTERS[index].subtitle
	target_id = ""
	_journal.hide()
	journal_open = false
	_refresh_detail()
	_update_hud()
	_update_input_block()
	_notify(CATALOG.CHAPTERS[index].thought, 8.0)


func _process(delta: float) -> void:
	var switching: bool = _sequence.is_switching
	_ui.visible = not switching
	if switching:
		if not _last_switching:
			_frame.finish_drag()
			_release_input_block()
		_last_switching = true
		return
	_last_switching = false
	if not is_instance_valid(_room):
		return
	if _toast_time > 0:
		_toast_time -= delta
		_toast.visible = _toast_time > 0 and not journal_open
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var best := ""
	var best_distance := INF
	var view := get_viewport().get_visible_rect()
	for id in _points:
		var point: Node3D = _points[id]
		var marker: Button = _markers[id]
		var on_screen := not camera.is_position_behind(point.global_position)
		var screen := camera.unproject_position(point.global_position)
		on_screen = on_screen and view.grow(-22).has_point(screen)
		marker.visible = on_screen and not journal_open
		marker.position = screen - marker.size * 0.5
		marker.modulate.a = 0.94 if lens_active else 0.48
		marker.text = "·" if progress.inspected.has(id) else "◇"
		if lens_active and on_screen and _frame.aperture().has_point(screen):
			var distance := screen.distance_squared_to(_frame.aperture().get_center())
			if distance < best_distance:
				best_distance = distance
				best = id
	if best != target_id:
		target_id = best
		_refresh_detail()
	_frame.aligned = not target_id.is_empty()


func toggle_lens() -> void:
	if _sequence.is_switching or journal_open or _external_input_blocked():
		return
	lens_active = not lens_active
	_frame.visible = lens_active
	_detail.visible = lens_active
	if not lens_active:
		_frame.finish_drag()
		target_id = ""
	elif not progress.summoned:
		progress.summoned = true
		progress.save_progress()
		_notify("观物框回应了你的心念。拖动上沿，让 ◇ 落进框的中央。", 6)
	_refresh_detail()
	_update_hud()
	_update_input_block()


func focus_entry(id: String) -> void:
	if not _points.has(id) or journal_open or _sequence.is_switching or _external_input_blocked():
		return
	if not lens_active:
		toggle_lens()
	var camera := get_viewport().get_camera_3d()
	_frame.position = camera.unproject_position(_points[id].global_position) - _frame.size * 0.5
	_frame.clamp_to_view()
	# The actual target is still chosen by the aperture on the next frame.


func _frame_moved() -> void:
	if progress.frame_moved:
		return
	progress.frame_moved = true
	progress.save_progress()
	_update_hud()
	_notify("你能调动它了。对准物件后按 E，辨认材料的性质。", 5)


func interact() -> void:
	if not lens_active or journal_open or target_id.is_empty() or _sequence.is_switching or _external_input_blocked():
		return
	var item := CATALOG.entry(target_id)
	if not progress.inspected.has(target_id):
		progress.inspect(target_id)
		_notify("辨认出「%s」。%s" % [item.name, "可以收下一份样本。" if item.kind == "material" else "已记入旅人手记。"], 5)
	elif item.kind == "material":
		if progress.collect(target_id):
			_notify("%s × 1  ·  已收进材料袋" % item.name, 4)
	elif target_id == "offering" and progress.can_reflect():
		open_journal("reflection")
	_refresh_detail()
	_update_hud()


func _refresh_detail() -> void:
	_detail.visible = lens_active and not journal_open
	if target_id.is_empty():
		_detail_title.text = "先看清手边之物"
		_detail_tag.text = "观物 / 等待对准"
		_detail_art.hide()
		_detail_body.text = "拖动观物框的上沿，把场景中的 ◇ 放进框内。\n\n也可点击 ◇ 快速定位，再微调观物框。"
		_detail_use.text = "按 E 辨认，再按 E 或点击按钮收下样本。\n按 Tab 翻阅材料与回声。"
		_detail_echo.text = "「先认识材料，再谈改变。」"
		_detail_action.text = "等待物件进入框中"
		_detail_action.disabled = true
		return
	var item := CATALOG.entry(target_id)
	var known := progress.inspected.has(target_id)
	_detail_title.text = item.name if known else item.object
	_detail_tag.text = item.tag if known else "尚未辨认 / 按 E 观察"
	_detail_art.visible = known and item.has("texture")
	if _detail_art.visible:
		_detail_art.texture = load(item.texture)
	_detail_body.text = item.body if known else "观物框在这个物件的边缘停住了。\n\n仔细辨认，了解它由什么构成。"
	_detail_use.text = item.get("use", "这段回声已记入手记。") if known else ""
	_detail_echo.text = "「%s」" % item.echo if known else ""
	_detail_action.disabled = false
	if not known:
		_detail_action.text = "E  辨认"
	elif item.kind == "material":
		_detail_action.text = "已收集  × 1" if progress.samples.has(target_id) else "E  收下样本"
		_detail_action.disabled = progress.samples.has(target_id)
	elif target_id == "offering" and progress.can_reflect() and progress.reflection.is_empty():
		_detail_action.text = "E  写下此刻理解"
	else:
		_detail_action.text = "回声已记入手记"
		_detail_action.disabled = true


func _update_hud() -> void:
	_counter.text = "样本 %d / 6   ·   回声 %d / 3" % [progress.samples.size(), _echo_count()]
	_lens_button.text = "收起观物  Q" if lens_active else "观物  Q"
	_journal_button.text = "手记  Tab"
	if current_stage < 0:
		return
	if not progress.reflection.is_empty():
		_objective.text = "初识已完成。仍可自由观察、补全回声。"
	elif not progress.summoned:
		_objective.text = "按 Q 唤出观物框，看看手边的材料。"
	elif not progress.frame_moved:
		_objective.text = "拖动观物框的上沿，试着调动它。"
	elif progress.chapter_samples(current_stage) < 2:
		var names: Array[String] = []
		for item in CATALOG.for_stage(current_stage):
			if item.kind == "material" and not progress.samples.has(item.id):
				names.append(item.name)
		_objective.text = "辨认并取样：%s  ·  本处 %d / 2" % ["、".join(names), progress.chapter_samples(current_stage)]
	elif current_stage < 2:
		_objective.text = "本处样本已齐。可读一段回声，或前往%s。" % ["回廊" if current_stage == 0 else "教堂"]
	elif progress.samples.size() < 6:
		_objective.text = "回到木屋或回廊，补齐六种材料。"
	elif not progress.inspected.has("offering"):
		_objective.text = "观察祭坛中央的圣器，听听最后的回声。"
	else:
		_objective.text = "按 Tab 翻开手记，写下此刻的理解。"
	_fit_overlays.call_deferred()


func _echo_count() -> int:
	var count := 0
	for id in progress.inspected:
		if CATALOG.entry(id).kind == "echo":
			count += 1
	return count


func _notify(message: String, seconds := 5.0) -> void:
	_toast_text.text = message
	_toast_time = seconds
	_toast.show()
	_toast.size.y = 0
	_fit_overlays.call_deferred()


func toggle_journal() -> void:
	if journal_open:
		journal_open = false
		_journal.hide()
		_frame.visible = lens_active
		_refresh_detail()
		_update_input_block()
	else:
		open_journal()


func open_journal(id := "") -> void:
	if _sequence.is_switching or _external_input_blocked():
		return
	_frame.finish_drag()
	journal_open = true
	_journal.show()
	_toast.hide()
	_frame.hide()
	_detail.hide()
	if not id.is_empty():
		_journal_id = id
	_rebuild_journal()
	_update_input_block()


func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _rebuild_journal() -> void:
	_clear(_journal_list)
	_journal_summary.text = "六种材料，一次初识。  样本 %d / 6  ·  回声 %d / 3  ·  %s" % [progress.samples.size(), _echo_count(), "已留下理解" if not progress.reflection.is_empty() else "尚有未解之处"]
	for index in range(3):
		_journal_list.add_child(_label("%02d / %s" % [index + 1, CATALOG.CHAPTERS[index].title], 12, GOLD))
		for item in CATALOG.for_stage(index):
			var known := progress.inspected.has(item.id)
			var title: String = item.name if known else "未辨认的材料" if item.kind == "material" else "未读的回声"
			if progress.samples.has(item.id):
				title += "  × 1"
			var button := _button(title, _show_journal_entry.bind(item.id))
			_journal_list.add_child(button)
	_journal_list.add_child(_button("此刻的理解", _show_journal_entry.bind("reflection")))
	if _journal_id.is_empty():
		_journal_id = "reflection" if progress.can_reflect() else progress.inspected.back() if not progress.inspected.is_empty() else "wood"
	_show_journal_entry(_journal_id)


func _show_journal_entry(id: String) -> void:
	_journal_id = id
	_clear(_journal_text)
	if id == "reflection":
		_show_reflection()
		return
	var item := CATALOG.entry(id)
	if item.is_empty():
		return
	if not progress.inspected.has(id):
		_journal_text.add_child(_label("尚未写下的一页", 25))
		_journal_text.add_child(_label("%s里，还有一个值得细看的物件：%s。\n\n用观物框对准它，按 E 辨认后，这一页会留下你所见的性质。" % [CATALOG.CHAPTERS[item.stage].subtitle.split(" /")[0], item.object], 17, INK, true))
		return
	_journal_text.add_child(_label(item.name, 27))
	_journal_text.add_child(_label(item.tag, 13, GOLD, true))
	_journal_text.add_child(_label(item.body, 17, INK, true))
	_rule(_journal_text)
	if item.has("use"):
		_journal_text.add_child(_label("材料用途", 13, GOLD))
		_journal_text.add_child(_label(item.use, 16, INK, true))
		_journal_text.add_child(_label("材料袋：%s" % ["样本 × 1" if progress.samples.has(id) else "已辨认，尚未取样"], 14, MUTED))
	_journal_text.add_child(_label("「%s」" % item.echo, 16, GOLD, true))


func _show_reflection() -> void:
	_journal_text.add_child(_label("此刻的理解", 27))
	if not progress.reflection.is_empty():
		_journal_text.add_child(_label("初 识 / 已完成", 13, GOLD))
		_journal_text.add_child(_label(progress.reflection, 21, INK, true))
		_journal_text.add_child(_label("你收起六份微小的样本，仍未替神性下一个定义。\n\n但从这一刻起，木、铜、玻璃、石与蜡，不再只是背景里的物件。", 17, MUTED, true))
		return
	if not progress.can_reflect():
		_journal_text.add_child(_label("先让观察成为自己的经历。", 18, INK, true))
		var needs: Array[String] = []
		if not progress.frame_moved:
			needs.append("拖动一次观物框的上沿")
		if progress.samples.size() < 6:
			needs.append("收齐六种材料样本（%d / 6）" % progress.samples.size())
		if not progress.inspected.has("offering"):
			needs.append("观察教堂祭坛中央的圣器")
		_journal_text.add_child(_label("接下来：\n\n· " + "\n\n· ".join(needs), 16, MUTED, true))
		return
	_journal_text.add_child(_label("木承托，铜守火，彩璃让光显色，石留下温度，蜡以消耗延续微光。\n\n你还无法确定：所谓神性，来自材料本身，还是来自人与它们相处的方式？\n\n此刻，你愿意记下什么？", 17, INK, true))
	for text in ["也许，神性始于理解之后的回应。", "我仍不知道神是什么，但我愿意继续观察。"]:
		var button := _button(text, _finish_reflection.bind(text))
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_journal_text.add_child(button)
	_journal_text.add_child(_label("此刻的理解没有标准答案。", 13, GOLD))


func _finish_reflection(text: String) -> void:
	if progress.set_reflection(text):
		_update_hud()
		_refresh_detail()
		_rebuild_journal()


func _external_input_blocked() -> bool:
	if not is_instance_valid(_room):
		return false
	var player := _room.get_node_or_null("TestPlayer")
	return player != null and player.input_blocked and _blocked_player != player


func blocks_navigation() -> bool:
	return journal_open or _frame.dragging


func _update_input_block() -> void:
	var blocked: bool = journal_open or _frame.dragging
	if not blocked:
		_release_input_block()
		return
	if not is_instance_valid(_room):
		return
	var player := _room.get_node_or_null("TestPlayer")
	if player == null:
		player = _room.get_node_or_null("CabinPlayer")
	if player != null and _blocked_player != player:
		_blocked_player = player
		_previous_player_block = player.input_blocked
		player.input_blocked = true
	var camera := _room.get_node_or_null("Camera3D") as Camera3D
	if camera != null and camera.get_script() != null and _blocked_camera != camera:
		_blocked_camera = camera
		_previous_camera_process = camera.is_processing()
		_previous_camera_input = camera.is_processing_unhandled_input()
		camera.set_process(false)
		camera.set_process_unhandled_input(false)


func _release_input_block() -> void:
	if is_instance_valid(_blocked_player):
		_blocked_player.input_blocked = _previous_player_block
	_blocked_player = null
	if is_instance_valid(_blocked_camera):
		_blocked_camera.set_process(_previous_camera_process)
		_blocked_camera.set_process_unhandled_input(_previous_camera_input)
	_blocked_camera = null


func _input(event: InputEvent) -> void:
	if _sequence == null or _sequence.is_switching:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB:
			toggle_journal()
		elif event.keycode == KEY_ESCAPE:
			if journal_open:
				toggle_journal()
			elif lens_active:
				toggle_lens()
			else:
				return
		elif event.keycode == KEY_Q and not journal_open:
			toggle_lens()
		elif event.keycode == KEY_E and not journal_open:
			interact()
		elif journal_open:
			get_viewport().set_input_as_handled()
			return
		else:
			return
		get_viewport().set_input_as_handled()
