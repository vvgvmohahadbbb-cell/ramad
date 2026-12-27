extends Node

## Two real Godot instances in one room against the live relay.
## Usage:
##   godot --headless --path . res://tests/test_room.tscn -- host  /tmp/ramad_room_code /tmp/ramad_host_result
##   godot --headless --path . res://tests/test_room.tscn -- guest /tmp/ramad_room_code /tmp/ramad_guest_result

var role := "host"
var code_file := "/tmp/ramad_room_code"
var result_file := "/tmp/ramad_result"
var main: Node = null
var checks := 0
var failures := 0
var _peer_seen := false


func _ok(condition: bool, what: String) -> void:
	checks += 1
	if condition:
		print("  ok    ", what)
	else:
		failures += 1
		printerr("  FAIL  ", what)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		role = args[0]
	if args.size() > 1:
		code_file = args[1]
	if args.size() > 2:
		result_file = args[2]
	print("RAMAD room test — role=", role)
	Net.net_error.connect(func(code: String, msg: String) -> void: printerr("  net error: ", code, " ", msg))
	if role == "hoststay":
		Net.welcomed.connect(_on_hoststay_welcomed)
		Net.create_room("host")
		return
	if role == "host":
		Net.welcomed.connect(_on_host_welcomed)
		Net.create_room("host")
		_start_watchdog(15.0)
	else:
		var waited := 0.0
		while not FileAccess.file_exists(code_file) and waited < 20.0:
			await get_tree().process_frame
			waited += get_process_delta_time()
		if not FileAccess.file_exists(code_file):
			_finish("guest: no room code")
			return
		var f := FileAccess.open(code_file, FileAccess.READ)
		var code := f.get_as_text().strip_edges()
		f.close()
		Net.welcomed.connect(_on_guest_welcomed)
		Net.join_room(code, "guest")


func _on_host_welcomed(_data: Dictionary) -> void:
	var f := FileAccess.open(code_file, FileAccess.WRITE)
	f.store_string(Net.room_code)
	f.close()
	print("  host room code: ", Net.room_code)
	_spawn_main()
	await _host_checks()


func _on_guest_welcomed(_data: Dictionary) -> void:
	print("  guest joined room: ", Net.room_code)
	_spawn_main()
	await _guest_checks()


func _on_hoststay_welcomed(_data: Dictionary) -> void:
	var f := FileAccess.open(code_file, FileAccess.WRITE)
	f.store_string(Net.room_code)
	f.close()
	print("  hoststay room code: ", Net.room_code)
	_spawn_main()


func _spawn_main() -> void:
	main = (load("res://src/main.tscn") as PackedScene).instantiate()
	add_child(main)


func _host_checks() -> void:
	var waited := 0.0
	while main.get("_remote_players").size() == 0 and waited < 15.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_ok(main.get("_remote_players").size() >= 1, "host sees the guest's avatar")
	_ok(bool(main.get("netplay")), "host has netplay enabled")
	await get_tree().create_timer(1.0).timeout
	_finish("host")


func _guest_checks() -> void:
	var waited := 0.0
	while (main.get("_remote_players").size() == 0 or main.get("_ghost_zombies").size() == 0) and waited < 20.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_ok(main.get("_remote_players").size() >= 1, "guest sees the host's avatar")
	_ok(main.get("_ghost_zombies").size() >= 1, "guest renders host-driven zombies")
	_finish("guest")


func _start_watchdog(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	if not FileAccess.file_exists(result_file):
		_finish("host: timed out before welcome")


func _finish(tag: String) -> void:
	var summary := "%s: %d ok, %d failed\n" % [tag, checks, failures]
	var f := FileAccess.open(result_file, FileAccess.WRITE)
	f.store_string(summary)
	f.close()
	print(summary)
	Net.close()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0 if failures == 0 else 1)
