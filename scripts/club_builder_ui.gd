extends Control

## Club Builder screen: name, kit colors, crest, squad mode. Local save.

var _name: LineEdit
var _preview: Label
var _crest: TextureRect


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_build()
	_refresh()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.1, 0.12)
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
	title.text = "CLUB BUILDER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	col.add_child(title)

	_name = LineEdit.new()
	_name.placeholder_text = "Club name"
	_name.text = GameState.club.club_name
	col.add_child(_name)

	_preview = Label.new()
	_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_preview)

	_crest = TextureRect.new()
	_crest.custom_minimum_size = Vector2(96, 96)
	_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	col.add_child(_crest)

	col.add_child(_section("Kit colors"))
	var colors := HBoxContainer.new()
	col.add_child(colors)
	_color_btn(colors, "Forest", Color(0.07, 0.44, 0.28), Color(0.96, 0.96, 0.97), Color(0.91, 0.69, 0.25))
	_color_btn(colors, "Navy", Color(0.12, 0.22, 0.48), Color(0.92, 0.93, 0.96), Color(0.85, 0.72, 0.28))
	_color_btn(colors, "Crimson", Color(0.62, 0.16, 0.18), Color(0.96, 0.93, 0.86), Color(0.2, 0.2, 0.22))
	_color_btn(colors, "Gold", Color(0.72, 0.55, 0.16), Color(0.12, 0.14, 0.16), Color(0.95, 0.95, 0.92))

	col.add_child(_section("Crest"))
	var crests := HBoxContainer.new()
	col.add_child(crests)
	for style in ClubBuilder.CREST_STYLES:
		var b := Button.new()
		b.text = style.capitalize()
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(_on_crest.bind(style))
		crests.add_child(b)

	col.add_child(_section("Squad"))
	var squads := HBoxContainer.new()
	col.add_child(squads)
	for mode in [["Women's", "womens"], ["Men's", "mens"], ["Mixed", "mixed"]]:
		var b2 := Button.new()
		b2.text = mode[0]
		b2.size_flags_horizontal = SIZE_EXPAND_FILL
		b2.pressed.connect(_on_squad.bind(mode[1]))
		squads.add_child(b2)

	var save := Button.new()
	save.text = "Save Club"
	save.pressed.connect(_on_save)
	col.add_child(save)

	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	col.add_child(back)


func _section(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 16)
	return l


func _color_btn(row: HBoxContainer, caption: String, p: Color, s: Color, a: Color) -> void:
	var b := Button.new()
	b.text = caption
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void:
		GameState.club.set_colors(p, s, a)
		_refresh()
	)
	row.add_child(b)


func _on_crest(style: String) -> void:
	GameState.club.crest = style
	_refresh()


func _on_squad(mode: String) -> void:
	GameState.club.squad_mode = mode
	_refresh()


func _on_save() -> void:
	GameState.club.club_name = GameState.club._sanitize_name(_name.text)
	GameState.persist()
	_refresh()


func _refresh() -> void:
	_preview.text = "%s  ·  %s  ·  %s" % [GameState.club.club_name, GameState.club.squad_label(), GameState.club.crest]
	var path := GameState.club.crest_path()
	if ResourceLoader.exists(path):
		_crest.texture = load(path)
	_crest.modulate = GameState.club.primary.lerp(Color.WHITE, 0.25)
