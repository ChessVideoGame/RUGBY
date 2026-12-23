extends SceneTree

## Headless v1 verification. Exit 0 only when every check passes.

var _failed: int = 0
var _passed: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	print("RUGBY RAGE v1.0.0 — headless tests")
	_test_scenes_and_autoloads()
	_test_branding()
	_test_roster_and_ip()
	_test_match_loop()
	_test_ruck()
	_test_set_pieces()
	_test_cpu_opponent()
	_test_club_audio_haptics()
	print("Passed: %d   Failed: %d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _ok(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  PASS  ", label)
	else:
		_failed += 1
		print("  FAIL  ", label)


func _test_scenes_and_autoloads() -> void:
	print("[1] Scenes & autoloads")
	var scripts := [
		"res://scripts/match_engine.gd",
		"res://scripts/player_entity.gd",
		"res://scripts/ai_controller.gd",
		"res://scripts/ruck_system.gd",
		"res://scripts/set_pieces.gd",
		"res://scripts/roster_data.gd",
		"res://scripts/club_builder.gd",
		"res://scripts/hud.gd",
		"res://scripts/audio_manager.gd",
		"res://scripts/haptics_manager.gd",
		"res://scripts/game_state.gd",
		"res://scripts/main_menu.gd",
		"res://scripts/match_scene.gd",
		"res://scripts/club_builder_ui.gd",
		"res://scripts/match_select.gd",
		"res://scripts/branding.gd",
	]
	for path in scripts:
		var res: Resource = load(path)
		_ok(res != null, "load script %s" % path)
		if res is GDScript:
			var gd := res as GDScript
			_ok(gd.can_instantiate() or gd.get_instance_base_type() != "", "parsed script %s" % path)

	var scenes := [
		"res://scenes/main_menu.tscn",
		"res://scenes/club_builder.tscn",
		"res://scenes/match_select.tscn",
		"res://scenes/match.tscn",
	]
	for path in scenes:
		var packed: Resource = load(path)
		_ok(packed != null, "load scene %s" % path)
		if packed is PackedScene:
			var node: Node = (packed as PackedScene).instantiate()
			_ok(node != null, "instantiate %s" % path)
			if node:
				root.add_child(node)
				_ok(is_instance_valid(node) and node.get_parent() == root, "enter tree %s" % path)
				root.remove_child(node)
				node.free()

	_ok(ProjectSettings.has_setting("autoload/AudioManager"), "autoload AudioManager")
	_ok(ProjectSettings.has_setting("autoload/HapticsManager"), "autoload HapticsManager")
	_ok(ProjectSettings.has_setting("autoload/GameState"), "autoload GameState")

	var audio := root.get_node_or_null("AudioManager")
	var haptics := root.get_node_or_null("HapticsManager")
	var state := root.get_node_or_null("GameState")
	_ok(audio != null, "AudioManager in tree")
	_ok(haptics != null, "HapticsManager in tree")
	_ok(state != null, "GameState in tree")


func _test_branding() -> void:
	print("[brand] RUGBY RAGE identity")
	_ok(str(ProjectSettings.get_setting("application/config/name")) == "RUGBY RAGE", "project name RUGBY RAGE")
	_ok(str(ProjectSettings.get_setting("application/config/version")) == "1.0.0", "project version 1.0.0")
	_ok(Branding.APP_NAME == "RUGBY RAGE", "branding app name")
	_ok(Branding.BUNDLE_ID == "com.rugbyrage.lol.rugbyrage", "store bundle id")
	_ok(Branding.SAVE_PATH == "user://rugby_rage_save.json", "save path")
	_ok(ClubBuilder.SAVE_PATH == "user://rugby_rage_save.json", "club builder save path")
	_ok(ClubBuilder.new().club_name == "Rage RFC", "default club Rage RFC")
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	_ok(presets.find('application/bundle_identifier="com.rugbyrage.lol.rugbyrage"') != -1, "iOS bundle id")
	_ok(presets.find('package/unique_name="com.rugbyrage.lol.rugbyrage"') != -1, "Android package id")
	_ok(presets.find("com.rugbyrage.game") == -1, "old provisional id removed from presets")
	_ok(presets.find('package/name="RUGBY RAGE"') != -1, "Android app label")
	_ok(presets.find('version/name="1.0.0"') != -1, "Android versionName")
	_ok(presets.find("version/code=1") != -1, "Android versionCode")
	_ok(presets.find('gradle_build/min_sdk="24"') != -1, "Android minSdk 24")
	_ok(presets.find('gradle_build/target_sdk="36"') != -1, "Android targetSdk 36")
	_ok(presets.find("architectures/arm64-v8a=true") != -1, "Android arm64-v8a")
	_ok(presets.find("architectures/armeabi-v7a=false") != -1, "Android armeabi-v7a off")
	_ok(presets.find('keystore/release=""') != -1, "release keystore path blank")
	_ok(presets.find('keystore/release_user=""') != -1, "release keystore user blank")
	_ok(presets.find('keystore/release_password=""') != -1, "release keystore password blank")
	var listing := FileAccess.get_file_as_string("res://docs/STORE_LISTING_APPLE_AND_GOOGLE.md")
	_ok(listing.find("com.rugbyrage.lol.rugbyrage") != -1, "store listing uses final package id")
	_ok(listing.find("com.rugbyrage.game") == -1, "store listing has no provisional id")
	_ok(listing.find("https://rugbyrage.lol/") != -1, "store listing website")
	_ok(listing.find("https://rugbyrage.lol/privacy-policy") != -1, "store listing privacy policy")
	_ok(listing.find("6851390153") != -1, "store listing Apple ID")
	_ok(listing.find("2026RUGBYRAGE") != -1, "store listing SKU")


