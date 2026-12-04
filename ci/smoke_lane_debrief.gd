extends SceneTree
## Exercise real raider return/cutoff, the opt-in report and the final scoreboard.
const Scene = preload("res://main.tscn")
const Account = preload("res://scripts/account_progress.gd")
const Debrief = preload("res://scripts/lane_debrief.gd")
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _layout(game, overlay: Control) -> void:
	var panel := overlay.find_child("LaneDebrief", true, false) as PanelContainer
	if panel == null:
		require(false, "Battle overlay did not mount the lane debrief")
		return
	var grid := panel.find_child("LaneDebriefValues", true, false) as GridContainer
	var note := panel.find_child("LaneDebriefTakeaway", true, false) as Label
	for screen in [Vector2i(540, 960), Vector2i(960, 540)]:
		root.size = screen
		game.size = Vector2(screen)
		for _frame in 5: await process_frame
		require(grid.get_child_count() == 12, "Report is missing lane/delivery numbers")
		require(note.size.x > 0 and note.size.y >= note.get_minimum_size().y, "Takeaway is clipped")
		for item in grid.get_children():
			require(item.size.x >= item.get_theme_font("font").get_string_size(item.text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, item.get_theme_font_size("font_size")).x, "Report number or heading wraps at %s" % str(screen))

func _returning(game, side: int, path: int, amount: int, position: float) -> void:
	game._spawn(side, path, -1, position)
	var unit: Dictionary = game.units.back()
	unit["returning"] = true
	unit["carried"] = amount
	game.gold[1 - side] -= amount

func _run() -> void:
	var path := "user://qa-lane-debrief-%s.cfg" % Crypto.new().generate_random_bytes(5).hex_encode()
	var game = Scene.instantiate()
	game.account = Account.new(path)
	game.presentation.language = "pl"
	game.presentation.music_enabled = false
	game.presentation.campaign_voices = false
	game.presentation.reduced_motion = true
	game.presentation.wave_summary_auto = false
	root.add_child(game)
	current_scene = game
	for child in game.get_children():
		if child is Timer: child.stop()
	await process_frame
	game._choose_faction(0)
	require(Debrief.strongest_lane([70, 0, 70]) == -1, "A tie must not invent a winning lane")
	require(Debrief.strongest_lane([0, 0, 0]) == -1, "No gold does not imply a winning lane")
	game._begin_attack()
	game.units.clear()
	game.guards.clear()
	game.traps = [[], []]
	game.gold = [500, 500]
	_returning(game, 0, 0, 48, 0.0)
	_returning(game, 1, 2, 87, 0.0)
	# This unit has stolen gold but won't return before the wave ends.
	_returning(game, 1, 1, 91, 0.9)
	game._simulate(0.05)
	require(game.wave_ledger.match_deliveries() == [[48, 0, 0], [0, 0, 87]], "Undelivered cargo counted or wrong lane/side")
	game._end_wave()
	require(game.gold[0] == 461 + int(game.interest_last[0]), "Report changed actual gold or missed returned cargo")
	require(game.last_wave_summary["lane_deliveries"] == [[48, 0, 0], [0, 0, 87]], "Wave report missed delivery")
	require(game.wave_summary_overlay == null, "Report interrupts play with auto report off")
	game._show_wave_summary()
	await process_frame
	if is_instance_valid(game.wave_summary_overlay):
		await _layout(game, game.wave_summary_overlay)
		var note := game.wave_summary_overlay.find_child("LaneDebriefTakeaway", true, false) as Label
		require(note != null and "linią 3 (87)" in note.text, "Report does not tell how the opponent got through")
	else:
		require(false, "Could not open optional report")
	game._close_wave_summary()
	await process_frame

	game.presentation.language = "en"
	preload("res://scripts/localization.gd").language = "en"
	game.wave = game.Rules.PRESSURE_START
	game._begin_attack()
	require(game.phase == "ATTACK", "Test could not start the pressure wave")
	game.units.clear()
	game.guards.clear()
	game.traps = [[], []]
	game.gold = [1, 500]
	_returning(game, 1, 0, 10, 0.0)
	# Leave one coin in the player's vault until pressure actually applies.
	game.gold[0] = 1
	game._simulate(0.05)
	game._end_wave()
	await process_frame
	await process_frame
	require(game.phase == "END" and game.duel_end_pressure > 0, "Vault pressure did not end the duel")
	if is_instance_valid(game.result_overlay):
		await _layout(game, game.result_overlay)
		var reason := game.result_overlay.find_child("OutcomeReason", true, false) as Label
		var grid := game.result_overlay.find_child("LaneDebriefValues", true, false) as GridContainer
		require(reason != null and reason.text.begins_with("Vault pressure:"), "Final screen misstates the actual cause")
		require(grid != null and grid.get_child(4).text == "48" and grid.get_child(5).text == "10"
			and grid.get_child(11).text == "87", "Final screen didn't count both waves, including the final one")
	else:
		require(false, "Final screen missing")
	game.wave_ledger.reset_match()
	require(game.wave_ledger.match_deliveries() == [[0, 0, 0], [0, 0, 0]] and game.wave_ledger.current.is_empty(),
		"Replay can inherit lane data")
	await preload("res://ci/drain_game_audio.gd").free_game(self, game)
	for suffix in ["", ".bak", ".pending"]:
		if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(path + suffix)
	if not failed:
		print("Lane debrief PASSED: real returns, cutoff/refund, two-wave totals, pressure, opt-in and PL/EN at both sizes")
	quit(1 if failed else 0)
