extends ScrollContainer
const EMULATED_DEVICE := -1 # Godot4.2 does not expose the C++ enum to GDScript.
## Drag scrolling also works when a gesture begins on a card or button.
## A drag cancels button activation; a normal tap keeps native button behavior.
var pointer := -2
var start := Vector2.ZERO
var last := Vector2.ZERO
var dragging := false
var blocked_buttons: Dictionary = {}

func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_deadzone = 12

func _inside(point: Vector2) -> bool:
	return is_visible_in_tree() and Rect2(Vector2.ZERO, size).has_point(get_global_transform_with_canvas().affine_inverse() * point)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventScreenTouch:
		if event.pressed and pointer == -2 and _inside(event.position):
			pointer = event.index
			start = event.position
			last = start
		elif not event.pressed and pointer == event.index:
			_release()
	elif event is InputEventScreenDrag and pointer == event.index:
		_drag(event.position)
	elif event.device != EMULATED_DEVICE and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and pointer == -2 and _inside(event.position):
			pointer = -1
			start = event.position
			last = start
		elif not event.pressed and pointer == -1:
			_release()
	elif event.device != EMULATED_DEVICE and event is InputEventMouseMotion and pointer == -1:
		_drag(event.position)

func _drag(point: Vector2) -> void:
	if not dragging and point.distance_to(start) >= 12.0:
		dragging = true
		for button in find_children("*", "BaseButton", true, false):
			blocked_buttons[button] = button.disabled
			button.disabled = true
	if dragging:
		var scale_y: float = maxf(0.01, get_global_transform_with_canvas().get_scale().y)
		scroll_vertical -= roundi((point.y - last.y) / scale_y)
		get_viewport().set_input_as_handled()
	last = point

func _release() -> void:
	if dragging:
		get_viewport().set_input_as_handled()
		call_deferred("_restore_buttons")
	dragging = false
	pointer = -2

func _restore_buttons() -> void:
	for button in blocked_buttons:
		if is_instance_valid(button): button.disabled = blocked_buttons[button]
	blocked_buttons.clear()

func _exit_tree() -> void:
	_restore_buttons()
