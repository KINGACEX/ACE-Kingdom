extends Node

signal session_status_changed(message: String)

const DEFAULT_PORT: int = 24560
const MAX_REMOTE_PLAYERS: int = 11

func host() -> bool:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(DEFAULT_PORT, MAX_REMOTE_PLAYERS)
	if error != OK:
		session_status_changed.emit("Could not host LAN session. Error: %s" % error)
		return false
	multiplayer.multiplayer_peer = peer
	session_status_changed.emit("LAN host ready on port %d." % DEFAULT_PORT)
	return true

func join(address: String) -> bool:
	var clean_address := address.strip_edges()
	if clean_address.is_empty():
		session_status_changed.emit("Enter the host device's LAN IP address.")
		return false
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(clean_address, DEFAULT_PORT)
	if error != OK:
		session_status_changed.emit("Could not start connection. Error: %s" % error)
		return false
	multiplayer.multiplayer_peer = peer
	session_status_changed.emit("Connecting to %s:%d..." % [clean_address, DEFAULT_PORT])
	return true

func leave() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	session_status_changed.emit("Session closed.")

func is_online() -> bool:
	return not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)
