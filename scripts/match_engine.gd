class_name MatchEngine
extends Node

## Core 3–5 minute match loop: kickoff, phases, contact, scoring, clock.

enum State {
	IDLE, KICKOFF, PLAY_CALL, OPEN_PLAY, RUCK, SCRUM, LINEOUT,
	CONVERSION, PENALTY_KICK, DROP_GOAL, HALF_TIME, FULL_TIME,
}

const PITCH_LEFT := 80.0
const PITCH_RIGHT := 920.0
const PITCH_TOP := 70.0
const PITCH_BOTTOM := 570.0
const TRY_HOME := 900.0
const TRY_AWAY := 100.0
const IN_GOAL := 28.0

signal state_changed(new_state: int)
signal score_changed(home: int, away: int)
signal event_logged(text: String)
signal match_finished(home: int, away: int)

var state: int = State.IDLE
var home_score: int = 0
var away_score: int = 0
var clock: float = 0.0
var half: int = 1
var match_seconds: float = 240.0
var half_length: float = 120.0
var possession: String = "home"
var phase_count: int = 0
var current_play: String = ""
var home_players: Array = []
var away_players: Array = []
var ball_pos: Vector2 = Vector2(500, 320)
var pitch_center: Vector2 = Vector2(500, 320)
var carrier_id: int = -1
var active_defender_id: int = 15
var clean_strike_bonus: bool = false
var last_event: String = ""
var last_try_team: String = ""
var kick_aim: float = 0.5
var kick_timing: float = 0.5
var pending_penalty_team: String = ""
var attack_heading: float = 1.0
var paused_clock: bool = false
var player_jackal_hold: bool = false

var ruck: RuckSystem = RuckSystem.new()
var set_pieces: SetPieces = SetPieces.new()
var ai: AIController = AIController.new()
var home_squad_mode: String = "mixed"
var away_squad_mode: String = "mixed"
var home_club: String = Branding.DEFAULT_CLUB
var away_club: String = "Harbor Hawks"


func configure(opts: Dictionary = {}) -> void:
	home_club = str(opts.get("home_club", home_club))
	away_club = str(opts.get("away_club", away_club))
	home_squad_mode = str(opts.get("home_squad_mode", "mixed"))
	away_squad_mode = str(opts.get("away_squad_mode", home_squad_mode))
	match_seconds = float(opts.get("match_seconds", 240.0))
	match_seconds = clampf(match_seconds, 180.0, 300.0)
	half_length = match_seconds * 0.5
	ai.configure("away", float(opts.get("ai_level", 0.58)))


func start_match() -> void:
	home_score = 0
	away_score = 0
	clock = 0.0
	half = 1
	phase_count = 0
	clean_strike_bonus = false
	_spawn_teams()
	_kickoff("away")
	_log("Kickoff — %s vs %s" % [home_club, away_club])


func _spawn_teams() -> void:
	home_players = _instantiate_side(RosterData.build_squad(home_squad_mode), "home")
	away_players = _instantiate_side(RosterData.opponent_squad(away_squad_mode, away_club), "away")
	_reset_formation()


func _instantiate_side(squad: Array, team: String) -> Array:
	var out: Array = []
	for i in squad.size():
		var src: Dictionary = squad[i]
		var p: Dictionary = src.duplicate(true)
		p["id"] = i if team == "home" else i + 15
		p["team"] = team
		p["stamina"] = 100.0
		p["has_ball"] = false
		p["sprinting"] = false
		p["pose"] = "idle"
		p["pos"] = Vector2.ZERO
		out.append(p)
	return out


func _reset_formation() -> void:
	for p in home_players:
		p["pos"] = _formation_spot("home", int(p["jersey"]))
		p["has_ball"] = false
		p["pose"] = "idle"
	for p in away_players:
		p["pos"] = _formation_spot("away", int(p["jersey"]))
		p["has_ball"] = false
		p["pose"] = "idle"


