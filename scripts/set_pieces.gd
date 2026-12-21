class_name SetPieces
extends RefCounted

## Scrum rhythm contest and lineout height-window take.

const SCRUM_BEATS := 4
const LINEOUT_WINDOW_MIN := 0.68
const LINEOUT_WINDOW_MAX := 0.86

var scrum_active: bool = false
var scrum_beat: int = 0
var scrum_hits: int = 0
var scrum_misses: int = 0
var scrum_indicator: float = 0.0
var scrum_feed: String = "home"

var lineout_active: bool = false
var lineout_height: float = 0.0
var lineout_dir: float = 1.0
var lineout_throw: String = "home"
var last_result: Dictionary = {}


func start_scrum(feed_team: String) -> void:
	scrum_active = true
	scrum_beat = 0
	scrum_hits = 0
	scrum_misses = 0
	scrum_indicator = 0.0
	scrum_feed = feed_team
	last_result = {}


func tick_scrum(delta: float) -> void:
	if not scrum_active:
		return
	scrum_indicator = fmod(scrum_indicator + delta * 1.6, 1.0)


func scrum_window_open() -> bool:
	return scrum_indicator >= 0.40 and scrum_indicator <= 0.62


func scrum_tap(indicator: float = -1.0) -> Dictionary:
	if not scrum_active:
		return {"ok": false, "reason": "inactive"}
	var value := scrum_indicator if indicator < 0.0 else indicator
	scrum_beat += 1
	if value >= 0.40 and value <= 0.62:
		scrum_hits += 1
	else:
		scrum_misses += 1
	if scrum_beat >= SCRUM_BEATS:
		return resolve_scrum(scrum_hits, scrum_feed)
	return {"ok": true, "complete": false, "hits": scrum_hits, "beat": scrum_beat}


func resolve_scrum(hits: int, feed_team: String, ai_hits: int = 2) -> Dictionary:
	scrum_active = false
	var winner := feed_team
	var outcome := "feed_win"
	if hits > ai_hits:
		winner = feed_team
		outcome = "dominant"
	elif hits == ai_hits:
		winner = feed_team
		outcome = "feed_win"
	else:
		winner = "away" if feed_team == "home" else "home"
		outcome = "turnover"
	last_result = {
		"ok": true,
		"complete": true,
		"set_piece": "scrum",
		"winner": winner,
		"outcome": outcome,
		"hits": hits,
		"ai_hits": ai_hits,
	}
	return last_result


func start_lineout(throw_team: String) -> void:
	lineout_active = true
	lineout_height = 0.0
	lineout_dir = 1.0
	lineout_throw = throw_team
	last_result = {}


func tick_lineout(delta: float) -> void:
	if not lineout_active:
		return
	lineout_height += lineout_dir * delta * 1.15
	if lineout_height >= 1.0:
		lineout_height = 1.0
		lineout_dir = -1.0
	elif lineout_height <= 0.0:
		lineout_height = 0.0
		lineout_dir = 1.0


func lineout_in_window(height: float = -1.0) -> bool:
	var value := lineout_height if height < 0.0 else height
	return value >= LINEOUT_WINDOW_MIN and value <= LINEOUT_WINDOW_MAX


func lineout_tap(height: float = -1.0) -> Dictionary:
	if not lineout_active:
		return {"ok": false, "reason": "inactive"}
	var value := lineout_height if height < 0.0 else height
	return resolve_lineout(value, lineout_throw)


func resolve_lineout(height: float, throw_team: String, high_ball_bonus: bool = false) -> Dictionary:
	lineout_active = false
	var window_min := LINEOUT_WINDOW_MIN - (0.04 if high_ball_bonus else 0.0)
	var window_max := LINEOUT_WINDOW_MAX + (0.03 if high_ball_bonus else 0.0)
	var clean := height >= window_min and height <= window_max
	var winner := throw_team if clean else ("away" if throw_team == "home" else "home")
	last_result = {
		"ok": true,
		"complete": true,
		"set_piece": "lineout",
		"winner": winner,
		"outcome": "clean_take" if clean else "steal",
		"height": height,
		"clean": clean,
	}
	return last_result


func evaluate_kick(aim: float, timing: float, kicking_stat: float, booming: bool, distance_factor: float) -> Dictionary:
	# aim/timing in 0..1, sweet near 0.5
	var aim_err := absf(aim - 0.5)
	var time_err := absf(timing - 0.5)
	var skill := clampf(kicking_stat / 100.0, 0.35, 0.98)
	var window := 0.16 + skill * 0.12 + (0.05 if booming else 0.0)
	var dist_ok := distance_factor <= (0.48 + skill * 0.22 + (0.10 if booming else 0.0))
	var success := aim_err <= window and time_err <= window and dist_ok
	return {
		"success": success,
		"aim_err": aim_err,
		"time_err": time_err,
		"window": window,
		"distance_ok": dist_ok,
	}
