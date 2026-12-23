class_name ClubBuilder
extends RefCounted

## Local club identity. Saved under user:// — no account required.

const SAVE_PATH := Branding.SAVE_PATH
const CREST_STYLES := ["shield", "circle", "chevron", "star"]
const SQUAD_MODES := ["womens", "mens", "mixed"]

var club_name: String = Branding.DEFAULT_CLUB
var primary: Color = Color(0.07, 0.44, 0.28)
var secondary: Color = Color(0.96, 0.96, 0.97)
var accent: Color = Color(0.91, 0.69, 0.25)
var crest: String = "shield"
var squad_mode: String = "mixed"
var match_seconds: int = 240
var opponent: String = "Harbor Hawks"


static func default_profile() -> Dictionary:
	return {
		"club_name": Branding.DEFAULT_CLUB,
		"primary": "#127048",
		"secondary": "#F4F4F8",
		"accent": "#E8B040",
		"crest": "shield",
		"squad_mode": "mixed",
		"match_seconds": 240,
		"opponent": "Harbor Hawks",
		"muted": false,
	}


func from_dict(data: Dictionary) -> void:
	club_name = _sanitize_name(str(data.get("club_name", club_name)))
	primary = Color.html(str(data.get("primary", "#127048")))
	secondary = Color.html(str(data.get("secondary", "#F4F4F8")))
	accent = Color.html(str(data.get("accent", "#E8B040")))
	crest = str(data.get("crest", "shield"))
	if crest not in CREST_STYLES:
		crest = "shield"
	squad_mode = str(data.get("squad_mode", "mixed")).to_lower()
	if squad_mode not in SQUAD_MODES:
		squad_mode = "mixed"
	match_seconds = int(data.get("match_seconds", 240))
	match_seconds = clampi(match_seconds, 180, 300)
	opponent = str(data.get("opponent", "Harbor Hawks"))
	if opponent not in RosterData.OPPONENT_CLUBS:
		opponent = "Harbor Hawks"


func to_dict() -> Dictionary:
	return {
		"club_name": club_name,
		"primary": "#%s" % primary.to_html(false),
		"secondary": "#%s" % secondary.to_html(false),
		"accent": "#%s" % accent.to_html(false),
		"crest": crest,
		"squad_mode": squad_mode,
		"match_seconds": match_seconds,
		"opponent": opponent,
	}


func save_local(path: String = SAVE_PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	return true


func load_local(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		from_dict(default_profile())
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		from_dict(default_profile())
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		from_dict(default_profile())
		return false
	from_dict(parsed)
	return true


func set_colors(p: Color, s: Color, a: Color) -> void:
	primary = p
	secondary = s
	accent = a


func crest_path() -> String:
	return "res://assets/crests/crest_%s.png" % crest


func squad_label() -> String:
	match squad_mode:
		"womens":
			return "Women's"
		"mens":
			return "Men's"
		_:
			return "Mixed"


func _sanitize_name(raw: String) -> String:
	var cleaned := raw.strip_edges()
	if cleaned.is_empty():
		return Branding.DEFAULT_CLUB
	if RosterData.find_forbidden_term(cleaned) != "":
		return Branding.DEFAULT_CLUB
	return cleaned.substr(0, 28)