func _formation_spot(team: String, jersey: int) -> Vector2:
	var dir := attack_dir(team)
	var base_x := 400.0 if team == "home" else 600.0
	if half == 2:
		base_x = 600.0 if team == "home" else 400.0
	var y := 320.0
	if jersey <= 8:
		y = 200.0 + float(jersey) * 28.0
		base_x -= dir * 24.0
	elif jersey == 9:
		y = 320.0
		base_x -= dir * 48.0
	elif jersey == 10:
		y = 292.0
		base_x -= dir * 78.0
	else:
		y = 130.0 + float(jersey - 11) * 78.0
		base_x -= dir * 108.0
	return Vector2(base_x, y)


func attack_dir(team: String) -> float:
	var home_dir := 1.0 if half == 1 else -1.0
	return home_dir if team == "home" else -home_dir


func _kickoff(kicking_team: String) -> void:
	_reset_formation()
	possession = "away" if kicking_team == "home" else "home"
	var receiver := _player_by_jersey(possession, 15)
	_give_ball(int(receiver["id"]))
	ball_pos = receiver["pos"]
	_set_state(State.PLAY_CALL)
	current_play = ""
	_log("Play call — %s ball" % possession)


func select_play(play_id: String) -> bool:
	if state != State.PLAY_CALL and state != State.KICKOFF:
		if state != State.OPEN_PLAY:
			return false
	var allowed := ["pod_attack", "wide_spread", "kick_territory", "forward_drive"]
	if play_id not in allowed:
		return false
	current_play = play_id
	phase_count = max(phase_count, 1)
	_set_state(State.OPEN_PLAY)
	_log("Play: %s" % play_id.replace("_", " "))
	if play_id == "kick_territory" and possession == "away":
		_ai_territory_kick()
	return true


func update(delta: float) -> void:
	if state == State.IDLE or state == State.FULL_TIME:
		return
	if state == State.HALF_TIME:
		return
	if not paused_clock and state in [State.OPEN_PLAY, State.PLAY_CALL, State.RUCK, State.SCRUM, State.LINEOUT]:
		clock += delta
		_check_clock()
	if state == State.RUCK:
		ruck.tick(delta)
	elif state == State.SCRUM:
		set_pieces.tick_scrum(delta)
	elif state == State.LINEOUT:
		set_pieces.tick_lineout(delta)
	elif state == State.OPEN_PLAY:
		_tick_open_play(delta)
	# Computer opponent always thinks.
	var decision := ai.update(self, delta)
	if possession == "away":
		_apply_ai_decision(decision)
	elif state == State.OPEN_PLAY:
		ai.apply_movement(self, delta)
	if state == State.PLAY_CALL and possession == "away":
		select_play(ai.choose_play(self))


func _tick_open_play(delta: float) -> void:
	var carrier := get_carrier()
	if carrier.is_empty():
		return
	var dir := attack_dir(possession)
	var speed := 42.0 + float(carrier.get("speed", 70)) * 0.38
	if bool(carrier.get("sprinting", false)):
		speed *= 1.32
		carrier["stamina"] = maxf(0.0, float(carrier["stamina"]) - 18.0 * delta)
		if float(carrier["stamina"]) <= 1.0:
			carrier["sprinting"] = false
	else:
		carrier["stamina"] = minf(100.0, float(carrier["stamina"]) + 6.0 * delta)
	if str(carrier.get("ability", "")) == "Finishing" and distance_to_try_line(possession) <= 20.0:
		speed *= 1.12
	if clean_strike_bonus:
		speed *= 1.18
	# Player-controlled home carrier drifts forward; computer movement handles away.
	if possession == "home":
		var pos: Vector2 = carrier["pos"]
		pos.x += dir * speed * delta
		pos.y = clampf(pos.y + sin(clock * 1.3) * 8.0 * delta, PITCH_TOP + 8.0, PITCH_BOTTOM - 8.0)
		carrier["pos"] = pos
		carrier["pose"] = "sprint" if carrier.get("sprinting", false) else "run"
		_move_home_support(delta)
		_move_away_defence(delta)
	ball_pos = carrier["pos"]
	_sync_ball_flag()
	if _in_touch(carrier["pos"]):
		_start_lineout("away" if possession == "home" else "home")
		return
	if _crossed_try_line(carrier):
		award_try(possession)
		return
	if possession == "home":
		var nearest := _nearest_opponent(carrier)
		if nearest and carrier["pos"].distance_to(nearest["pos"]) < 16.0:
			_resolve_contact(carrier, nearest)


