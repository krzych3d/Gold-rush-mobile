extends Control
const L10n = preload("res://scripts/localization.gd")
## Cinematic entry screen; detailed reference and animation live one level deeper.
const Catalog = preload("res://scripts/game_catalog.gd")
const Preview = preload("res://scripts/menu_preview.gd")
const Epic = preload("res://scripts/epic_theme.gd")
const Battlefields = preload("res://scripts/battlefields.gd")
const Wallet = preload("res://scripts/account_wallet.gd")
const QuickDuel = preload("res://scripts/quick_duel_difficulty.gd")
const MobileLayout = preload("res://scripts/mobile_layout.gd")
const LanguagePicker = preload("res://scripts/language_picker.gd")
const AccountPanel = preload("res://scripts/account_progress_panel.gd")
const CurrencyBalance = preload("res://scripts/currency_balance.gd")
const TutorialLessons = preload("res://scripts/tutorial_lessons.gd")
const MENU_ART := "res://assets/ui/lobby/epic_vault_menu.png"
const WORDMARK := "res://assets/ui/lobby/vault_wars_wordmark.png"
const TUTORIAL_GROUPS := [
	{"label": ["Najazd", "Raids"], "copy": ["Poznaj trzy alejki i role najeźdźców.", "Get to know the three lanes and each raider's role."], "lessons": [0, 1, 2, 3]},
	{"label": ["Obrona", "Defense"], "copy": ["Zatrzymuj wrogów obrońcą, pułapkami i wieżą.", "Stop enemies with a defender, traps and a tower."], "lessons": [4, 5, 6, 7]},
	{"label": ["Złoto", "Economy"], "copy": ["Wydawaj z rozmysłem: odsetki, trening i skład fali.", "Spend wisely: interest, training and raid composition."], "lessons": [8, 9, 10]},
	{"label": ["Rasy", "Factions"], "copy": ["Wypróbuj zdolności wszystkich ras, także zablokowanych.", "Try every faction's abilities, even before unlocking them."], "lessons": [11, 12, 13, 14]}
]
const GOLD := Color("edce8f")
const INK := Color("09121e")
const COPY := Color("d4dfdf")
var game
var mode := "home"
var focus_race := 0
var focus_entry := "runner"
var column: VBoxContainer
var content: VBoxContainer
var footer: VBoxContainer
var detail: VBoxContainer
var detail_scroll: ScrollContainer
var live_preview
var race_cards: Array[Button] = []
var race_detail: VBoxContainer
var hero_art: TextureRect
var hero_name: Label
var hero_copy: Label
var category_filter: OptionButton
var race_filter: OptionButton
var search: LineEdit
var entry_list: ItemList
var result_count: Label
var filtered_entries: Array[Dictionary] = []
var quality_caption: Label
var race_role := 0
var codex_pages: BoxContainer
var battlefield_choice: Button
var battlefield_dialog: Control
var battlefield_panel: PanelContainer
var battlefield_preview: TextureRect
var battlefield_title: Label
var battlefield_position: Label
var battlefield_confirm: Button
var battlefield_status: Label
var battlefield_purchase_overlay: Control
var battlefield_purchase_panel: PanelContainer
var battlefield_purchase_button: Button
var battlefield_purchase_id := ""
var battlefield_purchase_error := ""
var battlefield_pending := 0
var race_pages: BoxContainer
var race_choices: GridContainer
var race_start_row: BoxContainer
var race_navigation: HBoxContainer
var race_confirm: Button
var account_badge: PanelContainer
var home_header: HBoxContainer
var language_picker: HBoxContainer
var home_logo: TextureRect
var home_dock: VBoxContainer
var home_more_panel: PanelContainer
var home_more_open := false
var tutorial_group := 0
var tutorial_tabs: GridContainer
var tutorial_group_buttons: Array[Button] = []
var tutorial_group_pages: Array[VBoxContainer] = []
var tutorial_group_grids: Array[GridContainer] = []
var ad_privacy_button: Button
var ad_privacy_status: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_install_theme()
	if not resized.is_connected(_responsive_layout):
		resized.connect(_responsive_layout)
	call_deferred("_responsive_layout")
	focus_race = game.selected_race
	var background := TextureRect.new()
	background.name = "MainMenuScenery" if mode == "home" else "CinematicScenery"
	background.texture = load(MENU_ART) as Texture2D
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.modulate = Color.WHITE
	add_child(background)
	if mode in ["home", "race"]:
		_build_cinematic_shading()
		if mode == "home":
			_build_home()
		else:
			_build_races()
		return
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.025, 0.06, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var margin := MarginContainer.new()
	margin.name = "ScreenSafeMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 22 if edge in ["left", "right"] else 16)
	add_child(margin)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var scroll := ScrollContainer.new()
	scroll.name = "ScreenScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)
	footer = VBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	column.add_child(footer)
	match mode:
		"codex":
			# The index and description have independent scrolling; controls stay reachable.
			column.remove_child(scroll)
			scroll.queue_free()
			content = VBoxContainer.new()
			content.size_flags_vertical = Control.SIZE_EXPAND_FILL
			content.add_theme_constant_override("separation", 10)
			column.add_child(content)
			column.move_child(content, 0)
			_build_codex()
		"settings": _build_settings()
		"tutorial": _build_tutorial()

func _label(text: String, font_size: int = 20, color: Color = COPY) -> Label:
	var node := Label.new()
	node.text = L10n.t(text)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font_size >= 24:
		Epic.heading(node, font_size)
	return node

func _button(parent: Node, caption: String, id: String, handler: Callable, primary: bool = false) -> Button:
	var node := Button.new()
	node.name = id
	node.text = L10n.t(caption)
	node.custom_minimum_size.y = 76 if primary else 60
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for variant in ["normal", "hover", "pressed", "focus", "disabled"]:
		node.add_theme_stylebox_override(variant, _button_skin(primary, variant))
	node.add_theme_color_override("font_color", Color("fff0ca") if primary else Color("e1e8e6"))
	node.add_theme_color_override("font_hover_color", Color.WHITE)
	node.add_theme_color_override("font_pressed_color", GOLD)
	node.add_theme_font_size_override("font_size", 25 if primary else 20)
	parent.add_child(node)
	Epic.button(node, primary, 25 if primary else 20)
	node.pressed.connect(handler)
	return node

func _button_skin(primary: bool = false, variant: String = "normal") -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("825225") if primary else Color("132a3a")
	if variant in ["hover", "focus"]:
		skin.bg_color = skin.bg_color.lightened(0.12)
	elif variant == "pressed":
		skin.bg_color = skin.bg_color.darkened(0.12)
	skin.border_color = GOLD if primary or variant == "focus" else Color("406078")
	skin.set_border_width_all(2 if primary or variant == "focus" else 1)
	skin.set_corner_radius_all(10)
	skin.content_margin_left = 12
	skin.content_margin_right = 12
	skin.content_margin_top = 8
	skin.content_margin_bottom = 8
	return skin

func _primary_style(button: Button) -> void:
	Epic.button(button, true, 26)
	button.custom_minimum_size.y = 90

func _quiet_style(button: Button, icon_name: String = "") -> void:
	Epic.button(button, false, 20)
	button.custom_minimum_size.y = 66
	if not icon_name.is_empty():
		button.tooltip_text = button.text

func _gradient_overlay(id: String, top: float, bottom: float, colors: PackedColorArray) -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.7, 1.0]) if colors.size() == 3 else PackedFloat32Array([0.0, 1.0])
	gradient.colors = colors
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 8
	texture.height = 256
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(0.0, 1.0)
	var overlay := TextureRect.new()
	overlay.name = id
	overlay.texture = texture
	overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.anchor_right = 1.0
	overlay.anchor_top = top
	overlay.anchor_bottom = bottom
	add_child(overlay)

func _build_cinematic_shading() -> void:
	_gradient_overlay("LogoShade", 0.0, 0.25, PackedColorArray([Color(0.01, 0.04, 0.055, 0.52), Color.TRANSPARENT]))
	_gradient_overlay("ControlShade", 0.64 if mode == "home" else 0.38, 1.0, PackedColorArray([Color.TRANSPARENT, Color(0.01, 0.035, 0.04, 0.55), Color(0.01, 0.035, 0.04, 0.96)]))

