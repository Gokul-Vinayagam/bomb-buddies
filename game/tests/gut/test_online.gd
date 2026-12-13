extends GutTest


func test_online_rejects_cleartext_and_malformed_identity() -> void:
	var transport := OnlineTransport.new()
	add_child_autofree(transport)
	assert_eq(transport.open("ws://public.example:9080", "", []), ERR_INVALID_PARAMETER)
	var failures: Array[String] = []
	transport.failed.connect(func(message: String) -> void: failures.append(message))
	transport.hosting = true
	transport.handle({"type": "ready", "id": 2, "code": "ABCDEFGH"})
	assert_eq(failures.size(), 1)
	assert_false(transport.started)


func test_online_unknown_peer_and_cleanup() -> void:
	var transport := OnlineTransport.new()
	add_child_autofree(transport)
	var failures: Array[String] = []
	transport.failed.connect(func(message: String) -> void: failures.append(message))
	transport.handle({"type": "ice", "from": 500, "candidate": "bad"})
	assert_eq(failures.size(), 1)
	transport.stop()
	assert_true(transport.connections.is_empty())
	assert_true(transport.ages.is_empty())


func test_cleartext_endpoint_cannot_hide_remote_authority() -> void:
	assert_false(OnlineTransport.valid_endpoint("ws://127.0.0.1:9080@remote.example"))
	assert_false(OnlineTransport.valid_endpoint("ws://127.0.0.1:99999"))
	assert_false(OnlineTransport.valid_endpoint("wss://"))
	assert_true(OnlineTransport.valid_endpoint("ws://127.0.0.1:9080"))
	assert_true(OnlineTransport.valid_endpoint("wss://signal.example/rooms"))