func _move_home_support(delta: float) -> void:
	var carrier := get_carrier()
	for p in home_players:
		if bool(p.get("has_ball", false)):
			continue
		var target := _support_for(p, carrier)
		var spd := 36.0 + float(p["speed"]) * 0.35
		p["pos"] = p["pos"].move_toward(target, spd * delta)
		p["pose"] = "run"


func _move_away_defence(delta: float) -> void:
	var carrier := get_carrier()
	for p in away_players:
		var target: Vector2 = carrier["pos"]
		if int(p["id"]) != active_defender_id:
			target += Vector2(-attack_dir("home") * 24.0, (float(p["jersey"]) - 8.0) * 9.0)
		var spd := 34.0 + float(p["speed"]) * 0.34
		p["pos"] = p["pos"].move_toward(target, spd * delta)
		p["pose"] = "run"


func _support_for(p: Dictionary, carrier: Dictionary) -> Vector2:
	var dir := attack_dir("home")
	var cpos: Vector2 = carrier["pos"]
	var jersey := int(p["jersey"])
	if jersey <= 8:
		return cpos + Vector2(-dir * 20.0, (float(jersey) - 4.0) * 7.0)
	return Vector2(cpos.x - dir * 34.0, clampf(cpos.y + (float(jersey) - 12.0) * 22.0, PITCH_TOP + 10.0, PITCH_BOTTOM - 10.0))


func input_pass(direction: int) -> bool:
	if state != State.OPEN_PLAY:
		return false
	var carrier := get_carrier()
	if carrier.is_empty():
		return false
	var teammate := _nearest_backline(carrier, direction)
	if teammate.is_empty():
		return false
	var handling := float(carrier.get("handling", 70))
	if str(carrier.get("ability", "")) == "Quick Hands":
		handling += 8.0
	if handling < 50.0 and randf() > 0.92:
		_log("Knock-on")
		_start_scrum("away" if possession == "home" else "home")
		return false
	_give_ball(int(teammate["id"]))
	carrier["pose"] = "pass"
	phase_count += 1
	clean_strike_bonus = false
	_log("%s passes to %s" % [carrier["name"], teammate["name"]])
	return true


func input_sprint() -> bool:
	if state != State.OPEN_PLAY:
		return false
	var carrier := get_carrier()
	if carrier.is_empty() or float(carrier.get("stamina", 0.0)) < 8.0:
		return false
	carrier["sprinting"] = true
	carrier["pose"] = "sprint"
	return true


func input_sidestep() -> bool:
	if state != State.OPEN_PLAY:
		return false
	var carrier := get_carrier()
	if carrier.is_empty():
		return false
	var beat := fmod(clock * 2.0, 1.0)
	var success := beat > 0.28 and beat < 0.78
	var shift := 26.0 if success else 8.0
	var pos: Vector2 = carrier["pos"]
	pos.y = clampf(pos.y + shift * (1.0 if fmod(clock, 2.0) > 1.0 else -1.0), PITCH_TOP + 8.0, PITCH_BOTTOM - 8.0)
	carrier["pos"] = pos
	carrier["pose"] = "run"
	_log("Sidestep" if success else "Dummy mistimed")
	return success


func input_charge() -> bool:
	if state != State.OPEN_PLAY:
		return false
	var carrier := get_carrier()
	if carrier.is_empty():
		return false
	var defender := _nearest_opponent(carrier)
	if defender.is_empty():
		carrier["pos"].x += attack_dir(possession) * 10.0
		return true
	var bump := float(carrier.get("strength", 70)) + randf() * 12.0
	var resist := float(defender.get("strength", 70)) + randf() * 10.0
	if bump > resist + 6.0:
		carrier["pos"].x += attack_dir(possession) * 16.0
		defender["pos"].x += attack_dir(possession) * 8.0
		_log("%s bumps off %s" % [carrier["name"], defender["name"]])
		if _crossed_try_line(carrier):
			award_try(possession)
		return true
	_resolve_contact(carrier, defender)
	return false


