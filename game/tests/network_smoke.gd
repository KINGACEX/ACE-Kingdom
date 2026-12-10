extends SceneTree

const TEST_PORT: int = 24561
var role: String = ""
var connection_seen: bool = false

func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if not arguments.is_empty():
		role = arguments[0]
	call_deferred("_run_test")

func _run_test() -> void:
	var api: MultiplayerAPI = root.multiplayer
	var peer := ENetMultiplayerPeer.new()

	if role == "server":
		api.peer_connected.connect(_on_peer_connected)
		var error := peer.create_server(TEST_PORT, 1)
		if error != OK:
			push_error("ENet smoke server failed to start: %s" % error)
			quit(1)
			return
		api.multiplayer_peer = peer
		await create_timer(5.0).timeout
		if not connection_seen:
			push_error("ENet smoke server did not observe a client connection.")
			quit(1)
			return
		api.multiplayer_peer = OfflineMultiplayerPeer.new()
		quit(0)
		return

	if role == "client":
		api.connected_to_server.connect(_on_connected_to_server)
		api.connection_failed.connect(_on_connection_failed)
		var error := peer.create_client("127.0.0.1", TEST_PORT)
		if error != OK:
			push_error("ENet smoke client failed to start: %s" % error)
			quit(1)
			return
		api.multiplayer_peer = peer
		await create_timer(4.0).timeout
		if not connection_seen:
			push_error("ENet smoke client did not connect to the local server.")
			quit(1)
			return
		api.multiplayer_peer = OfflineMultiplayerPeer.new()
		quit(0)
		return

	push_error("Expected test role argument: server or client.")
	quit(2)

func _on_peer_connected(_peer_id: int) -> void:
	connection_seen = true

func _on_connected_to_server() -> void:
	connection_seen = true

func _on_connection_failed() -> void:
	connection_seen = false