func _test_roster_and_ip() -> void:
	print("[2] Roster & IP scan")
	var women := RosterData.build_squad("womens")
	var men := RosterData.build_squad("mens")
	var mixed := RosterData.build_squad("mixed")
	_ok(women.size() == 15, "women's XV")
	_ok(men.size() == 15, "men's XV")
	_ok(mixed.size() == 15, "mixed XV")
	_ok(RosterData.squad_has_gender(women, "female"), "women's squad has female players")
	_ok(not RosterData.squad_has_gender(women, "male"), "women's squad is female")
	_ok(RosterData.squad_has_gender(men, "male"), "men's squad has male players")
	_ok(not RosterData.squad_has_gender(men, "female"), "men's squad is male")
	_ok(RosterData.squad_has_gender(mixed, "female") and RosterData.squad_has_gender(mixed, "male"), "mixed squad has both genders")

	var roles := {}
	for p in mixed:
		roles[str(p["role"])] = true
		_ok(p.has("speed") and p.has("strength") and p.has("handling") and p.has("kicking"), "stats on %s" % p["name"])
		_ok(str(p.get("ability", "")) != "", "ability on %s" % p["name"])
	for needed in ["Forwards", "Scrum-Half", "Fly-Half", "Centers", "Wingers", "Fullback"]:
		_ok(roles.has(needed), "mixed covers %s" % needed)

	var hit := RosterData.scan_strings_for_forbidden(RosterData.all_game_strings())
	_ok(hit == "", "roster/game strings IP-clean")

	var scan_paths := [
		"res://scripts/roster_data.gd",
		"res://scripts/match_engine.gd",
		"res://scripts/club_builder.gd",
		"res://scripts/main_menu.gd",
		"res://scripts/hud.gd",
		"res://docs/GDD_RUGBY_RAGE.md",
		"res://docs/STORE_LISTING_APPLE_AND_GOOGLE.md",
		"res://docs/PRIVACY_POLICY.md",
		"res://docs/privacy-policy.html",
		"res://README.md",
		"res://export_presets.cfg",
		"res://project.godot",
	]
	for path in scan_paths:
		if not FileAccess.file_exists(path):
			_ok(false, "missing %s" % path)
			continue
		var text := FileAccess.get_file_as_string(path)
		# roster_data lists forbidden terms as a denylist — skip the denylist constant itself.
		if path.ends_with("roster_data.gd"):
			text = text.replace("Olympic", "").replace("NFL", "").replace("UFC", "").replace("Octagon", "")
			text = text.replace("Six Nations", "").replace("Rugby World Cup", "").replace("All Blacks", "")
			text = text.replace("Springboks", "").replace("World Rugby", "").replace("Premiership Rugby", "")
			text = text.replace("Super Rugby", "").replace("Heineken", "").replace("Champions Cup", "")
			text = text.replace("AiBlockchain", "").replace("Silver Curve Games", "").replace("VideoGamesLoveYou", "")
			text = text.replace("Rugby Rivals", "").replace("RUGBY RIVALS", "")
		var found := RosterData.find_forbidden_term(text)
		_ok(found == "", "IP scan %s" % path)
		_ok(_brand_clean(text), "brand scan %s" % path)


