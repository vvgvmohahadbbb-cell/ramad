extends Node

## Online client for the RAMAD relay (docs/ONLINE.md).
## Autoloaded as "Net". Owns one WebSocketPeer, dispatches typed signals, and
## never simulates anything: the host does that.

signal connected()
signal welcomed(data: Dictionary)
signal peer_joined(id: String, display_name: String)
signal peer_left(id: String)
signal host_left()
signal net_error(code: String, message: String)
signal peer_message(from_id: String, message: Dictionary)
signal disconnected()

const SERVER_HTTP := "https://ramad-online.donya-block.workers.dev"
const SERVER_WS := "wss://ramad-online.donya-block.workers.dev"
const PROTOCOL_VERSION := 1

var socket: WebSocketPeer = null
var room_code := ""
var my_id := ""
var is_host := false
var players: Array = []
var _http: HTTPRequest = null
var _pending_join := ""
var _pending_join_msg: Dictionary = {}
var _state := "idle"


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.request_completed.connect(_on_room_created)
	add_child(_http)


func create_room(display_name: String) -> void:
	_state = "creating"
	_pending_join = display_name
	var err := _http.request(SERVER_HTTP + "/room", ["content-type: application/json"], HTTPClient.METHOD_POST, "{}")
	if err != OK:
		net_error.emit("http", "تعذّر إنشاء الغرفة")


func _on_room_created(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if code != 200:
		net_error.emit("quota", "الخادم رفض إنشاء غرفة (%d)" % code)
		_state = "idle"
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("code"):
		net_error.emit("http", "رد غير متوقع من الخادم")
		_state = "idle"
		return
	join_room(String(parsed["code"]), _pending_join)


func join_room(code: String, display_name: String) -> void:
	room_code = code.to_upper()
	socket = WebSocketPeer.new()
	var url := "%s/ws?room=%s" % [SERVER_WS, room_code]
	var err := socket.connect_to_url(url)
	if err != OK:
		net_error.emit("socket", "تعذّر الاتصال بالخادم")
		return
	_state = "connecting"
	_pending_join_msg = {"t": "join", "v": PROTOCOL_VERSION, "n": display_name}


func send(message: Dictionary) -> void:
	if socket != null and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify(message))


func close() -> void:
	if socket != null:
		socket.close()
	socket = null
	_state = "idle"
	my_id = ""
	is_host = false
	players.clear()


func _process(_delta: float) -> void:
	if socket == null:
		return
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_CONNECTING:
		return
	if state == WebSocketPeer.STATE_OPEN:
		if _state == "connecting":
			_state = "open"
			if not _pending_join_msg.is_empty():
				send(_pending_join_msg)
				_pending_join_msg = {}
			connected.emit()
		while socket.get_available_packet_count() > 0:
			_handle_packet(socket.get_packet().get_string_from_utf8())
	elif state == WebSocketPeer.STATE_CLOSED:
		var was_open := _state != "idle"
		socket = null
		_state = "idle"
		if was_open:
			disconnected.emit()


func _handle_packet(text: String) -> void:
	var msg = JSON.parse_string(text)
	if typeof(msg) != TYPE_DICTIONARY:
		return
	match String(msg.get("t", "")):
		"hello":
			pass
		"welcome":
			my_id = String(msg.get("id", ""))
			is_host = bool(msg.get("host", false))
			players = msg.get("players", [])
			welcomed.emit(msg)
		"joined":
			players.append({"id": msg.get("id", ""), "n": msg.get("n", ""), "host": false})
			peer_joined.emit(String(msg.get("id", "")), String(msg.get("n", "")))
		"left":
			players = players.filter(func(p): return String(p.get("id", "")) != String(msg.get("id", "")))
			peer_left.emit(String(msg.get("id", "")))
		"host_left":
			host_left.emit()
		"peer":
			peer_message.emit(String(msg.get("from", "")), msg.get("m", {}))
		"pong":
			pass
		"error":
			net_error.emit(String(msg.get("code", "error")), String(msg.get("msg", "")))
