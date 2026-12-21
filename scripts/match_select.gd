extends Control

## Pick opponent, squad mode, and match length before kickoff.

var _info: Label


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_build()
	_refresh()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.11, 0.1)
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(PRESET_FULL_RECT)
	scroll.offset_left = 24
	scroll.offset_right = -24
	scroll.offset_top = 16
	scroll.offset_bottom = -16
	add_child(scroll)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	col.custom_minimum_size = Vector2(520, 0)
	col.add_theme_constant_override("separation", 8)
	scroll.add_child(col)

	var title := Label.new()
	title.text = "MATCH SELECT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	col.add_child(title)

	_info = Label.new()
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_info)

	var opp := Label.new()
	opp.text = "Opponent"
	col.add_child(opp)
	for club_name in RosterData.OPPONENT_CLUBS:
		var b := Button.new()
		b.text = club_name
		b.pressed.connect(_on_opp.bind(club_name))
		col.add_child(b)

	var squads := HBoxContainer.new()
	col.add_child(squads)
	for mode in [["Women's", "womens"], ["Men's", "mens"], ["Mixed", "mixed"]]:
		var b2 := Button.new()
		b2.text = mode[0]
		b2.size_flags_horizontal = SIZE_EXPAND_FILL
		b2.pressed.connect(_on_squad.bind(mode[1]))
		squads.add_child(b2)

	var kick := Button.new()
	kick.text = "Kick Off"
	kick.pressed.connect(func() -> void:
		GameState.persist()
		get_tree().change_scene_to_file("res://scenes/match.tscn")
	)
	col.add_child(kick)

	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	col.add_child(back)


func _on_opp(club_name: String) -> void:
	GameState.club.opponent = club_name
	_refresh()


func _on_squad(mode: String) -> void:
	GameState.club.squad_mode = mode
	_refresh()


func _refresh() -> void:
	_info.text = "%s  vs  %s\n%s  ·  %d min  ·  Southern Championship" % [
		GameState.club.club_name,
		GameState.club.opponent,
		GameState.club.squad_label(),
		int(GameState.club.match_seconds / 60),
	]