func input_switch_defender() -> bool:
	var side := players_for("away" if possession == "home" else "home")
	if side.is_empty():
		return false
	var idx := 0
	for i in side.size():
		if int(side[i]["id"]) == active_defender_id:
			idx = i
			break
	idx = (idx + 1) % side.size()
	active_defender_id = int(side[idx]["id"])
	return true


func input_tackle() -> bool:
	if state != State.OPEN_PLAY:
		return false
	var carrier := get_carrier()
	var defender := get_player(active_defender_id)
	if carrier.is_empty() or defender.is_empty():
		return false
	if str(defender.get("team", "")) == possession:
		# Auto-pick nearest defender on the tackling side.
		defender = _nearest_opponent(carrier)
	if defender.is_empty():
		return false
	var reach := 28.0
	if str(defender.get("ability", "")) == "Low Tackle":
		reach += 6.0
	if carrier["pos"].distance_to(defender["pos"]) > reach:
		defender["pos"] = defender["pos"].move_toward(carrier["pos"], 18.0)
		return false
	defender["pose"] = "tackle"
	_resolve_contact(carrier, defender)
	return true


func input_jackal_hold(held: bool) -> void:
	player_jackal_hold = held
	if held and state == State.RUCK:
		ruck.arm_jackal()


func input_ruck_tap() -> Dictionary:
	if state != State.RUCK:
		return {"ok": false}
	var result := ruck.register_tap()
	if int(ruck.tap_count) > RuckSystem.MAX_TAPS or str(result.get("outcome", "")) == "penalty":
		return _finish_ruck(ruck.resolve_overtap() if str(result.get("outcome", "")) != "penalty" else result)
	if str(result.get("outcome", "")) in ["clean_strike", "win", "turnover", "penalty"]:
		# First legal tap resolves for arcade pace; overtap already handled.
		if ruck.tap_count >= 1 and str(result.get("reason", "")) != "inactive":
			return _finish_ruck(ruck.commit(result))
	return result


func input_scrum_tap() -> Dictionary:
	if state != State.SCRUM:
		return {"ok": false}
	var step := set_pieces.scrum_tap()
	if bool(step.get("complete", false)) or set_pieces.scrum_beat >= SetPieces.SCRUM_BEATS:
		var ai_hits := 2 if ai.scrum_timing() >= 0.4 and ai.scrum_timing() <= 0.62 else 1
		var result := set_pieces.resolve_scrum(set_pieces.scrum_hits, set_pieces.scrum_feed, ai_hits)
		return _finish_scrum(result)
	return step


func input_lineout_tap() -> Dictionary:
	if state != State.LINEOUT:
		return {"ok": false}
	var jumper := _player_by_jersey(set_pieces.lineout_throw, 4)
	var bonus := str(jumper.get("ability", "")) == "High Ball"
	var result := set_pieces.resolve_lineout(set_pieces.lineout_height, set_pieces.lineout_throw, bonus)
	return _finish_lineout(result)


func request_drop_goal() -> bool:
	if state != State.OPEN_PLAY:
		return false
	_set_state(State.DROP_GOAL)
	kick_aim = 0.5
	kick_timing = 0.0
	_log("Drop goal attempt")
	return true


func resolve_kick(aim: float, timing: float) -> Dictionary:
	var kicker := get_carrier()
	if kicker.is_empty():
		kicker = _player_by_jersey(possession, 10)
	var booming := str(kicker.get("ability", "")) == "Booming Boot"
	# Pitch is ~800 units / 100 m. Drop goals are realistic inside ~45 m; conversions/penalties are closer.
	var dist := distance_to_try_line(possession) / 800.0
	if state == State.CONVERSION or state == State.PENALTY_KICK:
		dist = minf(dist, 0.35)
	var eval := set_pieces.evaluate_kick(aim, timing, float(kicker.get("kicking", 70)), booming, dist)
	if state == State.CONVERSION:
		if bool(eval["success"]):
			_add_score(last_try_team, 2)
			_log("Conversion good")
		else:
			_log("Conversion missed")
		_kickoff(last_try_team)
		return eval
	if state == State.PENALTY_KICK:
		if bool(eval["success"]):
			_add_score(pending_penalty_team, 3)
			_log("Penalty goal")
			_kickoff(pending_penalty_team)
		else:
			_log("Penalty missed")
			possession = "away" if pending_penalty_team == "home" else "home"
			_set_state(State.PLAY_CALL)
		return eval
	if state == State.DROP_GOAL:
		if bool(eval["success"]):
			_add_score(possession, 3)
			_log("Drop goal")
			_kickoff(possession)
		else:
			_log("Drop goal missed")
			_start_scrum("away" if possession == "home" else "home")
		return eval
	return eval


