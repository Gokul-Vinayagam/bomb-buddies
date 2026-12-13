class_name MenuUI
extends CanvasLayer

signal play_requested(mode: int, arena: int, bots: bool)
signal online_requested(url: String, code: String, servers: Array)
signal host_requested
signal join_requested(address: String)
signal vote_requested(target: int)
signal leave_requested

const MODES: Array[String] = [
	"BOMB ARENA", "HOT BOMB", "CHAINED CLIMB", "WATER RUSH", "SNEAKY SABOTEUR", "TEAM CAPTURE"
]
const ARENAS: Array[String] = ["Candy Island", "Neon Factory", "Pirate Pool"]
const HINTS: Array[String] = [
	"Grab. Throw. BOOM. Last buddy standing wins.",
	"Tag a buddy to pass the ticking trouble.",
	"Stay together. Reach the top. Mind the rope!",
	"The water is rising. Keep climbing!",
	"Fix the party. Find the secret saboteur.",
	"Steal their flag. Bring it home. First to three!"
]
var shell: MarginContainer
var error_banner: Label
var content: VBoxContainer
var mode_select: OptionButton
var arena_select: OptionButton
var bots_toggle: CheckButton
var status: Label
var room_list: VBoxContainer
var start_button: Button
var hud: Label
var timer_label: Label
var debug_label: Label
var message: Label
var backdrop: TextureRect
var gameplay := false
var is_host := false
var mode_index := 0
var arena_index := 0


func _ready() -> void:
	backdrop = TextureRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Palette.NAVY, Palette.PANEL])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2.ZERO
	texture.fill_to = Vector2.ONE
	backdrop.texture = texture
	add_child(backdrop)
	shell = MarginContainer.new()
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.theme = Palette.make_theme()
	add_child(shell)
	for side: String in ["left", "right", "top", "bottom"]:
		shell.add_theme_constant_override("margin_" + side, 24)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	var stack := VBoxContainer.new()
	shell.add_child(stack)
	error_banner = label_at(stack, "", 14)
	error_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_banner.hide()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(content)
	var diagnostic := DiagnosticsService.instance()
	if diagnostic != null:
		diagnostic.issue_changed.connect(show_issue)
		if not diagnostic.latest_issue.is_empty():
			show_issue(diagnostic.latest_issue)
	get_viewport().size_changed.connect(_safe_area)
	_safe_area()
	lobby()


func _safe_area() -> void:
	if OS.get_name() != "Android":
		return
	var margins := Comfort.safe_margins(
		DisplayServer.get_display_safe_area(),
		DisplayServer.screen_get_size(),
		get_viewport().get_visible_rect().size
	)
	for index: int in range(4):
		shell.add_theme_constant_override(
			"margin_" + ["left", "top", "right", "bottom"][index], int(margins[index])
		)


func clear() -> void:
	for child: Node in content.get_children():
		content.remove_child(child)
		child.queue_free()
	gameplay = false
	backdrop.show()
	room_list = null
	status = null


func label_at(parent: Node, text: String, size: int = 22) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.NAVY
	style.set_corner_radius_all(6)
	style.content_margin_left = 6
	style.content_margin_right = 6
	label.add_theme_stylebox_override("normal", style)
	parent.add_child(label)
	return label


