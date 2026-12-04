extends SceneTree
## Saved map selection, five distinct artworks, unchanged match and themed codex.
const Settings = preload("res://scripts/mobile_settings.gd")
const Battlefields = preload("res://scripts/battlefields.gd")
const Drain = preload("res://ci/drain_game_audio.gd")
var game

func _initialize() -> void:
	call_deferred("_run")

func require(value: bool, reason: String) -> bool:
	if not value:
		push_error(reason)
		quit(1)
	return value

func tap(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = pressed
		root.push_input(event, true)
	await process_frame
	await process_frame

func _run() -> void:
	DirAccess.remove_absolute("user://qa-battlefields.cfg")
	root.size = Vector2i(720, 1280)
	game = load("res://main.tscn").instantiate()
	game.presentation = Settings.new("user://qa-battlefields.cfg")
	game.presentation.language = "pl"
	# This artwork/navigation fixture deliberately covers every unlocked faction.
	game.account = game.AccountProgress.new("user://qa-smoke_battlefield_choices-account.cfg")
	game.account.total_xp = game.account.xp_for_level(20)
	# This is an artwork survey, not a payment test. Give the fixture a real
	# Rift purchase so all twenty faction/map combinations remain exercised.
	var map_wallet_path := "user://qa-board-art-wallet-" + Crypto.new().generate_random_bytes(6).hex_encode() + ".cfg"
	var map_wallet := preload("res://scripts/account_wallet.gd").new(map_wallet_path)
	map_wallet.balance = map_wallet.battlefield_price("void")
	if not require(map_wallet.buy_battlefield("void") == "saved", "Could not seed purchased artwork fixture"):
		return
	var map_service := preload("res://scripts/rewarded_ads.gd").new()
	map_service.wallet = map_wallet
	root.add_child(map_service)
	game.reward_ads = map_service
	root.add_child(game)
	await process_frame
	await process_frame
	if not require(game.presentation.battlefield == "standard" and game.epic_battlefield_texture.resource_path == Battlefields.STANDARD_PATH, "New player did not start on the balanced Standard map"):
		return
	if not _standard_art(game.epic_battlefield_texture):
		return
	var quick_play := game.main_menu_overlay.find_child("StartGame", true, false) as Button
	await tap(quick_play)
	var screen = game.selection_layer
	var picker: Button = screen.find_child("BattlefieldSelection", true, false)
	if not require(picker != null and not (picker is OptionButton) and picker.get_node_or_null("EpicButtonSurface") != null and picker.text.contains("Standard"), "Compact illustrated map trigger missing"):
		return
	await process_frame
	await process_frame
	await tap(picker)
	var modal: Control = screen.battlefield_dialog
	if not require(modal != null and screen.battlefield_position.text == "1 / 5" and screen.battlefield_preview.texture == game.epic_battlefield_texture, "The first preview does not show the actual new Standard artwork"):
		return
	for dimensions in [Vector2i(540, 960), Vector2i(720, 1440), Vector2i(1280, 720), Vector2i(720, 720), Vector2i(960, 540)]:
		root.size = dimensions
		game.size = Vector2(dimensions)
		for _frame in 6:
			await process_frame
		var bounds := Rect2(Vector2.ZERO, Vector2(dimensions)).grow(2)
		var art: Rect2 = screen.hero_art.get_global_rect()
		var map_bounds := picker.get_global_rect()
		var play: Control = screen.find_child("ConfirmFaction", true, false)
		if not require(bounds.encloses(art) and bounds.encloses(screen.footer.get_global_rect()) and art.end.y < map_bounds.position.y and not map_bounds.intersects(play.get_global_rect()), "Race picker overlaps or moves the map away from the bottom at " + str(dimensions)):
			return
		if not require(dimensions.y < 960 or art.size.y > 280, "Portrait does not use the available phone height"):
			return
		for card in screen.race_cards:
			if not require(bounds.encloses(card.get_global_rect()), "A faction card is hidden after device rotation"):
				return
		var panel: Control = screen.battlefield_panel
		var frame: TextureRect = screen.battlefield_preview
		if not require(bounds.encloses(panel.get_global_rect()) and frame.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED and frame.size.x >= dimensions.x * 0.62 and frame.size.y > 170, "Whole map should be large, uncropped and in safe bounds at %s: panel %s, art %s" % [dimensions, panel.get_global_rect(), frame.get_global_rect()]):
			return
		for control_name in ["PreviousBattlefield", "NextBattlefield", "CancelBattlefield", "ApplyBattlefield"]:
			var button: Button = modal.find_child(control_name, true, false)
			if not require(button.size.y >= 52 and panel.get_global_rect().encloses(button.get_global_rect()), "Modal touch target hidden or too small: " + control_name):
				return
	root.size = Vector2i(720, 1280)
	game.size = Vector2(720, 1280)
	for _frame in 6:
		await process_frame
	var back: Button = screen.find_child("BackFromRace", true, false)
	if not require(not screen.battlefield_panel.get_global_rect().has_point(back.get_global_rect().get_center()), "Outside-tap fixture overlaps the active panel"):
		return
	await tap(back)
	if not require(game.selection_layer == screen and is_instance_valid(modal) and screen.battlefield_dialog == modal, "Touches leaked through the modal to the race screen"):
		return
	var previous: Button = modal.find_child("PreviousBattlefield", true, false)
	await tap(previous)
	if not require(screen.battlefield_pending == 4 and screen.battlefield_preview.texture.resource_path.ends_with("battlefield_void.png") and game.presentation.battlefield == "standard", "Browsing should wrap without changing the saved or live map"):
		return
	var cancel: Button = modal.find_child("CancelBattlefield", true, false)
	await tap(cancel)
	if not require(screen.battlefield_dialog == null and game.presentation.battlefield == "standard" and picker.has_focus(), "Cancel changed the map or lost focus"):
		return
	picker.pressed.emit()
	screen._browse_battlefield(2)
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	if not require(game.selection_layer == screen and screen.battlefield_dialog == null and game.presentation.battlefield == "standard", "System Back should dismiss only the modal, without choosing"):
		return
	var paths: Array[String] = []
	var saved_gold: Array = game.gold.duplicate()
	for race in 4:
		screen.select_race(race)
		for index in 5:
			picker.pressed.emit()
			var saved: String = game.presentation.battlefield
			var start: int = screen.battlefield_pending
			screen._browse_battlefield(index - start)
			if not require(game.presentation.battlefield == saved and screen.battlefield_position.text == "%d / 5" % (index + 1), "Candidate should not persist before confirmation"):
				return
			var preview: Texture2D = screen.battlefield_preview.texture
			screen.battlefield_confirm.pressed.emit()
			var texture: Texture2D = game.epic_battlefield_texture
			if not require(texture != null and texture.get_width() >= 1600 and texture.get_height() >= 700 and texture.get_width() <= 2048, "Map is missing or exceeds the mobile texture budget"):
				return
			if race == 0:
				paths.append(texture.resource_path)
			if not require(game.selected_race == race and game.gold == saved_gold and preview == texture and screen.battlefield_dialog == null, "Confirm changes race/economy or applies the wrong artwork"):
				return
	if not require(paths.size() == 5 and paths[0] != paths[1] and paths[1] != paths[2] and paths[2] != paths[3] and paths[3] != paths[4], "Race maps reuse the same image"):
		return
	var restored = Settings.new("user://qa-battlefields.cfg")
	if not require(restored.battlefield == "void", "Map selection does not survive restart"):
		return
	game._change_language("en")
	var english_picker: Button = screen.find_child("BattlefieldSelection", true, false)
	english_picker.pressed.emit()
	if not require(english_picker.text.contains("Map: Void rift") and screen.battlefield_title.text == "Void rift" and screen.battlefield_confirm.text == "Use this map", "Map selection is not localized in English"):
		return
	game._change_language("pl")
	if not require(screen.battlefield_dialog == null and game.presentation.battlefield == "void", "Language rebuild did not dismiss safely or changed the saved map"):
		return
	game._back_from_race_selection()
	game._show_codex("carrier")
	var book = game.codex_overlay
	for option in [book.category_filter, book.race_filter, book.find_child("PreviewAction", true, false)]:
		if not require(option.get_node_or_null("EpicButtonSurface") != null and option.get_popup().has_theme_stylebox_override("panel"), "Book dropdowns still use stock Godot styling"):
			return
	for dimensions in [Vector2i(720, 1280), Vector2i(1280, 720), Vector2i(1560, 720), Vector2i(720, 1280)]:
		root.size = dimensions
		game.size = Vector2(dimensions)
		for _frame in 4:
			await process_frame
		if not require(book.codex_pages.vertical == (dimensions.x < dimensions.y) and book.detail_scroll.size.y >= 150 and book.footer.get_global_rect().end.y <= dimensions.y + 2, "Book does not reflow into reachable pages after rotation"):
			return
	game._close_codex()
	game._choose_faction(0)
	if not require(game.epic_battlefield_texture.resource_path.ends_with("battlefield_void.png"), "Starting a match resets selected map to faction default"):
		return
	# Loading a bad saved key must fall back without a missing-resource crash.
	var config := ConfigFile.new()
	config.set_value("display", "battlefield", "invalid")
	config.save("user://qa-battlefields-invalid.cfg")
	var invalid = Settings.new("user://qa-battlefields-invalid.cfg")
	if not require(invalid.battlefield == "standard", "Invalid map preference lacks a safe fallback"):
		return
	for path in ["user://qa-battlefields.cfg", "user://qa-battlefields-invalid.cfg", map_wallet_path, map_wallet_path + ".bak"]:
		DirAccess.remove_absolute(path)
	await Drain.free_game(self, game)
	if not await _standard_duel_geometry():
		return
	print("Battlefield choices PASSED: symmetric blue/red Standard, centered decks, equal duel paths and tap targets, uncropped modal across five layouts, 4 races × 5 maps, cancel/Back, persistence and responsive themed book")
	quit(0)

func _standard_art(texture: Texture2D) -> bool:
	var image := texture.get_image()
	if not require(image != null and image.get_size() == Vector2i(1920, 846), "Standard exceeds the mobile texture budget or changed its canvas"):
		return false
	for y in range(8, 846, 17):
		for x in range(6, 960, 13):
			var a := image.get_pixel(x, y)
			var b := image.get_pixel(1919 - x, y)
			if not require(is_equal_approx(a.v, b.v) and (x < 375 or a.is_equal_approx(b)),
				"Standard terrain/footprint is not mirrored at %d,%d" % [x, y]):
				return false
	var blue := image.get_pixel(91, 130)
	var red := image.get_pixel(1828, 130)
	if not require(blue.b > blue.r + 0.25 and red.r > red.b + 0.25, "Standard no longer differentiates teams"):
		return false
	for y in [263, 459, 654]:
		# The centre of each gameplay lane must cross its lit stone deck,
		# not the river or the darker vertical face beneath the bridge.
		var stone := image.get_pixel(959, y)
		if not require(stone.r > 0.82 and stone.g > 0.80 and stone.r > stone.b + 0.075,
			"Standard centreline misses a painted bridge deck at y=%d" % y):
			return false
	return true

func _standard_duel_geometry() -> bool:
	var profile := "user://qa-standard-battlefield.cfg"
	DirAccess.remove_absolute(profile)
	game = load("res://main.tscn").instantiate()
	game.presentation = Settings.new(profile)
	game.presentation.music_enabled = false
	root.add_child(game)
	await process_frame
	await process_frame
	var quick_play := game.main_menu_overlay.find_child("StartGame", true, false) as Button
	await tap(quick_play)
	var confirm := game.selection_layer.find_child("ConfirmFaction", true, false) as Button
	await tap(confirm)
	if not require(game.phase == "PREP" and game.epic_battlefield_texture.resource_path == Battlefields.STANDARD_PATH, "An actual Standard duel did not use the fixed board"):
		return false
	var world: Vector2 = game._battlefield_world_size()
	var span := 2.0 * float(game.WORLD_HALF_LENGTH)
	for dimensions in [Vector2i(720, 1280), Vector2i(1280, 720)]:
		root.size = dimensions
		game.size = Vector2(dimensions)
		for _frame in 6:
			await process_frame
		var placement: Transform2D = game._iso_transform()
		var visible := Rect2(Vector2.ZERO, game.arena.size).grow(0.5)
		var art_min: Vector2 = placement * (-world * 0.5)
		var art_max: Vector2 = placement * (world * 0.5)
		if not require(visible.has_point(art_min) and visible.has_point(art_max), "Standard art is cropped after rotating the phone"):
			return false
		for road in 3:
			var start: Vector2 = game._point(road, 0.0, 0)
			var goal: Vector2 = game._point(road, 0.0, 1)
			if not require(is_equal_approx(start.distance_to(goal), span),
				"Standard changes the shared travel distance"):
				return false
			for i in range(17):
				var t := float(i) / 16.0
				var left: Vector2 = game._point(road, t, 0)
				var right: Vector2 = game._point(road, t, 1)
				if not require(absf(left.x + right.x) < 0.001 and is_equal_approx(left.y, right.y)
					and absf(start.distance_to(left) - goal.distance_to(right)) < 0.001,
					"Duel route or travel distance favours one team"):
					return false
			for side in 2:
				var tap_point: Vector2 = placement * game._point(road, 0.29, side)
				for pressed in [true, false]:
					var touch := InputEventScreenTouch.new()
					touch.position = tap_point
					touch.pressed = pressed
					game._arena_input(touch)
				if not require(game.lane == road, "The matching road does not respond on both sides after rotation"):
					return false
	await Drain.free_game(self, game)
	DirAccess.remove_absolute(profile)
	return true
