class_name PlayerEntity
extends Node2D

## On-pitch athlete visual + lightweight state mirror.

var player_id: int = 0
var display_name: String = ""
var gender: String = "female"
var position_name: String = ""
var role: String = ""
var jersey: int = 1
var team: String = "home"
var speed_stat: int = 70
var strength_stat: int = 70
var handling_stat: int = 70
var kicking_stat: int = 70
var ability: String = ""
var stamina: float = 100.0
var has_ball: bool = false
var pose: String = "idle"
var variant: int = 0
var kit_primary: Color = Color(0.07, 0.44, 0.28)
var kit_secondary: Color = Color(0.96, 0.96, 0.97)

var _sprite: Sprite2D
var _shadow: Sprite2D
var _label: Label
var _textures: Dictionary = {}


func setup(data: Dictionary, primary: Color, secondary: Color) -> void:
	player_id = int(data.get("id", 0))
	display_name = str(data.get("name", "Player"))
	gender = str(data.get("gender", "female"))
	position_name = str(data.get("position", ""))
	role = str(data.get("role", ""))
	jersey = int(data.get("jersey", 1))
	team = str(data.get("team", "home"))
	speed_stat = int(data.get("speed", 70))
	strength_stat = int(data.get("strength", 70))
	handling_stat = int(data.get("handling", 70))
	kicking_stat = int(data.get("kicking", 70))
	ability = str(data.get("ability", ""))
	stamina = float(data.get("stamina", 100.0))
	variant = int(data.get("variant", 0))
	kit_primary = primary
	kit_secondary = secondary
	_ensure_nodes()
	_apply_pose("idle")
	_refresh_label()


func sync_from(data: Dictionary) -> void:
	position = data.get("pos", position)
	stamina = float(data.get("stamina", stamina))
	has_ball = bool(data.get("has_ball", false))
	var next_pose := str(data.get("pose", "idle"))
	if next_pose != pose:
		_apply_pose(next_pose)
	modulate = Color(1, 1, 1, 1) if stamina > 8.0 else Color(0.85, 0.85, 0.9, 1)
	if has_ball:
		scale = Vector2(1.08, 1.08)
	else:
		scale = Vector2.ONE
	_refresh_label()


func _ensure_nodes() -> void:
	if _shadow == null:
		_shadow = Sprite2D.new()
		_shadow.texture = _tex("res://assets/sprites/shadow.png")
		_shadow.position = Vector2(0, 18)
		_shadow.z_index = -1
		add_child(_shadow)
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.centered = true
		add_child(_sprite)
	if _label == null:
		_label = Label.new()
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.position = Vector2(-28, -52)
		_label.size = Vector2(56, 16)
		_label.add_theme_font_size_override("font_size", 10)
		_label.add_theme_color_override("font_color", Color.WHITE)
		_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_label.add_theme_constant_override("outline_size", 4)
		add_child(_label)


func _apply_pose(next_pose: String) -> void:
	pose = next_pose
	var gender_key := "female" if gender == "female" else "male"
	var path := "res://assets/sprites/player_%s_%s.png" % [gender_key, pose]
	if not ResourceLoader.exists(path):
		path = "res://assets/sprites/player_%s_var%d.png" % [gender_key, variant % 4]
	if not ResourceLoader.exists(path):
		path = "res://assets/sprites/player_%s_idle.png" % gender_key
	_sprite.texture = _tex(path)
	_sprite.modulate = kit_primary.lerp(Color.WHITE, 0.18)
	_sprite.scale = Vector2(0.72, 0.72)
	# Flip away team so they face the other try line.
	_sprite.flip_h = team == "away"


func _refresh_label() -> void:
	if _label:
		_label.text = str(jersey)


func _tex(path: String) -> Texture2D:
	if _textures.has(path):
		return _textures[path]
	if ResourceLoader.exists(path):
		var t: Texture2D = load(path)
		_textures[path] = t
		return t
	return null


func badge_text() -> String:
	var g := "W" if gender == "female" else "M"
	return "%s  ·  %s  ·  %s" % [display_name, g, position_name]
