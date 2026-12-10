extends Node

@rpc("any_peer", "reliable")
func ping() -> void:
	if not multiplayer.is_server():
		return
	get_tree().root.set_meta("network_probe_ping", true)
	var sender_id := multiplayer.get_remote_sender_id()
	rpc_id(sender_id, "pong")

@rpc("authority", "reliable")
func pong() -> void:
	get_tree().root.set_meta("network_probe_pong", true)
