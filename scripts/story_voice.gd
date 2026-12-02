extends AudioStreamPlayer
## Load one spoken page at a time from the chapter's offline audio pack.

const ROOT := "res://assets/audio/campaign"
var soundtrack: AudioStreamPlayer
var pack: ZIPReader
var pack_path := ""
var music_volume := 0.0
var ducked := false

func _ready() -> void:
	finished.connect(_restore_music)

func speak(chapter: String, language: String, text: String) -> void:
	silence()
	if text.is_empty():
		return
	var path := "%s/%s-%s.zip" % [ROOT, chapter, language]
	if path != pack_path:
		_close_pack()
		if not FileAccess.file_exists(path):
			return
		var reader := ZIPReader.new()
		if reader.open(path) != OK:
			return
		pack = reader
		pack_path = path
	var clip := text.sha256_text() + ".mp3"
	if not pack.file_exists(clip):
		return
	var speech := AudioStreamMP3.new()
	speech.data = pack.read_file(clip)
	if speech.get_length() <= 0.0:
		return
	stream = speech
	if is_instance_valid(soundtrack):
		if soundtrack.has_method("set_dialogue_active"):
			soundtrack.call("set_dialogue_active", true)
			ducked = true
		elif soundtrack.playing:
			music_volume = soundtrack.volume_db
			soundtrack.volume_db = music_volume - 10.0
			ducked = true
	play()

func silence() -> void:
	stop()
	stream = null
	_restore_music()

func _restore_music() -> void:
	if ducked and is_instance_valid(soundtrack):
		if soundtrack.has_method("set_dialogue_active"):
			soundtrack.call("set_dialogue_active", false)
		else:
			soundtrack.volume_db = music_volume
	ducked = false

func _close_pack() -> void:
	if pack != null:
		pack.close()
		pack = null
	pack_path = ""

func _exit_tree() -> void:
	_restore_music()
	_close_pack()
