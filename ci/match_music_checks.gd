extends RefCounted
## Real lobby/settings, battle and campaign entrypoints, with a fake ad provider.
const Score = preload("res://scripts/match_music.gd")
const Settings = preload("res://scripts/mobile_settings.gd")
const Profile = preload("res://scripts/account_progress.gd")
const Service = preload("res://scripts/rewarded_ads.gd")
const Provider = preload("res://ci/fixtures/fake_rewarded_provider.gd")
const Wallet = preload("res://scripts/account_wallet.gd")
const Story = preload("res://scripts/story_campaign.gd")
const Convergence = preload("res://scripts/convergence_chapter.gd")
const Game = preload("res://scripts/game.gd")
var failures: PackedStringArray
var paths: Array[String] = []
var service
var prefix := "user://qa-music-" + Crypto.new().generate_random_bytes(6).hex_encode()

var tree: SceneTree

func require(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func fixture(with_music: bool = true, reduced: bool = true, level: int = 1):
	var game = load("res://main.tscn").instantiate()
	var path: String = "%s-%d" % [prefix, paths.size()]
	paths.append(path + "-settings")
	paths.append(path + "-account")
	paths.append(path + "-wallet")
	game.account = Profile.new(path + "-account")
	game.account.total_xp = Profile.xp_for_level(level)
	var prefs = Settings.new(path + "-settings")
	prefs.music_enabled = with_music
	prefs.reduced_motion = reduced
	prefs.campaign_voices = true
	prefs.wave_summary_auto = false
	prefs.save()
	game.presentation = Settings.new(path + "-settings")
	service = Service.new()
	service.provider = Provider.new()
	service.wallet = Wallet.new(path + "-wallet")
	tree.root.add_child(service)
	game.reward_ads = service
	tree.root.add_child(game)
	for child in game.get_children():
		if child is Timer: child.stop()
	return game

func close(game) -> void:
	await preload("res://ci/drain_game_audio.gd").free_game(tree, game)
	service.queue_free()
	await tree.process_frame

func track(player: AudioStreamPlayer, path: String, loop: bool) -> bool:
	return player.stream is AudioStreamOggVorbis and player.stream.resource_path == path and player.stream.loop == loop and player.playing

func run(scene_tree: SceneTree, without_assets: bool = false) -> bool:
	tree = scene_tree
	tree.root.size = Vector2i(720, 1280)
	if without_assets:
		await _missing_scores()
	else:
		await _duel_and_ads()
		await _duel_endings()
		await _muted()
		await _campaign_books()
		await _muted_campaign()
		await _campaign_transfer()
	for path in paths:
		for suffix in ["", ".bak", ".pending"]:
			if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(path + suffix)
	await tree.create_timer(0.20).timeout
	if failures.is_empty():
		print("Match music PASSED: absent Oggs leave every score route silent; narration still plays" if without_assets else
			"Match music PASSED: Citadel Dawn, four chronicle loops and neutral finale, single Quick Play loop, licensed outcome cues, mute, ads and voice ducking")
	return failures.is_empty()

func _open_duel(game) -> void:
	game.main_menu_overlay.find_child("StartGame", true, false).pressed.emit()
	game.selection_layer.find_child("ConfirmFaction", true, false).pressed.emit()

func audible_sources(game) -> Array[AudioStreamPlayer]:
	var active: Array[AudioStreamPlayer] = []
	for node in game.find_children("*", "AudioStreamPlayer", true, false):
		var player := node as AudioStreamPlayer
		if player.playing and not player.stream_paused:
			active.append(player)
	return active

func _start_wave(game) -> void:
	# The visible RAID button calls the same method as the preparation timer.
	game.controls[-1].pressed.emit()
	require(game.phase == "ATTACK" and not game.units.is_empty(), "Visible Raid button did not launch a wave")

func _require_loop(player: AudioStreamPlayer, path: String) -> void:
	if not track(player, path, true):
		require(false, "Cannot verify an incorrect or missing loop: " + path)
		return
	var length := player.stream.get_length()
	# The mixer is asynchronous; wait before seeking. Godot 4.2 starts a
	# new playback on seek, so track that decoder only after it reaches EOF.
	await tree.create_timer(0.18).timeout
	player.seek(length - 0.75)
	var seeking_playback: AudioStreamPlayback
	var wrapped := false
	for probe in 32:
		await tree.create_timer(0.08).timeout
		var position := player.get_playback_position()
		if position >= length - 1.25:
			seeking_playback = player.get_stream_playback()
		elif seeking_playback != null and position < 2.0:
			wrapped = player.get_stream_playback() == seeking_playback
			break
	require(wrapped and track(player, path, true),
		"Ogg does not wrap at the end of playback: " + path)

func _duel_and_ads() -> void:
	var game = fixture()
	var music: AudioStreamPlayer = game.menu_music
	await tree.process_frame
	var prebattle: AudioStream = music.stream
	require(track(music, Score.MENU_PATH, true) and is_equal_approx(music.volume_db, Score.MENU_DB)
		and audible_sources(game) == [music], "Lobby fails to play the licensed Tad menu loop exclusively")
	await _require_loop(music, Score.MENU_PATH)
	game.main_menu_overlay.find_child("StartGame", true, false).pressed.emit()
	require(game.selection_layer != null and track(music, Score.BATTLE_PATH, true) and is_equal_approx(music.volume_db, Score.PREP_DB), "Quick Play picker still uses the lobby synth or no battle Ogg")
	require(audible_sources(game) == [music], "Competing audio plays in the picker")
	game.selection_layer.find_child("BackFromRace", true, false).pressed.emit()
	require(game.selection_layer == null and music.stream == prebattle, "Back from Quick Play does not restore the lobby soundtrack")
	game.main_menu_overlay.find_child("StartGame", true, false).pressed.emit()
	var playback := music.get_stream_playback()
	game.selection_layer.find_child("ConfirmFaction", true, false).pressed.emit()
	require(game.phase == "PREP" and track(music, Score.BATTLE_PATH, true) and not game.battle_score_started
		and music.get_stream_playback() == playback and is_equal_approx(music.volume_db, Score.PREP_DB)
		and audible_sources(game) == [music], "Confirmation starts over, uses synth or overlaps another player in first PREP")
	_start_wave(game)
	require(track(music, Score.BATTLE_PATH, true) and music.get_stream_playback() == playback
		and is_equal_approx(music.volume_db, Score.BATTLE_DB) and audible_sources(game) == [music],
		"First raid fails to raise the same Ogg playback or plays a competing track")
	game._end_wave()
	require(game.phase == "PREP" and game.wave == 2 and music.get_stream_playback() == playback
		and is_equal_approx(music.volume_db, Score.PREP_DB) and audible_sources(game) == [music],
		"Music restarts, leaks another track or drops out between waves")
	_start_wave(game)
	require(music.get_stream_playback() == playback and is_equal_approx(music.volume_db, Score.BATTLE_DB)
		and audible_sources(game) == [music], "Launching wave two restarts the music or mixes another track")
	await _require_loop(music, Score.BATTLE_PATH)
	game.account_battle_seconds = 22.0
	game.gold[1] = 0
	require(game._check_vaults() and music.stream == null and not music.playing, "Battle loop survives the committed duel result")
	await tree.process_frame
	var result = game.result_overlay
	if not is_instance_valid(result):
		require(false, "Real duel produces no result panel")
		await close(game)
		return
	var score: AudioStreamPlayer = result.score_player
	require(track(score, Score.WIN_PATH, false) and audible_sources(game) == [score], "Duel victory lacks its one-shot or overlaps another track")
	var watch: Button = result.find_child("WatchRewardedAd", true, false)
	require(is_instance_valid(watch) and not watch.disabled, "Eligible duel does not expose the opt-in ad button")
	if is_instance_valid(watch):
		watch.pressed.emit()
		require(service.provider.load_count == 1 and not score.stream_paused, "Merely loading an ad incorrectly pauses the score")
		service.provider.loaded.emit(service.current_token)
		require(service.provider.show_count == 1 and score.stream_paused, "Real fullscreen ad callback does not pause new duel cue")
		game.presentation.music_enabled = false
		game._apply_presentation()
		service.provider.closed.emit(service.current_token)
		require(score.stream_paused, "Closing an ad overrides the music mute")
		game.presentation.music_enabled = true
		game._apply_presentation()
		require(not score.stream_paused, "Unmuting after closing the ad does not restore the result cue")
		score.seek(score.stream.get_length() - 0.06)
		await tree.create_timer(0.32).timeout
		require(not score.playing, "The victory cue restarts at the end instead of ending once")
	await close(game)

func _duel_endings() -> void:
	for draw in [false, true]:
		var game = fixture()
		_open_duel(game)
		_start_wave(game)
		game.gold[0] = 0
		if draw: game.gold[1] = 0
		game._check_vaults()
		await tree.process_frame
		var score: AudioStreamPlayer = game.result_overlay.score_player
		if draw:
			require(score.stream == null and audible_sources(game).is_empty(), "A Quick Play draw plays a legacy or misleading outcome cue")
		else:
			require(track(score, Score.LOSS_PATH, false) and audible_sources(game) == [score], "Duel loss repeats, uses the win track or mixes another track")
		await close(game)

func _muted() -> void:
	var game = fixture(false)
	await tree.process_frame
	require(not game.presentation.music_enabled and (game.menu_music.stream == null or game.menu_music.stream_paused), "Saved music-off is ignored on menu launch")
	# Turn it on and back off through the real settings checkbox on the lobby.
	game._show_settings()
	var toggle: CheckButton = game.settings_overlay.find_child("MusicEnabled", true, false)
	require(toggle != null and not toggle.button_pressed, "Lobby setting does not read the persisted value")
	if toggle != null:
		toggle.button_pressed = true
		require(not game.menu_music.stream_paused, "Lobby music-on does not unpause the player")
		toggle.button_pressed = false
		require(not Settings.new(game.presentation.config_path).music_enabled, "Lobby music toggle is not saved")
	game._close_settings()
	_open_duel(game)
	require(game.menu_music.stream is AudioStreamOggVorbis and game.menu_music.stream_paused
		and audible_sources(game).is_empty(), "Quick Play preparation ignores persisted mute")
	_start_wave(game)
	require(game.menu_music.stream is AudioStreamOggVorbis and game.menu_music.stream_paused
		and audible_sources(game).is_empty(), "A new first wave ignores mute")
	game.gold[1] = 0
	game._check_vaults()
	await tree.process_frame
	require(not game.result_overlay.score_player.playing and game.result_overlay.score_player.stream == null, "Muted duel still plays the new one-shot")
	await close(game)

func _open_chronicle(game) -> Control:
	game.main_menu_overlay.find_child("OpenCampaign", true, false).pressed.emit()
	return game.campaign_overlay.find_child("CampaignBrowser", true, false)

func _select_book(browser: Control, book: int) -> void:
	var name := "ChooseCampaignFinale" if book == 4 else "ChooseCampaign%d" % book
	var button := browser.find_child(name, true, false) as Button
	require(button != null and not button.disabled, "Test profile cannot open campaign %d" % book)
	if button != null and not button.disabled:
		button.pressed.emit()

func _open_briefing(browser: Control, chapter: int) -> void:
	var button := browser.find_child("CampaignMission%d" % chapter, true, false) as Button
	require(button != null and not button.disabled, "Test profile cannot launch chapter %d" % chapter)
	if button != null and not button.disabled:
		button.pressed.emit()

func _leave_briefing(game) -> void:
	var panel = game.campaign_overlay
	require(panel != null and panel.mode == "intro", "No briefing opened for campaign chapter")
	if panel == null:
		return
	panel.skip_dialogue.pressed.emit()
	if game.campaign_overlay != null:
		panel.advance.pressed.emit()
	require(game.campaign_overlay == null and game.phase == "PREP" and not game.battle_score_started,
		"Leaving the briefing starts a wave or did not enter preparation")

func _require_voice(game, music: AudioStreamPlayer, base_db: float, context: String) -> void:
	var voice: AudioStreamPlayer = game.campaign_overlay.dialogue_voice
	require(voice.stream is AudioStreamMP3 and voice.playing and not voice.stream_paused
		and audible_sources(game) == [music, voice] and is_equal_approx(music.volume_db, base_db - 10.0),
		context + ": licensed score is not ducked behind its recorded speech")

func _campaign_books() -> void:
	for book in range(5):
		var game = fixture(true, book != 0, 10)
		var music: AudioStreamPlayer = game.menu_music
		if book == 4:
			game.account.campaign_completed = PackedStringArray(Convergence.BOOK_FINALS)
		await tree.process_frame
		var lobby := music.get_stream_playback()
		var browser := _open_chronicle(game)
		require(track(music, Score.MENU_PATH, true) and music.get_stream_playback() == lobby
			and audible_sources(game) == [music], "Campaign anthology restarts or replaces Citadel Dawn")
		_select_book(browser, book)
		var path: String = Score.MENU_PATH if book == 4 else Score.CAMPAIGN_PATHS[book]
		require(track(music, path, true) and audible_sources(game) == [music]
			and is_equal_approx(music.volume_db, Score.CAMPAIGN_PREP_DB), "Wrong background in campaign book %d" % book)
		# Use the actual chapter controls and Back handler before opening the chapter.
		if book < 4:
			browser.find_child("NextChapter", true, false).pressed.emit()
			var preview := music.get_stream_playback()
			browser.find_child("PreviousChapter", true, false).pressed.emit()
			require(music.get_stream_playback() == preview, "Choosing chapters restarts the same race's loop")
			game._navigate_back()
			require(track(music, Score.MENU_PATH, true) and audible_sources(game) == [music],
				"Back to the anthology retains the faction's loop or overlaps scores")
			game._navigate_back()
			require(game.campaign_overlay == null and game.main_menu_overlay.visible
				and track(music, Score.MENU_PATH, true), "Back to the main menu did not restore Citadel Dawn")
			browser = _open_chronicle(game)
			_select_book(browser, book)
		var playback := music.get_stream_playback()
		var chapter: int = Story.indices_for_race(book)[0]
		_open_briefing(browser, chapter)
		_require_voice(game, music, Score.CAMPAIGN_PREP_DB, "Intro to book %d" % book)
		require(track(music, path, true) and music.get_stream_playback() == playback,
			"Starting a chapter interrupts its loop or plays the wrong race theme")
		_leave_briefing(game)
		require(audible_sources(game) == [music] and is_equal_approx(music.volume_db, Score.CAMPAIGN_PREP_DB),
			"Leaving the introduction does not restore preparation volume")
		_start_wave(game)
		require(track(music, path, true) and music.get_stream_playback() == playback and is_equal_approx(music.volume_db, Score.BATTLE_DB)
			and audible_sources(game) == [music], "First raid restarts or replaces the book's track")
		game._end_wave()
		var panel = game.campaign_overlay
		require(panel != null and panel.mode == "mid", "No mid-wave scene in book %d" % book)
		_require_voice(game, music, Score.CAMPAIGN_PREP_DB, "Mid-scene of book %d" % book)
		panel.skip_dialogue.pressed.emit()
		require(game.campaign_overlay == null and is_equal_approx(music.volume_db, Score.CAMPAIGN_PREP_DB)
			and music.get_stream_playback() == playback and audible_sources(game) == [music],
			"Skipping narration does not restore the same race loop")
		_start_wave(game)
		require(music.get_stream_playback() == playback and is_equal_approx(music.volume_db, Score.BATTLE_DB),
			"Wave two does not carry the same race loop")
		if book < 4:
			await _require_loop(music, path)
		if book == 0:
			# Settle the actual survival objective at its final wave.
			game.wave = int(game.campaign_state.mission["waves"])
			game._end_wave()
			panel = game.campaign_overlay
			require(game.campaign_won and is_instance_valid(game.finale_reveal) and track(music, Score.WIN_PATH, false)
				and audible_sources(game) == [music], "Campaign victory does not replace the race loop with one licensed cue")
			require(panel.dialogue_voice.stream_paused and is_equal_approx(music.volume_db, Score.RESULT_DB),
				"Paused speech under the victory reveal still ducks the score")
			game.finale_reveal.dismiss()
			_require_voice(game, music, Score.RESULT_DB, "Epilogue after the victory reveal")
			var outro_playback := music.get_stream_playback()
			panel.skip_dialogue.pressed.emit()
			require(is_equal_approx(music.volume_db, Score.RESULT_DB) and music.get_stream_playback() == outro_playback,
				"Skipping the epilogue restarts music or leaves it ducked")
		else:
			game.gold[0] = 0
			game._check_vaults()
			require(game.phase == "END" and not game.campaign_won and track(music, Score.LOSS_PATH, false)
				and audible_sources(game) == [music], "Campaign %d defeat overlaps music or misses its licensed cue" % book)
		await close(game)

func _muted_campaign() -> void:
	var game = fixture(false, true, 10)
	var music: AudioStreamPlayer = game.menu_music
	var browser := _open_chronicle(game)
	_select_book(browser, 3)
	_open_briefing(browser, Story.indices_for_race(3)[0])
	var voice: AudioStreamPlayer = game.campaign_overlay.dialogue_voice
	require(music.stream_paused and audible_sources(game) == [voice],
		"Music-off does not mute the faction's track, or mutes independent voice-overs")
	_leave_briefing(game)
	_start_wave(game)
	require(music.stream_paused and audible_sources(game).is_empty(), "A campaign raid overrides persisted mute")
	game.gold[0] = 0
	game._check_vaults()
	require(game.phase == "END" and not music.playing and music.stream == null,
		"Defeat breaks campaign music mute")
	await close(game)

func _campaign_transfer() -> void:
	# Continue/retry enters a fresh game via this exact scene launch metadata.
	# There must be no Citadel fragment before the deferred chapter opens.
	var chapter: int = Story.indices_for_race(1)[0]
	tree.set_meta(Game.CAMPAIGN_LAUNCH_META, chapter)
	var game = fixture()
	var music: AudioStreamPlayer = game.menu_music
	require(not music.playing and music.stream == null, "Scene transfer briefly starts the lobby music")
	await tree.process_frame
	await tree.process_frame
	require(game.campaign_index == chapter and track(music, Score.CAMPAIGN_PATHS[1], true),
		"Scene transfer doesn't select the newly loaded chapter's race track")
	await close(game)

func _missing_scores() -> void:
	# Opt-in test in an isolated checkout with all score Oggs omitted. Leave
	# the real speech packs in place; voice-overs are independent of score files.
	for won in [false, true]:
		var game = fixture()
		var music: AudioStreamPlayer = game.menu_music
		require(music.stream == null and audible_sources(game).is_empty(), "Missing menu Ogg plays a fallback score")
		var browser := _open_chronicle(game)
		_select_book(browser, 0)
		_open_briefing(browser, 0)
		var voice: AudioStreamPlayer = game.campaign_overlay.dialogue_voice
		require(music.stream == null and audible_sources(game) == [voice] and voice.stream is AudioStreamMP3,
			"Missing faction Ogg plays a fallback or disables real recorded narration")
		_leave_briefing(game)
		_start_wave(game)
		require(music.stream == null and audible_sources(game).is_empty(), "Campaign starts a fallback during combat")
		if won:
			game.wave = int(game.campaign_state.mission["waves"])
			game._end_wave()
		else:
			game.gold[0] = 0
			game._check_vaults()
		require(game.phase == "END" and game.campaign_won == won and music.stream == null and not music.playing,
			"Missing campaign outcome Ogg starts a legacy synth or another score")
		await close(game)
	for draw in [false, true]:
		var game = fixture()
		var music: AudioStreamPlayer = game.menu_music
		_open_duel(game)
		require(music.stream == null and audible_sources(game).is_empty(), "Missing duel score plays a prep fallback")
		_start_wave(game)
		require(music.stream == null and audible_sources(game).is_empty(), "Missing duel score plays a raid fallback")
		game.gold[0] = 0
		if draw: game.gold[1] = 0
		game._check_vaults()
		await tree.process_frame
		require(game.result_overlay.score_player.stream == null and audible_sources(game).is_empty(),
			"Missing duel outcome Ogg or draw plays a fallback")
		await close(game)
