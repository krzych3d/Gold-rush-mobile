extends SceneTree
const Brand = preload("res://scripts/studio_branding.gd")
const StartupScene = preload("res://startup.tscn")
var failures: Array[String] = []

# Layout testing does not wait on I/O or add fake hold time to the release.
class WaitingForAssets:
	extends "res://scripts/studio_intro.gd"
	var requests := 0
	func _request_load() -> void:
		requests += 1

func _initialize() -> void: call_deferred("run")
func require(value: bool, reason: String) -> void:
	if not value:
		failures.append(reason)
		push_error(reason)
func settle() -> void:
	for _frame in 8: await process_frame

func _bounded(item: Control, dimensions: Vector2i) -> bool:
	var rect := item.get_global_rect()
	return rect.position.x >= -0.1 and rect.position.y >= -0.1 and rect.end.x <= dimensions.x + 0.1 and rect.end.y <= dimensions.y + 0.1

func _check_layouts() -> void:
	# Measure the intentionally tiny logical layouts, not the physical pixels
	# of a viewport that the shipping project expands to a 720px short edge.
	var previous_scale := root.content_scale_mode
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for language in ["pl", "en"]:
		var intro := WaitingForAssets.new()
		intro.preferences.language = language
		intro.preferences.reduced_motion = true
		root.add_child(intro)
		for dimensions in [Vector2i(320, 568), Vector2i(540, 960), Vector2i(720, 1440), Vector2i(1280, 720), Vector2i(640, 360)]:
			root.size = dimensions
			await settle()
			for item in [intro.surface, intro.emblem, intro.heading, intro.author, intro.skip, intro.status, intro.engine_logo]:
				require(_bounded(item, dimensions), "%s %s is clipped at %s in %s" % [item.name, item.get_global_rect(), dimensions, language])
			require(intro.column.get_global_rect().end.y <= intro.skip.position.y, "Creator or engine credit overlaps the skip action at %s in %s (body %s, button %s)" % [dimensions, language, intro.column.get_global_rect(), intro.skip.get_rect()])
			require(intro.author.text == Brand.credit(language) and intro.author.text.contains("krzych3d"), "Creator identity is missing or incorrectly localized")
			require(intro.engine_logo.texture != null and intro.engine_logo.visible and intro.column.modulate.a == 1.0, "Godot or creator artwork is hidden, including in reduced motion")
		intro.request_skip()
		require(not intro.creator_card.visible and intro.loading_card.visible and not intro.skip.visible and intro.status.visible, "Skip does not immediately disclose a meaningful loading screen")
		intro._loading_failed()
		require(intro.load_failed and intro.loading_card.visible and intro.skip.visible and intro.background.color.a == 1.0, "Loading failure leaves a blank screen or lacks retry")
		intro.skip.pressed.emit()
		require(intro.requests == 2, "Retry no longer calls the loader")
		intro.queue_free()
		await process_frame
	root.content_scale_mode = previous_scale
	await process_frame

func _click_skip(intro) -> void:
	var point: Vector2 = intro.skip.get_global_rect().get_center()
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = point
		click.pressed = down
		root.push_input(click, true)

func _launch(automatic: bool) -> void:
	var intro = StartupScene.instantiate()
	intro.preferences.language = "en" if automatic else "pl"
	intro.preferences.reduced_motion = automatic
	root.size = Vector2i(540, 960) if automatic else Vector2i(1280, 720)
	root.add_child(intro)
	current_scene = intro
	if not automatic:
		_click_skip(intro)
		require(intro.skip_requested and intro.loading_card.visible and intro.engine_logo.visible and intro.background.color.a == 1.0,
			"Real click on Skip removes the loading view or engine branding")
	var saw_initialized_behind_loader := false
	for _frame in 900:
		await process_frame
		require(current_scene != null, "Old launch screen was removed before the gameplay scene was mounted")
		if not is_instance_valid(intro) or current_scene != intro: break
		require(intro.surface.is_visible_in_tree() and intro.background.color.a == 1.0 and intro.status.is_visible_in_tree(),
			"An actual startup frame loses the opaque loading surface or status")
		if is_instance_valid(intro.pending_game):
			saw_initialized_behind_loader = true
			require(intro.pending_game.is_node_ready() and intro.pending_game.main_menu_overlay != null and intro.loading_card.is_visible_in_tree()
				and intro.pending_game.process_mode == Node.PROCESS_MODE_DISABLED, "The menu initializes without the visible, input-blocking loader")
			require(intro.status.text == ("Preparing the menu…" if automatic else "Przygotowuję menu…"), "Loading phase is not truthful or localized")
	var game := current_scene
	require(saw_initialized_behind_loader and game != null and game.scene_file_path == Brand.MAIN_SCENE,
		"Loading cannot hand the first fully initialized frame to the shipping game")
	if game != null and game.scene_file_path == Brand.MAIN_SCENE:
		require(game.process_mode != Node.PROCESS_MODE_DISABLED and game.main_menu_overlay.find_child("StartGame", true, false) != null,
			"Studio handoff did not activate the real menu")
		require(not is_instance_valid(intro), "Loading canvas remains on top after successful startup")
		game._show_settings()
		await settle()
		var credit := game.settings_overlay.find_child("PermanentCreatorCredit", true, false) as Label
		require(credit != null and credit.text.contains("krzych3d"), "Settings lose the permanent author credit")
		require(game.scene_file_path == "res://main.tscn", "Duel replay could restart the studio intro")
		for item in game.find_children("*", "AudioStreamPlayer", true, false):
			var player := item as AudioStreamPlayer
			player.volume_db = -80.0
			player.stream_paused = false
			player.stop()
			player.stream = null
	if is_instance_valid(game):
		game.queue_free()
		current_scene = null
	await process_frame

func run() -> void:
	require(ProjectSettings.get_setting("application/run/main_scene") == "res://startup.tscn", "Production startup bypasses the loader")
	require(ProjectSettings.get_setting("application/config/icon") == "res://assets/branding/vault_wars_icon.png", "Engine branding replaced the Vault Wars app icon")
	require(ProjectSettings.get_setting("application/boot_splash/show_image") == true
		and String(ProjectSettings.get_setting("application/boot_splash/image", "")).is_empty(), "Native launch no longer uses the Godot splash")
	await _check_layouts()
	await _launch(false)
	await _launch(true)
	await create_timer(0.12).timeout
	print("Studio intro PASSED: visible through scene setup, real tap/automatic startup, native and in-game Godot marks, no empty frame, retry, PL/EN and five phone layouts" if failures.is_empty() else "Studio intro FAILED")
	quit(0 if failures.is_empty() else 1)
