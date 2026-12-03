extends SceneTree
## The actual main scene: countdown, 3 duel outcomes, campaign deadlines,
## skip/timer/replay, orientation, account writes and tutorial isolation.
const Account = preload("res://scripts/account_progress.gd")
const MobileLayout = preload("res://scripts/mobile_layout.gd")
const Story = preload("res://scripts/story_campaign.gd")
const GameScene = preload("res://main.tscn")
var failed := false
var test_stamp := Crypto.new().generate_random_bytes(5).hex_encode()
var paths := PackedStringArray()

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, detail: String) -> void:
	if not ok:
		failed = true
		push_error(detail)

func settle(frames: int = 3) -> void:
	for _frame in frames: await process_frame

func fixture(name_part: String, locale: String = "pl", reduced_motion: bool = false):
	var path := "user://qa-battle-finale-%s-%s.cfg" % [test_stamp, name_part]
	paths.append(path)
	var game = GameScene.instantiate()
	game.account = Account.new(path)
	game.presentation.language = locale
	game.presentation.campaign_voices = false
	game.presentation.music_enabled = false
	game.presentation.wave_summary_auto = false
	game.presentation.reduced_motion = reduced_motion
	root.add_child(game)
	current_scene = game
	_stop_clock(game)
	await settle()
	return game

func _stop_clock(game) -> void:
	for child in game.get_children():
		if child is Timer: child.stop()

func _cleanup(game) -> void:
	await preload("res://ci/drain_game_audio.gd").free_game(self, game)

func _resize(game, dimensions: Vector2i) -> void:
	root.size = dimensions
	game.size = Vector2(dimensions)
	await settle()

func _layout(game) -> void:
	var reveal: Control = game.finale_reveal
	require(reveal != null, "Reveal must remain present while rotating")
	if reveal == null: return
	var safe := MobileLayout.safe_rect(reveal)
	var title := reveal.find_child("FinaleRevealTitle", true, false) as Label
	var reason := reveal.find_child("FinaleRevealReason", true, false) as Label
	var skip := reveal.find_child("SkipFinaleReveal", true, false) as Button
	require(safe.size.x > 0 and safe.size.y > 0 and safe.encloses(title.get_rect())
		and safe.encloses(reason.get_rect()) and safe.encloses(skip.get_rect()), "Heading, reason or skip escape the safe area")
	require(title.get_rect().end.y <= reason.position.y and reason.get_rect().end.y < skip.position.y
		and skip.size.y >= 48, "Finale titles or controls overlap in a phone layout")

func _tap(button: Button) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = button.get_global_rect().get_center()
	click.pressed = true
	root.push_input(click, true)
	await process_frame
	click = click.duplicate() as InputEventMouseButton
	click.pressed = false
	root.push_input(click, true)
	await process_frame

func _alert_geometry(game) -> Array:
	var shell = game.battle_shell
	var geometry: Array = [shell.command_top, game.camera_zoom, game.camera_offset]
	for node in [shell.header, game.hud, shell.enemy_gold, game.timer_label, game.main_menu_button,
			shell.summary_button, game.battlefield_frame, game.arena, shell.drawer, game.command_frame,
			shell.dock, shell.drawer_button, game.controls[9]]:
		geometry.append(node.get_global_rect())
	return geometry

