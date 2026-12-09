class_name DiagnosticsService
extends Node

signal issue_changed(message: String)
const MAX_EVENTS := 4096
var events: Array[String] = []
var latest_issue := ""
var multicast_status := "not available on this platform"
var bridge: Object
var sample_clock := 0.0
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
	append_event("local_ip", str(IP.get_local_addresses()))
	if OS.get_name() == "Android":
		if Engine.has_singleton("BuddyLan"):
			bridge = Engine.get_singleton("BuddyLan")
		else:
			issue(
				"Android LAN helper is missing. Try a room code or local IP; offline play is available."
			)


func append_event(category: String, message: String) -> void:
	events.append("%d [%s] %s" % [Time.get_ticks_msec(), category, message])
	if events.size() > MAX_EVENTS:
		events.pop_front()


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


func _process(delta: float) -> void:
	sample_clock += delta
	if sample_clock < 1.0:
		return
	sample_clock = 0.0
	if bridge != null:
		var status: Variant = native_call("status_json")
		multicast_status = str(status)
		var messages: Variant = native_call("drain_events")
		var parsed: Variant = JSON.parse_string(str(messages))
		if parsed is Array:
			for entry: Variant in parsed:
				if entry is Dictionary and bool(entry.get("error", false)):
					issue(str(entry.get("message", "Android helper failed")))
				else:
					append_event("android", str(entry))
	append_event(
		"sample",
		(
			"FPS=%d multicast=%s local_ip=%s metrics=%s"
			% [
				Engine.get_frames_per_second(),
				multicast_status,
				str(IP.get_local_addresses()),
				JSON.stringify(metrics)
			]
		)
	)


func report_text() -> String:
	var report := (
		"BOMB BUDDIES diagnostics\nUTC: %s\nLocal IP: %s\nMulticast: %s\nFPS: %d\nMetrics: %s\n\n"
		% [
			Time.get_datetime_string_from_system(true),
			str(IP.get_local_addresses()),
			multicast_status,
			Engine.get_frames_per_second(),
			JSON.stringify(metrics)
		]
	)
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
	file.close()
	if OS.get_name() == "Android":
		var result: Variant = native_call("share_logs", [report])
		if result != true:
			issue("Logs saved, but Android sharing failed. See diagnostics for details.")
	append_event("export", ProjectSettings.globalize_path(path))
	return ProjectSettings.globalize_path(path)