func _install_theme() -> void:
	theme = Theme.new()
	theme.default_font_size = 20
	for control_type in ["OptionButton", "LineEdit", "ItemList"]:
		theme.set_color("font_color", control_type, COPY)
		theme.set_color("font_selected_color", control_type, GOLD)
		for variant in ["normal", "hover", "pressed", "focus"]:
			theme.set_stylebox(variant, control_type, Epic.focus() if variant == "focus" else Epic.panel(14))
	theme.set_stylebox("panel", "ItemList", Epic.panel(14))
	theme.set_stylebox("selected", "ItemList", Epic.selected())
	theme.set_stylebox("selected_focus", "ItemList", Epic.selected())
	theme.set_color("font_selected_color", "ItemList", Color("fff2ce"))
	theme.set_font("font", "ItemList", Epic.DISPLAY_FONT)
	theme.set_color("font_placeholder_color", "LineEdit", Color("829baa"))

func _panel(parent: Node, tint: Color = GOLD) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", Epic.panel())
	parent.add_child(panel)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 9)
	panel.add_child(inside)
	return inside

func _heading(title: String, subtitle: String) -> void:
	var heading := _label(title, 32, GOLD)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(heading)
	var copy := _label(subtitle, 18)
	copy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(copy)

func _image(path: String, height: float) -> TextureRect:
	var art := TextureRect.new()
	art.texture = _illustration_texture(path)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size.y = height
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art

func _illustration_texture(path: String) -> Texture2D:
	var source: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	if source == null or not path.contains("/ui/direct/") or path.ends_with("title.png"):
		return source
	# Labels are drawn by Godot in the selected language, never inside a PNG.
	var crop := AtlasTexture.new()
	crop.atlas = source
	var dimensions: Vector2 = source.get_size()
	var strip: bool = dimensions.x > dimensions.y * 2.0
	crop.region = Rect2(dimensions * Vector2(0.03, 0.16), dimensions * Vector2(0.29, 0.70)) if strip else Rect2(dimensions * Vector2(0.04, 0.15), dimensions * Vector2(0.92, 0.63))
	return crop

func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
	live_preview = null

func _build_home() -> void:
	_build_home_header()
	home_logo = _image(WORDMARK, 0)
	home_logo.name = "MainMenuLogo"
	add_child(home_logo)
	home_dock = VBoxContainer.new()
	home_dock.name = "HomeDock"
	home_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_dock.add_theme_constant_override("separation", 12)
	home_dock.anchor_right = 1.0
	home_dock.anchor_top = 1.0
	home_dock.anchor_bottom = 1.0
	home_dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(home_dock)
	footer = VBoxContainer.new()
	footer.name = "HomeActions"
	footer.add_theme_constant_override("separation", 7)
	home_dock.add_child(footer)
	var play_row := HBoxContainer.new()
	play_row.add_theme_constant_override("separation", 10)
	footer.add_child(play_row)
	var start := _button(play_row, TutorialLessons.text(["SZYBKA GRA", "QUICK PLAY"]), "StartGame", game._open_race_selection)
	Epic.button(start, false, 24)
	start.custom_minimum_size.y = 82
	var story := _button(play_row, TutorialLessons.text(["KAMPANIA", "CAMPAIGN"]), "OpenCampaign", game._open_campaign, true)
	Epic.button(story, true, 24)
	story.custom_minimum_size.y = 82
	var navigation := HBoxContainer.new()
	navigation.add_theme_constant_override("separation", 10)
	footer.add_child(navigation)
	_home_secondary(navigation, ["Samouczek", "Tutorial"], "OpenTutorial", game._show_how_to_play)
	_home_secondary(navigation, ["Więcej", "More"], "OpenMore", _set_home_more.bind(true))
	_build_home_more()
	account_badge = AccountPanel.new()
	account_badge.name = "HomeAccountProgress"
	account_badge.profile = game.account
	account_badge.reward = game.pending_account_reward
	account_badge.show_reward_summary = false
	account_badge.reward_origin = start
	account_badge.allow_motion = not game.presentation.reduced_motion
	account_badge.coin_budget = 8 if game.presentation.effective_quality == "battery" else 12
	account_badge.reward_animation_finished.connect(game._clear_pending_account_reward)
	home_dock.add_child(account_badge)
	home_dock.move_child(account_badge, footer.get_index())

	_set_home_more(home_more_open, false)

func _home_secondary(parent: Node, title: Array, id: String, handler: Callable) -> Button:
	var action := _button(parent, TutorialLessons.text(title), id, handler)
	action.custom_minimum_size.y = 54
	Epic.button(action, false, 18)
	return action

func _build_home_more() -> void:
	home_more_panel = PanelContainer.new()
	home_more_panel.name = "HomeMorePanel"
	home_more_panel.add_theme_stylebox_override("panel", Epic.panel(16))
	home_dock.add_child(home_more_panel)
	var routes := VBoxContainer.new()
	routes.add_theme_constant_override("separation", 4)
	home_more_panel.add_child(routes)
	var row := HBoxContainer.new()
	routes.add_child(row)
	row.add_child(_label(TutorialLessons.text(["Więcej", "More"]), 24, GOLD))
	var back := _home_secondary(row, ["Wróć", "Back"], "CloseMore", close_home_more)
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	back.custom_minimum_size.x = 106
	_home_secondary(routes, ["Księga gry", "Game Guide"], "OpenCodex", game._show_codex.bind("runner"))
	_home_secondary(routes, ["Stroje", "Costumes"], "OpenWardrobe", game._open_wardrobe)
	_home_secondary(routes, ["Ustawienia", "Settings"], "OpenSettings", game._show_settings)

func _set_home_more(value: bool, move_focus: bool = true) -> void:
	home_more_open = value
	footer.visible = not value
	home_more_panel.visible = value
	_layout_home(MobileLayout.safe_rect(self))
	if move_focus and is_visible_in_tree():
		var button := find_child("OpenCodex" if value else "OpenMore", true, false) as Button
		button.grab_focus()

func close_home_more() -> bool:
	if mode != "home" or not home_more_open or not is_visible_in_tree():
		return false
	_set_home_more(false)
	return true

func _build_home_header() -> void:
	home_header = HBoxContainer.new()
	home_header.name = "HomeHeader"
	home_header.add_theme_constant_override("separation", 12)
	add_child(home_header)
	if is_instance_valid(game.reward_ads):
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color("171226", 0.95)
		frame.border_color = Color("c59762")
		frame.set_border_width_all(1)
		frame.set_corner_radius_all(14)
		frame.content_margin_left = 10
		frame.content_margin_right = 14
		frame.content_margin_top = 5
		frame.content_margin_bottom = 5
		frame.shadow_color = Color("05040e", 0.55)
		frame.shadow_size = 5
		frame.shadow_offset = Vector2(0, 2)
		var wallet := PanelContainer.new()
		wallet.name = "HomeWallet"
		wallet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		wallet.add_theme_stylebox_override("panel", frame)
		home_header.add_child(wallet)
		var balance := CurrencyBalance.new()
		balance.service = game.reward_ads
		balance.compact = true
		wallet.add_child(balance)
	home_header.add_spacer(false)
	_add_language_picker(home_header, "LanguageSwitch")

func _add_language_picker(parent: Control, id: String, full_names: bool = false) -> void:
	language_picker = LanguagePicker.new()
	language_picker.name = id
	language_picker.configure(game.presentation.language, game._change_language, full_names)
	parent.add_child(language_picker)

