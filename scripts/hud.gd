class_name MatchHUD
extends CanvasLayer

## Bold sporty scoreboard, clock, stamina, player badge, overlays.

var engine: MatchEngine
var home_club: String = Branding.DEFAULT_CLUB
var away_club: String = "Harbor Hawks"

var _root: Control
var _score: Label
var _clock: Label
var _meta: Label
var _badge: Label
var _stamina: ProgressBar
var _event: Label
var _overlay: PanelContainer
var _overlay_box: VBoxContainer
var _overlay_title: Label
var _meter: ProgressBar
var _controls: HBoxContainer
var _play_row: HBoxContainer
var _result: Label


func setup(match_engine: MatchEngine, home: String, away: String) -> void:
	engine = match_engine
	home_club = home
	away_club = away
	_build()
	refresh()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 78
	top.mouse_filter = Control.MOUSE_FILTER_STOP
	_style_panel(top, Color(0.05, 0.08, 0.12, 0.88))
	_root.add_child(top)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 16)
	top.add_child(top_row)

	_score = _label("0  —  0", 28)
	_score.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_score)

	_clock = _label("H1  00:00", 24)
	top_row.add_child(_clock)

	var mute_btn := Button.new()
	mute_btn.text = "Mute"
	mute_btn.pressed.connect(_on_mute)
	top_row.add_child(mute_btn)

	var info := PanelContainer.new()
	info.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	info.offset_top = -148
	info.mouse_filter = Control.MOUSE_FILTER_STOP
	_style_panel(info, Color(0.05, 0.08, 0.12, 0.86))
	_root.add_child(info)

	var info_col := VBoxContainer.new()
	info.add_child(info_col)

	_meta = _label("Possession  ·  Phase 1", 16)
	info_col.add_child(_meta)
	_badge = _label("Player", 16)
	info_col.add_child(_badge)

	_stamina = ProgressBar.new()
	_stamina.min_value = 0
	_stamina.max_value = 100
	_stamina.value = 100
	_stamina.custom_minimum_size = Vector2(0, 16)
	_stamina.show_percentage = false
	info_col.add_child(_stamina)

	_event = _label("", 14)
	info_col.add_child(_event)

	_controls = HBoxContainer.new()
	_controls.add_theme_constant_override("separation", 8)
	info_col.add_child(_controls)
	_add_ctrl("Pass L", "pass_left")
	_add_ctrl("Pass R", "pass_right")
	_add_ctrl("Sprint", "sprint")
	_add_ctrl("Step", "sidestep")
	_add_ctrl("Charge", "charge")
	_add_ctrl("Switch", "switch_defender")
	_add_ctrl("Tackle", "tackle")
	_add_ctrl("Jackal", "jackal")
	_add_ctrl("Drop", "drop_goal")

	_play_row = HBoxContainer.new()
	_play_row.visible = false
	_play_row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_play_row.offset_left = -420
	_play_row.offset_right = 420
	_play_row.offset_top = -188
	_play_row.offset_bottom = -140
	_play_row.add_theme_constant_override("separation", 8)
	_play_row.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_play_row)
	for play in [["Pod Attack", "pod_attack"], ["Wide Spread", "wide_spread"], ["Kick for Territory", "kick_territory"], ["Forward Drive", "forward_drive"]]:
		var b := Button.new()
		b.text = play[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(_on_play.bind(play[1]))
		_play_row.add_child(b)

	_overlay = PanelContainer.new()
	_overlay.visible = false
	_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_overlay.offset_left = -220
	_overlay.offset_right = 220
	_overlay.offset_top = -110
	_overlay.offset_bottom = 110
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_style_panel(_overlay, Color(0.07, 0.1, 0.14, 0.94))
	_root.add_child(_overlay)

	_overlay_box = VBoxContainer.new()
	_overlay.add_child(_overlay_box)
	_overlay_title = _label("Set Piece", 22)
	_overlay_box.add_child(_overlay_title)
	_meter = ProgressBar.new()
	_meter.min_value = 0
	_meter.max_value = 100
	_meter.custom_minimum_size = Vector2(0, 22)
	_overlay_box.add_child(_meter)
	var action := Button.new()
	action.text = "Hit / Tap"
	action.pressed.connect(_on_overlay_action)
	_overlay_box.add_child(action)
	_result = _label("", 18)
	_overlay_box.add_child(_result)


func refresh() -> void:
	if engine == null or _score == null:
		return
	_score.text = "%s   %d  —  %d   %s" % [home_club, engine.home_score, engine.away_score, away_club]
	var remain := maxf(0.0, engine.half_length - engine.clock)
	var mins := int(remain) / 60
	var secs := int(remain) % 60
	_clock.text = "H%d  %02d:%02d" % [engine.half, mins, secs]
	_meta.text = "Possession: %s    Phase: %d    Play: %s" % [
		engine.possession.capitalize(),
		engine.phase_count,
		engine.current_play.replace("_", " ") if engine.current_play != "" else "—",
	]
	var carrier := engine.get_carrier()
	if not carrier.is_empty():
		var g := "Female" if str(carrier.get("gender", "")) == "female" else "Male"
		_badge.text = "%s   ·   %s   ·   %s" % [carrier.get("name", ""), g, carrier.get("position", "")]
		_stamina.value = float(carrier.get("stamina", 0.0))
	_event.text = engine.last_event
	var calling := engine.state == MatchEngine.State.PLAY_CALL and engine.possession == "home"
	_play_row.visible = calling
	_controls.visible = not calling
	_update_overlay()


func _update_overlay() -> void:
	_result.text = ""
	match engine.state:
		MatchEngine.State.RUCK:
			_overlay.visible = true
			_overlay_title.text = "Ruck — tap the sweet spot"
			_meter.value = engine.ruck.meter * 100.0
		MatchEngine.State.SCRUM:
			_overlay.visible = true
			_overlay_title.text = "Scrum — tap on the push window"
			_meter.value = engine.set_pieces.scrum_indicator * 100.0
		MatchEngine.State.LINEOUT:
			_overlay.visible = true
			_overlay_title.text = "Lineout — tap the height window"
			_meter.value = engine.set_pieces.lineout_height * 100.0
		MatchEngine.State.CONVERSION, MatchEngine.State.PENALTY_KICK, MatchEngine.State.DROP_GOAL:
			_overlay.visible = true
			_overlay_title.text = "Kick — tap when aim and timing peak"
			_meter.value = fmod(engine.clock * 80.0, 100.0)
		MatchEngine.State.HALF_TIME:
			_overlay.visible = true
			_overlay_title.text = "Half-time"
			_result.text = "%d  —  %d" % [engine.home_score, engine.away_score]
		MatchEngine.State.FULL_TIME:
			_overlay.visible = true
			_overlay_title.text = "Full-time"
			_result.text = "%s %d  —  %d %s" % [home_club, engine.home_score, engine.away_score, away_club]
		_:
			_overlay.visible = false


func _on_play(play_id: String) -> void:
	if engine:
		engine.select_play(play_id)
		if AudioManager:
			AudioManager.play_whistle()


func _on_overlay_action() -> void:
	if engine == null:
		return
	match engine.state:
		MatchEngine.State.RUCK:
			var result := engine.input_ruck_tap()
			if bool(result.get("clean_strike", false)) and HapticsManager:
				HapticsManager.pulse_ruck_sweet()
			if bool(result.get("penalty", false)):
				if AudioManager:
					AudioManager.play_penalty()
				if HapticsManager:
					HapticsManager.pulse_penalty()
			elif AudioManager:
				AudioManager.play_ruck()
		MatchEngine.State.SCRUM:
			engine.input_scrum_tap()
		MatchEngine.State.LINEOUT:
			engine.input_lineout_tap()
		MatchEngine.State.CONVERSION, MatchEngine.State.PENALTY_KICK, MatchEngine.State.DROP_GOAL:
			var aim := 0.5 + sin(engine.clock * 3.0) * 0.2
			var timing := 0.5 + cos(engine.clock * 2.4) * 0.2
			# Use meter as a simple combined skill read.
			var skill := _meter.value / 100.0
			engine.resolve_kick(lerpf(0.35, 0.65, skill), lerpf(0.35, 0.65, skill))
			if AudioManager:
				AudioManager.play_kick()
		MatchEngine.State.HALF_TIME:
			engine.resume_second_half()
			if AudioManager:
				AudioManager.play_whistle()
		MatchEngine.State.FULL_TIME:
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	refresh()


func _on_mute() -> void:
	if GameState:
		GameState.toggle_mute()


func _add_ctrl(caption: String, action: String) -> void:
	var b := Button.new()
	b.text = caption
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 34)
	b.pressed.connect(func() -> void: _emit_action(action))
	_controls.add_child(b)


func _emit_action(action: String) -> void:
	var scene := get_parent()
	if scene and scene.has_method("handle_action"):
		scene.handle_action(action)


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.95, 0.97, 0.94))
	return l


func _style_panel(panel: PanelContainer, color: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
