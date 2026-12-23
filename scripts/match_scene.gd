extends Node2D

## Playable match: pitch, 30 athletes, touch/mouse/keyboard, computer opponent.

var engine: MatchEngine
var hud: MatchHUD
var entities: Dictionary = {}
var ball_sprite: Sprite2D
var camera: Camera2D
var _drag_start: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _jackal_held: bool = false
var _ai_setpiece_timer: float = 0.0


func _ready() -> void:
	engine = MatchEngine.new()
	engine.name = "MatchEngine"
	add_child(engine)
	var club := GameState.club if GameState else ClubBuilder.new()
	engine.configure({
		"home_club": club.club_name,
		"away_club": club.opponent,
		"home_squad_mode": club.squad_mode,
		"away_squad_mode": club.squad_mode,
		"match_seconds": club.match_seconds,
	})
	engine.start_match()
	_build_world()
	hud = MatchHUD.new()
	hud.name = "HUD"
	add_child(hud)
	hud.setup(engine, club.club_name, club.opponent)
	if AudioManager:
		AudioManager.play_whistle()
		AudioManager.play_crowd()


func _build_world() -> void:
	camera = Camera2D.new()
	camera.position = Vector2(500, 320)
	camera.zoom = Vector2(1.18, 1.18)
	camera.enabled = true
	add_child(camera)
	ball_sprite = Sprite2D.new()
	if ResourceLoader.exists("res://assets/sprites/ball.png"):
		ball_sprite.texture = load("res://assets/sprites/ball.png")
	ball_sprite.z_index = 8
	add_child(ball_sprite)
	var home_primary := GameState.club.primary if GameState else Color(0.07, 0.44, 0.28)
	var home_secondary := GameState.club.secondary if GameState else Color.WHITE
	var away_primary := Color(0.62, 0.16, 0.18)
	var away_secondary := Color(0.95, 0.9, 0.75)
	for p in engine.home_players:
		_spawn_entity(p, home_primary, home_secondary)
	for p in engine.away_players:
		_spawn_entity(p, away_primary, away_secondary)
	queue_redraw()


func _spawn_entity(data: Dictionary, primary: Color, secondary: Color) -> void:
	var ent := PlayerEntity.new()
	ent.setup(data, primary, secondary)
	ent.position = data["pos"]
	add_child(ent)
	entities[int(data["id"])] = ent


func _process(delta: float) -> void:
	if engine == null:
		return
	engine.update(delta)
	_sync_entities()
	if hud:
		hud.refresh()
	_handle_ai_set_pieces(delta)
	if engine.state == MatchEngine.State.CONVERSION and engine.last_try_team == "away":
		_ai_setpiece_timer += delta
		if _ai_setpiece_timer > 0.8:
			engine.auto_ai_conversion()
			_ai_setpiece_timer = 0.0
	queue_redraw()


func _sync_entities() -> void:
	for p in engine.home_players + engine.away_players:
		var ent: PlayerEntity = entities.get(int(p["id"]))
		if ent:
			ent.sync_from(p)
	ball_sprite.position = engine.ball_pos + Vector2(10, -8)
	var focus := engine.ball_pos
	camera.position = camera.position.lerp(focus, 0.08)
	camera.position.x = clampf(camera.position.x, 420.0, 580.0)
	camera.position.y = clampf(camera.position.y, 250.0, 390.0)


func _handle_ai_set_pieces(delta: float) -> void:
	if engine.possession != "away":
		return
	if engine.state in [MatchEngine.State.RUCK, MatchEngine.State.SCRUM, MatchEngine.State.LINEOUT, MatchEngine.State.PENALTY_KICK, MatchEngine.State.DROP_GOAL]:
		_ai_setpiece_timer += delta
		if _ai_setpiece_timer < 0.7:
			return
		_ai_setpiece_timer = 0.0
		match engine.state:
			MatchEngine.State.RUCK:
				engine.ruck.force_resolve(engine.ai.ruck_timing(), 2, false)
				engine._finish_ruck(engine.ruck.last_result)
			MatchEngine.State.SCRUM:
				var hits := 3 if engine.ai.scrum_timing() > 0.42 else 1
				engine._finish_scrum(engine.set_pieces.resolve_scrum(hits, engine.set_pieces.scrum_feed, 2))
			MatchEngine.State.LINEOUT:
				engine._finish_lineout(engine.set_pieces.resolve_lineout(engine.ai.lineout_timing(), engine.set_pieces.lineout_throw))
			MatchEngine.State.PENALTY_KICK, MatchEngine.State.DROP_GOAL:
				engine.resolve_kick(0.5 + randf_range(-0.1, 0.1), 0.5 + randf_range(-0.1, 0.1))