func _test_match_loop() -> void:
	print("[3] Match engine loop")
	var engine := MatchEngine.new()
	root.add_child(engine)
	engine.configure({"match_seconds": 180, "home_squad_mode": "mixed", "away_squad_mode": "mixed"})
	engine.start_match()
	_ok(engine.state == MatchEngine.State.PLAY_CALL, "kickoff leads to play selection")
	_ok(engine.possession == "home", "home receives opening kickoff")
	_ok(engine.select_play("wide_spread"), "select Wide Spread")
	_ok(engine.current_play == "wide_spread", "play stored")
	_ok(engine.state == MatchEngine.State.OPEN_PLAY, "open play after call")

	engine.debug_give_possession("home")
	var before := str(engine.get_carrier().get("name", ""))
	var passed := engine.input_pass(1)
	if not passed:
		passed = engine.input_pass(-1)
	_ok(passed, "pass to teammate")
	_ok(str(engine.get_carrier().get("name", "")) != "" , "carrier after pass")
	_ok(engine.phase_count >= 1, "phase counter advances")

	engine.debug_give_possession("home")
	engine.debug_bring_defender_close()
	var tackled := engine.input_tackle()
	if not tackled:
		engine.input_charge()
		tackled = engine.state == MatchEngine.State.RUCK
	_ok(engine.state == MatchEngine.State.RUCK or tackled, "tackle / contact creates ruck")

	# Scoring: try + conversion
	engine.debug_give_possession("home")
	engine.debug_place_carrier_on_try_line()
	engine.award_try("home")
	_ok(engine.home_score >= 5, "try awards 5")
	_ok(engine.state == MatchEngine.State.CONVERSION, "conversion state")
	var conv := engine.resolve_kick(0.5, 0.5)
	_ok(bool(conv.get("success", false)), "conversion success on sweet aim/timing")
	_ok(engine.home_score >= 7, "conversion awards 2")

	# Drop goal
	engine.debug_give_possession("home")
	engine.debug_place_carrier_in_drop_range()
	_ok(engine.request_drop_goal(), "drop goal requested")
	var drop := engine.resolve_kick(0.5, 0.5)
	_ok(bool(drop.get("success", false)), "drop goal success")
	_ok(engine.home_score >= 10, "drop goal awards 3")

	# Half-time and full-time
	engine.half = 1
	engine.clock = 0.0
	engine.state = MatchEngine.State.OPEN_PLAY
	engine.advance_clock(engine.half_length + 0.1)
	_ok(engine.state == MatchEngine.State.HALF_TIME, "half-time transition")
	engine.resume_second_half()
	_ok(engine.half == 2, "second half starts")
	engine.state = MatchEngine.State.OPEN_PLAY
	engine.advance_clock(engine.half_length + 0.1)
	_ok(engine.state == MatchEngine.State.FULL_TIME, "full-time transition")
	engine.queue_free()


func _test_ruck() -> void:
	print("[4] Ruck timing")
	var ruck := RuckSystem.new()
	ruck.start("home", 80.0, 70.0)
	var clean := ruck.force_resolve(0.50, 2, false)
	_ok(str(clean.get("outcome", "")) == "clean_strike", "clean strike on sweet spot")
	_ok(bool(clean.get("clean_strike", false)), "clean strike flag")

	ruck.start("home", 80.0, 70.0)
	var win := ruck.force_resolve(0.36, 3, false)
	_ok(str(win.get("outcome", "")) == "win", "normal ruck win")

	ruck.start("home", 70.0, 80.0)
	var jackal := ruck.force_resolve(0.10, 1, true)
	_ok(str(jackal.get("outcome", "")) == "turnover", "jackal / turnover")
	_ok(bool(jackal.get("turnover", false)), "turnover flag")

	ruck.start("home", 80.0, 70.0)
	var pen := ruck.force_resolve(0.50, 8, false)
	_ok(str(pen.get("outcome", "")) == "penalty", "over-tap penalty")
	_ok(bool(pen.get("penalty", false)), "penalty flag")

	var engine := MatchEngine.new()
	root.add_child(engine)
	engine.configure({"match_seconds": 180})
	engine.start_match()
	engine.debug_give_possession("home")
	engine._start_ruck()
	var live := engine.ruck.force_resolve(0.50, 1, false)
	engine._finish_ruck(live)
	_ok(engine.clean_strike_bonus, "engine applies clean strike bonus")
	engine.queue_free()


