extends RefCounted
## Imported, locally packaged tracks. Missing optional files must not break a match.

const MENU_PATH := "res://assets/audio/enchanted_vault_theme.wav"
const MENU_DB := -9.0
const PREP_DB := -18.0
const BATTLE_PATH := "res://assets/audio/tad/battle.ogg"
const WIN_PATH := "res://assets/audio/tad/win.ogg"
const LOSS_PATH := "res://assets/audio/tad/loss.ogg"
const BATTLE_DB := -12.0
const RESULT_DB := -8.0
const OutcomeMusic = preload("res://scripts/outcome_music.gd")

static func _track(path: String, loop: bool) -> AudioStreamOggVorbis:
	if not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStreamOggVorbis
	if stream == null or stream.get_length() <= 0.0:
		return null
	stream.loop = loop
	stream.loop_offset = 0.0
	return stream

static func menu() -> AudioStreamWAV:
	if not ResourceLoader.exists(MENU_PATH):
		return null
	var stream := load(MENU_PATH) as AudioStreamWAV
	if stream == null or stream.get_length() <= 0.0:
		return null
	# The build-generated WAV does not carry loop points.
	stream.loop_begin = 0
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return stream

static func battle() -> AudioStreamOggVorbis:
	return _track(BATTLE_PATH, true)

static func duel_result(victory: bool, draw: bool) -> AudioStreamOggVorbis:
	# A draw has no licensed cue. Silence is neutral; no synth or fake defeat.
	return null if draw else _track(WIN_PATH if victory else LOSS_PATH, false)

static func result(victory: bool) -> AudioStream:
	var track := duel_result(victory, false)
	# Keep the existing fallback for campaign scenes, not ordinary duels.
	return track if track != null else OutcomeMusic.render(victory)
