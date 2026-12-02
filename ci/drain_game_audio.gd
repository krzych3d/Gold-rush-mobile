extends RefCounted
## Godot 4.2 retires Ogg playback asynchronously, also in headless mode.
## Real matches remain in the tree across frames; instant-exit smoke tests
## must let the mixer release its playback refs before shutting down.
static func free_game(tree: SceneTree, game: Node) -> void:
	await tree.process_frame
	for node in game.find_children("*", "AudioStreamPlayer", true, false):
		var player := node as AudioStreamPlayer
		player.stop()
		player.stream = null
	await tree.create_timer(0.20).timeout
	game.queue_free()
	await tree.process_frame