func button_at(parent: Node, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(button)
	button.pressed.connect(callback)
	button.button_down.connect(
		func() -> void:
			Comfort.haptic(18)
			button.modulate = Palette.TEAL
	)
	button.button_up.connect(func() -> void: button.modulate = Palette.WHITE)
	return button


func spacer(parent: Node) -> Control:
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(space)
	return space


func lobby(note: String = "") -> void:
	clear()
	var heading := HBoxContainer.new()
	content.add_child(heading)
	var title := label_at(heading, "BOMB BUDDIES", 42)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", Palette.YELLOW)
	button_at(heading, "My buddy", customize).size_flags_horizontal = Control.SIZE_SHRINK_END
	button_at(heading, "Export logs", export_logs).size_flags_horizontal = Control.SIZE_SHRINK_END
	button_at(heading, "Settings", settings).size_flags_horizontal = Control.SIZE_SHRINK_END
	label_at(content, "SMALL BUDDIES. BIG BOOMS.", 18)
	spacer(content)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 32)
	content.add_child(columns)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	label_at(left, str(Profile.data["name"]), 26)
	label_at(left, "Level %d  /  %d coins" % [Profile.level(), int(Profile.data["coins"])], 18)
	label_at(left, "Choose your chaos", 22)
	mode_select = OptionButton.new()
	for title_text: String in MODES:
		mode_select.add_item(title_text)
	mode_select.select(mode_index)
	left.add_child(mode_select)
	var hint := label_at(left, HINTS[mode_index], 16)
	mode_select.item_selected.connect(
		func(index: int) -> void:
			mode_index = index
			hint.text = HINTS[index]
	)
	arena_select = OptionButton.new()
	for title_text: String in ARENAS:
		arena_select.add_item(title_text)
	arena_select.select(arena_index)
	arena_select.item_selected.connect(func(index: int) -> void: arena_index = index)
	left.add_child(arena_select)
	bots_toggle = CheckButton.new()
	bots_toggle.text = "Fill empty slots with bots"
	bots_toggle.button_pressed = true
	left.add_child(bots_toggle)
	start_button = button_at(
		left,
		"PLAY WITH BOTS",
		func() -> void: play_requested.emit(mode_index, arena_index, bots_toggle.button_pressed)
	)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	var host_row := HBoxContainer.new()
	right.add_child(host_row)
	button_at(host_row, "HOST LOCAL ROOM", func() -> void: host_requested.emit())
	button_at(host_row, "ONLINE", online_settings)
	label_at(right, "Nearby rooms · same Wi-Fi or hotspot", 18)
	room_list = VBoxContainer.new()
	right.add_child(room_list)
	var join_row := HBoxContainer.new()
	right.add_child(join_row)
	var address := LineEdit.new()
	address.placeholder_text = "Code or local IP"
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	address.max_length = 45
	join_row.add_child(address)
	button_at(join_row, "JOIN", func() -> void: join_requested.emit(address.text.strip_edges()))
	status = label_at(right, note, 16)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spacer(content)
	var footer := HBoxContainer.new()
	content.add_child(footer)
	var footer_label := label_at(footer, "OFFLINE PARTY / 4–6 buddies / No account", 16)
	footer_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button_at(footer, "HOW TO PLAY", onboarding)
	content.modulate.a = 0
	create_tween().tween_property(
		content, "modulate:a", 1.0, 0.0 if Comfort.enabled("reduced_motion", false) else 0.2
	)


func update_rooms(rooms: Dictionary) -> void:
	if not is_instance_valid(room_list):
		return
	for child: Node in room_list.get_children():
		room_list.remove_child(child)
		child.queue_free()
	for address: String in rooms:
		var info: Dictionary = rooms[address]
		button_at(
			room_list,
			(
				"%s · %d/6 · JOIN"
				% [str(info.get("name", "Party")).left(24), int(info.get("count", 1))]
			),
			func() -> void: join_requested.emit(address)
		)


func settings() -> void:
	clear()
	label_at(content, "MAKE YOURSELF COMFORTABLE", 28)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	var options := VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(options)
	for key: String in ["master", "music", "sfx"]:
		label_at(options, key.capitalize(), 18)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = float(Profile.data[key])
		options.add_child(slider)
		slider.value_changed.connect(
			func(value: float) -> void:
				Profile.data[key] = value
				Profile.save()
		)
	var quality := OptionButton.new()
	for item: String in ["Auto", "Low", "Medium", "High"]:
		quality.add_item(item)
	quality.select(["Auto", "Low", "Medium", "High"].find(str(Profile.data["quality"])))
	options.add_child(quality)
	quality.item_selected.connect(
		func(index: int) -> void:
			Profile.data["quality"] = ["Auto", "Low", "Medium", "High"][index]
			Profile.save()
	)
	var handed := CheckButton.new()
	handed.text = "Swap touch control sides"
	handed.button_pressed = bool(Profile.data["left_handed"])
	options.add_child(handed)
	handed.toggled.connect(
		func(value: bool) -> void:
			Profile.data["left_handed"] = value
			if PartyControls.valid_positions(Profile.data.get("touch_positions", {})):
				for pair: Array in Profile.data["touch_positions"].values():
					pair[0] = 1.0 - float(pair[0])
			Profile.save()
	)
	button_at(content, "Reposition touch buttons", touch_settings)
	for setting: Array in [
		["haptics", "Haptic feedback", true],
		["camera_shake", "Camera shake", true],
		["reduced_motion", "Reduce motion and flashes", false]
	]:
		var toggle := CheckButton.new()
		toggle.text = setting[1]
		toggle.button_pressed = bool(Profile.data.get(setting[0], setting[2]))
		options.add_child(toggle)
		toggle.toggled.connect(
			func(value: bool) -> void:
				Profile.data[setting[0]] = value
				Profile.save()
		)
	button_at(content, "BACK TO PARTY", lobby)