func rebuild_language() -> void:
	# Rebuild visible labels without replacing the game, purchases or preferences.
	if mode == "home" and is_instance_valid(account_badge) and not account_badge.visual_done:
		game.pending_account_reward = game._remaining_account_reward(account_badge)
	var retained_language_focus: bool = is_instance_valid(language_picker) and language_picker.has_choice_focus()
	if mode == "race":
		close_battlefield_picker()
	var retained_race := focus_race
	var retained_entry := focus_entry
	var retained_category: int = category_filter.selected if is_instance_valid(category_filter) else 0
	var retained_query: String = search.text if is_instance_valid(search) else ""
	tutorial_group_buttons.clear()
	tutorial_group_pages.clear()
	tutorial_group_grids.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	race_cards.clear()
	live_preview = null
	_ready()
	if retained_language_focus and is_instance_valid(language_picker):
		language_picker.focus_selected()
	if mode == "race":
		select_race(retained_race)
	if mode == "codex":
		focus_race = retained_race
		focus_entry = retained_entry
		race_filter.selected = retained_race
		category_filter.selected = retained_category
		search.text = retained_query
		_filter_entries()

func _build_races() -> void:
	var margin := MarginContainer.new()
	margin.name = "ScreenSafeMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 24 if edge in ["left", "right"] else 16)
	add_child(margin)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	var title := _label(L10n.t("WYBIERZ RASĘ"), 34, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	race_pages = BoxContainer.new()
	race_pages.name = "RacePages"
	race_pages.vertical = true
	race_pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	race_pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	race_pages.add_theme_constant_override("separation", 12)
	column.add_child(race_pages)
	var portrait_column := VBoxContainer.new()
	portrait_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait_column.add_theme_constant_override("separation", 8)
	race_pages.add_child(portrait_column)
	var nameplate := PanelContainer.new()
	nameplate.name = "FactionNameplate"
	nameplate.add_theme_stylebox_override("panel", Epic.panel(10))
	portrait_column.add_child(nameplate)
	hero_name = _label("", 30, GOLD)
	hero_name.name = "SelectedFactionName"
	hero_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nameplate.add_child(hero_name)
	var artwork_frame := PanelContainer.new()
	artwork_frame.name = "RaceArtworkFrame"
	artwork_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	artwork_frame.add_theme_stylebox_override("panel", Epic.panel(8))
	portrait_column.add_child(artwork_frame)
	hero_art = _image(Catalog.portrait(focus_race), 100)
	hero_art.name = "SelectedRaceIllustration"
	hero_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hero_art.clip_contents = true
	artwork_frame.add_child(hero_art)
	hero_art.resized.connect(_fit_race_portrait)
	var race_content := VBoxContainer.new()
	race_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	race_content.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	race_content.add_theme_constant_override("separation", 8)
	race_pages.add_child(race_content)
	race_choices = GridContainer.new()
	race_choices.name = "RacePortraitGrid"
	race_choices.columns = 4
	race_choices.add_theme_constant_override("h_separation", 8)
	race_choices.add_theme_constant_override("v_separation", 8)
	race_content.add_child(race_choices)
	for index in 4:
		var card := Button.new()
		card.name = "ChooseRace%d" % index
		card.custom_minimum_size.y = 128
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		race_choices.add_child(card)
		var stack := VBoxContainer.new()
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.offset_left = 7
		stack.offset_right = -7
		stack.offset_top = 7
		stack.offset_bottom = -7
		stack.add_theme_constant_override("separation", 7)
		card.add_child(stack)
		var art := _image(Catalog.portrait(index), 76)
		# A display region removes the old baked English nameplate, without
		# modifying or duplicating any original faction artwork.
		var source := art.texture
		var portrait := AtlasTexture.new()
		portrait.atlas = source
		portrait.region = Rect2(0, source.get_height() * 0.03, source.get_width(), floorf(source.get_height() * 0.40))
		art.texture = portrait
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		stack.add_child(art)
		var name_label := _label(Catalog.RACE_TITLES[index], 16, game.RACE_COLORS[index])
		Epic.heading(name_label, 16)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(name_label)
		if not game.account.race_unlocked(index):
			art.modulate = Color(0.42, 0.43, 0.56)
			var lock := _label(L10n.t("POZ. %d") % game.account.UNLOCK_LEVELS[index], 15, Color("ffe3a5"))
			lock.name = "RaceLock%d" % index
			lock.position = Vector2(10, 6)
			lock.autowrap_mode = TextServer.AUTOWRAP_OFF
			lock.custom_minimum_size = Vector2(85, 24)
			lock.size = Vector2(85, 24)
			lock.add_theme_color_override("font_outline_color", Color.BLACK)
			lock.add_theme_constant_override("outline_size", 5)
			card.add_child(lock)
			card.tooltip_text = L10n.t("Odblokowanie na poziomie %d") % game.account.UNLOCK_LEVELS[index]
		card.pressed.connect(select_race.bind(index))
		race_cards.append(card)
	race_detail = _panel(race_content)
	race_detail.name = "SelectedRaceSummary"
	race_detail.get_parent().add_theme_stylebox_override("panel", Epic.panel(16))
	race_detail.add_theme_constant_override("separation", 2)
	footer = VBoxContainer.new()
	footer.name = "RaceActions"
	footer.add_theme_constant_override("separation", 6)
	column.add_child(footer)
	race_start_row = BoxContainer.new()
	race_start_row.vertical = true
	race_start_row.add_theme_constant_override("separation", 8)
	footer.add_child(race_start_row)
	var match_options := HBoxContainer.new()
	match_options.name = "QuickMatchOptions"
	match_options.add_theme_constant_override("separation", 6)
	match_options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	race_start_row.add_child(match_options)
	_build_battlefield_picker(match_options)
	_build_difficulty_picker(match_options)
	race_confirm = _button(race_start_row, "", "ConfirmFaction", game._confirm_faction, true)
	_primary_style(race_confirm)
	race_navigation = HBoxContainer.new()
	race_navigation.add_theme_constant_override("separation", 16)
	footer.add_child(race_navigation)
	_quiet_style(_button(race_navigation, L10n.t("Poznaj tę rasę"), "InspectRace", _inspect_race), "book")
	_quiet_style(_button(race_navigation, TutorialLessons.text(["Stroje", "Costumes"]), "RaceWardrobe", game._open_wardrobe), "book")
	_quiet_style(_button(race_navigation, L10n.t("Wróć"), "BackFromRace", game._back_from_race_selection))
	select_race(game.selected_race)

func _build_difficulty_picker(parent: Node) -> void:
	var picker := OptionButton.new()
	picker.name = "QuickDifficulty"
	picker.custom_minimum_size.y = 58
	picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	picker.fit_to_longest_item = false
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.tooltip_text = TutorialLessons.text([
		"Poziom SI. Adaptacyjny zmienia taktykę tylko między meczami.",
		"AI difficulty. Adaptive changes tactics only between matches."])
	parent.add_child(picker)
	Epic.option(picker, 18)
	for i in QuickDuel.MODES.size():
		var title := TutorialLessons.text(QuickDuel.TITLES[i])
		if QuickDuel.MODES[i] == "adaptive":
			title += " • " + TutorialLessons.text(QuickDuel.TIERS[game.account.adaptive_rank])
		picker.add_item(TutorialLessons.text(["SI: %s", "AI: %s"]) % title)
	picker.selected = maxi(0, QuickDuel.MODES.find(game.presentation.quick_difficulty))
	picker.item_selected.connect(func(index: int) -> void:
		game.presentation.quick_difficulty = QuickDuel.MODES[index]
		game.presentation.save())

func _build_battlefield_picker(parent: Node) -> void:
	battlefield_choice = _button(parent, "", "BattlefieldSelection", _open_battlefield_picker)
	battlefield_choice.custom_minimum_size.y = 58
	_update_battlefield_button()

func _update_battlefield_button() -> void:
	var index := Battlefields.index(game.presentation.battlefield)
	var pattern := TutorialLessons.text(["Plansza: %s  ›", "Map: %s  ›"])
	battlefield_choice.text = pattern % L10n.t(Battlefields.TITLES[index])
	battlefield_choice.tooltip_text = battlefield_choice.text
	Epic._fit_button(battlefield_choice)

func _open_battlefield_picker() -> void:
	if is_instance_valid(battlefield_dialog):
		return
	battlefield_pending = Battlefields.index(game.presentation.battlefield)
	battlefield_purchase_error = ""
	battlefield_dialog = Control.new()
	battlefield_dialog.name = "BattlefieldModal"
	battlefield_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	battlefield_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(battlefield_dialog)

	var dim := ColorRect.new()
	dim.color = Color("03060bd9")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battlefield_dialog.add_child(dim)

	battlefield_panel = PanelContainer.new()
	battlefield_panel.name = "BattlefieldPanel"
	battlefield_panel.add_theme_stylebox_override("panel", Epic.panel(18))
	battlefield_dialog.add_child(battlefield_panel)

	var pages := VBoxContainer.new()
	pages.add_theme_constant_override("separation", 8)
	battlefield_panel.add_child(pages)
	var header := _label(TutorialLessons.text(["WYBIERZ PLANSZĘ", "CHOOSE A MAP"]), 24, GOLD)
	header.autowrap_mode = TextServer.AUTOWRAP_OFF
	header.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pages.add_child(header)

	var frame := PanelContainer.new()
	frame.name = "BattlefieldArtworkFrame"
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var trim := StyleBoxFlat.new()
	trim.bg_color = Color("080d17")
	trim.border_color = Color("997140")
	trim.set_border_width_all(1)
	trim.set_corner_radius_all(4)
	trim.set_content_margin_all(4)
	frame.add_theme_stylebox_override("panel", trim)
	pages.add_child(frame)
	battlefield_preview = _image("", 80)
	battlefield_preview.name = "BattlefieldPreview"
	battlefield_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(battlefield_preview)

	battlefield_title = _label("", 23, GOLD)
	battlefield_title.name = "BattlefieldTitle"
	battlefield_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	battlefield_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	battlefield_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pages.add_child(battlefield_title)
	battlefield_status = _label("", 17)
	battlefield_status.name = "BattlefieldUnlockStatus"
	battlefield_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	battlefield_status.hide()
	pages.add_child(battlefield_status)
	var navigation := HBoxContainer.new()
	navigation.add_theme_constant_override("separation", 8)
	pages.add_child(navigation)
	var previous := _button(navigation, TutorialLessons.text(["‹ Poprzednia", "‹ Previous"]), "PreviousBattlefield", _browse_battlefield.bind(-1))
	battlefield_position = _label("", 18)
	battlefield_position.name = "BattlefieldPosition"
	battlefield_position.autowrap_mode = TextServer.AUTOWRAP_OFF
	battlefield_position.size_flags_horizontal = Control.SIZE_FILL
	battlefield_position.custom_minimum_size.x = 50
	battlefield_position.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	battlefield_position.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	navigation.add_child(battlefield_position)
	var next := _button(navigation, TutorialLessons.text(["Następna ›", "Next ›"]), "NextBattlefield", _browse_battlefield.bind(1))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	pages.add_child(actions)
	var cancel := _button(actions, TutorialLessons.text(["Anuluj", "Cancel"]), "CancelBattlefield", close_battlefield_picker)
	battlefield_confirm = _button(actions, TutorialLessons.text(["Wybierz planszę", "Use this map"]), "ApplyBattlefield", _confirm_battlefield, true)
	for button in [previous, next, cancel, battlefield_confirm]:
		button.custom_minimum_size.y = 54
	# Keep keyboard and controller focus within the four modal controls.
	previous.focus_neighbor_left = previous.get_path_to(next)
	previous.focus_neighbor_right = previous.get_path_to(next)
	next.focus_neighbor_left = next.get_path_to(previous)
	next.focus_neighbor_right = next.get_path_to(previous)
	cancel.focus_neighbor_left = cancel.get_path_to(battlefield_confirm)
	cancel.focus_neighbor_right = cancel.get_path_to(battlefield_confirm)
	battlefield_confirm.focus_neighbor_left = battlefield_confirm.get_path_to(cancel)
	battlefield_confirm.focus_neighbor_right = battlefield_confirm.get_path_to(cancel)
	var cycle: Array[Button] = [previous, next, cancel, battlefield_confirm]
	for index in cycle.size():
		var button := cycle[index]
		button.focus_next = button.get_path_to(cycle[(index + 1) % cycle.size()])
		button.focus_previous = button.get_path_to(cycle[posmod(index - 1, cycle.size())])
		var across := button.get_path_to(cycle[(index + 2) % cycle.size()])
		button.focus_neighbor_top = across
		button.focus_neighbor_bottom = across
	var map_wallet = game._wallet()
	if map_wallet != null and not map_wallet.changed.is_connected(_refresh_battlefield_price):
		map_wallet.changed.connect(_refresh_battlefield_price)
	_refresh_battlefield_candidate()
	_layout_battlefield_picker(MobileLayout.safe_rect(self))
	next.grab_focus()

func _browse_battlefield(delta: int) -> void:
	if not is_instance_valid(battlefield_dialog) or is_instance_valid(battlefield_purchase_overlay):
		return
	battlefield_purchase_error = ""
	battlefield_pending = posmod(battlefield_pending + delta, Battlefields.IDS.size())
	_refresh_battlefield_candidate()

func _refresh_battlefield_candidate() -> void:
	var chosen: String = Battlefields.IDS[battlefield_pending]
	battlefield_preview.texture = Battlefields.texture(chosen)
	battlefield_title.text = L10n.t(Battlefields.TITLES[battlefield_pending])
	battlefield_position.text = "%d / %d" % [battlefield_pending + 1, Battlefields.IDS.size()]
	_refresh_battlefield_price()

func _refresh_battlefield_price() -> void:
	if not is_instance_valid(battlefield_dialog):
		return
	var chosen: String = Battlefields.IDS[battlefield_pending]
	var price := Wallet.battlefield_price(chosen)
	var map_wallet = game._wallet()
	var owned: bool = map_wallet != null and map_wallet.owns_battlefield(chosen)
	var can_buy: bool = map_wallet != null and not map_wallet.load_failed and map_wallet.balance >= price
	battlefield_status.visible = price > 0
	battlefield_confirm.text = TutorialLessons.text(["Wybierz planszę", "Use this map"])
	battlefield_confirm.disabled = battlefield_preview.texture == null
	if price > 0 and owned:
		battlefield_status.text = TutorialLessons.text(["Odblokowana na stałe", "Permanently unlocked"])
	elif price > 0:
		battlefield_confirm.text = TutorialLessons.text(["Odblokuj • %d", "Unlock • %d"]) % price
		battlefield_confirm.disabled = not can_buy or battlefield_preview.texture == null
		battlefield_status.text = TutorialLessons.text(["%d odłamków pamięci • %d w portfelu", "%d memory shards • %d in wallet"]) % [price, map_wallet.balance if map_wallet != null else 0]
		if map_wallet == null or map_wallet.load_failed:
			battlefield_status.text = TutorialLessons.text(["Koszt: %d • portfel niedostępny", "Cost: %d • wallet unavailable"]) % price
		elif not can_buy:
			battlefield_status.text = TutorialLessons.text(["%d odłamków pamięci • brakuje %d", "%d memory shards • %d short"]) % [price, price - map_wallet.balance]
	if not battlefield_purchase_error.is_empty():
		battlefield_status.text = battlefield_purchase_error
	battlefield_confirm.tooltip_text = battlefield_confirm.text
	Epic._fit_button(battlefield_confirm)
	if is_instance_valid(battlefield_purchase_button):
		battlefield_purchase_button.disabled = not (owned or can_buy)

func _layout_battlefield_picker(safe: Rect2) -> void:
	if not is_instance_valid(battlefield_panel):
		return
	var width := minf(1050.0, safe.size.x - 24.0)
	var height := minf(safe.size.y - 24.0, roundf(width / 2.24) + 215.0)
	var dimensions := Vector2(width, height)
	battlefield_panel.position = (safe.get_center() - dimensions * 0.5).round()
	battlefield_panel.size = dimensions
	if is_instance_valid(battlefield_purchase_panel):
		var dialog_size := Vector2(minf(492.0, width), 230)
		battlefield_purchase_panel.size = dialog_size
		dialog_size = battlefield_purchase_panel.size
		battlefield_purchase_panel.position = (safe.get_center() - dialog_size * 0.5).round()

func _confirm_battlefield() -> void:
	if not is_instance_valid(battlefield_dialog) or battlefield_preview.texture == null or is_instance_valid(battlefield_purchase_overlay):
		return
	var chosen: String = Battlefields.IDS[battlefield_pending]
	var price := Wallet.battlefield_price(chosen)
	if price > 0:
		var map_wallet = game._wallet()
		if map_wallet == null:
			return
		if not map_wallet.owns_battlefield(chosen):
			if not map_wallet.load_failed and map_wallet.balance >= price:
				_show_battlefield_purchase(chosen, price)
			return
	_select_battlefield(chosen)

func _select_battlefield(chosen: String) -> void:
	if chosen != game.presentation.battlefield and not game._set_battlefield(chosen):
		return
	_update_battlefield_button()
	close_battlefield_picker()

func _show_battlefield_purchase(chosen: String, price: int) -> void:
	battlefield_purchase_id = chosen
	battlefield_purchase_error = ""
	battlefield_panel.hide()
	battlefield_purchase_overlay = Control.new()
	battlefield_purchase_overlay.name = "BattlefieldPurchaseConfirmation"
	battlefield_purchase_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	battlefield_purchase_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	battlefield_dialog.add_child(battlefield_purchase_overlay)
	battlefield_purchase_panel = PanelContainer.new()
	battlefield_purchase_panel.add_theme_stylebox_override("panel", Epic.panel(18))
	battlefield_purchase_overlay.add_child(battlefield_purchase_panel)
	var choices := VBoxContainer.new()
	choices.add_theme_constant_override("separation", 12)
	battlefield_purchase_panel.add_child(choices)
	var heading := _label(TutorialLessons.text(["Odblokować tę planszę?", "Unlock this map?"]), 24, GOLD)
	var name_label := _label(L10n.t(Battlefields.TITLES[battlefield_pending]), 20, GOLD)
	var detail := _label(TutorialLessons.text(["Koszt: %d odłamków pamięci. Plansza zostanie odblokowana na stałe w Szybkiej grze.", "Cost: %d memory shards. The map will be permanently unlocked in Quick Play."]) % price, 18)
	for label in [heading, name_label, detail]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		choices.add_child(label)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	choices.add_child(actions)
	var cancel := _button(actions, TutorialLessons.text(["Wróć", "Back"]), "CancelBattlefieldPurchase", _cancel_battlefield_purchase)
	battlefield_purchase_button = _button(actions, TutorialLessons.text(["Kup • %d", "Buy • %d"]) % price, "ConfirmBattlefieldPurchase", _buy_battlefield, true)
	for button in [cancel, battlefield_purchase_button]:
		button.custom_minimum_size.y = 56
		var other: Button = battlefield_purchase_button if button == cancel else cancel
		var path: NodePath = button.get_path_to(other)
		button.focus_next = path
		button.focus_previous = path
		button.focus_neighbor_left = path
		button.focus_neighbor_right = path
		button.focus_neighbor_top = path
		button.focus_neighbor_bottom = path
	_layout_battlefield_picker(MobileLayout.safe_rect(self))
	cancel.grab_focus()

func _buy_battlefield() -> void:
	if not is_instance_valid(battlefield_purchase_overlay) or battlefield_purchase_id != Battlefields.IDS[battlefield_pending] or battlefield_preview.texture == null:
		return
	var chosen := battlefield_purchase_id
	var map_wallet = game._wallet()
	var result: String = map_wallet.buy_battlefield(chosen) if map_wallet != null else "save_failed"
	if result in ["saved", "already_owned"]:
		_select_battlefield(chosen)
		return
	battlefield_purchase_error = TutorialLessons.text(["Nie zapisano zakupu. Nie pobrano odłamków.", "Purchase not saved. No shards were charged."])
	_cancel_battlefield_purchase()

func _cancel_battlefield_purchase() -> bool:
	if not is_instance_valid(battlefield_purchase_overlay):
		return false
	battlefield_purchase_overlay.hide()
	battlefield_purchase_overlay.queue_free()
	battlefield_purchase_overlay = null
	battlefield_purchase_panel = null
	battlefield_purchase_button = null
	battlefield_purchase_id = ""
	battlefield_panel.show()
	_refresh_battlefield_price()
	if not battlefield_confirm.disabled:
		battlefield_confirm.grab_focus()
	else:
		(battlefield_dialog.find_child("NextBattlefield", true, false) as Button).grab_focus()
	return true

func close_battlefield_picker(from_back: bool = false) -> bool:
	if not is_instance_valid(battlefield_dialog):
		return false
	if from_back and _cancel_battlefield_purchase():
		return true
	var map_wallet = game._wallet()
	if map_wallet != null and map_wallet.changed.is_connected(_refresh_battlefield_price):
		map_wallet.changed.disconnect(_refresh_battlefield_price)
	battlefield_dialog.hide()
	battlefield_dialog.queue_free()
	battlefield_dialog = null
	battlefield_panel = null
	battlefield_preview = null
	battlefield_title = null
	battlefield_position = null
	battlefield_confirm = null
	battlefield_status = null
	battlefield_purchase_overlay = null
	battlefield_purchase_panel = null
	battlefield_purchase_button = null
	battlefield_purchase_id = ""
	battlefield_purchase_error = ""
	battlefield_choice.grab_focus()
	return true

func select_race(index: int) -> void:
	if index < 0 or index >= Catalog.RACE_TITLES.size():
		return
	focus_race = index
	var unlocked: bool = game.account.race_unlocked(index)
	if unlocked:
		game.selected_race = index
	hero_name.text = L10n.t(Catalog.RACE_TITLES[index]).to_upper()
	var source := load(Catalog.portrait(index)) as Texture2D
	var portrait := AtlasTexture.new()
	portrait.atlas = source
	portrait.filter_clip = true
	portrait.region = Rect2(0, 0, source.get_width(), source.get_height())
	hero_art.texture = portrait
	_fit_race_portrait()
	for race_index in race_cards.size():
		var skin := Epic.panel(7)
		skin.modulate_color = Color(1.20, 1.13, 0.88) if index == race_index else Color(0.55, 0.62, 0.73)
		for variant in ["normal", "hover", "focus", "pressed"]:
			race_cards[race_index].add_theme_stylebox_override(variant, skin)
		race_cards[race_index].add_theme_stylebox_override("focus", Epic.focus())
	_clear(race_detail)
	var summary := _label(Catalog.RACE_STYLES[index], 24, game.RACE_COLORS[index])
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	race_detail.add_child(summary)
	var bonus := _label([L10n.t("24% odsetek  •  +25% PŻ najeźdźców"), L10n.t("18% odsetek  •  +20% tempa  •  +5% łupu"), L10n.t("18% odsetek  •  +10% PŻ  •  +5% łupu"), L10n.t("18% odsetek  •  +5% tempa  •  +8% łupu")][index], 18)
	bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not unlocked:
		bonus.text = L10n.t("Odblokowanie: poziom %d • Twój poziom: %d") % [game.account.UNLOCK_LEVELS[index], game.account.level()]
	race_detail.add_child(bonus)
	race_confirm.disabled = not unlocked
	race_confirm.text = L10n.t("GRAJ: %s") % L10n.t(Catalog.RACE_TITLES[index]).to_upper() if unlocked else L10n.t("ZABLOKOWANE • POZIOM %d") % game.account.UNLOCK_LEVELS[index]
	Epic._fit_button(race_confirm)

func _fit_race_portrait() -> void:
	if hero_art == null or hero_art.texture == null or hero_art.size.x <= 0:
		return
	var crop := hero_art.texture as AtlasTexture
	if crop == null:
		return
	var source: Vector2 = crop.atlas.get_size() * Vector2(1.0, 0.86)
	if hero_art.size.y <= 0:
		return
	var cover := maxf(hero_art.size.x / source.x, hero_art.size.y / source.y)
	var region := hero_art.size / cover
	crop.region = Rect2(Vector2((source.x - region.x) * 0.5, 0), region)

func _pick_role(index: int) -> void:
	race_role = index
	if live_preview != null:
		var data: Dictionary = Catalog.find(game, focus_race, "defender" if index == 3 else ["runner", "carrier", "saboteur"][index])
		live_preview.configure(game, data)

func _inspect_race() -> void:
	game._show_codex("race_%d" % focus_race)
	game.codex_overlay.race_filter.selected = focus_race
	game.codex_overlay.race_filter.item_selected.emit(focus_race)

func _build_codex() -> void:
	var header := HBoxContainer.new()
	content.add_child(header)
	var crest := _image("res://assets/ui/lobby/book.svg", 44)
	crest.custom_minimum_size.x = 44
	crest.size_flags_horizontal = Control.SIZE_FILL
	header.add_child(crest)
	var heading := _label(L10n.t("KSIĘGA GRY"), 30, GOLD)
	header.add_child(heading)
	var tutorial := _button(header, L10n.t("Jak grać"), "HowToPlay", _open_tutorial)
	tutorial.size_flags_horizontal = Control.SIZE_FILL
	tutorial.custom_minimum_size.x = 190
	_quiet_style(tutorial)
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 8)
	content.add_child(filters)
	category_filter = OptionButton.new()
	category_filter.name = "CatalogCategory"
	category_filter.custom_minimum_size.y = 58
	category_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for title in Catalog.CATEGORIES:
		category_filter.add_item(L10n.t(title))
	filters.add_child(category_filter)
	Epic.option(category_filter)
	race_filter = OptionButton.new()
	race_filter.name = "CatalogRace"
	race_filter.custom_minimum_size.y = 58
	race_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for title in Catalog.RACE_TITLES:
		race_filter.add_item(L10n.t(title))
	race_filter.selected = focus_race
	filters.add_child(race_filter)
	Epic.option(race_filter)
	search = LineEdit.new()
	search.name = "CatalogSearch"
	search.placeholder_text = L10n.t("Szukaj jednostki, pułapki, zdolności…")
	search.custom_minimum_size.y = 54
	search.add_theme_font_size_override("font_size", 20)
	content.add_child(search)
	result_count = _label("", 16, GOLD)
	content.add_child(result_count)
	codex_pages = BoxContainer.new()
	codex_pages.name = "CodexPages"
	codex_pages.vertical = true
	codex_pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	codex_pages.add_theme_constant_override("separation", 12)
	content.add_child(codex_pages)
	entry_list = ItemList.new()
	entry_list.name = "CatalogEntries"
	entry_list.custom_minimum_size.y = 154
	entry_list.max_columns = 2
	entry_list.same_column_width = true
	entry_list.fixed_icon_size = Vector2i(54, 50)
	entry_list.fixed_column_width = 260
	entry_list.allow_reselect = true
	entry_list.add_theme_constant_override("v_separation", 12)
	entry_list.add_theme_constant_override("h_separation", 8)
	entry_list.add_theme_font_size_override("font_size", 18)
	codex_pages.add_child(entry_list)
	detail_scroll = ScrollContainer.new()
	detail_scroll.name = "CatalogDetailScroll"
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	codex_pages.add_child(detail_scroll)
	detail = VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 12)
	detail_scroll.add_child(detail)
	category_filter.item_selected.connect(func(_index: int) -> void: _filter_entries())
	race_filter.item_selected.connect(func(index: int) -> void:
		focus_race = index
		_filter_entries())
	search.text_changed.connect(func(_value: String) -> void: _filter_entries())
	entry_list.item_selected.connect(_select_entry)
	var navigation := HBoxContainer.new()
	footer.add_child(navigation)
	_button(navigation, L10n.t("Wróć"), "CloseCodex", game._close_codex)
	var studio := _button(navigation, L10n.t("Animacje"), "OpenAnimationStudio", _open_studio)
	_quiet_style(studio)
	_filter_entries()
	call_deferred("_responsive_layout")

