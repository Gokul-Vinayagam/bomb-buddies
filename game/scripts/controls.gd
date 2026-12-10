class_name PartyControls
extends Container

signal emote_requested
signal layout_changed(layout: Dictionary)

const DEFAULT_POSITIONS := {
	"0": [0.02, 1.0], "1": [0.72, 0.65], "2": [1.0, 0.65], "3": [0.72, 1.0], "4": [1.0, 1.0]
}

var axis := Vector2.ZERO
var held_buttons := 0
var stick: Control
var finger := -1
var origin := Vector2.ZERO
var tip := Vector2.ZERO
var emote_index := 0
var action_buttons: Array[Button] = []
var action_fingers: Dictionary = {}
var action_grid: GridContainer
var editing := false
var positions: Dictionary = {}
var edit_index := -1
var edit_pointer := -1
var edit_start: Array = []
var edit_offset := Vector2.ZERO


func _ready() -> void:
	custom_minimum_size = Vector2(480, 250)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	stick = Control.new()
	stick.custom_minimum_size = Vector2(180, 170)
	stick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stick)
	stick.draw.connect(_draw_stick)
	var actions := GridContainer.new()
	action_grid = actions
	actions.columns = 2
	add_child(actions)
	var labels: Array[String] = ["JUMP", "THROW", "GRAB / TASK", "EMOTE"]
	var bits: Array[int] = [Motion.JUMP_BIT, Motion.THROW_BIT, Motion.GRAB_BIT, Motion.EMOTE_BIT]
	for i: int in range(4):
		var b := Button.new()
		b.text = labels[i]
		b.custom_minimum_size = Vector2(130, 64)
		actions.add_child(b)
		action_buttons.append(b)
		b.button_down.connect(
			func() -> void:
				if i == 3:
					emote_requested.emit()
				else:
					held_buttons |= bits[i]
				Comfort.haptic(15)
		)
		b.button_up.connect(func() -> void: held_buttons &= ~bits[i])
	apply_layout(Profile.data.get("touch_order", [0, 1, 2, 3]))
	if bool(Profile.data["left_handed"]):
		move_child(actions, 0)
	if valid_positions(Profile.data.get("touch_positions", {})):
		use_positions(Profile.data["touch_positions"])
	queue_sort()


func _draw_stick() -> void:
	var center := stick.size * 0.5
	stick.draw_circle(center, 65, Palette.PANEL)
	stick.draw_arc(center, 65, 0, TAU, 48, Palette.TEAL, 3, true)
	stick.draw_circle(center + axis * 38, 24, Palette.TEAL)


func _input(event: InputEvent) -> void:
	if editing:
		edit_event(event)
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			for index: int in range(action_buttons.size()):
				if action_buttons[index].get_global_rect().has_point(touch.position):
					if index == 3:
						emote_requested.emit()
					else:
						action_fingers[touch.index] = [
							Motion.JUMP_BIT, Motion.THROW_BIT, Motion.GRAB_BIT
						][index]
					Comfort.haptic(15)
					get_viewport().set_input_as_handled()
					return
		else:
			action_fingers.erase(touch.index)
		if touch.pressed and finger == -1 and stick.get_global_rect().has_point(touch.position):
			finger = touch.index
			origin = touch.position
		elif not touch.pressed and touch.index == finger:
			finger = -1
			axis = Vector2.ZERO
	if event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == finger:
			axis = ((drag.position - origin) / 60).limit_length()
	stick.queue_redraw()


func sample() -> int:
	var direction := axis
	var bits := held_buttons
	for value: int in action_fingers.values():
		bits |= value
	direction += Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	)
	direction += (
		Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		if not Input.get_connected_joypads().is_empty()
		else Vector2.ZERO
	)
	if direction.length() < 0.15:
		direction = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0, JOY_BUTTON_A):
		bits |= Motion.JUMP_BIT
	if Input.is_physical_key_pressed(KEY_F) or Input.is_joy_button_pressed(0, JOY_BUTTON_X):
		bits |= Motion.THROW_BIT
	if Input.is_physical_key_pressed(KEY_E) or Input.is_joy_button_pressed(0, JOY_BUTTON_B):
		bits |= Motion.GRAB_BIT
	if Input.is_physical_key_pressed(KEY_Q):
		bits |= Motion.EMOTE_BIT
	return Motion.pack(direction.limit_length(), bits)


