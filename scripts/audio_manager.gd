extends Node

## Procedural/original WAV SFX hooks + mute toggle. Safe in headless.

var muted: bool = false
var _players: Dictionary = {}
var _streams: Dictionary = {}

const CUES := {
	"whistle": "res://assets/audio/whistle.wav",
	"tackle": "res://assets/audio/tackle.wav",
	"pass": "res://assets/audio/pass.wav",
	"crowd": "res://assets/audio/crowd.wav",
	"try_horn": "res://assets/audio/try_horn.wav",
	"kick": "res://assets/audio/kick.wav",
	"ruck": "res://assets/audio/ruck.wav",
	"penalty": "res://assets/audio/penalty.wav",
}


func _ready() -> void:
	_ensure_players()
	_load_streams()


func _ensure_players() -> void:
	if _players.size() > 0:
		return
	for cue in CUES.keys():
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%s" % cue
		p.bus = "Master"
		add_child(p)
		_players[cue] = p


func _load_streams() -> void:
	for cue in CUES.keys():
		var path: String = CUES[cue]
		if ResourceLoader.exists(path):
			_streams[cue] = load(path)
		else:
			_streams[cue] = _synth_fallback(cue)


func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), muted)


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func play(cue: String) -> bool:
	_ensure_players()
	if _streams.is_empty():
		_load_streams()
	if muted:
		return true
	if not _players.has(cue):
		return false
	var player: AudioStreamPlayer = _players[cue]
	if _streams.has(cue) and _streams[cue] != null:
		player.stream = _streams[cue]
		if DisplayServer.get_name() != "headless":
			player.play()
		return true
	return false


func play_whistle() -> bool:
	return play("whistle")


func play_tackle() -> bool:
	return play("tackle")


func play_pass() -> bool:
	return play("pass")


func play_crowd() -> bool:
	return play("crowd")


func play_try() -> bool:
	return play("try_horn")


func play_kick() -> bool:
	return play("kick")


func play_ruck() -> bool:
	return play("ruck")


func play_penalty() -> bool:
	return play("penalty")


func _synth_fallback(cue: String) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.stereo = false
	var freq := 440.0
	match cue:
		"whistle":
			freq = 2100.0
		"tackle":
			freq = 90.0
		"pass":
			freq = 620.0
		"crowd":
			freq = 180.0
		"try_horn":
			freq = 523.0
		"kick":
			freq = 140.0
		"penalty":
			freq = 880.0
		_:
			freq = 300.0
	var n := 2205
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / 22050.0
		var env := exp(-6.0 * t)
		var sample := int(clamp(sin(TAU * freq * t) * env * 0.4, -1.0, 1.0) * 32767.0)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	stream.data = data
	return stream