func award_try(team: String) -> void:
	_add_score(team, 5)
	last_try_team = team
	possession = team
	_set_state(State.CONVERSION)
	_log("TRY — %s" % team)
	if team == "away":
		# Computer conversion resolved shortly by match scene / auto.
		pass


func auto_ai_conversion() -> void:
	if state != State.CONVERSION or last_try_team != "away":
		return
	var kicker := _player_by_jersey("away", 10)
	var aim := 0.5 + randf_range(-0.08, 0.08)
	var timing := 0.5 + randf_range(-0.08, 0.08)
	resolve_kick(aim, timing)


func advance_clock(seconds: float) -> void:
	clock += seconds
	_check_clock()


func resume_second_half() -> void:
	if state != State.HALF_TIME:
		return
	half = 2
	clock = 0.0
	_kickoff("away")
	_log("Second half")


func _check_clock() -> void:
	if state == State.FULL_TIME or state == State.HALF_TIME:
		return
	if clock >= half_length:
		clock = half_length
		if half == 1:
			_set_state(State.HALF_TIME)
			_log("Half-time")
		else:
			_set_state(State.FULL_TIME)
			_log("Full-time")
			match_finished.emit(home_score, away_score)


func _resolve_contact(carrier: Dictionary, defender: Dictionary) -> void:
	_log("Tackle — %s by %s" % [carrier["name"], defender["name"]])
	carrier["sprinting"] = false
	carrier["pose"] = "idle"
	defender["pose"] = "tackle"
	_start_ruck()


func _start_ruck() -> void:
	var atk := _pack_power(possession)
	var defence := _pack_power("away" if possession == "home" else "home")
	ruck.start(possession, atk, defence)
	_set_state(State.RUCK)
	_log("Ruck")


func _finish_ruck(result: Dictionary) -> Dictionary:
	var winner := str(result.get("winner", possession))
	if bool(result.get("penalty", false)):
		pending_penalty_team = winner
		_set_state(State.PENALTY_KICK)
		_log("Penalty — over-tap")
		return result
	if bool(result.get("turnover", false)):
		possession = winner
		var thief := _player_by_jersey(possession, 9)
		_give_ball(int(thief["id"]))
		clean_strike_bonus = false
		phase_count = 1
		_set_state(State.PLAY_CALL)
		_log("Turnover")
		return result
	possession = winner
	var recycler := _player_by_jersey(possession, 9)
	_give_ball(int(recycler["id"]))
	clean_strike_bonus = bool(result.get("clean_strike", false))
	phase_count += 1
	_set_state(State.PLAY_CALL)
	_log("Clean Strike" if clean_strike_bonus else "Ruck won")
	return result


func _start_scrum(feed: String) -> void:
	set_pieces.start_scrum(feed)
	possession = feed
	_set_state(State.SCRUM)
	_log("Scrum")


func _finish_scrum(result: Dictionary) -> Dictionary:
	possession = str(result.get("winner", possession))
	var sh := _player_by_jersey(possession, 9)
	_give_ball(int(sh["id"]))
	phase_count = 1
	_set_state(State.PLAY_CALL)
	_log("Scrum %s" % str(result.get("outcome", "")))
	return result


func _start_lineout(throw_team: String) -> void:
	set_pieces.start_lineout(throw_team)
	_set_state(State.LINEOUT)
	_log("Lineout")


