extends SceneTree
# Isolated test of the director using the same streams and transitions as the game.
const Score = preload("res://scripts/battle_score.gd")
const Outcome = preload("res://scripts/outcome_music.gd")
var failures := PackedStringArray()

func _initialize() -> void:
	call_deferred("_exercise")

func expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error(label)

func wait_mix() -> void:
	await create_timer(0.45).timeout

func _exercise() -> void:
	var player := Score.new()
	player.set_music_enabled(false)
	root.add_child(player)
	player.start_menu()
	var menu := player.stream as AudioStreamOggVorbis
	expect(menu != null and menu.loop and menu.get_length() > 24.0, "menu loop imported")
	expect(not player.playing, "mute startup does not allocate a playing stream")
	player.set_music_enabled(true)
	expect(player.playing and not player.stream_paused, "menu starts when enabled")
	var initial_level := player.volume_db
	player.set_dialogue_active(true)
	expect(is_equal_approx(initial_level - player.volume_db, 12.0), "narration ducks the music 12 dB")
	player.start_battle(true)
	await wait_mix()
	var battle := player.stream as AudioStreamOggVorbis
	expect(battle != null and battle.loop and battle != menu, "battle uses a separate loop")
	expect(is_equal_approx(player.volume_db, -25.5), "dialogue remains ducked across track change")
	player.start_finale()
	player.start_finale()
	await wait_mix()
	expect(player.cue_name == "finale" and player.stream != battle, "final wave switches cues once")
	player.resolve("loss", true)
	await wait_mix()
	var loss := player.stream as AudioStreamOggVorbis
	expect(loss != null and not loss.loop and player.cue_name == "loss", "campaign plays a one-shot resolution")
	expect(is_equal_approx(player.volume_db, -26.5), "result cue remains below narration")
	player.set_dialogue_active(false)
	expect(is_equal_approx(player.volume_db, -14.5), "dialogue ending restores current cue level")
	player.start_battle(false)
	await wait_mix()
	player.resolve("draw", false)
	expect(not player.playing and player.stream == null, "normal battle leaves result sound to the cinematic")
	var win := Outcome.render(true)
	var draw := Outcome.render(false, true)
	expect(win != null and loss != null and draw != null and win != loss and win != draw and loss != draw,
		"victory, loss and draw have distinct streams")
	expect(win != null and draw != null and not win.loop and not draw.loop and win.get_length() > 4.0
		and draw.get_length() > 4.0, "result cues are not looped and have room to resolve")
	player.stop()
	player.stream = null
	menu = null
	battle = null
	loss = null
	win = null
	draw = null
	player.queue_free()
	# Let the headless audio driver's background buffer retire its last playback.
	await create_timer(0.20).timeout
	print("Vault battle score smoke: ", "PASS" if failures.is_empty() else str(failures))
	call_deferred("quit", 0 if failures.is_empty() else 1)
