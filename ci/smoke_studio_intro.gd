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

func _branding_visible(intro) -> bool:
	return intro.heading.is_visible_in_tree() and intro.heading.text == Brand.STUDIO \
		and intro.author.is_visible_in_tree() and intro.author.text == Brand.credit(intro.preferences.language) \
		and intro.emblem.is_visible_in_tree() and intro.emblem.texture == Brand.EMBLEM \
		and intro.engine_logo.is_visible_in_tree() and intro.engine_logo.texture != null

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
		for skipped in [false, true]:
			if skipped:
				intro.request_skip()
				require(intro.emblem.is_visible_in_tree() and intro.loading_card.visible and not intro.skip.visible and intro.status.visible, "Skip does not immediately disclose a meaningful loading screen")
			for dimensions in [Vector2i(320, 568), Vector2i(540, 960), Vector2i(720, 1440), Vector2i(1280, 720), Vector2i(640, 360)]:
				root.size = dimensions
				await settle()
				var items := [intro.surface, intro.emblem, intro.heading, intro.author, intro.status, intro.engine_logo]
				items.append_array([intro.loading_title] if skipped else [intro.skip])
				for item in items:
					require(_bounded(item, dimensions), "%s %s is clipped at %s in %s (skip=%s)" % [item.name, item.get_global_rect(), dimensions, language, skipped])
				require(skipped or intro.column.get_global_rect().end.y <= intro.skip.position.y, "Studio/engine credits overlap the skip action at %s in %s" % [dimensions, language])
				require(_branding_visible(intro) and intro.column.modulate.a == 1.0, "Dragonforge Studio, creator or Godot is missing at %s in %s (skip=%s)" % [dimensions, language, skipped])
		intro._loading_failed()
		require(intro.load_failed and intro.loading_card.visible and intro.skip.visible and intro.background.color.a == 1.0 and _branding_visible(intro), "Loading failure leaves a blank screen or lacks retry")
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

func _launch(automatic: bool, dimensions: Vector2i) -> void:
	var intro = StartupScene.instantiate()
	intro.preferences.language = "en" if automatic else "pl"
	intro.preferences.reduced_motion = automatic
	root.size = dimensions
	root.add_child(intro)
	current_scene = intro
	if not automatic:
		_click_skip(intro)
		require(intro.skip_requested and intro.loading_card.visible and _branding_visible(intro) and intro.background.color.a == 1.0,
			"Real click on Skip removes the loading view, studio, creator or engine branding")
	var saw_initialized_behind_loader := false
	for _frame in 900:
		await process_frame
		require(current_scene != null, "Old launch screen was removed before the gameplay scene was mounted")
		if not is_instance_valid(intro) or current_scene != intro: break
		require(intro.surface.is_visible_in_tree() and intro.background.color.a == 1.0 and intro.status.is_visible_in_tree(),
			"An actual startup frame loses the opaque loading surface or status")
		require(_branding_visible(intro), "An actual startup frame loses Dragonforge Studio, krzych3d or Godot before the menu is ready")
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
	var boot_path := String(ProjectSettings.get_setting("application/boot_splash/image"))
	require(ProjectSettings.get_setting("application/boot_splash/show_image") == true
		and ProjectSettings.get_setting("application/boot_splash/fullsize") == true
		and boot_path == "res://assets/branding/vault_wars_godot_boot.png", "Engine launch no longer shows the aspect-preserving branded Godot PNG")
	var native := load(boot_path) as Texture2D
	require(native != null and native.get_size() == Vector2(720, 384), "The engine boot PNG is missing or damaged")
	require(int(ProjectSettings.get_setting("application/boot_splash/minimum_display_time", 0)) == 0, "Branding adds a forced splash delay")
	await _check_layouts()
	await _launch(false, Vector2i(540, 960))
	await _launch(false, Vector2i(1280, 720))
	await _launch(true, Vector2i(540, 960))
	await create_timer(0.12).timeout
	print("Studio intro PASSED: Dragonforge emblem, Studio, krzych3d and Godot before and after Skip, native PNG, real portrait/landscape startup, no forced wait or empty frame, retry and PL/EN" if failures.is_empty() else "Studio intro FAILED")
	quit(0 if failures.is_empty() else 1)
