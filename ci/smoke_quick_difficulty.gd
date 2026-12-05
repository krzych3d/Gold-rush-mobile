extends SceneTree
const GameScene = preload("res://main.tscn")
const Account = preload("res://scripts/account_progress.gd")
const Difficulty = preload("res://scripts/quick_duel_difficulty.gd")
const Settings = preload("res://scripts/mobile_settings.gd")
const Drain = preload("res://ci/drain_game_audio.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)

func tap(button: Button) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_rect().get_center()
		event.pressed = down
		root.push_input(event, true)
		await process_frame

func _run() -> void:
	var prefix := "user://difficulty-qa-" + Crypto.new().generate_random_bytes(5).hex_encode()
	var path := prefix + ".cfg"
	var store := Account.new(path)
	require(store.adaptive_rank == 1, "Fresh player does not start on Standard")
	require(Difficulty.observe(1, 1, true, 4, 299) == Vector2i(1, 0), "Close match changes level or retains decisive streak")
	require(Difficulty.observe(1, 1, true, 1, 900) == Vector2i(1, 1), "Early result modifies evidence")
	require(Difficulty.observe(2, 1, true, 4, 900) == Vector2i(2, 0), "Rank exceeds upper bound")
	require(Difficulty.observe(0, -1, false, 4, 900) == Vector2i(0, 0), "Rank exceeds lower bound")
	store.claim_match("one", true, 3, 60.0, 0, 900)
	store.claim_match("one", true, 3, 60.0, 0, 900)
	require(store.adaptive_rank == 1 and store.adaptive_signal == 1, "Duplicate reward trained the bot")
	store.claim_match("fixed", true, 3, 60.0)
	require(store.adaptive_rank == 1 and store.adaptive_signal == 1, "Fixed difficulty trained adaptive mode")
	store.claim_match("two", true, 3, 60.0, 0, 900)
	var profile := Account.new(path)
	require(profile.adaptive_rank == 2 and profile.adaptive_signal == 0, "Win streak did not step up and persist")
	profile.claim_match("three", false, 3, 60.0, 0, 900)
	profile.claim_match("four", false, 3, 60.0, 0, 900)
	require(Account.new(path).adaptive_rank == 1, "Loss streak did not step down")
	var damaged := Account.new(path + "/invalid.cfg")
	require(damaged.claim_match("unwritable", true, 3, 60.0, 0, 900)["status"] == "save_failed"
		and damaged.adaptive_signal == 0, "Failed save changed adaptive state")

	var game = GameScene.instantiate()
	game.account = profile
	game.presentation = Settings.new(prefix + "-settings.cfg")
	game.presentation.language = "pl"
	game.presentation.music_enabled = false
	game.presentation.campaign_voices = false
	root.add_child(game)
	for child in game.get_children():
		if child is Timer: child.stop()
	await process_frame
	game._open_race_selection()
	var screen = game.selection_layer
	var picker := screen.find_child("QuickDifficulty", true, false) as OptionButton
	var map_button := screen.find_child("BattlefieldSelection", true, false) as Button
	var confirm := screen.find_child("ConfirmFaction", true, false) as Button
	for dimensions in [Vector2i(540, 960), Vector2i(960, 540), Vector2i(360, 640)]:
		root.size = dimensions
		game.size = Vector2(dimensions)
		for _frame in 6: await process_frame
		require(picker.is_visible_in_tree() and picker.item_count == 4 and picker.selected == 0, "Quick Play difficulty picker not visible")
		require(not picker.get_global_rect().intersects(map_button.get_global_rect())
			and not picker.get_global_rect().intersects(confirm.get_global_rect()), "New picker overlaps existing controls")
		require(picker.get_global_rect().end.x <= game.size.x + 0.1 and picker.get_global_rect().end.y <= game.size.y + 0.1,
			"Picker outside the phone layout")
	await tap(picker)
	require(picker.get_popup().visible, "Real tap did not open difficulty choices")
	# Emulate the selected popup index; the real OptionButton dispatches item_selected.
	picker.get_popup().index_pressed.emit(3)
	picker.get_popup().hide()
	await process_frame
	require(picker.selected == 3 and Settings.new(prefix + "-settings.cfg").quick_difficulty == "veteran",
		"Manual Veteran selection did not persist")
	await tap(confirm)
	require(game.quick_tier_at_start == 2 and game.quick_mode_at_start == "veteran",
		"Starting a real Quick Play duel did not snapshot Veteran")
	game.presentation.quick_difficulty = "training"
	game.wave = 2
	game.gold = [2000, 2000]
	var before: int = game.gold[0]
	game._bot_prepare()
	require(game.quick_tier_at_start == 2 and game.gold[0] == before and not game.guards.is_empty(),
		"Difficulty changed mid-match or bot changed player vault money")
	await Drain.free_game(self, game)
	for candidate in [path, path + ".bak", prefix + "-settings.cfg"]:
		if FileAccess.file_exists(candidate): DirAccess.remove_absolute(candidate)
	if failures == 0: print("Quick difficulty PASSED: manual selection, mobile UI, local adaptive streaks, no mid-match changes")
	quit(1 if failures else 0)