func _finish_lineout(result: Dictionary) -> Dictionary:
	possession = str(result.get("winner", possession))
	var sh := _player_by_jersey(possession, 9)
	_give_ball(int(sh["id"]))
	phase_count = 1
	_set_state(State.PLAY_CALL)
	_log("Lineout %s" % str(result.get("outcome", "")))
	return result


func _ai_territory_kick() -> void:
	var kicker := get_carrier()
	var dist := 80.0 + float(kicker.get("kicking", 70)) * 0.6
	if str(kicker.get("ability", "")) == "Booming Boot":
		dist += 24.0
	var dir := attack_dir("away")
	ball_pos.x = clampf(ball_pos.x + dir * dist * 0.35, PITCH_LEFT + 10.0, PITCH_RIGHT - 10.0)
	possession = "home"
	var catcher := _player_by_jersey("home", 15)
	catcher["pos"] = ball_pos
	_give_ball(int(catcher["id"]))
	_set_state(State.PLAY_CALL)
	_log("Territory kick")


func _apply_ai_decision(decision: Dictionary) -> void:
	if possession != "away":
		return
	var kind := str(decision.get("type", ""))
	match kind:
		"pass":
			input_pass(int(decision.get("dir", 1)))
		"sprint":
			input_sprint()
		"sidestep":
			input_sidestep()
		"charge":
			input_charge()
		"kick":
			_ai_territory_kick()
		"tackle":
			pass
		"play_call":
			if state == State.PLAY_CALL:
				select_play(str(decision.get("play", "pod_attack")))
		"ruck":
			if state == State.RUCK:
				ruck.force_resolve(float(decision.get("timing", 0.5)), 2, false)
				_finish_ruck(ruck.last_result)
		_:
			pass
	if state == State.OPEN_PLAY and possession == "away":
		ai.apply_movement(self, 0.016)


func _pack_power(team: String) -> float:
	var total := 0.0
	var n := 0
	for p in players_for(team):
		if int(p["jersey"]) <= 8:
			var s := float(p["strength"])
			if str(p.get("ability", "")) == "Iron Bind":
				s += 8.0
			total += s
			n += 1
	return total / max(1, n)


func _add_score(team: String, pts: int) -> void:
	if team == "home":
		home_score += pts
	else:
		away_score += pts
	score_changed.emit(home_score, away_score)


func _give_ball(pid: int) -> void:
	carrier_id = pid
	for p in home_players + away_players:
		p["has_ball"] = int(p["id"]) == pid
		if p["has_ball"]:
			ball_pos = p["pos"]
			possession = str(p["team"])


func _sync_ball_flag() -> void:
	for p in home_players + away_players:
		p["has_ball"] = int(p["id"]) == carrier_id


func get_carrier() -> Dictionary:
	return get_player(carrier_id)


func get_player(pid: int) -> Dictionary:
	for p in home_players + away_players:
		if int(p["id"]) == pid:
			return p
	return {}


func players_for(team: String) -> Array:
	return home_players if team == "home" else away_players


func _player_by_jersey(team: String, jersey: int) -> Dictionary:
	for p in players_for(team):
		if int(p["jersey"]) == jersey:
			return p
	return players_for(team)[0] if players_for(team).size() > 0 else {}


func _nearest_backline(carrier: Dictionary, direction: int) -> Dictionary:
	var best: Dictionary = {}
	var best_d := 99999.0
	for p in players_for(str(carrier["team"])):
		if int(p["id"]) == int(carrier["id"]):
			continue
		if int(p["jersey"]) < 9:
			continue
		var dy := float(p["pos"].y) - float(carrier["pos"].y)
		if direction < 0 and dy > -4.0:
			continue
		if direction > 0 and dy < 4.0:
			continue
		var d: float = carrier["pos"].distance_to(p["pos"])
		if d < best_d:
			best_d = d
			best = p
	if best.is_empty():
		# Fallback: nearest teammate.
		for p in players_for(str(carrier["team"])):
			if int(p["id"]) == int(carrier["id"]):
				continue
			var d2: float = carrier["pos"].distance_to(p["pos"])
			if d2 < best_d:
				best_d = d2
				best = p
	return best


