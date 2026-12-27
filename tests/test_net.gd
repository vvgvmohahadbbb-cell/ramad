extends Node

## Connects to the deployed relay, creates a room, joins it, and checks the
## handshake. Run: godot --headless --path . res://tests/test_net.tscn

var checks := 0
var failures := 0
var got_welcome := false


func _ok(condition: bool, what: String) -> void:
	checks += 1
	if condition:
		print("  ok    ", what)
	else:
		failures += 1
		printerr("  FAIL  ", what)


func _ready() -> void:
	print("RAMAD net test (live relay)")
	Net.welcomed.connect(_on_welcomed)
	Net.net_error.connect(func(code, message): printerr("  net error: ", code, " ", message))
	Net.create_room("tester")
	var waited := 0.0
	while not got_welcome and waited < 15.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_ok(got_welcome, "handshake completed (welcome received)")
	_ok(Net.room_code.length() == 6, "room code is 6 characters (%s)" % Net.room_code)
	_ok(Net.is_host, "first player is host")
	_ok(Net.my_id != "", "server assigned a peer id (%s)" % Net.my_id)
	Net.send({"t": "state", "p": [0, 0, 0, 0, 0, 100, "pistol", 0]})
	await get_tree().process_frame
	Net.close()
	print("")
	if failures == 0:
		print("NET TESTS PASSED (%d checks)" % checks)
		get_tree().quit(0)
	else:
		printerr("NET TESTS FAILED: %d of %d" % [failures, checks])
		get_tree().quit(1)


func _on_welcomed(_data: Dictionary) -> void:
	got_welcome = true