func _filter_entries() -> void:
	entry_list.clear()
	filtered_entries.clear()
	var query: String = search.text.strip_edges().to_lower()
	var category: String = L10n.t(Catalog.CATEGORIES[category_filter.selected])
	var selected := -1
	for entry in Catalog.entries(game, focus_race):
		if category_filter.selected != 0 and entry["category"] != category:
			continue
		var haystack: String = (str(entry["title"]) + " " + str(entry["body"]) + " " + str(entry["tip"]) + " " + str(entry["stats"])).to_lower()
		if not query.is_empty() and not haystack.contains(query):
			continue
		if entry["id"] == focus_entry:
			selected = filtered_entries.size()
		filtered_entries.append(entry)
		var icon: Texture2D = _illustration_texture(entry["art"])
		var shared_art: Texture2D = Catalog.illustration(game, entry)
		if shared_art != null:
			icon = shared_art
		entry_list.add_item(entry["title"], icon)
		if str(entry["id"]) in ["free_wave", "runner", "carrier", "saboteur", "defender"]:
			entry_list.set_item_icon_modulate(entry_list.item_count - 1, game._unit_card_tint(int(entry["race"]), int(entry.get("role", 0)), entry["id"] == "defender"))
	result_count.text = L10n.t("%d wpisów • statystyki: %s") % [filtered_entries.size(), L10n.t(Catalog.RACE_TITLES[focus_race])]
	if filtered_entries.is_empty():
		_clear(detail)
		detail.add_child(_label(L10n.t("Brak wyników. Zmień kategorię lub skróć wyszukiwanie."), 22, GOLD))
		return
	selected = maxi(0, selected)
	entry_list.select(selected)
	entry_list.ensure_current_is_visible()
	_select_entry(selected)