func _nearest_opponent(carrier: Dictionary) -> Dictionary:
	var opp := "away" if str(carrier.get("team", "")) == "home" else "home"
	var best: Dictionary = {}
	var best_d := 99999.0
	for p in players_for(opp):
		var d: float = carrier["pos"].distance_to(p["pos"])
		if d < best_d:
			best_d = d
			best = p
	return best


func nearest_defender_distance(attacking_team: String) -> float:
	var carrier := get_carrier()
	if carrier.is_empty():
		return 999.0
	var dfn := _nearest_opponent(carrier)
	if dfn.is_empty():
		return 999.0
	return carrier["pos"].distance_to(dfn["pos"])


func distance_to_try_line(team: String) -> float:
	var carrier := get_carrier()
	var x := ball_pos.x if carrier.is_empty() else float(carrier["pos"].x)
	if attack_dir(team) > 0.0:
		return maxf(0.0, TRY_HOME - x)
	return maxf(0.0, x - TRY_AWAY)


func is_deep_in_own_half(team: String) -> bool:
	if attack_dir(team) > 0.0:
		return ball_pos.x < pitch_center.x - 40.0
	return ball_pos.x > pitch_center.x + 40.0


func ai_active_defender_jersey(team: String) -> int:
	var p := get_player(active_defender_id)
	if p.is_empty() or str(p.get("team", "")) != team:
		return 7
	return int(p.get("jersey", 7))


func _crossed_try_line(carrier: Dictionary) -> bool:
	var team := str(carrier.get("team", possession))
	if attack_dir(team) > 0.0:
		return float(carrier["pos"].x) >= TRY_HOME
	return float(carrier["pos"].x) <= TRY_AWAY


func _in_touch(pos: Vector2) -> bool:
	return pos.y <= PITCH_TOP or pos.y >= PITCH_BOTTOM


func _set_state(next: int) -> void:
	state = next
	state_changed.emit(state)


func _log(text: String) -> void:
	last_event = text
	event_logged.emit(text)


func debug_place_carrier_on_try_line() -> void:
	var carrier := get_carrier()
	if carrier.is_empty():
		return
	var pos: Vector2 = carrier["pos"]
	if attack_dir(possession) > 0.0:
		pos.x = TRY_HOME + 2.0
	else:
		pos.x = TRY_AWAY - 2.0
	carrier["pos"] = pos
	ball_pos = pos


func debug_give_possession(team: String) -> void:
	possession = team
	var runner := _player_by_jersey(team, 10)
	_give_ball(int(runner["id"]))
	_set_state(State.OPEN_PLAY)
	current_play = "pod_attack"


func debug_place_carrier_in_drop_range() -> void:
	var carrier := get_carrier()
	if carrier.is_empty():
		return
	var pos: Vector2 = carrier["pos"]
	if attack_dir(possession) > 0.0:
		pos.x = TRY_HOME - 180.0
	else:
		pos.x = TRY_AWAY + 180.0
	pos.y = pitch_center.y
	carrier["pos"] = pos
	ball_pos = pos


func debug_bring_defender_close() -> void:
	var carrier := get_carrier()
	if carrier.is_empty():
		return
	var defender := _nearest_opponent(carrier)
	if defender.is_empty():
		return
	var pos: Vector2 = carrier["pos"]
	defender["pos"] = pos + Vector2(6.0, 0.0)
	active_defender_id = int(defender["id"])


func debug_force_open_play() -> void:
	if home_players.is_empty():
		start_match()
	if state == State.PLAY_CALL:
		select_play("pod_attack")
	_set_state(State.OPEN_PLAY)


func snapshot() -> Dictionary:
	var carrier := get_carrier()
	return {
		"state": state,
		"home_score": home_score,
		"away_score": away_score,
		"clock": clock,
		"half": half,
		"possession": possession,
		"phase_count": phase_count,
		"current_play": current_play,
		"carrier": carrier.get("name", ""),
		"carrier_gender": carrier.get("gender", ""),
		"carrier_position": carrier.get("position", ""),
		"stamina": carrier.get("stamina", 0.0),
		"event": last_event,
		"clean_strike_bonus": clean_strike_bonus,
	}
