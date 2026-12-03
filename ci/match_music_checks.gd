extends RefCounted
## Real lobby/settings, battle and campaign entrypoints, with a fake ad provider.
const Score = preload("res://scripts/match_music.gd")
const Settings = preload("res://scripts/mobile_settings.gd")
const Profile = preload("res://scripts/account_progress.gd")
const Service = preload("res://scripts/rewarded_ads.gd")
const Provider = preload("res://ci/fixtures/fake_rewarded_provider.gd")
const Wallet = preload("res://scripts/account_wallet.gd")
var failures: PackedStringArray
var paths: Array[String] = []
var service
var prefix := "user://qa-music-" + Crypto.new().generate_random_bytes(6).hex_encode()

var tree: SceneTree

func require(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func fixture(with_music: bool = true, reduced: bool = true):
	var game = load("res://main.tscn").instantiate()
	var path: String = "%s-%d" % [prefix, paths.size()]
	paths.append(path + "-settings")
	paths.append(path + "-account")
	paths.append(path + "-wallet")
	game.account = Profile.new(path + "-account")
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

func run(scene_tree: SceneTree) -> bool:
	tree = scene_tree
	tree.root.size = Vector2i(720, 1280)
	await _duel_and_ads()
	await _duel_endings()
	await _muted()
	await _campaign()
	for path in paths:
		for suffix in ["", ".bak", ".pending"]:
			if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(path + suffix)
	await tree.create_timer(0.20).timeout
	if failures.is_empty():
		print("Match music PASSED: licensed Tad menu loop, one licensed Quick Play track from picker and preparation through raids, duel/campaign one-shots, silent draw, persisted mute, fake-ad callbacks and narration ducking")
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

func _duel_and_ads() -> void:
	var game = fixture()
	var music: AudioStreamPlayer = game.menu_music
	await tree.process_frame
	var prebattle: AudioStream = music.stream
	require(track(music, Score.MENU_PATH, true) and is_equal_approx(music.volume_db, Score.MENU_DB)
		and audible_sources(game) == [music], "Lobby fails to play the licensed Tad menu loop exclusively")
	if prebattle != null:
		music.seek(prebattle.get_length() - 0.06)
		await tree.create_timer(0.32).timeout
		require(track(music, Score.MENU_PATH, true) and music.get_playback_position() < 1.0,
			"The menu score does not actually loop")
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
	music.seek(music.stream.get_length() - 0.06)
	await tree.create_timer(0.32).timeout
	require(track(music, Score.BATTLE_PATH, true) and music.get_playback_position() < 1.0, "The battle audio does not actually wrap at its loop boundary")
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

func _open_campaign(game) -> void:
	game.main_menu_overlay.find_child("OpenCampaign", true, false).pressed.emit()
	var browser = game.campaign_overlay.find_child("CampaignBrowser", true, false)
	browser.find_child("ChooseCampaign0", true, false).pressed.emit()
	browser.find_child("CampaignMission0", true, false).pressed.emit()
	var panel = game.campaign_overlay
	panel.skip_dialogue.pressed.emit()
	panel.advance.pressed.emit()
	require(game.campaign_overlay == null and game.phase == "PREP" and not game.battle_score_started, "Campaign briefing starts the music before deployment")

func _campaign() -> void:
	var game = fixture(true, false)
	_open_campaign(game)
	_start_wave(game)
	var music: AudioStreamPlayer = game.menu_music
	require(track(music, Score.BATTLE_PATH, true), "Campaign first wave does not load the same battle loop")
	var playback := music.get_stream_playback()
	game._end_wave()
	var panel = game.campaign_overlay
	require(panel.mode == "mid" and panel.dialogue_voice.playing and is_equal_approx(music.volume_db, Score.BATTLE_DB - 10.0), "Mid-campaign narration is not played over a ducked score")
	panel.skip_dialogue.pressed.emit()
	require(game.campaign_overlay == null and is_equal_approx(music.volume_db, Score.BATTLE_DB) and music.get_stream_playback() == playback, "Skipping narration neither restores nor preserves active battle music")
	_start_wave(game)
	# Exercise the real campaign survival check at its final scheduled wave.
	game.wave = int(game.campaign_state.mission["waves"])
	game._end_wave()
	panel = game.campaign_overlay
	require(game.campaign_won and is_instance_valid(game.finale_reveal) and track(music, Score.WIN_PATH, false), "Campaign victory does not replace battle music with its one-shot")
	require(panel.dialogue_voice.stream_paused and is_equal_approx(music.volume_db, Score.RESULT_DB), "Paused narrative under the battle reveal still ducks the score")
	game.finale_reveal.dismiss()
	require(panel.dialogue_voice.playing and not panel.dialogue_voice.stream_paused and is_equal_approx(music.volume_db, Score.RESULT_DB - 10.0), "Dismissed reveal does not resume narration and duck its outro score")
	var outro_playback := music.get_stream_playback()
	panel.skip_dialogue.pressed.emit()
	require(is_equal_approx(music.volume_db, Score.RESULT_DB) and music.get_stream_playback() == outro_playback, "Skipping epilogue restarts its music or leaves it ducked")
	await close(game)
	for muted in [false, true]:
		game = fixture(not muted)
		_open_campaign(game)
		_start_wave(game)
		game.gold[0] = 0
		game._check_vaults()
		require(game.phase == "END" and not game.campaign_won, "Vault defeat does not end the campaign")
		if muted:
			require(not game.menu_music.playing and game.menu_music.stream == null, "Defeat breaks campaign music mute")
		else:
			require(track(game.menu_music, Score.LOSS_PATH, false), "Campaign loss lacks its one-shot")
		await close(game)