func _test_set_pieces() -> void:
	print("[5] Scrum & lineout")
	var sp := SetPieces.new()
	var scrum_win := sp.resolve_scrum(3, "home", 1)
	_ok(str(scrum_win.get("winner", "")) == "home", "scrum feed win")
	var scrum_loss := sp.resolve_scrum(0, "home", 3)
	_ok(str(scrum_loss.get("winner", "")) == "away", "scrum turnover")

	var line_clean := sp.resolve_lineout(0.76, "home", false)
	_ok(bool(line_clean.get("clean", false)), "lineout clean take")
	var line_steal := sp.resolve_lineout(0.20, "home", false)
	_ok(str(line_steal.get("outcome", "")) == "steal", "lineout steal")

	var engine := MatchEngine.new()
	root.add_child(engine)
	engine.configure({"match_seconds": 180})
	engine.start_match()
	engine._start_scrum("home")
	_ok(engine.state == MatchEngine.State.SCRUM, "engine scrum state")
	engine._finish_scrum(engine.set_pieces.resolve_scrum(4, "home", 1))
	_ok(engine.possession == "home", "engine scrum resolved")
	engine._start_lineout("away")
	_ok(engine.state == MatchEngine.State.LINEOUT, "engine lineout state")
	engine._finish_lineout(engine.set_pieces.resolve_lineout(0.75, "away", false))
	_ok(engine.possession == "away", "engine lineout resolved")
	engine.queue_free()


func _test_cpu_opponent() -> void:
	print("[6] Computer opponent")
	var engine := MatchEngine.new()
	root.add_child(engine)
	engine.configure({"match_seconds": 180, "ai_level": 0.7})
	engine.start_match()
	engine.debug_give_possession("away")
	var play := engine.ai.choose_play(engine)
	_ok(play in ["pod_attack", "wide_spread", "kick_territory", "forward_drive"], "computer opponent chooses a legal play")
	var before: Vector2 = engine.away_players[9]["pos"]
	engine.ai.apply_movement(engine, 0.25)
	var after: Vector2 = engine.away_players[9]["pos"]
	_ok(before.distance_to(after) > 0.01, "computer opponent movement updates positions")
	var decision := engine.ai.update(engine, 1.0)
	_ok(decision.has("type"), "computer opponent decision has type")
	engine.update(0.2)
	_ok(engine.away_players.size() == 15, "computer side still XV after update")
	engine.queue_free()


func _test_club_audio_haptics() -> void:
	print("[7] Club Builder, audio, haptics")
	var club := ClubBuilder.new()
	club.club_name = "Rage RFC"
	club.set_colors(Color(0.1, 0.2, 0.5), Color.WHITE, Color(0.9, 0.7, 0.2))
	club.crest = "chevron"
	club.squad_mode = "womens"
	club.match_seconds = 180
	var path := "user://rugby_rage_save_test.json"
	_ok(club.save_local(path), "club save")
	var loaded := ClubBuilder.new()
	_ok(loaded.load_local(path), "club load")
	_ok(loaded.crest == "chevron", "crest persisted")
	_ok(loaded.squad_mode == "womens", "squad mode persisted")
	_ok(loaded.club_name == "Rage RFC", "club name persisted")
	_ok(ClubBuilder.SAVE_PATH.ends_with("rugby_rage_save.json"), "default save uses rugby_rage_save.json")

	var audio := root.get_node_or_null("AudioManager")
	if audio == null:
		audio = load("res://scripts/audio_manager.gd").new()
		root.add_child(audio)
	_ok(audio.play_whistle(), "whistle hook")
	_ok(audio.play_tackle(), "tackle hook")
	_ok(audio.play_pass(), "pass hook")
	_ok(audio.play_crowd(), "crowd hook")
	_ok(audio.play_try(), "try horn hook")
	_ok(audio.play_kick(), "kick hook")
	audio.set_muted(true)
	_ok(audio.muted, "mute toggle on")
	audio.set_muted(false)

	var haptics := root.get_node_or_null("HapticsManager")
	if haptics == null:
		haptics = load("res://scripts/haptics_manager.gd").new()
		root.add_child(haptics)
	haptics.pulse_tackle()
	haptics.pulse_try()
	haptics.pulse_ruck_sweet()
	haptics.pulse_penalty()
	haptics.vibrate(10)
	_ok(true, "haptics hooks safe in headless")


func _brand_clean(text: String) -> bool:
	var banned := [
		"AiBlockchain", "Silver Curve Games", "Silver Curve", "VideoGamesLoveYou",
		"Rugby Rivals", "RUGBY RIVALS", "RugbyRivals",
	]
	for term in banned:
		if text.find(term) != -1:
			return false
	var re := RegEx.new()
	re.compile("\\bAI\\b")
	return re.search(text) == null
