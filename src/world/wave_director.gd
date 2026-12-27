extends Node

## Wave director (Phase 4). Owns how many walkers come, of which archetypes, how
## fast they trickle in and how long the breather between waves lasts. It does not
## create anything: main asks it for a type id and does the spawning, so the same
## director drives a solo run and a host's authoritative match.

signal wave_started(index: int, total: int)
signal wave_cleared(index: int)

const INTERMISSION := 6.0
const FIRST_DELAY := 3.0
const MAX_CONCURRENT := 8

var wave := 0
var active := false
var _remaining := 0
var _spawn_timer := 0.0
var _breather := FIRST_DELAY


## How many walkers a wave sends in total.
static func count_for(w: int) -> int:
	return 4 + 2 * (maxi(w, 1) - 1)


## How many may be alive at once, so a weak phone is never buried.
static func concurrent_for(w: int) -> int:
	return mini(3 + maxi(w, 1), MAX_CONCURRENT)


## Archetype weights for a wave: the heavy ones stay out until the run is under
## way, then become common.
static func mix_for(w: int) -> Dictionary:
	var mix := {"walker": 40.0, "runner": 18.0 + 2.0 * w}
	if w >= 2:
		mix["crawler"] = 10.0 + 2.0 * (w - 2)
	if w >= 3:
		mix["screamer"] = 10.0
	if w >= 4:
		mix["spitter"] = 10.0
	if w >= 5:
		mix["soldier"] = 8.0
		mix["brute"] = 6.0
	if w >= 6:
		mix["bloater"] = 6.0
	return mix


func begin() -> void:
	wave = 0
	active = false
	_remaining = 0
	_breather = FIRST_DELAY


func _start_wave() -> void:
	wave += 1
	active = true
	_remaining = count_for(wave)
	_spawn_timer = 0.0
	wave_started.emit(wave, _remaining)


## Returns an archetype id when it is time to spawn one, otherwise "".
func tick(delta: float, alive: int) -> String:
	if not active:
		_breather -= delta
		if _breather <= 0.0:
			_start_wave()
		return ""
	if _remaining <= 0:
		if alive <= 0:
			active = false
			_breather = INTERMISSION
			wave_cleared.emit(wave)
		return ""
	_spawn_timer -= delta
	if _spawn_timer > 0.0 or alive >= concurrent_for(wave):
		return ""
	_spawn_timer = maxf(0.45, 1.6 - 0.1 * float(wave))
	_remaining -= 1
	return _pick(mix_for(wave))


func _pick(mix: Dictionary) -> String:
	var total := 0.0
	for id in mix.keys():
		total += float(mix[id])
	if total <= 0.0:
		return "walker"
	var roll := randf() * total
	for id in mix.keys():
		roll -= float(mix[id])
		if roll <= 0.0:
			return String(id)
	return "walker"


## For the HUD: what the player is facing right now.
func status() -> String:
	if active:
		return "الموجة %d" % wave
	return "الموجة %d" % (wave + 1)
