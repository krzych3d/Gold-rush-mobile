extends RefCounted
## The licensed score is exclusively imported Ogg. Missing music means silence.

const MENU_PATH := "res://assets/audio/tad/menu.ogg"
const MENU_DB := -17.0
const PREP_DB := -18.0
const CAMPAIGN_PREP_DB := -17.0
const BATTLE_PATH := "res://assets/audio/tad/battle.ogg"
const WIN_PATH := "res://assets/audio/tad/win.ogg"
const LOSS_PATH := "res://assets/audio/tad/loss.ogg"
const BATTLE_DB := -12.0
const RESULT_DB := -8.0
# StoryCampaign book IDs are not necessarily the playable race (the shared finale is book 4).
const CAMPAIGN_PATHS := [
	"res://assets/audio/tad/campaign_dwarves.ogg",
	"res://assets/audio/tad/campaign_goblins.ogg",
	"res://assets/audio/tad/campaign_elves.ogg",
	"res://assets/audio/tad/campaign_voidborn.ogg",
]

static func _track(path: String, loop: bool) -> AudioStreamOggVorbis:
	if not ResourceLoader.exists(path, "AudioStreamOggVorbis"):
		return null
	var stream := load(path) as AudioStreamOggVorbis
	if stream == null or stream.get_length() <= 0.0:
		return null
	stream.loop = loop
	stream.loop_offset = 0.0
	return stream

static func menu() -> AudioStreamOggVorbis:
	return _track(MENU_PATH, true)

static func battle() -> AudioStreamOggVorbis:
	return _track(BATTLE_PATH, true)

static func campaign(book: int) -> AudioStreamOggVorbis:
	# The anthology and cross-faction finale share the neutral Citadel Dawn cue.
	if book == -1 or book == 4:
		return menu()
	if book < 0 or book >= CAMPAIGN_PATHS.size():
		return null
	return _track(CAMPAIGN_PATHS[book], true)

static func result(victory: bool, draw: bool = false) -> AudioStreamOggVorbis:
	# A draw has no licensed cue. Silence is neutral; no synth or fake defeat.
	return null if draw else _track(WIN_PATH if victory else LOSS_PATH, false)