func _select_entry(index: int) -> void:
	var data: Dictionary = filtered_entries[index]
	focus_entry = str(data["id"])
	_clear(detail)
	detail_scroll.scroll_vertical = 0
	var pane := _panel(detail, game.RACE_COLORS[int(data["race"])])
	var title := _label(data["title"], 28, GOLD)
	title.name = "EntryTitle"
	pane.add_child(title)
	var media := HBoxContainer.new()
	media.add_theme_constant_override("separation", 8)
	pane.add_child(media)
	var art := _image(data["art"], 205)
	var shared_art: Texture2D = Catalog.illustration(game, data)
	if shared_art != null:
		art.texture = shared_art
	if str(data["id"]) in ["free_wave", "runner", "carrier", "saboteur", "defender"]:
		art.modulate = game._unit_card_tint(int(data["race"]), int(data.get("role", 0)), data["id"] == "defender")
	art.name = "EntryIllustration"
	media.add_child(art)
	live_preview = Preview.new()
	live_preview.name = "EntryLivePreview"
	live_preview.custom_minimum_size.y = 205
	live_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	media.add_child(live_preview)
	live_preview.configure(game, data)
	var playback := HBoxContainer.new()
	playback.add_theme_constant_override("separation", 8)
	pane.add_child(playback)
	var actions := OptionButton.new()
	actions.name = "PreviewAction"
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.custom_minimum_size.y = 56
	for label in [L10n.t("Pokaz działania"), L10n.t("Spoczynek"), L10n.t("Ruch"), L10n.t("Atak"), L10n.t("Trafienie"), L10n.t("Upadek"), L10n.t("Oddanie złota")]:
		actions.add_item(label)
	actions.disabled = data["demo"] in ["bank", "spikes", "snare", "turret"]
	playback.add_child(actions)
	Epic.option(actions, 17)
	actions.item_selected.connect(func(action_index: int) -> void: live_preview.set_action(action_index - 1))
	var pause := _button(playback, L10n.t("Pauza") if live_preview.playing else L10n.t("Odtwórz"), "TogglePreview", _toggle_preview)
	pause.size_flags_horizontal = Control.SIZE_FILL
	pause.custom_minimum_size.x = 130
	var stats := GridContainer.new()
	stats.name = "EntryStats"
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 14)
	stats.add_theme_constant_override("v_separation", 6)
	pane.add_child(stats)
	for value in data["stats"]:
		var label := _label(str(value), 18, GOLD)
		label.custom_minimum_size.y = 39
		stats.add_child(label)
	pane.add_child(_label(L10n.t("JAK DZIAŁA"), 18, GOLD))
	pane.add_child(_label(data["body"], 20))
	pane.add_child(_label(L10n.t("KIEDY UŻYĆ"), 18, GOLD))
	pane.add_child(_label(data["tip"], 19))
	if not str(data["limit"]).is_empty():
		pane.add_child(_label(data["limit"], 17, Color("aebec8")))

