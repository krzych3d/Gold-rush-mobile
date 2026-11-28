extends SceneTree
const Intro = preload("res://scripts/studio_intro.gd")
const Brand = preload("res://scripts/studio_branding.gd")
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func require(value: bool, reason: String) -> void:
	if not value:
		failures.append(reason)
		push_error(reason)
func settle() -> void:
	for _frame in 8: await process_frame
func run() -> void:
	require(ProjectSettings.get_setting("application/run/main_scene") == "res://startup.tscn", "Production startup bypasses the studio intro")
	require(ProjectSettings.get_setting("application/config/icon") == "res://assets/branding/vault_wars_icon.png", "Project retains the engine icon")
	for language in ["pl", "en"]:
		var intro = Intro.new()
		intro.preferences.language = language
		intro.preferences.reduced_motion = true
		intro.hold_seconds = 9999
		root.add_child(intro)
		for dimensions in [Vector2i(320, 568), Vector2i(540, 960), Vector2i(720, 1440), Vector2i(1280, 720), Vector2i(640, 360)]:
			root.size = dimensions
			intro.size = Vector2(dimensions)
			await settle()
			for item in [intro.emblem, intro.heading, intro.author, intro.skip]:
				var rect: Rect2 = item.get_global_rect()
				require(rect.position.x >= -0.1 and rect.position.y >= -0.1 and rect.end.x <= dimensions.x + 0.1 and rect.end.y <= dimensions.y + 0.1, "Studio art, credit or skip is clipped at %s in %s" % [dimensions, language])
			require(intro.column.get_global_rect().end.y <= intro.skip.position.y, "Creator credit overlaps the skip action")
			require(intro.author.text == Brand.credit(language) and intro.author.text.contains("krzych3d"), "Creator identity is missing or incorrectly localized")
			require(intro.column.modulate.a == 1.0 and intro.get_child_count() == 3, "Reduced motion hides the brand or adds costly effects")
		intro.queue_free()
		await process_frame
	# Exercise the same real scene change used by a cold launch, including a tap
	# before asynchronous loading has finished. No test-only game scene is used.
	for automatic in [false, true]:
		var intro = load("res://startup.tscn").instantiate()
		intro.preferences.reduced_motion = true
		intro.hold_seconds = 0.0 if automatic else 9999.0
		root.add_child(intro)
		current_scene = intro
		if not automatic: intro.skip.pressed.emit()
		for _frame in 600:
			await process_frame
			if current_scene != intro: break
		require(current_scene != intro and current_scene != null and current_scene.scene_file_path == Brand.MAIN_SCENE, "Studio intro cannot hand off to the shipping game")
		if current_scene != null and current_scene != intro:
			var game = current_scene
			require(game.main_menu_overlay != null and game.main_menu_overlay.find_child("StartGame", true, false) != null, "Studio handoff does not open the main menu")
			game._show_settings()
			await settle()
			var credit = game.settings_overlay.find_child("PermanentCreatorCredit", true, false)
			require(credit != null and credit.text.contains("krzych3d"), "Settings lose the permanent author credit")
			require(game.scene_file_path == "res://main.tscn", "Duel replay could restart the studio intro")
		current_scene.queue_free()
		current_scene = null
		await process_frame
	print("Studio intro PASSED: real automatic/tap startup, async handoff, PL/EN, reduced motion, five phone sizes, permanent author credit and direct gameplay reload" if failures.is_empty() else "Studio intro FAILED")
	quit(0 if failures.is_empty() else 1)
