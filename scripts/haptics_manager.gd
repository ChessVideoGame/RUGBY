extends Node

## Handheld vibration hooks. No-ops on desktop and headless.

var enabled: bool = true


func pulse_tackle() -> void:
	vibrate(36)


func pulse_try() -> void:
	vibrate(80)


func pulse_ruck_sweet() -> void:
	vibrate(48)


func pulse_penalty() -> void:
	vibrate(64)


func vibrate(duration_ms: int) -> void:
	if not enabled:
		return
	if duration_ms <= 0:
		return
	if DisplayServer.get_name() == "headless":
		return
	var os_name := OS.get_name()
	if os_name in ["Android", "iOS"]:
		Input.vibrate_handheld(duration_ms)
	# Desktop playtest: safely ignored by the engine if unsupported.
	elif OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)