func _toggle_preview() -> void:
	if live_preview == null:
		return
	live_preview.toggle_playback()
	var button := find_child("TogglePreview", true, false) as Button
	button.text = L10n.t("Pauza") if live_preview.playing else L10n.t("Odtwórz")

func _responsive_layout() -> void:
	var wide: bool = size.x > size.y
	var safe: Rect2 = MobileLayout.safe_rect(self)
	var margin := get_node_or_null("ScreenSafeMargin") as MarginContainer
	if margin != null:
		margin.offset_left = safe.position.x
		margin.offset_top = safe.position.y
		margin.offset_right = safe.end.x - size.x
		margin.offset_bottom = safe.end.y - size.y
	if mode == "race" and is_instance_valid(race_pages):
		var split := safe.size.x >= 680 and safe.size.x >= safe.size.y * 0.96
		race_pages.vertical = not split
		race_start_row.vertical = not split
		race_choices.columns = 2 if split else 4
		var short := safe.size.y < 1050
		race_confirm.custom_minimum_size.y = 78 if short else 88
		for child in race_navigation.get_children():
			(child as Button).custom_minimum_size.y = 58 if short else 66
		_layout_battlefield_picker(safe)
		for card in race_cards:
			card.custom_minimum_size.y = 100 if short else 128
			var stack := card.get_child(0) as VBoxContainer
			(stack.get_child(0) as Control).custom_minimum_size.y = 52 if short else 76
		_fit_race_portrait()
	if mode == "home" and is_instance_valid(home_dock):
		_layout_home(safe)
	if mode == "tutorial" and is_instance_valid(tutorial_tabs):
		tutorial_tabs.columns = 4 if safe.size.x >= 570 else 2
		for grid in tutorial_group_grids:
			grid.columns = 2 if wide and safe.size.x >= 780 else 1
	if mode != "codex" or not is_instance_valid(codex_pages):
		return
	codex_pages.vertical = not wide
	entry_list.custom_minimum_size = Vector2(300 if wide else 0, 0 if wide else 154)
	entry_list.size_flags_horizontal = Control.SIZE_FILL if wide else Control.SIZE_EXPAND_FILL
	entry_list.size_flags_vertical = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_FILL
	entry_list.max_columns = 1 if wide or size.x < 620 else 2
	entry_list.fixed_column_width = 268 if wide else int(maxf(190, (size.x - 140) / entry_list.max_columns))
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry_list.call_deferred("ensure_current_is_visible")

func _layout_home(safe: Rect2) -> void:
	var wide := safe.size.x > safe.size.y * 1.25
	home_header.position = safe.position + Vector2(18, 12)
	home_header.size = Vector2(safe.size.x - 36, 60)
	var logo_top := home_header.position.y + home_header.size.y + 6
	home_logo.position = Vector2(safe.position.x + safe.size.x * (0.035 if wide else 0.09), logo_top)
	home_logo.size = Vector2(safe.size.x * (0.45 if wide else 0.82), safe.position.y + safe.size.y * (0.33 if wide else 0.23) - logo_top)
	var bottom := safe.end.y - size.y - clampf(safe.size.y * 0.03, 18.0, 42.0)
	home_dock.offset_left = safe.position.x + safe.size.x * (0.53 if wide else 0.08)
	home_dock.offset_right = safe.end.x - size.x - safe.size.x * (0.035 if wide else 0.08)
	home_dock.offset_top = bottom
	home_dock.offset_bottom = bottom

func _build_tutorial() -> void:
	_heading(TutorialLessons.text(["SAMOUCZEK", "TUTORIAL"]), TutorialLessons.text(["Ćwicz bez odliczania. Samouczek nie zmienia postępów w grze.", "Practice without a countdown. The tutorial does not change your game progress."]))
	var introduction := _panel(content)
	var begin := _button(introduction, TutorialLessons.text(["Zacznij od podstaw", "Start with the basics"]), "BeginFromHowTo", game._start_tutorial.bind(0), true)
	Epic.button(begin, true, 22)
	begin.custom_minimum_size.y = 72
	var promise := _label(TutorialLessons.text(["Wybierzesz alejkę i wrócisz ze złotem.", "Pick a lane and bring the gold home."]), 16)
	promise.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	introduction.add_child(promise)

	var chapters: Array = TutorialLessons.definitions()
	var catalogue := _panel(content)
	var title := _label(TutorialLessons.text(["%d LEKCJI DO WYBORU", "CHOOSE FROM %d LESSONS"]) % chapters.size(), 23, GOLD)
	Epic.heading(title, 23)
	catalogue.add_child(title)
	tutorial_tabs = GridContainer.new()
	tutorial_tabs.name = "TutorialTopics"
	tutorial_tabs.add_theme_constant_override("h_separation", 5)
	tutorial_tabs.add_theme_constant_override("v_separation", 5)
	catalogue.add_child(tutorial_tabs)
	var selection := ButtonGroup.new()
	for group_index in TUTORIAL_GROUPS.size():
		var group: Dictionary = TUTORIAL_GROUPS[group_index]
		var tab := _home_secondary(tutorial_tabs, group["label"], "TutorialTopic%d" % group_index, _select_tutorial_group.bind(group_index))
		tab.toggle_mode = true
		tab.button_group = selection
		tutorial_group_buttons.append(tab)
		var page := VBoxContainer.new()
		page.name = "TutorialTopicLessons%d" % group_index
		page.add_theme_constant_override("separation", 7)
		catalogue.add_child(page)
		tutorial_group_pages.append(page)
		page.add_child(_label(TutorialLessons.text(group["copy"]), 16))
		var lessons := GridContainer.new()
		lessons.add_theme_constant_override("h_separation", 6)
		lessons.add_theme_constant_override("v_separation", 6)
		page.add_child(lessons)
		tutorial_group_grids.append(lessons)
		for index in group["lessons"]:
			var name := "%02d  ·  %s" % [index + 1, TutorialLessons.text(chapters[index]["title"])]
			_home_secondary(lessons, [name, name], "TutorialChapter%d" % index, game._start_tutorial.bind(index))
	_select_tutorial_group(tutorial_group)

	var resume_match: bool = game.phase in ["PREP", "ATTACK"]
	var exit_actions := HBoxContainer.new()
	exit_actions.add_theme_constant_override("separation", 8)
	footer.add_child(exit_actions)
	if not resume_match:
		_home_secondary(exit_actions, ["Wróć", "Back"], "BackToMainMenu", game._close_how_to_play)
	var play := _button(exit_actions, TutorialLessons.text(["Wznów mecz", "Resume match"] if resume_match else ["Szybka gra", "Quick play"]), "PlayAfterTutorial", game._close_how_to_play if resume_match else game._open_race_selection, resume_match)
	Epic.button(play, resume_match, 18)
	play.custom_minimum_size.y = 54

func _select_tutorial_group(index: int) -> void:
	tutorial_group = index
	for candidate in tutorial_group_buttons.size():
		var chosen := candidate == index
		var button := tutorial_group_buttons[candidate]
		button.set_pressed_no_signal(chosen)
		Epic.button(button, chosen, 18)
		tutorial_group_pages[candidate].visible = chosen