func _draw() -> void:
	# Angled-read pitch: darker apron, striped turf, markings.
	draw_rect(Rect2(0, 0, 1000, 640), Color(0.05, 0.16, 0.1))
	for i in 10:
		var shade := Color(0.12, 0.42, 0.24) if i % 2 == 0 else Color(0.1, 0.38, 0.22)
		draw_rect(Rect2(80 + i * 84, 70, 84, 500), shade)
	draw_rect(Rect2(80, 70, 840, 500), Color(0.95, 0.95, 0.92), false, 3.0)
	draw_line(Vector2(500, 70), Vector2(500, 570), Color(0.95, 0.95, 0.92), 2.0)
	draw_line(Vector2(260, 70), Vector2(260, 570), Color(0.9, 0.9, 0.88, 0.7), 1.5)
	draw_line(Vector2(740, 70), Vector2(740, 570), Color(0.9, 0.9, 0.88, 0.7), 1.5)
	draw_line(Vector2(100, 70), Vector2(100, 570), Color(1, 1, 1), 3.0)
	draw_line(Vector2(900, 70), Vector2(900, 570), Color(1, 1, 1), 3.0)
	draw_rect(Rect2(80, 70, 20, 500), Color(0.08, 0.28, 0.18, 0.55))
	draw_rect(Rect2(900, 70, 20, 500), Color(0.08, 0.28, 0.18, 0.55))
	# Posts
	draw_line(Vector2(96, 292), Vector2(96, 348), Color.WHITE, 3.0)
	draw_line(Vector2(904, 292), Vector2(904, 348), Color.WHITE, 3.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if engine.state == MatchEngine.State.PLAY_CALL and engine.possession == "home":
			match event.physical_keycode:
				KEY_1:
					engine.select_play("pod_attack")
				KEY_2:
					engine.select_play("wide_spread")
				KEY_3:
					engine.select_play("kick_territory")
				KEY_4:
					engine.select_play("forward_drive")
	if event.is_action_pressed("pass_left"):
		handle_action("pass_left")
	elif event.is_action_pressed("pass_right"):
		handle_action("pass_right")
	elif event.is_action_pressed("sprint"):
		handle_action("sprint")
	elif event.is_action_pressed("sidestep"):
		handle_action("sidestep")
	elif event.is_action_pressed("charge") or event.is_action_pressed("tackle"):
		if engine.possession == "home":
			handle_action("charge")
		else:
			handle_action("tackle")
	elif event.is_action_pressed("switch_defender"):
		handle_action("switch_defender")
	elif event.is_action_pressed("jackal"):
		handle_action("jackal")
		_jackal_held = true
	elif event.is_action_released("jackal"):
		_jackal_held = false
		engine.input_jackal_hold(false)
	elif event.is_action_pressed("drop_goal"):
		handle_action("drop_goal")

	if event is InputEventScreenTouch:
		_pointer(event.position, event.pressed)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer(event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_dragging = true
	elif event is InputEventMouseMotion and _dragging:
		pass


func _pointer(screen_pos: Vector2, pressed: bool) -> void:
	if pressed:
		_drag_start = screen_pos
		_dragging = true
		_try_select_defender(screen_pos)
	else:
		if _dragging:
			var delta := screen_pos - _drag_start
			if delta.length() > 48.0:
				_handle_swipe(delta)
			elif engine.possession != "home":
				handle_action("tackle")
			elif engine.state == MatchEngine.State.OPEN_PLAY:
				handle_action("charge")
			elif engine.state in [MatchEngine.State.RUCK, MatchEngine.State.SCRUM, MatchEngine.State.LINEOUT]:
				if hud:
					hud._on_overlay_action()
		_dragging = false


func _handle_swipe(delta: Vector2) -> void:
	if engine.possession == "home" and engine.state == MatchEngine.State.OPEN_PLAY:
		if absf(delta.x) > absf(delta.y):
			handle_action("pass_left" if delta.x < 0.0 else "pass_right")
		elif delta.y < 0.0:
			handle_action("sprint")
		else:
			handle_action("sidestep")
	elif engine.possession != "home":
		handle_action("tackle")


func _try_select_defender(screen_pos: Vector2) -> void:
	if engine.possession == "home":
		return
	var world := get_canvas_transform().affine_inverse() * screen_pos
	var best_id := -1
	var best_d := 36.0
	for p in engine.home_players:
		var d: float = world.distance_to(p["pos"])
		if d < best_d:
			best_d = d
			best_id = int(p["id"])
	if best_id >= 0:
		engine.active_defender_id = best_id


func handle_action(action: String) -> void:
	if engine == null:
		return
	match action:
		"pass_left":
			if engine.input_pass(-1) and AudioManager:
				AudioManager.play_pass()
		"pass_right":
			if engine.input_pass(1) and AudioManager:
				AudioManager.play_pass()
		"sprint":
			engine.input_sprint()
		"sidestep":
			engine.input_sidestep()
		"charge":
			if engine.input_charge() and AudioManager:
				AudioManager.play_tackle()
			if HapticsManager:
				HapticsManager.pulse_tackle()
		"switch_defender":
			engine.input_switch_defender()
		"tackle":
			if engine.input_tackle():
				if AudioManager:
					AudioManager.play_tackle()
				if HapticsManager:
					HapticsManager.pulse_tackle()
		"jackal":
			engine.input_jackal_hold(true)
		"drop_goal":
			engine.request_drop_goal()
	if engine.last_event.begins_with("TRY"):
		if AudioManager:
			AudioManager.play_try()
			AudioManager.play_crowd()
		if HapticsManager:
			HapticsManager.pulse_try()
	if hud:
		hud.refresh()
