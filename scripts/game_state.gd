extends Node

## Session state: club profile, squad mode, mute. Local only.

var club: ClubBuilder = ClubBuilder.new()
var muted: bool = false
var last_result: Dictionary = {}


func _ready() -> void:
	club.load_local()
	var saved := ClubBuilder.default_profile()
	if FileAccess.file_exists(ClubBuilder.SAVE_PATH):
		var file := FileAccess.open(ClubBuilder.SAVE_PATH, FileAccess.READ)
		if file:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			file.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				saved = parsed
				muted = bool(parsed.get("muted", false))
	club.from_dict(saved)
	if AudioManager:
		AudioManager.set_muted(muted)


func persist() -> void:
	var data := club.to_dict()
	data["muted"] = muted
	var file := FileAccess.open(ClubBuilder.SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()


func set_muted(value: bool) -> void:
	muted = value
	if AudioManager:
		AudioManager.set_muted(muted)
	persist()


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted
