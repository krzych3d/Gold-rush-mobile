extends SceneTree
## Real language switching, persistence, all guide entries and live battle captions.
const L10n = preload("res://scripts/localization.gd")
const Catalog = preload("res://scripts/game_catalog.gd")
const Settings = preload("res://scripts/mobile_settings.gd")
var game

func _initialize() -> void:
	call_deferred("_run")

func require(condition: bool, reason: String) -> bool:
	if not condition:
		push_error(reason)
		quit(1)
	return condition

func _has_polish(text: String) -> bool:
	for character in "ąćęłńóśźżĄĆĘŁŃÓŚŹŻ":
		if text.contains(character):
			return true
	return false

func _settle() -> void:
	await process_frame
	await process_frame

func _tap(control: Control) -> void:
	var point: Vector2 = control.get_global_rect().get_center()
	for down in [true, false]:
		var input := InputEventMouseButton.new()
		input.button_index = MOUSE_BUTTON_LEFT
		input.position = point
		input.pressed = down
		root.push_input(input, true)
	await _settle()

func _key(code: Key) -> void:
	for down in [true, false]:
		var input := InputEventKey.new()
		input.keycode = code
		input.pressed = down
		root.push_input(input, true)
	await _settle()

func _choice(screen: Control, locale: String) -> Button:
	return screen.find_child("Language" + locale.to_upper(), true, false) as Button

func _check_picker(screen: Control, locale: String) -> bool:
	var selected := _choice(screen, locale)
	var alternate := _choice(screen, "en" if locale == "pl" else "pl")
	var location := str(screen.name) + "/" + locale
	if not require(is_instance_valid(selected) and is_instance_valid(alternate), "Missing language control at " + location):
		return false
	if not require(selected.button_pressed and not alternate.button_pressed and not selected.disabled and not alternate.disabled, "Selection and enabled state are incorrect at " + location):
		return false
	if not require(selected.button_group == alternate.button_group and not selected.button_group.allow_unpress, "The picker can lose its single selection at " + location):
		return false
	var extent := Rect2(Vector2.ZERO, game.size)
	if not require(extent.encloses(selected.get_global_rect()) and extent.encloses(alternate.get_global_rect()) and not selected.get_global_rect().intersects(alternate.get_global_rect()) and minf(selected.size.y, alternate.size.y) >= 48, "Language targets overlap or leave viewport at " + location + " " + str(game.size)):
		return false
	var selected_fill := selected.get_theme_stylebox("pressed") as StyleBoxFlat
	var selected_hover := selected.get_theme_stylebox("hover_pressed") as StyleBoxFlat
	var normal_fill := alternate.get_theme_stylebox("normal") as StyleBoxFlat
	var hover_fill := alternate.get_theme_stylebox("hover") as StyleBoxFlat
	var focus := alternate.get_theme_stylebox("focus") as StyleBoxFlat
	if not require(selected_fill != null and selected_hover != null and normal_fill != null and hover_fill != null and focus != null, "Missing explicit selection or focus style at " + location):
		return false
	return require(minf(selected_fill.bg_color.get_luminance(), selected_hover.bg_color.get_luminance()) > maxf(normal_fill.bg_color.get_luminance(), hover_fill.bg_color.get_luminance()) + 0.3 and focus.bg_color.a == 0.0 and focus.border_color.b > focus.border_color.r, "Hover/focus can be mistaken for the saved language at " + location)

func _run() -> void:
	root.size = Vector2i(720, 1280)
	game = load("res://main.tscn").instantiate()
	game.presentation = Settings.new("user://qa-languages.cfg")
	game.presentation.language = "pl"
	game.presentation.reduced_motion = true
	# This artwork/navigation fixture deliberately covers every unlocked faction.
	game.account = game.AccountProgress.new("user://qa-smoke_localization-account.cfg")
	game.account.total_xp = game.account.xp_for_level(20)
	root.add_child(game)
	await process_frame
	await process_frame
	var home: Control = game.main_menu_overlay
	if not _check_picker(home, "pl"):
		return
	_choice(home, "pl").grab_focus()
	await _key(KEY_TAB)
	if not require(_choice(home, "en").has_focus() and game.presentation.language == "pl" and _choice(home, "pl").button_pressed, "Tab focus falsely changes the selected language"):
		return
	await _key(KEY_ENTER)
	if not require(game.presentation.language == "en" and home.find_child("StartGame", true, false).text == "QUICK PLAY" and _choice(home, "en").has_focus(), "Keyboard switch failed to update labels or retain focus"):
		return
	if not _check_picker(home, "en"):
		return
	await _tap(_choice(home, "en"))
	if not _check_picker(home, "en"):
		return
	game._show_settings()
	await _settle()
	var settings: Control = game.settings_overlay
	if not _check_picker(settings, "en"):
		return
	await _tap(_choice(settings, "pl"))
	if not require(game.presentation.language == "pl" and _choice(settings, "pl").text == "Polski" and _choice(settings, "en").text == "English", "Settings touch switch no longer translates immediately"):
		return
	if not _check_picker(settings, "pl"):
		return
	for dimensions in [Vector2i(540, 960), Vector2i(960, 540), Vector2i(720, 1280)]:
		root.size = dimensions
		game.size = Vector2(dimensions)
		await _settle()
		if not _check_picker(settings, "pl"):
			return
	game._close_settings()
	await _settle()
	if not _check_picker(home, "pl"):
		return
	game._open_wardrobe()
	await _settle()
	var wardrobe = game.wardrobe_overlay
	if not _check_picker(wardrobe, "pl"):
		return
	wardrobe._select_race(3)
	wardrobe._select_skin("namescribe")
	var wallet_balance: int = game._wallet().balance
	var selected_costumes: Dictionary = game.wardrobe.selected.duplicate(true)
	for dimensions in [Vector2i(540, 960), Vector2i(960, 540)]:
		root.size = dimensions
		game.size = Vector2(dimensions)
		await _settle()
		var code := "en" if dimensions.x < dimensions.y else "pl"
		await _tap(_choice(wardrobe, code))
		if not _check_picker(wardrobe, code):
			return
		if not require(game.presentation.language == code and wardrobe.race == 3 and wardrobe.skin == "namescribe" and game._wallet().balance == wallet_balance and game.wardrobe.selected == selected_costumes, "Wardrobe language switch changed a costume or balance"):
			return
	game._close_wardrobe()
	await _settle()
	if not _check_picker(home, "pl"):
		return
	var persisted = Settings.new("user://qa-languages.cfg")
	if not require(persisted.language == "pl", "Language does not survive restart"):
		return
	root.size = Vector2i(720, 1280)
	game.size = Vector2(720, 1280)
	game._open_race_selection()
	for race in 4:
		game.selection_layer.select_race(race)
		for code in ["en", "pl"]:
			game._change_language(code)
			await process_frame
			if not require(game.selected_race == race and game.selection_layer.focus_race == race, "Switching language changes the chosen race"):
				return
			var expected: String = L10n.t(Catalog.RACE_TITLES[race]).to_upper()
			if not require(game.selection_layer.hero_name.text == expected, "Faction nameplate is not localized"):
				return
	for code in ["en", "pl"]:
		game._change_language(code)
		for race in 4:
			var entries: Array[Dictionary] = Catalog.entries(game, race)
			if not require(entries.size() == 21, "Language changes guide coverage"):
				return
			for entry in entries:
				if code == "en":
					for field in ["title", "body", "tip", "limit", "category", "stats"]:
						if not require(not _has_polish(str(entry[field])), "Untranslated guide field: %s/%s" % [entry["id"], field]):
							return
		game._show_codex("spikes")
		var guide = game.codex_overlay
		guide.search.text = "Spikes" if code == "en" else "Kolce"
		guide._filter_entries()
		if not require(not guide.filtered_entries.is_empty(), "Search does not use translated text"):
			return
		game._close_codex()
	game._choose_faction(0)
	game._select_lane(2)
	game._buy_unit(0)
	var saved_gold: Array = game.gold.duplicate()
	var saved_orders: Array = game.orders[0].duplicate(true)
	for code in ["en", "pl", "en"]:
		game._change_language(code)
		await process_frame
		if not require(game.phase == "PREP" and game.gold == saved_gold and game.orders[0] == saved_orders and game.lane == 2, "Language switching resets the match"):
			return
		var surface = game.controls[3].get_node("LocalizedSurface")
		if not require(surface.caption.text == L10n.t("RUNNER") and surface.cost.text.contains(str(game.recruit_price(0, 0))), "Unit art does not have localized native labels and live cost"):
			return
		if not require(game.guard_button.get_node("LocalizedSurface").caption.text == L10n.t("DEFENDER"), "Defender keeps baked English text"):
			return
		for dimensions in [Vector2i(540, 960), Vector2i(720, 1280), Vector2i(720, 1560), Vector2i(1080, 1920)]:
			root.size = dimensions
			game.size = Vector2(dimensions)
			await process_frame
			await process_frame
			if not require(game.battle_shell.dock.get_global_rect().end.x <= dimensions.x and game.hud.is_visible_in_tree(), "Localized battle actions leave phone viewport"):
				return
	game._begin_attack()
	if not require(game.phase == "ATTACK" and game.battle_shell.drawer_open, "Translation altered phase IDs or hid portrait commands"):
		return
	game.gold[1] = 0
	game._check_vaults()
	await process_frame
	await process_frame
	if not require(game.result_overlay.find_child("OutcomeHeadline", true, false).text == "VICTORY", "English result is not localized"):
		return
	var invalid = Settings.new("user://qa-invalid-language.cfg")
	var config := ConfigFile.new()
	config.set_value("interface", "language", "invalid")
	config.save("user://qa-invalid-language.cfg")
	invalid = Settings.new("user://qa-invalid-language.cfg")
	if not require(invalid.language == "en", "Invalid saved locale lacks a safe fallback"):
		return
	for path in ["user://qa-languages.cfg", "user://qa-invalid-language.cfg"]:
		DirAccess.remove_absolute(path)
	print("Localization PASSED: three language pickers in PL/EN, selected vs focus, pointer and keyboard, rotation, persistence, 21 entries × 4 factions, native card captions, unchanged economy and 4 phone sizes")
	await preload("res://ci/drain_game_audio.gd").free_game(self, game)
	quit(0)
