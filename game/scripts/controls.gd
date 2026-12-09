class_name PartyControls
extends HBoxContainer

signal emote_requested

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


func _ready() -> void:
	add_theme_constant_override("separation", 20)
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
				Input.vibrate_handheld(15)
		)
		b.button_up.connect(func() -> void: held_buttons &= ~bits[i])
	apply_layout(Profile.data.get("touch_order", [0, 1, 2, 3]))
	if bool(Profile.data["left_handed"]):
		move_child(actions, 0)


func _draw_stick() -> void:
	var center := stick.size * Vector2(0.25, 0.5)
	stick.draw_circle(center, 65, Palette.PANEL)
	stick.draw_arc(center, 65, 0, TAU, 48, Palette.TEAL, 3, true)
	stick.draw_circle(center + axis * 38, 24, Palette.TEAL)


func _input(event: InputEvent) -> void:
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
					Input.vibrate_handheld(15)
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