func _alert_layout() -> void:
	var game = await fixture("fixed-cue")
	game._choose_faction(0)
	var cue: PanelContainer = game.finale_cue
	var title := cue.find_child("FinaleCueCaption", true, false) as Label
	var detail := cue.find_child("FinaleCueDetail", true, false) as Label
	for dimensions in [Vector2i(540, 960), Vector2i(960, 540)]:
		await _resize(game, dimensions)
		game.presentation.reduced_motion = dimensions.x > dimensions.y
		game.gold = [850, 850]
		game._refresh()
		await settle()
		var without_cue := _alert_geometry(game)
		require(not cue.visible, "Healthy vault shows a stale danger cue")
		game.gold[0] = 170
		game._refresh()
		await settle()
		require(cue.visible and "SKARBIEC ZAGROŻONY" in title.text and detail.text == "TWÓJ SKARBIEC",
			"Expected the exact player vault alert")
		require(without_cue == _alert_geometry(game), "Showing the danger alert moves an existing UI element at %s" % str(dimensions))
		var rect := cue.get_global_rect()
		require(rect.position.y >= game.battle_shell.header.get_global_rect().end.y
			and rect.end.y <= game.battlefield_frame.get_global_rect().position.y,
			"The fixed alert covers another HUD row or parts of the board")
		var exact_title_width := title.get_theme_font("font").get_string_size(title.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
		require(exact_title_width <= title.size.x and title.get_combined_minimum_size().y <= title.size.y
			and detail.get_combined_minimum_size().x <= detail.size.x, "Alert text does not fit its fixed strip")
		for ignored in [cue, title, detail, title.get_parent()]:
			require(ignored.mouse_filter == Control.MOUSE_FILTER_IGNORE, "The alert captures input")
		if game.presentation.reduced_motion:
			require(is_equal_approx(cue.modulate.a, 1.0), "Reduced motion fades in instead of immediately showing the warning")
		game.gold[1] = 170
		game._refresh()
		await settle()
		require(detail.text == "OBA SKARBCE" and rect == cue.get_global_rect()
			and without_cue == _alert_geometry(game), "Alert detail changes the alert or surrounding geometry")
		game.gold = [850, 850]
		game._refresh()
		await settle()
		require(not cue.visible and without_cue == _alert_geometry(game), "Clearing danger changes UI geometry")
	await _cleanup(game)

func _win_and_replay() -> void:
	var game = await fixture("win")
	var notices: Array = []
	game.battle_finale_started.connect(func() -> void: notices.append(["cue"]))
	game.battle_concluded.connect(func(result: String, campaign: bool) -> void: notices.append([result, campaign]))
	game._choose_faction(0)
	await _resize(game, Vector2i(540, 960))
	var cue: PanelContainer = game.finale_cue
	var title := cue.find_child("FinaleCueCaption", true, false) as Label
	var detail := cue.find_child("FinaleCueDetail", true, false) as Label
	game.wave = 5
	game.gold = [900, 900]
	game._refresh()
	require(not cue.visible, "Ordinary duel falsely labels wave five as final")
	game.wave = game.Rules.PRESSURE_START
	game._refresh()
	await settle()
	require(cue.visible and "PRESJA" in title.text and "75" in detail.text, "No warning or incorrect pressure before the first pressure wave")
	require(cue.mouse_filter == Control.MOUSE_FILTER_IGNORE and cue.get_global_rect().end.y <= game.battlefield_frame.get_global_rect().position.y + 0.1, "Warning intercepts the live map or occupies the arena")
	require(notices.is_empty(), "Soundtrack was signaled while merely preparing")
	game._begin_attack()
	game.gold = [140, 650]
	game.remaining = 7.6
	game._refresh()
	require("ZAGROŻONY" in title.text and "8 s" in detail.text, "Live clock has no readable low-vault warning")
	game.remaining = 1.4
	game._refresh()
	require("2 s" in detail.text and notices == [["cue"]], "Countdown drifts or signals more than once")
	# The persistent profile's synchronous changed signal must not re-enter outcome commit.
	var noticed_xp: Array[int] = []
	game.account.changed.connect(func() -> void:
		noticed_xp.append(game.account.total_xp)
		game._check_vaults()
	)
	game.account_battle_seconds = 12.0
	game.gold = [100, 0]
	require(game._check_vaults() and game.phase == "END" and game.remaining == 0.0, "Outcome animation delays ending simulation")
	var match_id: String = game.account_match_id
	var earned: int = game.account.total_xp
	for _repeat in 12: require(game._check_vaults(), "Repeated ticks restart a finished battle")
	await settle()
	require(earned > 0 and noticed_xp.size() == 1 and game.account.claimed_matches.count(match_id) == 1
		and notices == [["cue"], ["win", false]], "Re-entrant result duplicated a signal or a permanent reward")
	require(not cue.visible and game.finale_reveal != null and game.result_overlay != null, "Final scoreboard or reveal missing")
	if game.result_overlay == null or game.finale_reveal == null:
		await _cleanup(game)
		return
	require(game.result_overlay.process_mode == Node.PROCESS_MODE_DISABLED, "Result panel advances its reward animation through the reveal")
	var label: Label = game.finale_reveal.find_child("FinaleRevealTitle", true, false)
	require(label.text == "ZWYCIĘSTWO", "Polish win title not shown")
	_layout(game)
	await _resize(game, Vector2i(1280, 720))
	_layout(game)
	# Android Back dismisses only the reveal; the scoreboard and saved reward remain.
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	require(game.finale_reveal == null and game.result_overlay.process_mode != Node.PROCESS_MODE_DISABLED
		and current_scene == game and game.account.total_xp == earned, "Back discarded the round or changed the reward instead of skipping")
	var again := game.result_overlay.find_child("PlayAgain", true, false) as Button
	again.pressed.emit()
	await settle(5)
	var replacement = current_scene
	require(replacement != null and replacement != game and replacement.phase == "SELECT", "Actual Play Again button did not reopen selection")
	if replacement == null or replacement == game: return
	_stop_clock(replacement)
	require(replacement.finale_reveal == null and not replacement.finale_cue.visible, "Replay inherited the old banner or result animation")
	require(Account.new(paths[0]).total_xp == earned, "Replay rewrote the persisted match award")
	await _cleanup(replacement)

func _other_duels() -> void:
	for row in [["loss", [0, 120], "DEFEAT"], ["draw", [0, 0], "DRAW"]]:
		var game = await fixture(row[0], "en")
		var ended: Array = []
		game.battle_concluded.connect(func(result: String, campaign: bool) -> void: ended.append([result, campaign]))
		game._choose_faction(0)
		game._begin_attack()
		game.account_battle_seconds = 16.0
		game.gold = row[1].duplicate()
		game._check_vaults()
		await settle()
		require(ended == [[row[0], false]] and game.finale_reveal != null, "A duel cannot report %s" % row[0])
		if game.finale_reveal != null:
			var title: Label = game.finale_reveal.find_child("FinaleRevealTitle", true, false)
			require(title.text == row[2], "Incorrect English result title for " + row[0])
			if row[0] == "loss":
				var button := game.finale_reveal.find_child("SkipFinaleReveal", true, false) as Button
				await _tap(button)
				require(game.finale_reveal == null, "Skip button did not handle a real window click")
			else:
				await create_timer(1.70).timeout
				require(game.finale_reveal == null, "Reveal did not time out automatically")
		require(is_instance_valid(game.result_overlay) and game.result_overlay.process_mode != Node.PROCESS_MODE_DISABLED, "Normal result is stuck after the reveal")
		await _cleanup(game)

func _campaign() -> void:
	var game = await fixture("campaign")
	game.account.campaign_completed.append("dwarf_bells")
	game._start_campaign(1)
	if game.campaign_index != 1:
		require(false, "Could not enter the actual objective chapter")
		await _cleanup(game)
		return
	game._close_campaign_overlay()
	var waves: int = int(Story.MISSIONS[1]["waves"])
	game.wave = waves - 1
	game._refresh()
	require(not game.finale_cue.visible, "Campaign final wave announced a wave early")
	game.wave = waves
	game._refresh()
	require(game.finale_cue.visible and "OSTATNIA FALA" in game.finale_cue.find_child("FinaleCueCaption", true, false).text, "Campaign still lacks a final wave cue")
	game._begin_attack()
	game.remaining = 7.1
	game._refresh()
	require("8 s" in game.finale_cue.find_child("FinaleCueDetail", true, false).text, "Campaign deadline uses the wrong clock")
	var ended: Array = []
	game.battle_concluded.connect(func(result: String, campaign: bool) -> void: ended.append([result, campaign]))
	# Surviving the final wave is not enough on this chapter: the cargo must return.
	game._end_wave()
	await settle()
	require(ended == [["loss", true]] and game.gold[0] > 0 and game.campaign_overlay.mode == "result" and game.result_overlay == null, "Failed campaign becomes an ordinary vault-loss result")
	var title: Label = game.finale_reveal.find_child("FinaleRevealTitle", true, false)
	var reason: Label = game.finale_reveal.find_child("FinaleRevealReason", true, false)
	require(title.text == "MISJA NIEUDANA" and "Cel rozdziału" in reason.text and game.account.total_xp == 0, "Campaign loss misreports the objective or pays rewards")
	game._navigate_back()
	require(game.campaign_overlay.mode == "result" and game.finale_reveal == null, "Skipping campaign failed to preserve the existing narrative result")
	await _cleanup(game)

	var motion = await fixture("reduce", "en", true)
	motion._start_campaign(0)
	motion._close_campaign_overlay()
	motion.account_finished_waves = 3
	motion.account_battle_seconds = 37
	motion._finish_campaign(true)
	require(motion.finale_reveal == null and motion.campaign_overlay != null and motion.campaign_overlay.mode == "result"
		and motion.campaign_overlay.process_mode != Node.PROCESS_MODE_DISABLED
		and motion.account.campaign_completed.has("dwarf_bells"), "Reduced motion delays the campaign result or loses the victory")
	await _cleanup(motion)

func _tutorial() -> void:
	var game = await fixture("lesson")
	game._start_tutorial(0)
	var tutorial = game.tutorial_session
	require(tutorial != null and game.finale_reveal == null and not game.finale_cue.visible, "A tutorial gained a duel presentation")
	if tutorial != null:
		var board = tutorial.sandbox
		if board != null:
			board.wave = 8
			board.gold = [0, 0]
			require(not board._check_vaults() and board.result_overlay == null and board.finale_reveal == null
				and game.account.total_xp == 0, "Training can trigger final rewards")
	await _cleanup(game)

func _run() -> void:
	await _win_and_replay()
	await _other_duels()
	await _campaign()
	await _tutorial()
	await _alert_layout()
	for path in paths:
		for suffix in ["", ".bak", ".pending"]:
			if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(path + suffix)
	await create_timer(0.12).timeout
	if not failed:
		print("Battle finale PASSED: fixed PL/EN warning, three outcomes, actual Skip/Back/timer, portrait/landscape, replay, campaign, tutorial and one persistent award")
	quit(1 if failed else 0)
