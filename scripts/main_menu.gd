extends Control

## Title screen: play, club builder, squad mode, match length, mute.

var _status: Label


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_build()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.12, 0.09)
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
	col.add_theme_constant_override("separation", 10)
	scroll.add_child(col)

	var title := Label.new()
	title.text = "RUGBY RIVALS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.93, 0.96, 0.9))
	col.add_child(title)

	var sub := Label.new()
	sub.text = "Continental Cup  ·  Exhibition"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.75, 0.86, 0.78))
	col.add_child(sub)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 15)
	_status.add_theme_color_override("font_color", Color(0.9, 0.9, 0.86))
	col.add_child(_status)
	_refresh_status()

	col.add_child(_btn("Play Match", _on_play))
	col.add_child(_btn("Match Select", _on_select))
	col.add_child(_btn("Club Builder", _on_builder))

	var squad_row := HBoxContainer.new()
	squad_row.add_theme_constant_override("separation", 8)
	col.add_child(squad_row)
	for mode in [["Women's", "womens"], ["Men's", "mens"], ["Mixed", "mixed"]]:
		var b := Button.new()
		b.text = mode[0]
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(_on_squad.bind(mode[1]))
		squad_row.add_child(b)

	var len_row := HBoxContainer.new()
	len_row.add_theme_constant_override("separation", 8)
	col.add_child(len_row)
	for secs in [180, 240, 300]:
		var b2 := Button.new()
		b2.text = "%d min" % int(secs / 60)
		b2.size_flags_horizontal = SIZE_EXPAND_FILL
		b2.pressed.connect(_on_length.bind(secs))
		len_row.add_child(b2)

	col.add_child(_btn("Mute / Unmute", _on_mute))

	var foot := Label.new()
	foot.text = "Internal draft  ·  Silver Curve Games / AiBlockchain"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 12)
	foot.add_theme_color_override("font_color", Color(0.65, 0.72, 0.68))
	col.add_child(foot)


func _btn(caption: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(cb)
	return b


func _refresh_status() -> void:
	if GameState == null:
		return
	_status.text = "%s   ·   %s   ·   %d min" % [
		GameState.club.club_name,
		GameState.club.squad_label(),
		int(GameState.club.match_seconds / 60),
	]


func _on_play() -> void:
	get_tree().change_scene_to_file("res://scenes/match.tscn")


func _on_select() -> void:
	get_tree().change_scene_to_file("res://scenes/match_select.tscn")


func _on_builder() -> void:
	get_tree().change_scene_to_file("res://scenes/club_builder.tscn")


func _on_squad(mode: String) -> void:
	GameState.club.squad_mode = mode
	GameState.persist()
	_refresh_status()


func _on_length(secs: int) -> void:
	GameState.club.match_seconds = secs
	GameState.persist()
	_refresh_status()


func _on_mute() -> void:
	GameState.toggle_mute()