func _build_settings() -> void:
	_heading(L10n.t("USTAWIENIA"), L10n.t("Dostosuj oprawę do telefonu i swojego komfortu."))
	var language_panel := _panel(content)
	language_panel.add_child(_label(L10n.t("JĘZYK"), 24, GOLD))
	_add_language_picker(language_panel, "LanguageMode", true)
	language_panel.add_child(_label(L10n.t("Zmiana języka działa od razu i zostaje zapisana."), 18))
	_build_account_backup(content)
	if is_instance_valid(game.reward_ads) and game.reward_ads.supported():
		var ads_panel := _panel(content)
		ads_panel.add_child(_label(TutorialLessons.text(["REKLAMY Z NAGRODĄ", "REWARDED ADS"]), 24, GOLD))
		ads_panel.add_child(_label(TutorialLessons.text(["Dobrowolna reklama po pojedynku daje 50 odłamków na stroje. Kampania i samouczek nie oferują reklam.", "An optional ad after a duel gives 50 costume shards. Campaign and tutorial do not offer ads."]), 19))
		ad_privacy_button = _button(ads_panel, TutorialLessons.text(["Preferencje prywatności reklam", "Ad privacy choices"]), "AdPrivacyChoices", game.reward_ads.show_privacy_options)
		ad_privacy_status = _label("", 17)
		ads_panel.add_child(ad_privacy_status)
		if not game.reward_ads.changed.is_connected(_refresh_ad_privacy):
			game.reward_ads.changed.connect(_refresh_ad_privacy)
		_refresh_ad_privacy()
	var art := _image(WORDMARK, 86)
	art.name = "SettingsCrest"
	content.add_child(art)
	var panel := _panel(content)
	panel.add_child(_label(L10n.t("JAKOŚĆ I BATERIA"), 24, GOLD))
	panel.add_child(_label(L10n.t("Automatyczny ogranicza efekty przy utrzymujących się spadkach płynności. Oszczędny zmniejsza ruch i zużycie baterii."), 20))
	var quality := OptionButton.new()
	quality.name = "QualityMode"
	quality.custom_minimum_size.y = 66
	for title in [L10n.t("Automatyczny"), L10n.t("Oszczędny • do 30 kl./s"), L10n.t("Zrównoważony • do 60 kl./s"), L10n.t("Wysoki • do 60 kl./s")]:
		quality.add_item(L10n.t(title))
	quality.selected = game.presentation.MODES.find(game.presentation.quality)
	panel.add_child(quality)
	quality.item_selected.connect(_quality_changed)
	Epic.option(quality, 20)
	quality_caption = _label("", 18, GOLD)
	panel.add_child(quality_caption)
	_update_quality_caption()
	var comfort := _panel(content)
	comfort.add_child(_label(L10n.t("KOMFORT"), 24, GOLD))
	_check(comfort, L10n.t("Ogranicz ruch"), "ReducedMotion", game.presentation.reduced_motion, func(value: bool) -> void:
		game.presentation.reduced_motion = value
		game._apply_presentation(true))
	_check(comfort, L10n.t("Muzyka"), "MusicEnabled", game.presentation.music_enabled, func(value: bool) -> void:
		game.presentation.music_enabled = value
		game._apply_presentation(true))
	_check(comfort, TutorialLessons.text(["Głosy w kampanii", "Campaign voices"]), "CampaignVoices", game.presentation.campaign_voices, func(value: bool) -> void:
		game.presentation.campaign_voices = value
		game.presentation.save())
	_check(comfort, L10n.t("Licznik płynności w bitwie"), "ShowFPS", game.presentation.show_fps, func(value: bool) -> void:
		game.presentation.show_fps = value
		game._apply_presentation(true))
	_check(comfort, L10n.t("Pokazuj podsumowanie po każdej fali"), "AutoWaveSummary", game.presentation.wave_summary_auto, func(value: bool) -> void:
		game.presentation.wave_summary_auto = value
		game.presentation.save())
	comfort.add_child(_label(L10n.t("Zmiany zapisują się od razu. Jakość efektów nie zmienia zasad, kosztów ani obrażeń."), 18))
	var credits := _panel(content)
	credits.name = "StudioCredits"
	var brand = preload("res://scripts/studio_branding.gd")
	credits.add_child(_label(brand.STUDIO, 24, GOLD))
	var creator := _label(brand.credit(game.presentation.language), 20)
	creator.name = "PermanentCreatorCredit"
	credits.add_child(creator)
	credits.add_child(_label(TutorialLessons.text(["Głosy syntetyczne: Piper, OHF Voice, Hi-Fi TTS i LibriTTS.", "Synthetic voices: Piper, OHF Voice, Hi-Fi TTS and LibriTTS."]), 17))
	var artwork := _image(MENU_ART, 190)
	artwork.name = "SettingsIllustration"
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	artwork.size_flags_vertical = Control.SIZE_EXPAND_FILL
	artwork.clip_contents = true
	content.add_child(artwork)
	_button(footer, L10n.t("Wróć"), "CloseSettings", game._close_settings)

func _refresh_ad_privacy() -> void:
	if not is_instance_valid(ad_privacy_status) or not is_instance_valid(ad_privacy_button): return
	ad_privacy_button.disabled = game.reward_ads.privacy_busy
	match game.reward_ads.privacy_status:
		"loading": ad_privacy_status.text = TutorialLessons.text(["Otwieranie ustawień…", "Opening choices…"])
		"failed": ad_privacy_status.text = TutorialLessons.text(["Nie udało się otworzyć ustawień. Spróbuj ponownie później.", "Choices could not be opened. Try again later."])
		"updated": ad_privacy_status.text = TutorialLessons.text(["Preferencje prywatności zostały sprawdzone.", "Privacy choices have been checked."])
		_: ad_privacy_status.text = ""

func _check(parent: Node, caption: String, id: String, value: bool, handler: Callable) -> void:
	var check := CheckButton.new()
	check.name = id
	check.text = L10n.t(caption)
	check.custom_minimum_size.y = 72
	check.add_theme_font_size_override("font_size", 19)
	check.button_pressed = value
	check.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(check)
	check.add_theme_stylebox_override("normal", Epic.panel(14))
	check.add_theme_stylebox_override("hover", Epic.panel(14))
	check.add_theme_stylebox_override("pressed", Epic.panel(14))
	check.add_theme_stylebox_override("focus", Epic.focus())
	check.add_theme_color_override("font_color", COPY)
	check.toggled.connect(handler)

func _build_account_backup(parent: Node) -> void:
	var pane := _panel(parent)
	pane.name = "AutomaticProgressStorage"
	pane.add_child(_label(TutorialLessons.text(["ZAPIS POSTĘPU", "PROGRESS SAVING"]), 24, GOLD))
	pane.add_child(_label(TutorialLessons.text(["Gra automatycznie zapisuje poziom, EXP, kampanię, decyzje i stroje na tym urządzeniu. Odłamki oraz kupione stroje są zapisywane przy odbiorze nagrody i zakupie.", "The game automatically saves your level, XP, campaign, choices and costumes on this device. Shards and purchased costumes are saved when rewards are collected and purchases complete."]), 19))
	if game.account.load_failed:
		pane.add_child(_label(TutorialLessons.text(["Nie udało się odczytać zapisu. Pliki zachowano. Nie usuwaj danych aplikacji.", "The save could not be read. Files were preserved. Do not clear application data."]), 19, GOLD))
	pane.add_child(_label(TutorialLessons.text(["Na Androidzie kopię i przywracanie obsługuje system przy użyciu twojego konta Google. Włącz kopię zapasową w ustawieniach telefonu i użyj tego samego konta przy konfiguracji nowego urządzenia. Czas wykonania kopii ustala Android.", "On Android, the system handles backup and restoration through your Google account. Enable device backup and use the same account when setting up a new device. Android decides when backups run."]), 18))
	if OS.has_feature("android") and Engine.has_singleton("VaultWarsProgress"):
		_button(pane, TutorialLessons.text(["Ustawienia kopii Androida", "Android backup settings"]), "OpenAndroidBackup", func(): Engine.get_singleton("VaultWarsProgress").open_backup_settings())

func _quality_changed(index: int) -> void:
	game.presentation.quality = game.presentation.MODES[index]
	game.presentation.resolve_profile()
	game._apply_presentation(true)
	_update_quality_caption()

func _update_quality_caption() -> void:
	var label: String = {"battery": L10n.t("oszczędny"), "balanced": L10n.t("zrównoważony"), "high": L10n.t("wysoki")}[game.presentation.effective_quality]
	quality_caption.text = L10n.t("Aktywny profil: %s") % label

func _open_tutorial() -> void:
	game._close_codex()
	game._show_how_to_play()

func _open_studio() -> void:
	game._close_codex()
	game._open_animation_gallery()
