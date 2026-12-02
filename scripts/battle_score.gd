extends AudioStreamPlayer
## Scene-owned music director. Keeps just one loop playing; no generated audio
## buffers or per-frame synthesis. StoryVoice can duck it across track changes.
const OutcomeMusic = preload("res://scripts/outcome_music.gd")
const ROOT := "res://assets/audio/score"
const DUCK_DB := -12.0
const TRANSITION_FLOOR_DB := -28.0

var cue_name := ""
var _base_db := -12.0
var _mix_offset_db := 0.0
var _music_enabled := true
var _speech_active := false
var _battle_open := false
var _campaign_battle := false
var _transition: Tween

func set_music_enabled(enabled: bool) -> void:
	if _music_enabled == enabled:
		return
	_music_enabled = enabled
	stream_paused = not enabled
	if enabled and stream != null and not playing:
		play()

func set_dialogue_active(active: bool) -> void:
	_speech_active = active
	_apply_mix()

func start_menu() -> void:
	_battle_open = false
	_transition_to("menu", _cue_stream("menu"), -12.0, 0.24)

func start_battle(is_campaign: bool) -> void:
	_battle_open = true
	_campaign_battle = is_campaign
	_transition_to("battle", _cue_stream("battle"), -13.5 if is_campaign else -11.0, 0.33)

func start_finale() -> void:
	if not _battle_open or cue_name == "finale":
		return
	_transition_to("finale", _cue_stream("finale"), -13.0 if _campaign_battle else -9.5, 0.24)

func resolve(outcome: String, is_campaign: bool) -> void:
	if not _battle_open or outcome not in ["win", "loss", "draw"]:
		return
	_battle_open = false
	if not is_campaign:
		# The existing results screen owns the duel's cue and ad-pause behavior.
		_cancel_transition()
		stop()
		stream = null
		cue_name = ""
		return
	_transition_to(outcome, OutcomeMusic.render(outcome == "win", outcome == "draw"), -14.5, 0.17)

func _cue_stream(name: String) -> AudioStreamOggVorbis:
	var path := "%s/%s.ogg" % [ROOT, name]
	if not ResourceLoader.exists(path):
		return null
	var cue := load(path) as AudioStreamOggVorbis
	if cue != null:
		cue.loop = true
	return cue

func _transition_to(name: String, cue: AudioStream, gain: float, length: float) -> void:
	if cue == null:
		return
	_cancel_transition()
	cue_name = name
	if not is_inside_tree() or not playing or stream_paused:
		_install(cue, gain, 0.0)
		return
	_transition = create_tween()
	_transition.tween_method(_set_mix_offset, _mix_offset_db, TRANSITION_FLOOR_DB, length * 0.55)
	_transition.tween_callback(_install.bind(cue, gain, TRANSITION_FLOOR_DB))
	_transition.tween_method(_set_mix_offset, TRANSITION_FLOOR_DB, 0.0, length * 0.45)

func _install(cue: AudioStream, gain: float, mix_offset: float) -> void:
	stop()
	stream = cue
	_base_db = gain
	_set_mix_offset(mix_offset)
	if _music_enabled:
		play()
	# Respect muted startup without allocating a paused Ogg playback.
	stream_paused = not _music_enabled

func _cancel_transition() -> void:
	if _transition != null and _transition.is_valid():
		_transition.kill()
	_transition = null

func _set_mix_offset(value: float) -> void:
	_mix_offset_db = value
	_apply_mix()

func _apply_mix() -> void:
	volume_db = _base_db + _mix_offset_db + (DUCK_DB if _speech_active else 0.0)


func _exit_tree() -> void:
	_cancel_transition()
	stop()
	stream = null
