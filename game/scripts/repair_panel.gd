class_name RepairPanel
extends MarginContainer

signal closed
var station := 1
var progress := 0
var pending_bits := 0
var pulse_ticks := 0
var waiting := 0.0
var feedback: Label
var choices: Array[Button] = []
var wires: Array[Label] = []
var timing: Label


func build(which: int, initial: int) -> void:
	station = which
	progress = initial
	theme = Palette.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		add_theme_constant_override("margin_" + side, 36)
	if OS.get_name() == "Android":
		var safe := Comfort.safe_margins(
			DisplayServer.get_display_safe_area(),
			DisplayServer.screen_get_size(),
			get_viewport_rect().size
		)
		for index: int in range(4):
			add_theme_constant_override(
				"margin_" + ["left", "top", "right", "bottom"][index], int(safe[index])
			)
	var panel := PanelContainer.new()
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Palette.PANEL
	panel_style.set_corner_radius_all(16)
	panel_style.border_color = Palette.TEAL
	panel_style.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)
	var padding := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		padding.add_theme_constant_override("margin_" + side, 18)
	panel.add_child(padding)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	padding.add_child(column)
	var title := Label.new()
	title.text = ["TIMING REPAIR", "WIRING BENCH", "FUSE SORTER"][station]
	title.add_theme_font_size_override("font_size", 28)
	column.add_child(title)
	feedback = Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(feedback)
	if station == 1:
		for index: int in range(4):
			var wire := Label.new()
			wire.text = (
				"Signal %d [%s] → %s"
				% [
					index + 1,
					["Circle", "Triangle", "Circle", "Square"][index],
					"connected" if index < progress else "select its matching bus"
				]
			)
			wire.add_theme_color_override(
				"font_color", Palette.TEAL if index < progress else Palette.WHITE
			)
			column.add_child(wire)
			wires.append(wire)
		var row := HBoxContainer.new()
		column.add_child(row)
		for index: int in range(3):
			choice(
				row,
				["Circle bus", "Triangle bus", "Square bus"][index],
				Motion.EMOTE_BIT | [Motion.GRAB_BIT, Motion.THROW_BIT, Motion.JUMP_BIT][index]
			)
	elif station == 2:
		var instruction := Label.new()
		instruction.text = "Place fuses in ascending order: 1 → 2 → 3 → 4 → 5 → 6"
		instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(instruction)
		var grid := GridContainer.new()
		grid.columns = 3
		column.add_child(grid)
		for number: int in [4, 1, 6, 3, 5, 2]:
			choice(grid, "Fuse %d" % number, Motion.EMOTE_BIT | (number << 16))
	else:
		timing = Label.new()
		column.add_child(timing)
		choice(column, "LOCK TIMING", Motion.GRAB_BIT)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(space)
	var back := Button.new()
	back.text = "RETURN TO GAME"
	back.custom_minimum_size.y = 52
	column.add_child(back)
	back.pressed.connect(
		func() -> void:
			closed.emit()
			queue_free()
	)
	acknowledge(progress)


func choice(parent: Node, text: String, bits: int) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(150, 58)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(button)
	choices.append(button)
	button.pressed.connect(
		func() -> void:
			if waiting > 0:
				return
			pending_bits = bits
			pulse_ticks = 2
			waiting = 1.5
			feedback.text = "Checking with the host…"
			for item: Button in choices:
				item.disabled = true
	)


func sample() -> int:
	if pulse_ticks <= 0:
		return 0
	pulse_ticks -= 1
	return pending_bits


func acknowledge(step: int, completed: bool = false, finished: bool = false) -> void:
	var previous := progress
	progress = step
	waiting = 0.0
	feedback.text = (
		"Host confirmed: %d/%d. %s"
		% [
			progress,
			RepairTask.GOALS[station],
			(
				"Try again from the first connection/fuse."
				if progress < previous
				else "Choose the next item."
			)
		]
	)
	if completed:
		feedback.text = (
			"Repair complete! "
			+ ("This station is finished." if finished else "Next circuit is ready.")
		)
	for button: Button in choices:
		button.disabled = finished
	for index: int in range(wires.size()):
		wires[index].text = (
			"Signal %d [%s] → %s"
			% [
				index + 1,
				["Circle", "Triangle", "Circle", "Square"][index],
				"connected" if index < progress else "select its matching bus"
			]
		)
		wires[index].add_theme_color_override(
			"font_color", Palette.TEAL if index < progress else Palette.WHITE
		)


func _process(delta: float) -> void:
	if waiting > 0:
		waiting -= delta
		if waiting <= 0:
			feedback.text = "No confirmation yet. Check the connection, then retry."
			for button: Button in choices:
				button.disabled = false


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.NAVY)
