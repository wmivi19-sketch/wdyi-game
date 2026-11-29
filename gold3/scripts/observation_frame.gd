extends Control
## An open centre leaves the original artwork visible and the world clickable.

signal moved
signal drag_changed(active: bool)

var aligned := false:
	set(value):
		if aligned != value:
			aligned = value
			queue_redraw()
var dragging := false
var _start_mouse := Vector2.ZERO
var _start_position := Vector2.ZERO
var _handle: Panel
var caption: Label
var action: Button


func _ready() -> void:
	size = Vector2(230, 174)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_handle = Panel.new()
	_handle.position = Vector2(0, -30)
	_handle.size = Vector2(230, 30)
	_handle.mouse_default_cursor_shape = Control.CURSOR_DRAG
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.065, 0.058, 0.049, 0.94)
	style.border_color = Color("9d8257")
	style.set_border_width_all(1)
	_handle.add_theme_stylebox_override("panel", style)
	_handle.gui_input.connect(_handle_input)
	add_child(_handle)
	caption = Label.new()
	caption.text = "观 物  /  拖动此处"
	caption.position = Vector2(12, 4)
	caption.add_theme_font_size_override("font_size", 13)
	caption.add_theme_color_override("font_color", Color("e1c799"))
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_handle.add_child(caption)


func aperture() -> Rect2:
	return Rect2(global_position + Vector2(14, 14), size - Vector2(28, 28))


func clamp_to_view() -> void:
	var viewport_size := get_viewport_rect().size
	position.x = clampf(position.x, 12, maxf(12, viewport_size.x - size.x - 12))
	position.y = clampf(position.y, 54, maxf(54, viewport_size.y - size.y - 100))


func _handle_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = true
			_start_mouse = _handle.get_global_transform() * event.position
			_start_position = position
			drag_changed.emit(true)
		else:
			finish_drag()
		_handle.accept_event()


func _input(event: InputEvent) -> void:
	if not dragging:
		return
	if event is InputEventMouseMotion:
		position = _start_position + event.position - _start_mouse
		clamp_to_view()
		if position.distance_to(_start_position) > 24:
			moved.emit()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		finish_drag()


func finish_drag() -> void:
	if dragging:
		dragging = false
		drag_changed.emit(false)


func _draw() -> void:
	var ink := Color("f3d49c") if aligned else Color("b09b76")
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.9, 0.75, 0.43, 0.035 if aligned else 0.012))
	draw_rect(Rect2(Vector2.ZERO, size), Color(ink, 0.32), false, 1)
	for corner in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), size]:
		var dx := 1.0 if corner.x == 0 else -1.0
		var dy := 1.0 if corner.y == 0 else -1.0
		draw_line(corner, corner + Vector2(dx * 24, 0), ink, 2, true)
		draw_line(corner, corner + Vector2(0, dy * 24), ink, 2, true)
	var centre := size * 0.5
	draw_line(centre - Vector2(7, 0), centre + Vector2(7, 0), Color(ink, 0.65), 1, true)
	draw_line(centre - Vector2(0, 7), centre + Vector2(0, 7), Color(ink, 0.65), 1, true)