func customize() -> void:
	clear()
	label_at(content, "YOUR ONE-OF-A-KIND BUDDY", 32)
	var rename := LineEdit.new()
	rename.text = str(Profile.data["name"])
	rename.max_length = 24
	content.add_child(rename)
	var color_row := HBoxContainer.new()
	content.add_child(color_row)
	for index: int in range(6):
		var color_button := button_at(
			color_row,
			Palette.MARKERS[index],
			func() -> void:
				Profile.data["color"] = index
				Profile.save()
		)
		color_button.add_theme_color_override("font_color", Palette.WHITE)
	var feedback := label_at(
		content,
		"Coins: %d · Equip an item or unlock it with earned coins." % int(Profile.data["coins"]),
		18
	)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	var catalog := GridContainer.new()
	catalog.columns = 2
	catalog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(catalog)
	for item: Dictionary in CosmeticCatalog.ITEMS:
		var owned := CosmeticCatalog.owned(Profile.data, item)
		var equipped := int(Profile.data.get(item["kind"], 0)) == int(item["value"])
		button_at(
			catalog,
			(
				str(item["name"])
				+ (
					" · Equipped"
					if equipped
					else (" · Owned" if owned else " · %d coins" % int(item["price"]))
				)
			),
			func() -> void:
				Profile.data["name"] = rename.text.strip_edges().left(24)
				var result := CosmeticCatalog.equip(Profile.data, item["id"])
				Profile.save()
				feedback.text = "%s · %d coins" % [result, int(Profile.data["coins"])]
		)
	spacer(content)
	button_at(
		content,
		"LOOKING GOOD",
		func() -> void:
			if not rename.text.strip_edges().is_empty():
				Profile.data["name"] = rename.text.strip_edges()
			Profile.save()
			lobby()
	)


func match_hud(mode: int) -> void:
	clear()
	gameplay = true
	backdrop.hide()
	var top := HBoxContainer.new()
	content.add_child(top)
	hud = label_at(top, MODES[mode], 24)
	hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timer_label = label_at(top, "90", 28)
	button_at(top, "Export logs", export_logs).size_flags_horizontal = Control.SIZE_SHRINK_END
	button_at(top, "LEAVE", func() -> void: leave_requested.emit()).size_flags_horizontal = (
		Control.SIZE_SHRINK_END
	)
	message = label_at(content, HINTS[mode], 18)
	debug_label = label_at(content, "", 14)


func results(text: String, won: bool) -> void:
	clear()
	backdrop.hide()
	spacer(content)
	label_at(content, "PARTY COMPLETE!" if won else "WHAT A BLAST!", 42)
	label_at(content, text, 26)
	label_at(content, "+%d XP  ·  +%d coins" % [100 if won else 40, 30 if won else 10], 22)
	button_at(content, "BACK TO LOBBY", func() -> void: leave_requested.emit())
	spacer(content)


func show_vote(count: int) -> void:
	var panel := VBoxContainer.new()
	panel.name = "Voting"
	label_at(panel, "WHO CAUSED THAT BOOM? · Vote once", 18)
	var row := HBoxContainer.new()
	panel.add_child(row)
	for slot: int in range(count):
		button_at(
			row,
			"Buddy " + Palette.MARKERS[slot],
			func() -> void:
				vote_requested.emit(slot)
				panel.hide()
		)
	content.add_child(panel)
	content.move_child(panel, 3)


func hide_vote() -> void:
	var panel := content.get_node_or_null("Voting")
	if panel != null:
		content.remove_child(panel)
		panel.queue_free()


