class_name DiagnosticsService
extends Node

signal issue_changed(message: String)
const MAX_EVENTS := 4096
var events: Array[String] = []
var event_characters := 0
var latest_issue := ""
var multicast_status := "not available on this platform"
var bridge: Object
var sample_clock := 0.0
var frame_times: Array[float] = []
var performance_sample: Dictionary = {}
var native_status: Dictionary = {"state": "unavailable on this platform"}
var local_interfaces: Array[Dictionary] = []
var interface_clock := 5.0
var metrics: Dictionary = {"ping_ms": 0.0, "jitter_ms": 0.0, "snapshot_loss_percent": 0.0}


static func instance() -> DiagnosticsService:
	return Engine.get_main_loop().root.get_node_or_null("Diagnostics") as DiagnosticsService


static func record(category: String, message: String) -> void:
	var service := instance()
	if service != null:
		service.append_event(category, message)


func _ready() -> void:
	append_event(
		"device",
		(
			"%s / %s / Godot %s"
			% [OS.get_name(), OS.get_model_name(), Engine.get_version_info()["string"]]
		)
	)
	local_interfaces = interfaces()
	append_event("local_ip", str(local_interfaces))
	if OS.get_name() == "Android":
		if Engine.has_singleton("BuddyLan"):
			bridge = Engine.get_singleton("BuddyLan")
		else:
			issue(
				"Android LAN helper is missing. Try a room code or local IP; offline play is available."
			)


func append_event(category: String, message: String) -> void:
	events.append("%d [%s] %s" % [Time.get_ticks_msec(), category.left(48), message.left(2048)])
	event_characters += events.back().length()
	while events.size() > MAX_EVENTS or event_characters > 180000:
		event_characters -= events.pop_front().length()


func issue(message: String) -> void:
	append_event("ERROR", message)
	latest_issue = message
	issue_changed.emit(message)


func native_call(method: String, arguments: Array = []) -> Variant:
	if bridge == null or not bridge.has_method(method):
		if OS.get_name() == "Android" or bridge != null:
			issue("Android helper cannot %s. Offline play remains available." % method)
		return null
	return bridge.callv(method, arguments)


static func interfaces() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for adapter: Dictionary in IP.get_local_interfaces():
		for address: String in adapter.get("addresses", []):
			if address.count(".") == 3 and not address.begins_with("127."):
				result.append({"interface": str(adapter.get("name", "unknown")), "ipv4": address})
	return result


func accept_native_status(raw: Variant) -> void:
	var parser := JSON.new()
	var parse_error := parser.parse(str(raw))
	var parsed: Variant = parser.data if parse_error == OK else null
	if not parsed is Dictionary:
		issue("Android status response is invalid. Restart the game and export logs if it repeats.")
		return
	native_status = parsed
	multicast_status = str(parsed.get("multicast_lock_held", "unavailable"))


func sample_frame(delta: float) -> void:
	if delta > 0 and is_finite(delta):
		frame_times.append(delta * 1000.0)
		if frame_times.size() > 600:
			frame_times.pop_front()


func summarize_frames() -> Dictionary:
	if frame_times.is_empty():
		return {"frame_time_ms": "unavailable: no frames sampled"}
	frame_times.sort()
	var total := 0.0
	for value: float in frame_times:
		total += value
	var result := {
		"frame_mean_ms": total / frame_times.size(),
		"frame_p95_ms":
		frame_times[mini(frame_times.size() - 1, ceili(frame_times.size() * 0.95) - 1)],
		"frame_max_ms": frame_times.back(),
		"frame_samples": frame_times.size(),
		"static_memory_mib": OS.get_static_memory_usage() / 1048576.0,
		"configured_renderer": ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		"gpu_time_ms": "unavailable: requires supported external profiler"
	}
	frame_times.clear()
	return result


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED]:
		append_event(
			"lifecycle", "paused" if what == NOTIFICATION_APPLICATION_PAUSED else "resumed"
		)
		frame_times.clear()
		sample_clock = 0.0
		interface_clock = 5.0


func _process(delta: float) -> void:
	sample_frame(delta)
	sample_clock += delta
	interface_clock += delta
	if sample_clock < 1.0:
		return
	sample_clock = 0.0
	performance_sample = summarize_frames()
	if interface_clock >= 5.0:
		interface_clock = 0.0
		local_interfaces = interfaces()
	if bridge != null:
		accept_native_status(native_call("status_json"))
		var parser := JSON.new()
		var parse_error := parser.parse(str(native_call("drain_events")))
		var parsed: Variant = parser.data if parse_error == OK else null
		if parsed is Array:
			for entry: Variant in parsed.slice(0, 128):
				if entry is Dictionary and bool(entry.get("error", false)):
					issue(
						str(entry.get("message", "Android helper failed; restart and export logs."))
					)
				else:
					append_event("android", str(entry))
		else:
			issue("Android event response is invalid. Restart the game to restore diagnostics.")
	append_event(
		"sample",
		(
			"FPS=%d performance=%s metrics=%s"
			% [
				Engine.get_frames_per_second(),
				JSON.stringify(performance_sample),
				JSON.stringify(metrics)
			]
		)
	)
	append_event("network_device", JSON.stringify(native_status))


func report_text() -> String:
	var report := (
		"BOMB BUDDIES diagnostics\nUTC: %s\nLocal IP: %s\nMulticast: %s\nFPS: %d\nMetrics: %s\n\n"
		% [
			Time.get_datetime_string_from_system(true),
			str(local_interfaces),
			multicast_status,
			Engine.get_frames_per_second(),
			JSON.stringify(metrics)
		]
	)
	report += (
		"Game version: %s\nDevice: %s / %s\nAndroid/device status: %s\nPerformance: %s\n"
		% [
			ProjectSettings.get_setting("application/config/version", "unknown"),
			OS.get_model_name(),
			OS.get_name(),
			JSON.stringify(native_status),
			JSON.stringify(performance_sample)
		]
	)
	report += "Privacy: no SSID/BSSID/MAC, serial, account or location collected.\n"
	report += "Local IP/interface information is included for LAN diagnosis.\n"
	report += "Snapshot loss is a sequence-gap estimate, not measured radio packet loss.\n"
	report += "\n".join(events)
	var engine_log := FileAccess.open("user://logs/bomb-buddies.log", FileAccess.READ)
	if engine_log != null:
		report += "\n\nENGINE LOG (last 64 KiB)\n"
		engine_log.seek(maxi(0, engine_log.get_length() - 65536))
		if engine_log.get_position() > 0:
			engine_log.get_line()
		report += engine_log.get_buffer(65536).get_string_from_utf8()
	return report


func export_logs() -> String:
	var directory := "user://exports"
	var error := DirAccess.make_dir_recursive_absolute(directory)
	if error != OK:
		issue("Cannot create the log folder (%d)." % error)
		return ""
	var path := directory + "/BombBuddies-%d.txt" % Time.get_unix_time_from_system()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		issue("Cannot write logs (%d)." % FileAccess.get_open_error())
		return ""
	var report := report_text()
	file.store_string(report)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		issue("Could not finish writing logs (%d). Check free storage and retry." % write_error)
		return ""
	if OS.get_name() == "Android":
		var result: Variant = native_call("share_logs", [report])
		if result != true:
			issue("Logs saved, but Android sharing failed. See diagnostics for details.")
	append_event("export", ProjectSettings.globalize_path(path))
	return ProjectSettings.globalize_path(path)
