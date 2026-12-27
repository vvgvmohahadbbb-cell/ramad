extends Node

## Global game state. Autoloaded as "Game".
## Phase 2 keeps it deliberately small: run stats plus the settings dictionary
## that the settings screen (Phase 7) will write into a save file.

var kills := 0
var shots_fired := 0
var shots_hit := 0

var settings := {
	"language": "ar",
	"gore": true,
	"look_sensitivity": 1.0,
	"auto_fire": false,
	"show_fps": false,
}


func reset_run() -> void:
	kills = 0
	shots_fired = 0
	shots_hit = 0


func accuracy() -> float:
	if shots_fired == 0:
		return 0.0
	return float(shots_hit) / float(shots_fired)