func emote_menu(callback: Callable) -> void:
	if has_node("EmoteMenu"):
		return
	var center := CenterContainer.new()
	center.name = "EmoteMenu"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.theme = shell.theme
	add_child(center)
	var grid := GridContainer.new()
	grid.columns = 3
	center.add_child(grid)
	var positions: Array[int] = [7, 4, 0, 6, -1, 1, 5, 3, 2]
	for index: int in positions:
		if index == -1:
			button_at(grid, "CLOSE", func() -> void: center.queue_free())
		else:
			button_at(
				grid,
				Feel.EMOTES[index],
				func() -> void:
					callback.call(index)
					center.queue_free()
			)


func show_issue(text: String) -> void:
	error_banner.text = text
	error_banner.show()


func export_logs() -> void:
	var service := DiagnosticsService.instance()
	if service == null:
		show_issue("Diagnostics service is unavailable.")
		return
	var path := service.export_logs()
	if not path.is_empty():
		show_issue(
			(
				"Logs saved. "
				+ (
					"Choose an app to share them."
					if OS.get_name() == "Android" and service.latest_issue.is_empty()
					else path
				)
			)
		)


func touch_settings() -> void:
	clear()
	label_at(content, "DRAG YOUR TOUCH CONTROLS", 28)
	label_at(
		content,
		"Drag any button or joystick. Positions save automatically. Overlaps snap back.",
		18
	)
	var preview := PartyControls.new()
	preview.editing = true
	content.add_child(preview)
	preview.use_positions(Profile.data.get("touch_positions", PartyControls.DEFAULT_POSITIONS))
	preview.layout_changed.connect(
		func(layout: Dictionary) -> void:
			Profile.data["touch_positions"] = layout
			if not Profile.save():
				show_issue("Could not save your touch layout. Check free storage.")
	)
	button_at(
		content,
		"Reset positions",
		func() -> void:
			Profile.data.erase("touch_positions")
			Profile.data["touch_order"] = [0, 1, 2, 3]
			Profile.save()
			touch_settings()
	)
	button_at(content, "BACK", settings)


func onboarding() -> void:
	clear()
	label_at(content, "GET YOUR PARTY STARTED", 30)
	for line: String in [
		"1. Enable one phone's hotspot. Connect the other phones to it. Internet is not needed.",
		"2. One buddy taps HOST LOCAL ROOM. Others tap a nearby room or enter its code/IP.",
		"3. With 4–6 buddies connected, turn off bots for a human-only match. The host starts.",
		"Move with the joystick. Jump gaps, grab bombs/tasks and throw. Drag your controls in Settings.",
		"Chained Climb: gather on each platform before advancing. Every buddy must land at the summit.",
		"Repairs: match wiring labels or sort fuses from 1 to 6. Wait for host confirmation.",
		"No response? Check Wi-Fi IP, VPN and hotspot isolation. Export logs for help."
	]:
		var instruction := label_at(content, line, 18)
		instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spacer(content)
	button_at(
		content,
		"LET'S PLAY",
		func() -> void:
			Profile.data["onboarded"] = true
			Profile.save()
			lobby()
	)


func online_settings() -> void:
	clear()
	label_at(content, "ONLINE PARTY · configurable service", 28)
	label_at(content, "No public service is configured. Enter your operator's WSS endpoint.", 16)
	var endpoint := LineEdit.new()
	endpoint.placeholder_text = "wss://your-signaling-host"
	content.add_child(endpoint)
	var code := LineEdit.new()
	code.placeholder_text = "8-character invite code (blank to create)"
	code.max_length = 8
	content.add_child(code)
	var ice_json := LineEdit.new()
	ice_json.placeholder_text = "ICE servers JSON array; optional for local testing"
	ice_json.secret = true
	content.add_child(ice_json)
	var feedback := label_at(
		content, "TURN credentials stay in memory; never paste a server secret.", 16
	)
	button_at(
		content,
		"CONNECT ONLINE",
		func() -> void:
			var parser := JSON.new()
			var text := ice_json.text if not ice_json.text.is_empty() else "[]"
			if parser.parse(text) != OK or not parser.data is Array:
				feedback.text = "ICE settings must be a JSON array of server dictionaries."
				return
			var servers: Array = parser.data
			for server: Variant in servers:
				if not server is Dictionary or not server.has("urls"):
					feedback.text = "Each ICE server needs urls and optional username/credential."
					return
			var url := endpoint.text.strip_edges()
			var invite := code.text.strip_edges()
			lobby()
			online_requested.emit(url, invite, servers)
	)
	button_at(content, "BACK", lobby)
