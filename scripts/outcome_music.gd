extends RefCounted
## Pre-rendered original motif variations. The results screen still owns its
## player and ad-pause behavior; this helper does not synthesize at runtime.
const ROOT := "res://assets/audio/score"

static func render(victory: bool, draw: bool = false) -> AudioStreamOggVorbis:
	var cue_name := "draw" if draw else ("win" if victory else "loss")
	var path := "%s/%s.ogg" % [ROOT, cue_name]
	if not ResourceLoader.exists(path):
		return null
	var cue := load(path) as AudioStreamOggVorbis
	if cue != null:
		cue.loop = false
	return cue
