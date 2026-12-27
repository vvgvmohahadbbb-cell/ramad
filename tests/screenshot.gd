extends SceneTree

## Renders one scene and saves a PNG, for visual inspection of the real pixels.
## Usage:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tests/screenshot.gd -- <scene> <out.png>
## Defaults: res://src/ui/boot.tscn -> /tmp/shot.png

var _frames := 0
var _out := "/tmp/shot.png"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path := args[0] if args.size() > 0 else "res://src/ui/boot.tscn"
	if args.size() > 1:
		_out = args[1]
	var packed := load(scene_path) as PackedScene
	if packed == null:
		printerr("cannot load scene: ", scene_path)
		quit(1)
		return
	root.add_child(packed.instantiate())


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 20:
		return false
	var img := root.get_texture().get_image()
	var err := img.save_png(_out)
	print("screenshot saved: ", _out, " err=", err, " size=", img.get_size())
	quit(0 if err == OK else 1)
	return true
