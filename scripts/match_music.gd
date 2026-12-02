extends RefCounted
## Imported, locally packaged tracks. Missing optional files must not break a match.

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

static func battle() -> AudioStreamOggVorbis:
	return _track(BATTLE_PATH, true)

static func result(victory: bool, draw: bool = false) -> AudioStream:
	if not draw:
		var track := _track(WIN_PATH if victory else LOSS_PATH, false)
		if track != null:
			return track
	# Keep the existing draw cue and the old one-shots as safe fallbacks.
	return OutcomeMusic.render(victory, draw)
