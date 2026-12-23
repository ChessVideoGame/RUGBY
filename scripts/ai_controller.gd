class_name AIController
extends RefCounted

## Computer-controlled club: play calls, attack, defence, set-piece timing, phase adaptation.

var team: String = "away"
var aggression: float = 0.55
var last_decision: Dictionary = {}
var think_timer: float = 0.0


func configure(ai_team: String, level: float = 0.55) -> void:
	team = ai_team
	aggression = clampf(level, 0.2, 0.95)
	last_decision = {}
	think_timer = 0.0


func choose_play(engine: MatchEngine) -> String:
	var carrier := engine.get_carrier()
	var dist_to_line := engine.distance_to_try_line(team)
	var deep := engine.is_deep_in_own_half(team)
	var play := "pod_attack"
	if dist_to_line < 18.0:
		play = "forward_drive"
	elif deep:
		play = "kick_territory"
	elif engine.phase_count >= 3 and randf() > 0.4:
		play = "wide_spread"
	elif randf() < 0.25:
		play = "pod_attack"
	else:
		var options := ["pod_attack", "wide_spread", "kick_territory", "forward_drive"]
		play = options[randi() % options.size()]
	last_decision = {"type": "play_call", "play": play, "carrier": carrier.get("name", "")}
	return play


func update(engine: MatchEngine, delta: float) -> Dictionary:
	think_timer -= delta
	if think_timer > 0.0:
		return last_decision
	think_timer = 0.28 + (1.0 - aggression) * 0.25
	if engine.possession == team and engine.state == MatchEngine.State.OPEN_PLAY:
		last_decision = _attack_decision(engine)
	elif engine.possession != team and engine.state == MatchEngine.State.OPEN_PLAY:
		last_decision = _defend_decision(engine)
	elif engine.state == MatchEngine.State.PLAY_CALL and engine.possession == team:
		last_decision = {"type": "play_call", "play": choose_play(engine)}
	elif engine.state == MatchEngine.State.RUCK:
		last_decision = {"type": "ruck", "timing": ruck_timing()}
	elif engine.state == MatchEngine.State.SCRUM:
		last_decision = {"type": "scrum", "timing": scrum_timing()}
	elif engine.state == MatchEngine.State.LINEOUT:
		last_decision = {"type": "lineout", "timing": lineout_timing()}
	else:
		last_decision = {"type": "idle"}
	return last_decision


func apply_movement(engine: MatchEngine, delta: float) -> void:
	var roster: Array = engine.players_for(team)
	var ball: Vector2 = engine.ball_pos
	var attacking: bool = engine.possession == team
	for p in roster:
		var pos: Vector2 = p["pos"]
		var target := pos
		if attacking:
			if bool(p.get("has_ball", false)):
				var dir := 1.0 if engine.attack_dir(team) > 0.0 else -1.0
				target = pos + Vector2(dir * 46.0, sin(engine.clock * 1.7 + float(p["jersey"])) * 18.0)
			else:
				target = _support_spot(engine, p)
		else:
			if int(p.get("jersey", 0)) == engine.ai_active_defender_jersey(team):
				target = ball
			else:
				target = ball + Vector2(-engine.attack_dir(engine.possession) * 28.0, (float(p["jersey"]) - 8.0) * 10.0)
		var spd := 38.0 + float(p.get("speed", 70)) * 0.42
		if bool(p.get("sprinting", false)):
			spd *= 1.28
		p["pos"] = pos.move_toward(target, spd * delta)
		p["pose"] = "run" if pos.distance_to(p["pos"]) > 0.4 else "idle"


func ruck_timing() -> float:
	# Aim near the sweet spot with a little noise.
	return clampf(0.50 + randf_range(-0.08, 0.08) * (1.1 - aggression), 0.0, 1.0)


func scrum_timing() -> float:
	return clampf(0.51 + randf_range(-0.1, 0.1), 0.0, 1.0)


func lineout_timing() -> float:
	return clampf(0.77 + randf_range(-0.07, 0.07), 0.0, 1.0)


func _attack_decision(engine: MatchEngine) -> Dictionary:
	var carrier := engine.get_carrier()
	var dist := engine.distance_to_try_line(team)
	if dist < 8.0:
		return {"type": "charge"}
	if engine.current_play == "kick_territory" and int(carrier.get("jersey", 0)) in [9, 10, 15]:
		return {"type": "kick"}
	if engine.current_play == "wide_spread" and engine.phase_count <= 4:
		var side := -1 if float(carrier.get("pos", Vector2.ZERO).y) > engine.pitch_center.y else 1
		return {"type": "pass", "dir": side}
	if engine.nearest_defender_distance(team) < 26.0:
		if float(carrier.get("stamina", 0.0)) > 25.0 and randf() < aggression:
			return {"type": "sprint"}
		if randf() < 0.55:
			return {"type": "pass", "dir": 1 if randf() > 0.5 else -1}
		return {"type": "sidestep"}
	if dist < 22.0:
		return {"type": "charge"}
	return {"type": "advance"}


func _defend_decision(engine: MatchEngine) -> Dictionary:
	var dist := engine.nearest_defender_distance(engine.possession)
	if dist < 22.0:
		return {"type": "tackle"}
	return {"type": "close_down"}


func _support_spot(engine: MatchEngine, p: Dictionary) -> Vector2:
	var carrier := engine.get_carrier()
	var cpos: Vector2 = carrier.get("pos", engine.ball_pos)
	var dir := engine.attack_dir(team)
	var jersey := int(p.get("jersey", 1))
	if jersey <= 8:
		return cpos + Vector2(-dir * 22.0, (float(jersey) - 4.5) * 8.0)
	if jersey == 9:
		return cpos + Vector2(-dir * 16.0, 6.0)
	if jersey == 10:
		return cpos + Vector2(-dir * 28.0, 18.0)
	var lane := (float(jersey) - 12.0) * 26.0
	return Vector2(cpos.x - dir * 36.0, engine.pitch_center.y + lane)
