extends SceneTree

## Capture four landscape store screenshots, then quit.

const OUT_DIR := "/opt/cursor/artifacts"
const SHOTS := [
	"screenshot_1_title.png",
	"screenshot_2_setup.png",
	"screenshot_3_gameplay.png",
	"screenshot_4_action.png",
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DisplayServer.window_set_title("RUGBY RAGE")
	await _wait_frames(4)

	await _show_scene("res://scenes/main_menu.tscn")
	await _wait_frames(8)
	_save_shot(SHOTS[0])

	await _show_scene("res://scenes/match_select.tscn")
	await _wait_frames(8)
	_save_shot(SHOTS[1])

	await _show_scene("res://scenes/match.tscn")
	await _wait_frames(10)
	var match_node := _current_scene()
	if match_node and match_node.get("engine"):
		var engine: MatchEngine = match_node.engine
		if engine.state == MatchEngine.State.PLAY_CALL:
			engine.select_play("wide_spread")
		engine.input_sprint()
		engine.input_pass(1)
		for i in 18:
			engine.update(0.05)
			await process_frame
		if match_node.has_method("_sync_entities"):
			match_node._sync_entities()
		if match_node.get("hud"):
			match_node.hud.refresh()
	await _wait_frames(6)
	_save_shot(SHOTS[2])

	match_node = _current_scene()
	if match_node and match_node.get("engine"):
		var engine2: MatchEngine = match_node.engine
		engine2.debug_give_possession("home")
		engine2._start_scrum("home")
		if match_node.get("hud"):
			match_node.hud.refresh()
		await _wait_frames(8)
		# Distinct second action: resolve the scrum, then score a try.
		engine2._finish_scrum(engine2.set_pieces.resolve_scrum(4, "home", 1))
		engine2.debug_give_possession("home")
		engine2.debug_place_carrier_on_try_line()
		engine2.award_try("home")
		if match_node.has_method("_sync_entities"):
			match_node._sync_entities()
		if match_node.get("hud"):
			match_node.hud.refresh()
	await _wait_frames(8)
	_save_shot(SHOTS[3])
	quit(0)


func _show_scene(path: String) -> void:
	var current := _current_scene()
	if current:
		root.remove_child(current)
		current.free()
	var packed: PackedScene = load(path)
	var node: Node = packed.instantiate()
	root.add_child(node)
	await process_frame


func _current_scene() -> Node:
	for child in root.get_children():
		if str(child.name) in ["MainMenu", "MatchSelect", "Match", "ClubBuilder"]:
			return child
	return null


func _wait_frames(count: int) -> void:
	for i in count:
		await process_frame


func _save_shot(filename: String) -> void:
	var img: Image = root.get_texture().get_image()
	if img == null:
		push_error("no viewport image for %s" % filename)
		return
	if img.get_width() < 1280 or img.get_height() < 720:
		img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	var path := "%s/%s" % [OUT_DIR, filename]
	var err := img.save_png(path)
	print("saved ", path, " ", img.get_width(), "x", img.get_height(), " err=", err)
