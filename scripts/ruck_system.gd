class_name RuckSystem
extends RefCounted

## Dynamic ruck mini-battle: timing meter, clean strike, jackal, over-tap penalty.

const SWEET_MIN := 0.45
const SWEET_MAX := 0.55
const WIN_MIN := 0.30
const WIN_MAX := 0.70
const MAX_TAPS := 7

var active: bool = false
var meter: float = 0.0
var meter_dir: float = 1.0
var meter_speed: float = 1.35
var tap_count: int = 0
var attacking_team: String = "home"
var defending_team: String = "away"
var attack_power: float = 50.0
var defend_power: float = 50.0
var jackal_armed: bool = false
var last_result: Dictionary = {}


func start(attacking: String, atk_power: float, def_power: float) -> void:
	active = true
	meter = 0.0
	meter_dir = 1.0
	tap_count = 0
	attacking_team = attacking
	defending_team = "away" if attacking == "home" else "home"
	attack_power = atk_power
	defend_power = def_power
	jackal_armed = false
	last_result = {}


func tick(delta: float) -> void:
	if not active:
		return
	meter += meter_dir * meter_speed * delta
	if meter >= 1.0:
		meter = 1.0
		meter_dir = -1.0
	elif meter <= 0.0:
		meter = 0.0
		meter_dir = 1.0


func arm_jackal() -> void:
	jackal_armed = true


func register_tap(meter_value: float = -1.0) -> Dictionary:
	if not active:
		return {"ok": false, "reason": "inactive"}
	tap_count += 1
	var value := meter if meter_value < 0.0 else meter_value
	if tap_count > MAX_TAPS:
		return resolve_overtap()
	return evaluate(value, tap_count, jackal_armed, attack_power, defend_power, attacking_team)


func resolve_overtap() -> Dictionary:
	active = false
	last_result = {
		"ok": true,
		"outcome": "penalty",
		"winner": defending_team,
		"clean_strike": false,
		"penalty": true,
		"turnover": false,
		"reason": "overtap",
	}
	return last_result


func evaluate(meter_value: float, taps: int, jackal: bool, atk: float, defence: float, attacking: String) -> Dictionary:
	var defender := "away" if attacking == "home" else "home"
	if taps > MAX_TAPS:
		return {
			"ok": true,
			"outcome": "penalty",
			"winner": defender,
			"clean_strike": false,
			"penalty": true,
			"turnover": false,
			"reason": "overtap",
		}
	if meter_value >= SWEET_MIN and meter_value <= SWEET_MAX:
		return {
			"ok": true,
			"outcome": "clean_strike",
			"winner": attacking,
			"clean_strike": true,
			"penalty": false,
			"turnover": false,
			"reason": "sweet_spot",
		}
	if jackal and (meter_value < WIN_MIN or meter_value > WIN_MAX):
		return {
			"ok": true,
			"outcome": "turnover",
			"winner": defender,
			"clean_strike": false,
			"penalty": false,
			"turnover": true,
			"reason": "jackal",
		}
	if meter_value >= WIN_MIN and meter_value <= WIN_MAX:
		var attack_score := atk + float(taps) * 2.0
		if attack_score + 4.0 >= defence:
			return {
				"ok": true,
				"outcome": "win",
				"winner": attacking,
				"clean_strike": false,
				"penalty": false,
				"turnover": false,
				"reason": "secure",
			}
		return {
			"ok": true,
			"outcome": "turnover",
			"winner": defender,
			"clean_strike": false,
			"penalty": false,
			"turnover": true,
			"reason": "lost_contest",
		}
	# Missed window without a jackal: recycle still favors the attacking side slightly,
	# but a poor miss can spill.
	if meter_value < 0.12 or meter_value > 0.88:
		return {
			"ok": true,
			"outcome": "turnover",
			"winner": defender,
			"clean_strike": false,
			"penalty": false,
			"turnover": true,
			"reason": "spill",
		}
	return {
		"ok": true,
		"outcome": "win",
		"winner": attacking,
		"clean_strike": false,
		"penalty": false,
		"turnover": false,
		"reason": "slow_recycle",
	}


func commit(result: Dictionary) -> Dictionary:
	active = false
	last_result = result
	return result


func force_resolve(meter_value: float, taps: int, jackal: bool = false) -> Dictionary:
	tap_count = taps
	jackal_armed = jackal
	var result := evaluate(meter_value, taps, jackal, attack_power, defend_power, attacking_team)
	return commit(result)