func apply_layout(order: Array) -> void:
	var valid := order.size() == 4
	for index: int in range(4):
		valid = valid and order.count(index) == 1
	if not valid:
		return
	for position_index: int in range(4):
		action_grid.move_child(action_buttons[int(order[position_index])], position_index)


static func valid_positions(value: Variant) -> bool:
	if not value is Dictionary or value.size() != 5:
		return false
	for index: int in range(5):
		var pair: Variant = value.get(str(index))
		if not pair is Array or pair.size() != 2:
			return false
		for coordinate: Variant in pair:
			if not (coordinate is float or coordinate is int) or not is_finite(float(coordinate)):
				return false
	return true


func use_positions(value: Dictionary) -> void:
	positions = (
		value.duplicate(true) if valid_positions(value) else DEFAULT_POSITIONS.duplicate(true)
	)
	for button: Button in action_buttons:
		if button.get_parent() != self:
			button.reparent(self)
	action_grid.hide()
	queue_sort()


func controls_list() -> Array[Control]:
	var result: Array[Control] = [stick]
	for button: Button in action_buttons:
		result.append(button)
	return result


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		reset_input()
	if what != NOTIFICATION_SORT_CHILDREN or not is_instance_valid(stick):
		return
	if positions.is_empty():
		var left_handed := bool(Profile.data["left_handed"])
		var grid_size := action_grid.get_combined_minimum_size()
		fit_child_in_rect(
			stick,
			Rect2(Vector2(size.x - 180 if left_handed else 0, size.y - 170), Vector2(180, 170))
		)
		fit_child_in_rect(
			action_grid,
			Rect2(
				Vector2(0 if left_handed else size.x - grid_size.x, size.y - grid_size.y), grid_size
			)
		)
	else:
		var items := controls_list()
		for index: int in range(items.size()):
			var item_size := items[index].get_combined_minimum_size().max(
				Vector2(180, 170) if index == 0 else Vector2(130, 64)
			)
			var pair: Array = positions[str(index)]
			var fraction := Vector2(float(pair[0]), float(pair[1])).clamp(Vector2.ZERO, Vector2.ONE)
			fit_child_in_rect(
				items[index], Rect2((size - item_size).max(Vector2.ZERO) * fraction, item_size)
			)
	stick.queue_redraw()


func reset_input() -> void:
	axis = Vector2.ZERO
	finger = -1
	held_buttons = 0
	action_fingers.clear()


func move_control(index: int, local_position: Vector2) -> void:
	var item := controls_list()[index]
	var extent := (size - item.size).max(Vector2.ONE)
	var fraction := (local_position / extent).clamp(Vector2.ZERO, Vector2.ONE)
	positions[str(index)] = [fraction.x, fraction.y]
	queue_sort()


func edit_event(event: InputEvent) -> void:
	var point := Vector2.ZERO
	var pressed := false
	var released := false
	var dragging := false
	var pointer := -1
	if event is InputEventScreenTouch:
		point = event.position
		pressed = event.pressed
		released = not event.pressed
		pointer = event.index
	elif event is InputEventScreenDrag:
		point = event.position
		dragging = true
		pointer = event.index
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		point = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseMotion:
		point = event.position
		dragging = true
	else:
		return
	if pressed and edit_index < 0:
		var items := controls_list()
		for index: int in range(items.size()):
			if items[index].get_global_rect().has_point(point):
				edit_index = index
				edit_pointer = pointer
				edit_offset = point - items[index].global_position
				edit_start = positions[str(index)].duplicate()
				get_viewport().set_input_as_handled()
				break
	elif edit_index >= 0 and pointer == edit_pointer:
		if dragging:
			move_control(edit_index, point - global_position - edit_offset)
		if released:
			var item := controls_list()[edit_index]
			for other: Control in controls_list():
				if other != item and item.get_rect().grow(4).intersects(other.get_rect()):
					positions[str(edit_index)] = edit_start
					queue_sort()
					break
			layout_changed.emit(positions.duplicate(true))
			edit_index = -1
		get_viewport().set_input_as_handled()
